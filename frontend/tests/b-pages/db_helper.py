"""B 页面浏览器测试的数据库辅助脚本（仅独立测试库）。

用法（用 backend/.venv 的 Python 运行）：
    db_helper.py --reset
    db_helper.py --check
"""
import argparse
import json
import sys
from pathlib import Path

from dotenv import load_dotenv

REPO_ROOT = Path(__file__).resolve().parents[3]
EXPECTED_DB = "studentms_b_test_20261220"

load_dotenv(REPO_ROOT / ".env", override=True)

import os  # noqa: E402

if os.getenv("DB_NAME") != EXPECTED_DB:
    raise RuntimeError(f"拒绝在非独立测试库运行：DB_NAME={os.getenv('DB_NAME')!r}")

sys.path.insert(0, str(REPO_ROOT / "backend"))

from sqlalchemy import text  # noqa: E402

from app.database import engine  # noqa: E402


def reset_fixture() -> None:
    with engine.connect().execution_options(isolation_level="AUTOCOMMIT") as conn:
        conn.execute(text("CALL sp_b_test_reset_fixture()"))


def check_db() -> dict:
    with engine.connect() as conn:
        classes = dict(
            conn.execute(text("SELECT ClassID, StudentCount FROM Class ORDER BY ClassID")).all()
        )
        departments = dict(
            conn.execute(text("SELECT DeptID, StudentCount FROM Department ORDER BY DeptID")).all()
        )
        clubs = dict(
            conn.execute(
                text("SELECT ClubID, StudentCount FROM v_ClubStudentCount ORDER BY ClubID")
            ).all()
        )
        students = {
            student_id: {"class_id": class_id}
            for student_id, class_id in conn.execute(
                text("SELECT StudentID, ClassID FROM Student ORDER BY StudentID")
            ).all()
        }
        memberships = [
            {"student_id": student_id, "club_id": club_id}
            for student_id, club_id in conn.execute(
                text("SELECT StudentID, ClubID FROM Student_Club ORDER BY StudentID, ClubID")
            ).all()
        ]
        fk = conn.execute(
            text(
                "SELECT UPDATE_RULE, DELETE_RULE "
                "FROM information_schema.REFERENTIAL_CONSTRAINTS "
                "WHERE CONSTRAINT_SCHEMA=DATABASE() AND TABLE_NAME='Student' "
                "AND REFERENCED_TABLE_NAME='Class'"
            )
        ).one()
        triggers = conn.execute(
            text(
                "SELECT COUNT(*) FROM information_schema.TRIGGERS "
                "WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN "
                "('trg_Student_Insert','trg_Student_Delete','trg_Student_Update')"
            )
        ).scalar_one()
        procedure_count = conn.execute(
            text(
                "SELECT COUNT(*) FROM information_schema.ROUTINES "
                "WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='sp_ChangeClassID' "
                "AND ROUTINE_TYPE='PROCEDURE'"
            )
        ).scalar_one()
        consistency = conn.execute(
            text(
                "SELECT "
                "(SELECT COUNT(*) FROM (SELECT c.ClassID FROM Class c LEFT JOIN Student s "
                "ON s.ClassID=c.ClassID GROUP BY c.ClassID, c.StudentCount "
                "HAVING c.StudentCount <> COUNT(s.StudentID)) v1), "
                "(SELECT COUNT(*) FROM (SELECT d.DeptID FROM Department d LEFT JOIN Class c "
                "ON c.DeptID=d.DeptID LEFT JOIN Student s ON s.ClassID=c.ClassID "
                "GROUP BY d.DeptID, d.StudentCount "
                "HAVING d.StudentCount <> COUNT(s.StudentID)) v2), "
                "(SELECT COUNT(*) FROM (SELECT v.ClubID FROM v_ClubStudentCount v "
                "WHERE v.StudentCount <> (SELECT COUNT(*) FROM Student_Club sc "
                "WHERE sc.ClubID=v.ClubID)) v3), "
                "(SELECT COUNT(*) FROM Club c LEFT JOIN v_ClubStudentCount v "
                "ON v.ClubID=c.ClubID WHERE v.ClubID IS NULL)"
            )
        ).one()

    return {
        "database": os.getenv("DB_NAME"),
        "classes": classes,
        "departments": departments,
        "clubs": clubs,
        "students": students,
        "memberships": memberships,
        "triggers": int(triggers),
        "procedure_count": int(procedure_count),
        "fk": {"update_rule": fk[0], "delete_rule": fk[1]},
        "consistency": {
            "v1_class_mismatches": int(consistency[0]),
            "v2_dept_mismatches": int(consistency[1]),
            "v3_club_mismatches": int(consistency[2]),
            "v3b_missing_clubs": int(consistency[3]),
        },
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--reset", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    if args.reset:
        reset_fixture()
        print("fixture reset")
    if args.check or not args.reset:
        print(json.dumps(check_db(), ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
