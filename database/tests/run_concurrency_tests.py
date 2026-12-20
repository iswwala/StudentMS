#!/usr/bin/env python3
"""可复现的双连接并发测试（MySQL 8.0.46，测试库 studentms_b_test_20261220）。

协调方式：
1. 第三个连接 H 开启事务并 SELECT ... FOR UPDATE 锁住旧班行（屏障）；
2. H 持有行锁期间，启动两个独立 mysql 连接 A、B 执行并发操作；
3. H 在 SLEEP 后 COMMIT 释放行锁；
4. 记录 A/B 的启动、等待、结束顺序与输出，再核对数据一致性。

不会输出数据库密码；测试账号密码从仓库根目录 .env 读取，并只写入临时
客户端配置文件，运行结束后删除该临时文件。
"""
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

MYSQL = os.environ.get("MYSQL_BIN", r"D:\MySQL\Server8.0\bin\mysql.exe")
REPO = Path(__file__).resolve().parents[2]
ENV = REPO / ".env"
DB = "studentms_b_test_20261220"
LOG_DIR = Path(__file__).resolve().parent / "logs"


def load_env():
    vals = {}
    for line in ENV.read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            k, v = line.strip().split("=", 1)
            vals[k] = v
    return vals


def main():
    vals = load_env()
    db = vals.get("DB_NAME", DB)
    cnf = tempfile.NamedTemporaryFile("w", suffix=".cnf", delete=False, encoding="utf-8", newline="\n")
    cnf.write("[client]\nhost=127.0.0.1\nport=3306\nprotocol=TCP\n")
    cnf.write("user=%s\npassword=%s\ndefault-character-set=utf8mb4\n" % (vals["DB_USER"], vals["DB_PASSWORD"]))
    cnf.close()
    base = [MYSQL, f"--defaults-extra-file={cnf.name}", f"--database={db}", "--default-character-set=utf8mb4"]

    def run(sql, force=False, headers=False):
        args = base + (["--force"] if force else [])
        if not headers:
            args += ["--batch", "--skip-column-names"]
        p = subprocess.run(args, input=sql.encode("utf-8"), capture_output=True)
        return p.returncode, p.stdout.decode("utf-8", "replace"), p.stderr.decode("utf-8", "replace")

    def start(sql, force=False):
        args = base + (["--force"] if force else []) + ["--batch", "--skip-column-names"]
        p = subprocess.Popen(args, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        p.stdin.write(sql.encode("utf-8"))
        p.stdin.close()
        return p

    def finish(p):
        out, err = p.communicate(timeout=40)
        return p.returncode, out.decode("utf-8", "replace"), err.decode("utf-8", "replace")

    def reset():
        code, out, err = run("CALL sp_b_test_reset_fixture();")
        if code != 0:
            raise RuntimeError(f"reset failed: {out} {err}")

    def scalar(sql):
        code, out, err = run(sql)
        if code != 0:
            raise RuntimeError(f"query failed: {sql}\n{out}\n{err}")
        lines = [x for x in out.splitlines() if x.strip()]
        return lines[0].split("\t")[0] if lines else None

    def consistency():
        sql = """
        SELECT
         (SELECT COUNT(*) FROM (SELECT c.ClassID FROM Class c LEFT JOIN Student s ON s.ClassID=c.ClassID GROUP BY c.ClassID, c.StudentCount HAVING c.StudentCount <> COUNT(s.StudentID)) v1),
         (SELECT COUNT(*) FROM (SELECT d.DeptID FROM Department d LEFT JOIN Class c ON c.DeptID=d.DeptID LEFT JOIN Student s ON s.ClassID=c.ClassID GROUP BY d.DeptID, d.StudentCount HAVING d.StudentCount <> COUNT(s.StudentID)) v2),
         (SELECT COUNT(*) FROM (SELECT v.ClubID FROM v_ClubStudentCount v WHERE v.StudentCount <> (SELECT COUNT(*) FROM Student_Club sc WHERE sc.ClubID=v.ClubID)) v3),
         (SELECT COUNT(*) FROM Club c LEFT JOIN v_ClubStudentCount v ON v.ClubID=c.ClubID WHERE v.ClubID IS NULL),
         (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN ('trg_Student_Insert','trg_Student_Delete','trg_Student_Update'));
        """
        return [int(x) for x in run(sql)[1].strip().split("\t")]

    results = []
    failures = []
    log = []

    def say(s):
        print(s, flush=True)
        log.append(s)

    def run_case(name, lock_ids, a_sql, b_sql, checks):
        reset()
        ids = ",".join("'" + x + "'" for x in lock_ids)
        h_sql = (
            "START TRANSACTION;\n"
            f"SELECT ClassID FROM Class WHERE ClassID IN ({ids}) ORDER BY ClassID FOR UPDATE;\n"
            "SELECT SLEEP(5);\n"
            "COMMIT;\n"
        )
        t0 = time.time()
        h = start(h_sql)
        say(f"\n=== {name} ===")
        say(f"[{time.time()-t0:.2f}s] H: barrier transaction started; locking {ids}")
        time.sleep(0.8)
        a = start(a_sql, force=True)
        b = start(b_sql, force=True)
        say(f"[{time.time()-t0:.2f}s] A started; [{time.time()-t0:.2f}s] B started")
        time.sleep(1.2)
        say(f"[{time.time()-t0:.2f}s] A blocked_at_barrier={a.poll() is None}; B blocked_at_barrier={b.poll() is None}")
        hc, ho, he = finish(h)
        say(f"[{time.time()-t0:.2f}s] H finished exit={hc}; output={ho.strip()!r} err={he.strip()!r}")
        ac, ao, ae = finish(a)
        bc, bo, be = finish(b)
        say(f"[{time.time()-t0:.2f}s] A finished exit={ac}; output={ao.strip()!r} err={ae.strip()!r}")
        say(f"[{time.time()-t0:.2f}s] B finished exit={bc}; output={bo.strip()!r} err={be.strip()!r}")
        cons = consistency()
        say(f"consistency v1,v2,v3,v3b,trigger_count = {cons}")
        if cons[:4] != [0, 0, 0, 0] or cons[4] != 3:
            failures.append(f"{name}: consistency {cons}")
        for desc, sql, expected in checks:
            got = scalar(sql)
            say(f"check {desc}: got={got!r} expected={expected!r}")
            if str(got) != str(expected):
                failures.append(f"{name}: {desc} got {got} expected {expected}")
        results.append(name)

    # T24a：同一旧班号 → 不同新班号
    run_case(
        "T24a same old -> different new",
        ["C01"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01A',@b_cnt); SELECT @b_cnt;\n",
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01B',@b_cnt); SELECT @b_cnt;\n",
        [
            ("exactly one of C01A/C01B exists", "SELECT COUNT(*) FROM Class WHERE ClassID IN ('C01A','C01B');", 1),
            ("C01 gone", "SELECT COUNT(*) FROM Class WHERE ClassID='C01';", 0),
            ("two students in renamed class", "SELECT COUNT(*) FROM Student WHERE ClassID IN ('C01A','C01B');", 2),
            ("D01 still 3", "SELECT StudentCount FROM Department WHERE DeptID='D01';", 3),
            ("K01 still 2", "SELECT StudentCount FROM v_ClubStudentCount WHERE ClubID='K01';", 2),
        ],
    )

    # T24b：同一旧班号 → 同一新班号
    run_case(
        "T24b same old -> same new",
        ["C01"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;\n",
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;\n",
        [
            ("C01R exists", "SELECT COUNT(*) FROM Class WHERE ClassID='C01R';", 1),
            ("C01 gone", "SELECT COUNT(*) FROM Class WHERE ClassID='C01';", 0),
            ("two students in C01R", "SELECT COUNT(*) FROM Student WHERE ClassID='C01R';", 2),
            ("K01 still 2", "SELECT StudentCount FROM v_ClubStudentCount WHERE ClubID='K01';", 2),
        ],
    )

    # T24c：不同旧班号 → 同一新班号
    run_case(
        "T24c different old -> same new",
        ["C01", "C02"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C09',@b_cnt); SELECT @b_cnt;\n",
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C02','C09',@b_cnt); SELECT @b_cnt;\n",
        [
            ("C09 exists exactly once", "SELECT COUNT(*) FROM Class WHERE ClassID='C09';", 1),
            ("exactly one old class remains", "SELECT COUNT(*) FROM Class WHERE ClassID IN ('C01','C02');", 1),
            ("all four students remain", "SELECT COUNT(*) FROM Student;", 4),
            ("D01 still 3", "SELECT StudentCount FROM Department WHERE DeptID='D01';", 3),
            ("K01 still 2", "SELECT StudentCount FROM v_ClubStudentCount WHERE ClubID='K01';", 2),
        ],
    )

    # 改号与新增学生并发（S05 加入 C01）
    run_case(
        "concurrent: rename C01 and INSERT S05 into C01",
        ["C01"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;\n",
        "INSERT INTO Student(StudentID,StudentName,Age,ClassID) VALUES('S05','并发新增',20,'C01'); SELECT 'B_INSERT_ATTEMPT_DONE';\n",
        [
            ("C01 gone", "SELECT COUNT(*) FROM Class WHERE ClassID='C01';", 0),
            ("C01R exists", "SELECT COUNT(*) FROM Class WHERE ClassID='C01R';", 1),
            ("S05 absent or in C01R", "SELECT COUNT(*) FROM Student WHERE StudentID='S05' AND ClassID NOT IN ('C01R','C01');", 0),
            ("C01R student count 2 or 3", "SELECT IF(COUNT(*) IN (2,3),1,0) FROM Student WHERE ClassID='C01R';", 1),
            ("D01 count 3 or 4", "SELECT IF(StudentCount IN (3,4),1,0) FROM Department WHERE DeptID='D01';", 1),
        ],
    )

    # 改号与学生转班并发（S03 C02→C01）
    run_case(
        "concurrent: rename C01 and transfer S03 C02->C01",
        ["C01"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;\n",
        "UPDATE Student SET ClassID='C01' WHERE StudentID='S03'; SELECT 'B_TRANSFER_ATTEMPT_DONE';\n",
        [
            ("C01 gone", "SELECT COUNT(*) FROM Class WHERE ClassID='C01';", 0),
            ("C01R exists", "SELECT COUNT(*) FROM Class WHERE ClassID='C01R';", 1),
            ("C01R count 2 or 3", "SELECT IF(COUNT(*) IN (2,3),1,0) FROM Student WHERE ClassID='C01R';", 1),
            ("C02 count 0 or 1", "SELECT IF(StudentCount IN (0,1),1,0) FROM Class WHERE ClassID='C02';", 1),
            ("C01R + C02 = 3 students", "SELECT (SELECT COUNT(*) FROM Student WHERE ClassID='C01R') + (SELECT COUNT(*) FROM Student WHERE ClassID='C02');", 3),
        ],
    )

    # 改号与删除学生并发（先删 S02 的学会关联，再删 S02）
    run_case(
        "concurrent: rename C01 and DELETE S02 (with membership cleanup)",
        ["C01"],
        "SET @b_cnt=NULL; CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;\n",
        "DELETE FROM Student_Club WHERE StudentID='S02'; DELETE FROM Student WHERE StudentID='S02'; SELECT 'B_DELETE_ATTEMPT_DONE';\n",
        [
            ("C01 gone", "SELECT COUNT(*) FROM Class WHERE ClassID='C01';", 0),
            ("C01R exists", "SELECT COUNT(*) FROM Class WHERE ClassID='C01R';", 1),
            ("S02 deleted", "SELECT COUNT(*) FROM Student WHERE StudentID='S02';", 0),
            ("C01R has 1 student", "SELECT StudentCount FROM Class WHERE ClassID='C01R';", 1),
            ("D01 has 2 students", "SELECT StudentCount FROM Department WHERE DeptID='D01';", 2),
            ("K01 has 1 member", "SELECT StudentCount FROM v_ClubStudentCount WHERE ClubID='K01';", 1),
        ],
    )

    # final base reset for clean handoff
    reset()
    say("\nfinal fixture reset done")

    # remove temp cnf
    try:
        os.unlink(cnf.name)
    except OSError:
        pass

    LOG_DIR.mkdir(exist_ok=True)
    (LOG_DIR / "concurrency_results.txt").write_text("\n".join(log) + "\n", encoding="utf-8")
    print("\n=== SUMMARY ===")
    print("cases:", results)
    print("failures:", failures if failures else "none")
    if failures:
        sys.exit(1)


if __name__ == "__main__":
    main()
