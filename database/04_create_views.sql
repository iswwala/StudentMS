-- ============================================================
-- 04_create_views.sql
-- 学会人数统计视图 v_ClubStudentCount
-- 执行前请先选中 student_management 数据库
-- ============================================================

-- 以 Club 为主表 LEFT JOIN Student_Club：
--   - 没有学生的学会也必须显示，人数为 0，不能消失；
--   - 人数用 COUNT(sc.StudentID)，避免空学会被 COUNT(*) 统计成 1；
--   - 后端统计接口 GET /api/clubs/statistics 直接查询本视图，不在代码中自行计算人数。
CREATE OR REPLACE VIEW v_ClubStudentCount AS
SELECT
    c.ClubID   AS ClubID,
    c.ClubName AS ClubName,
    COUNT(sc.StudentID) AS StudentCount
FROM Club c
LEFT JOIN Student_Club sc ON sc.ClubID = c.ClubID
GROUP BY c.ClubID, c.ClubName;
