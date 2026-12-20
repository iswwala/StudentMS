-- ============================================================
-- 测试验证用迁移（不是公共表结构设计，不得复制到公共建表脚本）
-- 对象：仅 studentms_b_test_20261220 中 Student.ClassID 的外键
-- 变更：原外键（UPDATE_RULE=NO ACTION，InnoDB 默认等价 RESTRICT）
--       改为 ON UPDATE CASCADE ON DELETE RESTRICT
-- 说明：
--   1. 仅在明确属于本项目的隔离测试库执行；脚本内有数据库护栏。
--   2. 不关闭 FOREIGN_KEY_CHECKS，不改唯一约束，不改字段类型。
--   3. 原始基线文件 database/tests/baseline/StudentMS.main-56eb860.sql 不变。
--   4. 执行前请记录外键定义；回滚脚本见同目录 _rollback.sql。
-- ============================================================

USE `studentms_b_test_20261220`;

DROP PROCEDURE IF EXISTS sp_b_test_fk_guard;

DELIMITER $$

CREATE PROCEDURE sp_b_test_fk_guard(
    IN p_expected_update VARCHAR(20),
    IN p_expected_delete VARCHAR(20)
)
BEGIN
    DECLARE v_Count INT DEFAULT 0;

    IF DATABASE() IS NULL OR DATABASE() <> 'studentms_b_test_20261220' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_TEST_DATABASE_MISMATCH';
    END IF;

    SELECT COUNT(*) INTO v_Count
    FROM information_schema.REFERENTIAL_CONSTRAINTS
    WHERE CONSTRAINT_SCHEMA = DATABASE()
      AND TABLE_NAME = 'Student'
      AND REFERENCED_TABLE_NAME = 'Class'
      AND UPDATE_RULE = p_expected_update
      AND DELETE_RULE = p_expected_delete;

    IF v_Count <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_FK_STATE_UNEXPECTED';
    END IF;
END$$

DELIMITER ;

-- 迁移前护栏：当前测试库的 Student→Class 外键应为 NO ACTION / NO ACTION。
CALL sp_b_test_fk_guard('NO ACTION', 'NO ACTION');

ALTER TABLE `Student`
    DROP FOREIGN KEY `student_ibfk_1`,
    ADD CONSTRAINT `fk_student_class_test`
        FOREIGN KEY (`ClassID`) REFERENCES `Class` (`ClassID`)
        ON UPDATE CASCADE
        ON DELETE RESTRICT;

DROP PROCEDURE sp_b_test_fk_guard;
