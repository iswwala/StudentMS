-- ============================================================
-- 08_test.sql —— 数据库高级对象（视图 / 触发器 / 存储过程）测试脚本
--
-- 执行前提：已按顺序执行建库、建表脚本以及 04、05、06、07 脚本。
-- 说明：
--   1. 测试数据均以 TD / TC / TS / TCL 开头，脚本开头和结尾都会清理，不影响正式数据；
--   2. 建议在 DBeaver 中选中 student_management 数据库后分段执行，并对照注释中的“期望结果”；
--   3. 本脚本会真实修改数据（含存储过程提交），请勿在正式演示库上随意执行。
-- ============================================================

-- ---------- 0. 清理上次可能残留的测试数据 ----------
DELETE FROM Student_Club WHERE StudentID LIKE 'TS%' OR ClubID LIKE 'TCL%';
DELETE FROM Club WHERE ClubID LIKE 'TCL%';
DELETE FROM Student WHERE StudentID LIKE 'TS%';
DELETE FROM Class WHERE ClassID LIKE 'TC%';
DELETE FROM Department WHERE DeptID LIKE 'TD%';

-- ---------- 1. 准备基础测试数据 ----------
INSERT INTO Department (DeptID, DeptName, OfficeLocation, StudentCount, DormArea) VALUES
    ('TD01', '测试系一', '测试楼101', 0, '测试宿舍区一'),
    ('TD02', '测试系二', '测试楼102', 0, '测试宿舍区二');

INSERT INTO Class (ClassID, MajorName, EnrollmentYear, DeptID, StudentCount) VALUES
    ('TC01', '测试专业A', 2024, 'TD01', 0),
    ('TC02', '测试专业B', 2024, 'TD01', 0),
    ('TC03', '测试专业C', 2024, 'TD02', 0);

INSERT INTO Club (ClubID, ClubName, EstablishYear, Location) VALUES
    ('TCL01', '测试学会（有成员）', 2020, '测试活动室'),
    ('TCL02', '测试学会（无成员）', 2021, NULL);

-- ---------- 2. 触发器测试 ----------
-- 2.1 新增学生：TS01、TS02 加入 TC01
INSERT INTO Student (StudentID, StudentName, Age, ClassID, DormAreaOverride) VALUES
    ('TS01', '测试学生1', 20, 'TC01', NULL),
    ('TS02', '测试学生2', 21, 'TC01', '测试宿舍区三');

-- 期望：TC01=2，TC02=0，TC03=0；TD01=2，TD02=0
SELECT '2.1 新增学生后' AS step;
SELECT ClassID, StudentCount FROM Class WHERE ClassID LIKE 'TC%' ORDER BY ClassID;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- 2.2 同系转班：TS01 从 TC01 转到 TC02（都在 TD01 内）
UPDATE Student SET ClassID = 'TC02' WHERE StudentID = 'TS01';
-- 期望：TC01=1，TC02=1，TC03=0；TD01=2，TD02=0（同系转班系人数不变）
SELECT '2.2 同系转班后' AS step;
SELECT ClassID, StudentCount FROM Class WHERE ClassID LIKE 'TC%' ORDER BY ClassID;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- 2.3 跨系转班：TS01 从 TC02（TD01）转到 TC03（TD02）
UPDATE Student SET ClassID = 'TC03' WHERE StudentID = 'TS01';
-- 期望：TC01=1，TC02=0，TC03=1；TD01=1，TD02=1
SELECT '2.3 跨系转班后' AS step;
SELECT ClassID, StudentCount FROM Class WHERE ClassID LIKE 'TC%' ORDER BY ClassID;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- 2.4 删除学生：删除 TC01 中的 TS02
DELETE FROM Student WHERE StudentID = 'TS02';
-- 期望：TC01=0，TC02=0，TC03=1；TD01=0，TD02=1
SELECT '2.4 删除学生后' AS step;
SELECT ClassID, StudentCount FROM Class WHERE ClassID LIKE 'TC%' ORDER BY ClassID;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- 2.5 只修改姓名（不转班）：人数不应变化
UPDATE Student SET StudentName = '测试学生1改名' WHERE StudentID = 'TS01';
-- 期望：TC01=0，TC02=0，TC03=1；TD01=0，TD02=1
SELECT '2.5 修改姓名后' AS step;
SELECT ClassID, StudentCount FROM Class WHERE ClassID LIKE 'TC%' ORDER BY ClassID;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- ---------- 3. 视图测试 ----------
INSERT INTO Student_Club (StudentID, ClubID, JoinYear) VALUES ('TS01', 'TCL01', 2024);
-- 期望：TCL01 的 StudentCount=1；TCL02 没有学生，仍然显示且 StudentCount=0
SELECT '3. 视图 v_ClubStudentCount' AS step;
SELECT ClubID, ClubName, StudentCount FROM v_ClubStudentCount
 WHERE ClubID LIKE 'TCL%' ORDER BY ClubID;

