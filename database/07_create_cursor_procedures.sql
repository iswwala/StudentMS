-- ============================================================
-- 07_create_cursor_procedures.sql
-- 游标存储过程：sp_CheckDepartmentCount（系人数核验）
--
-- 背景：06_create_procedures.sql 由 B 成员维护，只包含 sp_ChangeClassID；
--       该文件注释约定「C 的游标过程由 C 使用独立文件承载」，故单独放在本文件，
--       避免与 06 的归属冲突，两个文件互不覆盖。
--
-- 执行顺序：01 → 02 → 03 → 04 → 05 → 06 → 07 → 08（08 为测试脚本，可选）
-- 执行前请先选中 student_management 数据库。
--
-- 功能（对应课程要求第 7 条）：
--   使用游标遍历 Department 表的每一个系，比较系表中的人数字段 StudentCount
--   与该系的实际学生人数（经 Class 关联统计）是否相符；
--   不相符时把 StudentCount 改为实际人数，并把
--   系号、系名、原人数、实际人数 返回给调用方。
--
--   返回列：dept_id / dept_name / original_count / actual_count
--   仅返回「存在差异并被修正」的系；无差异时返回空结果集。
--
-- 后端调用：POST /api/departments/check-count
--   （backend/app/services/department_service.py → CALL sp_CheckDepartmentCount()）
-- ============================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_CheckDepartmentCount$$

CREATE PROCEDURE sp_CheckDepartmentCount()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_dept_id VARCHAR(20);
    DECLARE v_dept_name VARCHAR(100);
    DECLARE v_original_count INT;
    DECLARE v_actual_count INT;

    -- 游标：遍历系表中的每一个系
    DECLARE cur_dept CURSOR FOR
        SELECT DeptID, DeptName, StudentCount FROM Department;

    -- 游标读完时的结束标记
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- 存放差异记录，最后作为结果集返回给调用方
    DROP TEMPORARY TABLE IF EXISTS tmp_dept_diff;
    CREATE TEMPORARY TABLE tmp_dept_diff (
        DeptID VARCHAR(20),
        DeptName VARCHAR(100),
        OriginalCount INT,
        ActualCount INT
    );

    OPEN cur_dept;

    read_loop: LOOP
        FETCH cur_dept INTO v_dept_id, v_dept_name, v_original_count;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        -- 该系的实际学生人数：经 班级 -> 学生 统计
        -- 没有班级 / 没有学生的系，COUNT 结果为 0
        SELECT COUNT(s.StudentID) INTO v_actual_count
          FROM `Class` c
          LEFT JOIN Student s ON s.ClassID = c.ClassID
         WHERE c.DeptID = v_dept_id;

        IF v_original_count <> v_actual_count THEN
            -- 不一致：自动修正系人数
            UPDATE Department
               SET StudentCount = v_actual_count
             WHERE DeptID = v_dept_id;

            -- 并记录差异明细
            INSERT INTO tmp_dept_diff (DeptID, DeptName, OriginalCount, ActualCount)
            VALUES (v_dept_id, v_dept_name, v_original_count, v_actual_count);
        END IF;
    END LOOP;

    CLOSE cur_dept;

    -- 返回存在差异的系号、系名、原人数、实际人数
    SELECT DeptID        AS dept_id,
           DeptName      AS dept_name,
           OriginalCount AS original_count,
           ActualCount   AS actual_count
      FROM tmp_dept_diff
     ORDER BY DeptID;

    DROP TEMPORARY TABLE IF EXISTS tmp_dept_diff;
END$$

DELIMITER ;