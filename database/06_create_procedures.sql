-- ============================================================
-- B 成员：班号修改存储过程（本文件当前仅含 B 的 sp_ChangeClassID）
-- 若 C 后续需要加入 sp_CheckDepartmentCount，请在本文件末尾追加，
-- 不要覆盖本段；也可由 C 使用独立文件承载其游标过程。
--
-- 语义：同一个班修改班号（rename），不是把学生转到另一个已有班级。
-- 依赖：测试库中已将 Student.ClassID 外键的 ON UPDATE 调整为 CASCADE
--       （仅测试迁移，公共表结构仍待小组确认）。
-- 事务：由存储过程负责 START TRANSACTION / COMMIT / ROLLBACK。
--       后端未来必须用 AUTOCOMMIT 连接调用，不能再包一层显式事务。
-- ============================================================

DROP PROCEDURE IF EXISTS sp_ChangeClassID;

DELIMITER $$

CREATE PROCEDURE sp_ChangeClassID(
    IN p_OldClassID VARCHAR(64),
    IN p_NewClassID VARCHAR(64),
    OUT p_StudentCount INT
)
BEGIN
    DECLARE v_OldRow VARCHAR(64) DEFAULT NULL;
    DECLARE v_NotFound TINYINT DEFAULT 0;
    DECLARE v_BeforeCount INT DEFAULT 0;
    DECLARE v_AfterCount INT DEFAULT 0;
    DECLARE v_OldDeptID VARCHAR(20);
    DECLARE v_OldMajor VARCHAR(100);
    DECLARE v_OldYear INT;
    DECLARE v_OldClassCount INT;
    DECLARE v_NewExists INT DEFAULT 0;
    DECLARE v_NewMatch INT DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_NotFound = 1;

    -- 并发下新班号被其他事务先占用时，唯一键冲突映射为业务错误。
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_NEW_CLASS_EXISTS';
    END;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- 失败时调用方不得把旧 OUT 值当成本次结果；先清空。
    SET p_StudentCount = NULL;

    SET p_OldClassID = TRIM(p_OldClassID);
    SET p_NewClassID = TRIM(p_NewClassID);

    IF p_OldClassID IS NULL OR p_OldClassID = ''
       OR p_NewClassID IS NULL OR p_NewClassID = ''
       OR CHAR_LENGTH(p_OldClassID) > 20
       OR CHAR_LENGTH(p_NewClassID) > 20 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_INVALID_CLASS_ID';
    END IF;

    -- 使用列的排序规则比较；在 utf8mb4_0900_ai_ci 下 C01 与 c01 视为同一标识符。
    IF p_OldClassID = p_NewClassID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_SAME_CLASS_ID';
    END IF;

    START TRANSACTION;

    -- 0) 先锁定旧班的学生行，再锁班级行。
    --    学生触发器的加锁顺序是 Student -> Class；若先锁 Class 再级联 Student，
    --    会与并发删除/转班（Student -> Class）形成死锁。此顺序已用双连接测试验证。
    SELECT COUNT(*) INTO v_BeforeCount
    FROM Student
    WHERE ClassID = p_OldClassID
    FOR UPDATE;

    -- 1) 锁定旧班行（当前读），保存旧行属性；同一旧班号的并发改号在此串行化。
    SET v_NotFound = 0;
    SELECT ClassID, DeptID, MajorName, EnrollmentYear, StudentCount
      INTO v_OldRow, v_OldDeptID, v_OldMajor, v_OldYear, v_OldClassCount
    FROM Class
    WHERE ClassID = p_OldClassID
    FOR UPDATE;

    IF v_NotFound = 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_OLD_CLASS_NOT_FOUND';
    END IF;

    -- 2) 友好的新班号冲突检查；真正的并发权威判据仍是主键唯一约束（1062）。
    SELECT COUNT(*) INTO v_NewExists
    FROM Class
    WHERE ClassID = p_NewClassID;

    IF v_NewExists > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_NEW_CLASS_EXISTS';
    END IF;

    -- 3) 执行改号；学生 ClassID 由测试库中的 ON UPDATE CASCADE 跟随。
    UPDATE Class
    SET ClassID = p_NewClassID
    WHERE ClassID = p_OldClassID;

    -- 4) 当前读复核旧行已消失（旧行曾由本事务加锁，不能被其他事务悄悄删除/改号）。
    SET v_NotFound = 0;
    SELECT ClassID INTO v_OldRow
    FROM Class
    WHERE ClassID = p_OldClassID
    FOR UPDATE;

    IF v_NotFound = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_UPDATE_NOT_APPLIED';
    END IF;

    -- 5) 复核新行存在且属性与旧行一致；不使用“新班号存在”单独证明成功。
    SELECT COUNT(*) INTO v_NewMatch
    FROM Class
    WHERE ClassID = p_NewClassID
      AND DeptID = v_OldDeptID
      AND MajorName = v_OldMajor
      AND EnrollmentYear = v_OldYear
      AND StudentCount = v_OldClassCount;

    IF v_NewMatch <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_RENAME_VERIFY_FAILED';
    END IF;

    -- 6) 人数核验并返回实际学生数。
    SELECT COUNT(*) INTO v_AfterCount
    FROM Student
    WHERE ClassID = p_NewClassID;

    IF v_AfterCount <> v_BeforeCount THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_RENAME_COUNT_MISMATCH';
    END IF;

    SET p_StudentCount = v_AfterCount;
    COMMIT;
END$$

DELIMITER ;
