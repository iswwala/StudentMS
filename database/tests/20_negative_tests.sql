-- ============================================================
-- B 成员：负向测试（T10~T13；本轮视图/触发器范围）
-- 规则：
--   1. 每个负向用例必须同时核对：①错误码/错误信息符合预期；②数据/人数状态正确。
--   2. 语法错误、对象不存在、权限/连接错误等环境错误不算“预期失败”，用例直接判失败。
--   3. 预期失败语句会中断 mysql 客户端脚本；需用 `mysql --force`、逐条执行，
--      或 DBeaver 中逐条运行并忽略该条错误，然后执行后面的核验语句。
--   4. 本文件已在 MySQL 8.0.46 的隔离测试库实际执行；实测结果见 database/tests/logs/。
-- ============================================================

USE `studentms_b_test_20261220`;

-- ------------------------------------------------------------
-- T10 无效外键-新增
-- 预期错误：MySQL 1452（Cannot add or update a child row: ...）
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
INSERT INTO Student (StudentID, StudentName, Age, ClassID)
VALUES ('S06', '无效班', 20, 'CNOPE');
-- 失败后核验：S06 不应存在；人数不应变化
SELECT COUNT(*) AS T10_S06_MustBe0 FROM Student WHERE StudentID = 'S06';
SELECT ClassID, StudentCount AS T10_ClassCount FROM Class WHERE ClassID = 'C01';
-- expected: C01=2
SELECT DeptID, StudentCount AS T10_D01_Count FROM Department WHERE DeptID = 'D01';
-- expected: D01=3
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T11 重复主键-新增
-- 预期错误：MySQL 1062（Duplicate entry ... for key 'Student.PRIMARY'）
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
INSERT INTO Student (StudentID, StudentName, Age, ClassID)
VALUES ('S01', '重复学号', 20, 'C01');
-- 失败后核验：学生总数仍为 4；人数不变
SELECT COUNT(*) AS T11_StudentCount_MustBe4 FROM Student;
SELECT ClassID, StudentCount AS T11_C01_Count FROM Class WHERE ClassID = 'C01';
-- expected: C01=2
SELECT DeptID, StudentCount AS T11_D01_Count FROM Department WHERE DeptID = 'D01';
-- expected: D01=3
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T12 无效外键-更新
-- 预期错误：MySQL 1452
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
UPDATE Student SET ClassID = 'CNOPE' WHERE StudentID = 'S01';
-- 失败后核验：S01 仍属于 C01；人数不变
SELECT StudentID, ClassID AS T12_S01_MustStillC01 FROM Student WHERE StudentID = 'S01';
SELECT ClassID, StudentCount AS T12_C01_Count FROM Class WHERE ClassID = 'C01';
-- expected: C01=2
SELECT DeptID, StudentCount AS T12_D01_Count FROM Department WHERE DeptID = 'D01';
-- expected: D01=3
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T13 删除有 Student_Club 关联的学生
-- 第一次预期错误：MySQL 1451（Cannot delete or update a parent row ...）
-- 失败后 S01 必须仍存在且人数不变；
-- 然后按约定先删关联再删学生，验证人数变化。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
DELETE FROM Student WHERE StudentID = 'S01';
-- 失败后核验：
SELECT COUNT(*) AS T13_S01_AfterFailedDelete_MustBe1 FROM Student WHERE StudentID = 'S01';
SELECT ClassID, StudentCount AS T13_C01_BeforeCleanup FROM Class WHERE ClassID = 'C01';
-- expected: C01=2
SELECT DeptID, StudentCount AS T13_D01_BeforeCleanup FROM Department WHERE DeptID = 'D01';
-- expected: D01=3
CALL sp_b_test_check_counts();

-- 清理 S01 的入会关联后再删除（正常成功）
DELETE FROM Student_Club WHERE StudentID = 'S01';
DELETE FROM Student WHERE StudentID = 'S01';
SELECT ClassID, StudentCount AS T13_C01_AfterDelete FROM Class WHERE ClassID = 'C01';
-- expected: C01=1
SELECT DeptID, StudentCount AS T13_D01_AfterDelete FROM Department WHERE DeptID = 'D01';
-- expected: D01=2
SELECT ClubID, StudentCount AS T13_K01_AfterDelete FROM v_ClubStudentCount WHERE ClubID = 'K01';
-- expected: K01=1（S02 仍在 K01）
CALL sp_b_test_check_counts();

-- 本文件到此结束；T14~T20、T23、T24、T25 不在本轮实现范围。
