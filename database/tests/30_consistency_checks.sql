-- ============================================================
-- B 成员：一致性核验脚本（可单独运行，也可在每个用例后运行）
-- 通过条件：
--   V1/V2/V3/V3b 均无返回行；
--   V4/V5 是学生归属/学会关联/总人数快照，由测试者与基准预期对比。
-- 注意：本文件只读查询，不修改任何数据；已在 MySQL 8.0.46 的隔离测试库实际执行，结果见 database/tests/logs/。
-- ============================================================

USE `studentms_b_test_20261220`;

CALL sp_b_test_check_counts();

-- V4：学生归属与学会关联快照
SELECT 'V4_student' AS Snapshot, StudentID, StudentName, ClassID
FROM Student
ORDER BY StudentID;

SELECT 'V4_student_club' AS Snapshot, StudentID, ClubID, JoinYear
FROM Student_Club
ORDER BY StudentID, ClubID;

-- V5：总人数快照（普通属性修改/改号前后应一致；删除关联会改变学会视图人数）
SELECT 'V5_class' AS Snapshot, ClassID AS ID, StudentCount AS Cnt FROM Class
UNION ALL
SELECT 'V5_dept', DeptID, StudentCount FROM Department
UNION ALL
SELECT 'V5_club_view', ClubID, StudentCount FROM v_ClubStudentCount
ORDER BY Snapshot, ID;
