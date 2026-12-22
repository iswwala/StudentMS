-- ============================================================
-- B 成员：视图 + 三个学生触发器的正向测试（T01~T09、T20a、T21、T22）
-- 使用方法：
--   1. 先按 database/tests/README.md 建库、建表、装视图和触发器，并执行 02_fixture.sql。
--   2. 每个用例前调用 sp_b_test_reset_fixture 独立准备数据。
--   3. 每次操作后调用 sp_b_test_check_counts，V1/V2/V3/V3b 均应无返回行。
-- 注意：
--   - 本文件已在 MySQL 8.0.46 的隔离测试库实际执行；实测结果见 database/tests/logs/。
--   - 结果以实际 SELECT 输出为准；-- expected 注释是预期值，不是实测结果。
--   - 本文件不包含 T14~T20、T23、T24、T25（存储过程/可选班级触发器，后续批次）。
-- ============================================================

USE `studentms_b_test_20261220`;

-- ------------------------------------------------------------
-- T01 空学会：K03 无成员，仍应显示，人数 0
-- expected: StudentCount = 0
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SELECT ClubID, ClubName, StudentCount AS T01_K03_StudentCount
FROM v_ClubStudentCount
WHERE ClubID = 'K03';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T02 单个成员：K02 有 S03，人数 1
-- expected: StudentCount = 1
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SELECT ClubID, ClubName, StudentCount AS T02_K02_StudentCount
FROM v_ClubStudentCount
WHERE ClubID = 'K02';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T03 多个成员：K01 有 S01、S02，人数 2
-- expected: StudentCount = 2
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SELECT ClubID, ClubName, StudentCount AS T03_K01_StudentCount
FROM v_ClubStudentCount
WHERE ClubID = 'K01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T04 新增学生：S05 加入 C02
-- expected: 插入成功；C02=2，D01=4；其它不变
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
INSERT INTO Student (StudentID, StudentName, Age, ClassID)
VALUES ('S05', '新增学生', 20, 'C02');
SELECT ClassID, StudentCount AS T04_C02_Expected2 FROM Class WHERE ClassID = 'C02';
SELECT DeptID, StudentCount AS T04_D01_Expected4 FROM Department WHERE DeptID = 'D01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T05 删除学生（S04 无 Student_Club 关联）
-- expected: 删除成功；C03=0，D02=0；学会视图不变
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
DELETE FROM Student WHERE StudentID = 'S04';
SELECT ClassID, StudentCount AS T05_C03_Expected0 FROM Class WHERE ClassID = 'C03';
SELECT DeptID, StudentCount AS T05_D02_Expected0 FROM Department WHERE DeptID = 'D02';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T06 同系转班：S03 从 C02 转到 C01（都在 D01）
-- expected: C02=0，C01=3；D01 仍为 3
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
UPDATE Student SET ClassID = 'C01' WHERE StudentID = 'S03';
SELECT ClassID, StudentCount AS T06_ClassCount FROM Class WHERE ClassID IN ('C01','C02') ORDER BY ClassID;
-- expected rows: C01=3, C02=0
SELECT DeptID, StudentCount AS T06_D01_Expected3 FROM Department WHERE DeptID = 'D01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T07 跨系转班：S04 从 C03(D02) 转到 C01(D01)
-- expected: C03=0，C01=3；D02=0，D01=4
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
UPDATE Student SET ClassID = 'C01' WHERE StudentID = 'S04';
SELECT ClassID, StudentCount AS T07_ClassCount FROM Class WHERE ClassID IN ('C01','C03') ORDER BY ClassID;
-- expected rows: C01=3, C03=0
SELECT DeptID, StudentCount AS T07_DeptCount FROM Department WHERE DeptID IN ('D01','D02') ORDER BY DeptID;
-- expected rows: D01=4, D02=0
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T08 普通属性修改：修改 S01 的姓名、年龄、宿舍区
-- expected: 所有人数不变（C01=2、D01=3）
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
UPDATE Student
SET StudentName = '改名', Age = 21, DormAreaOverride = '北区A'
WHERE StudentID = 'S01';
SELECT ClassID, StudentCount AS T08_C01_Expected2 FROM Class WHERE ClassID = 'C01';
SELECT DeptID, StudentCount AS T08_D01_Expected3 FROM Department WHERE DeptID = 'D01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T09 显式更新为原班号：S01 的 ClassID 仍为 C01
-- expected: 人数不变（触发器判断 OLD/NEW ClassID 后跳过）
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
UPDATE Student SET ClassID = 'C01' WHERE StudentID = 'S01';
SELECT ClassID, StudentCount AS T09_C01_Expected2 FROM Class WHERE ClassID = 'C01';
SELECT DeptID, StudentCount AS T09_D01_Expected3 FROM Department WHERE DeptID = 'D01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T20a 事务回滚（本轮触发器范围）
-- 在一个事务中新增学生 S05、把 S04 跨系转到 C01，然后 ROLLBACK。
-- 预期：学生变化与触发器维护的人数一起恢复；S05 不存在，S04 仍属 C03；
--       C02=1、C01=2、C03=1、D01=3、D02=1。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
START TRANSACTION;
INSERT INTO Student (StudentID, StudentName, Age, ClassID)
VALUES ('S05', '回滚测试', 20, 'C02');
UPDATE Student SET ClassID = 'C01' WHERE StudentID = 'S04';
-- 事务内触发器已修改人数；执行 ROLLBACK 后应全部恢复。
ROLLBACK;
SELECT COUNT(*) AS T20a_S05_MustBe0 FROM Student WHERE StudentID = 'S05';
SELECT StudentID, ClassID AS T20a_S04_MustStillC03 FROM Student WHERE StudentID = 'S04';
SELECT ClassID, StudentCount AS T20a_ClassCount FROM Class WHERE ClassID IN ('C01','C02','C03') ORDER BY ClassID;
-- expected rows: C01=2, C02=1, C03=1
SELECT DeptID, StudentCount AS T20a_DeptCount FROM Department WHERE DeptID IN ('D01','D02') ORDER BY DeptID;
-- expected rows: D01=3, D02=1
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T21 删除全部成员后的空学会：删除 K01 的两条入会关联
-- expected: K01 仍存在且人数为 0；C01/D01 人数不变
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
DELETE FROM Student_Club WHERE ClubID = 'K01';
SELECT ClubID, ClubName, StudentCount AS T21_K01_Expected0
FROM v_ClubStudentCount
WHERE ClubID = 'K01';
SELECT COUNT(*) AS T21_K01_ClubStillExists FROM Club WHERE ClubID = 'K01';
-- expected: K01_ClubStillExists = 1
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T22 初始化顺序核查
-- 正式核查发生在首次按 README 顺序初始化时：
--   测试库 -> 基线表 -> 04 视图 -> 05 触发器 -> 02 夹具（触发器先装，人数列默认 0）
-- 02_fixture.sql 首次执行时即调用 reset 插入夹具；此处再 reset+check 只复核当前一致性，
-- 不替代“全新测试库的初始化顺序”验证。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
CALL sp_b_test_check_counts();
