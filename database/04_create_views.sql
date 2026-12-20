-- ============================================================
-- B 成员：学会人数统计视图
-- 依据：协作方案 §4.1；README §4；main 56eb860 的 database/er/StudentMS.sql
-- 说明：
--   1. 以 Club 为主表 LEFT JOIN Student_Club，保留没有成员的学会。
--   2. 使用 COUNT(sc.StudentID)，不能用 COUNT(*)（空学会会被算成 1）。
--   3. 视图列：ClubID、ClubName、StudentCount。
-- 注意：本文件已在 MySQL 8.0.46 的隔离测试库
--       studentms_b_test_20261220 中实际执行并通过；结果见 database/tests/RUN_RECORD.md。
-- ============================================================

CREATE OR REPLACE VIEW v_ClubStudentCount AS
SELECT
    c.ClubID,
    c.ClubName,
    COUNT(sc.StudentID) AS StudentCount
FROM Club AS c
LEFT JOIN Student_Club AS sc
    ON sc.ClubID = c.ClubID
GROUP BY c.ClubID, c.ClubName;