-- ---------- 4. 存储过程 sp_ChangeClassID 测试 ----------
-- 过程签名：sp_ChangeClassID(IN 旧班号, IN 新班号, OUT 人数)
-- OUT 参数用会话变量 @student_count 接收，调用后读取。
-- 当前 TS01 在 TC03（1 人）
SET @student_count = NULL;
CALL sp_ChangeClassID('TC03', 'TC09', @student_count);
-- 期望：@student_count=1；TC03 不存在、TC09 人数=1；TS01 的 ClassID 已变成 TC09
SELECT '4.1 班号修改 TC03 -> TC09' AS step, @student_count AS student_count;
SELECT ClassID, StudentCount FROM Class WHERE ClassID IN ('TC03', 'TC09');
SELECT StudentID, ClassID FROM Student WHERE StudentID = 'TS01';

SET @student_count = NULL;
CALL sp_ChangeClassID('TC09', 'TC03', @student_count);
-- 期望：@student_count=1；班号已改回 TC03，TS01 的 ClassID=TC03
SELECT '4.2 班号改回 TC09 -> TC03' AS step, @student_count AS student_count;
SELECT ClassID, StudentCount FROM Class WHERE ClassID = 'TC03';
SELECT StudentID, ClassID FROM Student WHERE StudentID = 'TS01';

-- 异常情况（一次只取消一行注释单独执行，预期报错且数据不变）：
-- CALL sp_ChangeClassID('NOT_EXIST', 'TC09', @student_count);  -- 预期报错：旧班号不存在
-- CALL sp_ChangeClassID('TC03', 'TC01', @student_count);       -- 预期报错：新班号已存在
-- CALL sp_ChangeClassID('TC03', 'TC03', @student_count);       -- 预期报错：新班号不能与旧班号相同

-- ---------- 5. 游标存储过程 sp_CheckDepartmentCount 测试 ----------
-- 故意把 TD02 的人数改错，再调用过程核验
UPDATE Department SET StudentCount = 99 WHERE DeptID = 'TD02';
CALL sp_CheckDepartmentCount();
-- 期望：只返回 TD02 一行（dept_name='测试系二'，original_count=99，actual_count=1）；
--       同时 Department 表中 TD02 的 StudentCount 已被自动修正为 1
SELECT '5. 系人数核验后' AS step;
SELECT DeptID, StudentCount FROM Department WHERE DeptID LIKE 'TD%' ORDER BY DeptID;

-- ---------- 6. 清理测试数据 ----------
DELETE FROM Student_Club WHERE StudentID LIKE 'TS%' OR ClubID LIKE 'TCL%';
DELETE FROM Club WHERE ClubID LIKE 'TCL%';
DELETE FROM Student WHERE StudentID LIKE 'TS%';
DELETE FROM Class WHERE ClassID LIKE 'TC%';
DELETE FROM Department WHERE DeptID LIKE 'TD%';

SELECT '6. 测试数据已清理' AS step;
