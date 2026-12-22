-- ============================================================
-- B 成员：sp_ChangeClassID 顺序测试（T14~T19、T20b、T25，及补充场景）
-- 前提：
--   1. 测试库学生外键已按 migrations/01_test_only_enable_student_class_cascade.sql 迁移；
--   2. database/06_create_procedures.sql 已在测试库执行；
--   3. 使用 b_test 账号、测试库 studentms_b_test_20261220。
-- 注意：
--   - 包含预期失败语句；需使用 mysql --force 或逐条执行，并核对错误。
--   - 每个用例前调用 sp_b_test_reset_fixture 独立准备数据。
--   - 失败后 EXIT handler 不会把 OUT 参数写回调用方；调用方必须在 CALL 前把
--     @b_cnt 置为 NULL，且出错时不得读取旧值。本脚本故意保留旧值 999 以记录实际表现。
-- ============================================================

USE `studentms_b_test_20261220`;

-- ------------------------------------------------------------
-- T14 非空班改号成功（C01 → C01R）
-- 预期：OUT=2；C01 消失、C01R 存在；S01/S02 ClassID 变为 C01R；
--       MajorName/EnrollmentYear/DeptID/StudentCount 不变；D01=3；K01=2。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = NULL;
CALL sp_ChangeClassID('C01', 'C01R', @b_cnt);
SELECT @b_cnt AS T14_out_count;
SELECT ClassID, DeptID, MajorName, EnrollmentYear, StudentCount AS T14_class_row
FROM Class WHERE ClassID IN ('C01', 'C01R') ORDER BY ClassID;
SELECT StudentID, ClassID AS T14_student_class
FROM Student WHERE StudentID IN ('S01','S02') ORDER BY StudentID;
SELECT DeptID, StudentCount AS T14_dept_count FROM Department WHERE DeptID = 'D01';
SELECT ClubID, StudentCount AS T14_k01_view FROM v_ClubStudentCount WHERE ClubID = 'K01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T15 空班改号成功（C04 → C04R）
-- 预期：OUT=0；C04 消失、C04R 存在；无学生受影响；D02 仍为 1。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = NULL;
CALL sp_ChangeClassID('C04', 'C04R', @b_cnt);
SELECT @b_cnt AS T15_out_count;
SELECT ClassID, StudentCount AS T15_empty_class FROM Class WHERE ClassID IN ('C04','C04R');
SELECT DeptID, StudentCount AS T15_d02 FROM Department WHERE DeptID = 'D02';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T16 新班号冲突（C01 → C02）
-- 预期：B_NEW_CLASS_EXISTS；C01/C02 均存在，人数不变。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', 'C02', @b_cnt);
SELECT @b_cnt AS T16_out_after_failure;
SELECT ClassID, StudentCount AS T16_class_count FROM Class WHERE ClassID IN ('C01','C02') ORDER BY ClassID;
SELECT COUNT(*) AS T16_s01_membership FROM Student_Club WHERE StudentID='S01' AND ClubID='K01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T17 旧班号不存在
-- 预期：B_OLD_CLASS_NOT_FOUND；无变化。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = 999;
CALL sp_ChangeClassID('CNOPE', 'C99', @b_cnt);
SELECT @b_cnt AS T17_out_after_failure;
SELECT COUNT(*) AS T17_c99_exists FROM Class WHERE ClassID='C99';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T18 旧新相同（含大小写等价）
-- 预期：B_SAME_CLASS_ID；无变化。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', 'C01', @b_cnt);
SELECT @b_cnt AS T18_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', 'c01', @b_cnt);
SELECT @b_cnt AS T18_case_equivalent_out_after_failure;
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T19 参数非法/超长
-- 预期：NULL、空串、纯空白、21 字符、64 字符 → B_INVALID_CLASS_ID；
--       65 字符（超过 IN 参数 VARCHAR(64)）→ MySQL 1406（参数绑定阶段，过程体未执行）。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = 999;
CALL sp_ChangeClassID(NULL, 'C99', @b_cnt);
SELECT @b_cnt AS T19_null_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('', 'C99', @b_cnt);
SELECT @b_cnt AS T19_empty_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('   ', 'C99', @b_cnt);
SELECT @b_cnt AS T19_blank_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', REPEAT('X',21), @b_cnt);
SELECT @b_cnt AS T19_21_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', REPEAT('X',64), @b_cnt);
SELECT @b_cnt AS T19_64_out_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', REPEAT('X',65), @b_cnt);
SELECT @b_cnt AS T19_65_out_after_1406;
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- 补充：大小写、首尾空格、空班的输入规范
-- C01 用 ' c01 ' 匹配（列排序规则 utf8mb4_0900_ai_ci 大小写不敏感，TRIM 去掉首尾空格），
-- 新班号 ' C01R ' → C01R。预期 OUT=2。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = NULL;
CALL sp_ChangeClassID(' c01 ', ' C01R ', @b_cnt);
SELECT @b_cnt AS T19_case_space_out;
SELECT ClassID, StudentCount AS T19_case_space_class FROM Class WHERE ClassID='C01R';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T20b 过程失败回滚（测试库临时 AFTER UPDATE ON Class 触发器制造失败）
-- 预期：错误 B_TEST_RENAME_FAIL；C01 仍在、C01X 不存在、S01/S02 仍为 C01、
--       人数/学会关联不变。临时触发器执行后删除。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
DROP TRIGGER IF EXISTS trg_Test_FailRename;
CREATE TRIGGER trg_Test_FailRename
AFTER UPDATE ON Class
FOR EACH ROW
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'B_TEST_RENAME_FAIL';
SET @b_cnt = 999;
CALL sp_ChangeClassID('C01', 'C01X', @b_cnt);
SELECT @b_cnt AS T20b_out_after_failure;
SELECT COUNT(*) AS T20b_c01_exists FROM Class WHERE ClassID='C01';
SELECT COUNT(*) AS T20b_c01x_exists FROM Class WHERE ClassID='C01X';
SELECT StudentID, ClassID AS T20b_student_class FROM Student WHERE StudentID IN ('S01','S02') ORDER BY StudentID;
DROP TRIGGER IF EXISTS trg_Test_FailRename;
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- T25 改号后普通属性修改与学会关联
-- 预期：S01/S02 关联仍为 K01/2024；改姓名为“改名”后人数不变。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = NULL;
CALL sp_ChangeClassID('C01', 'C01R', @b_cnt);
UPDATE Student SET StudentName = '改名' WHERE StudentID = 'S01';
SELECT StudentID, ClubID, JoinYear AS T25_membership FROM Student_Club WHERE StudentID='S01';
SELECT ClassID, StudentCount AS T25_class_count FROM Class WHERE ClassID='C01R';
SELECT DeptID, StudentCount AS T25_dept_count FROM Department WHERE DeptID='D01';
CALL sp_b_test_check_counts();

-- ------------------------------------------------------------
-- 失败后 OUT 参数的实际状态（独立演示）
-- 调用方若在 CALL 前把 @b_cnt 置为 NULL，失败后它仍为 NULL（不会凭空变成结果）；
-- 若调用方保留旧值 999，失败后仍是 999。调用方必须以“CALL 是否报错”判断，
-- 不能在报错后读取 @b_cnt 当成本次结果。
-- ------------------------------------------------------------
CALL sp_b_test_reset_fixture();
SET @b_cnt = NULL;
CALL sp_ChangeClassID('CNOPE', 'C99', @b_cnt);
SELECT @b_cnt AS out_null_stays_null_after_failure;
SET @b_cnt = 999;
CALL sp_ChangeClassID('CNOPE', 'C99', @b_cnt);
SELECT @b_cnt AS out_old_value_stays_after_failure;
