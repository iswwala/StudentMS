-- ============================================================
-- 测试验证用迁移的回滚脚本（仅测试库）
-- 恢复：删除 fk_student_class_test，恢复原名称 student_ibfk_1，
--       不带 ON UPDATE/ON DELETE 子句（与 main 56eb860 基线一致，NO ACTION）。
-- 注意：回滚会先要求当前外键确实为 CASCADE / RESTRICT。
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

CALL sp_b_test_fk_guard('CASCADE', 'RESTRICT');

ALTER TABLE `Student`
    DROP FOREIGN KEY `fk_student_class_test`,
    ADD CONSTRAINT `student_ibfk_1`
        FOREIGN KEY (`ClassID`) REFERENCES `Class` (`ClassID`);

DROP PROCEDURE sp_b_test_fk_guard;
