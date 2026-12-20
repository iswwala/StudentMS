-- ============================================================
-- 06_create_procedures.sql
-- 存储过程：
--   sp_ChangeClassID        班号修改（输入旧班号、新班号，修改相关表中的班号并返回该班人数）
--   sp_CheckDepartmentCount 系人数核验（使用游标遍历系表，发现不一致时自动修正并返回差异）
-- 执行前请先选中 student_management 数据库
-- ============================================================

-- ------------------------------------------------------------
-- 前置约束准备：给 Student.ClassID 外键加上 ON UPDATE CASCADE（级联更新）
--
-- 原因：MySQL 中父表主键被引用时，直接 UPDATE Class.ClassID 会被外键约束拒绝。
-- 组内《实施方案与协作规范》3.4 第 7 条允许“班号修改采用明确的级联更新策略”，
-- 因此这里把 Student.ClassID -> Class.ClassID 的外键重建为 ON UPDATE CASCADE：
--   修改 Class 主键时，Student 表中的班号自动同步；
--   并且 MySQL 的级联更新不会触发 Student 表上的触发器，人数不会重复计算。
--
-- 注意：此语句会修改外键定义，执行前需与负责数据库设计的成员确认，
--       并同步修改 02_create_tables.sql 中的外键定义。
-- 下面语句会自动查出当前外键名再重建（可重复执行）。
-- ------------------------------------------------------------
SET @fk_name := (
    SELECT CONSTRAINT_NAME
      FROM information_schema.KEY_COLUMN_USAGE
     WHERE TABLE_SCHEMA = DATABASE()
       AND TABLE_NAME = 'Student'
       AND COLUMN_NAME = 'ClassID'
       AND REFERENCED_TABLE_NAME = 'Class'
     LIMIT 1
);
SET @fk_name := IFNULL(@fk_name, 'Student_ibfk_1');
SET @sql := CONCAT('ALTER TABLE `Student` DROP FOREIGN KEY `', @fk_name, '`');
PREPARE stmt_drop_fk FROM @sql;
EXECUTE stmt_drop_fk;
DEALLOCATE PREPARE stmt_drop_fk;

ALTER TABLE `Student`
    ADD CONSTRAINT `fk_student_class`
    FOREIGN KEY (`ClassID`) REFERENCES `Class` (`ClassID`)
    ON UPDATE CASCADE;

DELIMITER $$

-- ------------------------------------------------------------
-- sp_ChangeClassID：修改班号并返回该班人数
--   输入：p_OldClassID 旧班号，p_NewClassID 新班号
--   处理：校验 -> 统计旧班人数 -> 修改 Class 主键（Student.ClassID 由外键级联同步更新）-> 提交 -> 返回人数
--   返回：一个结果集，列名 student_count
-- ------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_ChangeClassID$$
CREATE PROCEDURE sp_ChangeClassID(
    IN p_OldClassID VARCHAR(20),
    IN p_NewClassID VARCHAR(20)
)
BEGIN
    DECLARE v_student_count INT DEFAULT 0;

    -- 出现任何 SQL 异常（包括下面的 SIGNAL）：回滚事务，并把错误继续抛给调用方
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_OldClassID IS NULL OR TRIM(p_OldClassID) = ''
       OR p_NewClassID IS NULL OR TRIM(p_NewClassID) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '旧班号和新班号不能为空';
    END IF;

    IF p_OldClassID = p_NewClassID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '新班号不能与旧班号相同';
    END IF;

    START TRANSACTION;

    -- 1. 检查旧班号是否存在
    IF NOT EXISTS (SELECT 1 FROM `Class` WHERE ClassID = p_OldClassID) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '旧班号不存在';
    END IF;

    -- 2. 检查新班号是否已被占用
    IF EXISTS (SELECT 1 FROM `Class` WHERE ClassID = p_NewClassID) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '新班号已存在';
    END IF;

    -- 3. 获取旧班级对应的学生人数
    SELECT COUNT(*) INTO v_student_count
      FROM Student
     WHERE ClassID = p_OldClassID;

    -- 4. 修改班级主键；Student.ClassID 由外键 ON UPDATE CASCADE 自动同步修改
    --    （级联更新不触发触发器，所以班级 / 系人数保持不变）
    UPDATE `Class`
       SET ClassID = p_NewClassID
     WHERE ClassID = p_OldClassID;

    -- 5. 提交事务
    COMMIT;

    -- 6. 返回该班人数
    SELECT v_student_count AS student_count;
END$$

-- ------------------------------------------------------------
-- sp_CheckDepartmentCount：使用游标核验并修正系人数
--   处理：声明游标遍历 Department 每一条记录，比较 Department.StudentCount 与
--         通过 Class、Student 关联统计出的实际人数；不一致时更新并记录差异。
--   返回：仅包含“存在差异并被修正”的系，列：
--         dept_id（系号）、dept_name（系名）、original_count（原人数）、actual_count（实际人数）
--   说明：不修改任何数据时返回空结果集。
-- ------------------------------------------------------------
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

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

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

        -- 通过 班级 -> 学生 统计该系实际学生人数（没有班级 / 没有学生的系为 0）
        SELECT COUNT(s.StudentID) INTO v_actual_count
          FROM `Class` c
          LEFT JOIN Student s ON s.ClassID = c.ClassID
         WHERE c.DeptID = v_dept_id;

        IF v_original_count <> v_actual_count THEN
            -- 不一致：自动修正系人数，并记录差异
            UPDATE Department
               SET StudentCount = v_actual_count
             WHERE DeptID = v_dept_id;

            INSERT INTO tmp_dept_diff (DeptID, DeptName, OriginalCount, ActualCount)
            VALUES (v_dept_id, v_dept_name, v_original_count, v_actual_count);
        END IF;
    END LOOP;

    CLOSE cur_dept;

    -- 返回存在差异的系号、系名、原人数和实际人数
    SELECT DeptID        AS dept_id,
           DeptName      AS dept_name,
           OriginalCount AS original_count,
           ActualCount   AS actual_count
      FROM tmp_dept_diff
     ORDER BY DeptID;

    DROP TEMPORARY TABLE IF EXISTS tmp_dept_diff;
END$$

DELIMITER ;
