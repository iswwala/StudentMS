-- ============================================================
-- B 成员：学生新增、删除、转班时维护班级/系数量的触发器
-- 依据：协作方案 §4.2；ER_Analysis.md §9；README §4
-- 维护规则：
--   新增学生：Class.StudentCount +1，Department.StudentCount +1
--   删除学生：Class.StudentCount -1，Department.StudentCount -1
--   修改班级：原班 -1、新班 +1；同系转班系人数不变；跨系转班两系各 -1/+1
--   普通属性修改（姓名、年龄、宿舍区）不改人数
-- 说明：
--   1. 本文件只包含三个学生触发器；第四个班级改系触发器本轮不实现。
--   2. 触发器必须真实建立在 MySQL 中；后端不得再手动加减人数。
--   3. 初始化顺序：先建表、装本文件触发器，再插入学生（人数列默认/0）。
--   4. 本文件已在 MySQL 8.0.46 的隔离测试库 studentms_b_test_20261220 中实际执行；
--      T04~T13、T20a、T21 等回归通过，结果见 database/tests/RUN_RECORD.md。
-- ============================================================

DROP TRIGGER IF EXISTS trg_Student_Insert;
DROP TRIGGER IF EXISTS trg_Student_Delete;
DROP TRIGGER IF EXISTS trg_Student_Update;

DELIMITER $$

CREATE TRIGGER trg_Student_Insert
AFTER INSERT ON Student
FOR EACH ROW
BEGIN
    DECLARE v_DeptID VARCHAR(20);

    SELECT DeptID INTO v_DeptID
    FROM Class
    WHERE ClassID = NEW.ClassID;

    UPDATE Class
    SET StudentCount = StudentCount + 1
    WHERE ClassID = NEW.ClassID;

    UPDATE Department
    SET StudentCount = StudentCount + 1
    WHERE DeptID = v_DeptID;
END$$

CREATE TRIGGER trg_Student_Delete
AFTER DELETE ON Student
FOR EACH ROW
BEGIN
    DECLARE v_DeptID VARCHAR(20);

    SELECT DeptID INTO v_DeptID
    FROM Class
    WHERE ClassID = OLD.ClassID;

    UPDATE Class
    SET StudentCount = StudentCount - 1
    WHERE ClassID = OLD.ClassID;

    UPDATE Department
    SET StudentCount = StudentCount - 1
    WHERE DeptID = v_DeptID;
END$$

CREATE TRIGGER trg_Student_Update
AFTER UPDATE ON Student
FOR EACH ROW
BEGIN
    DECLARE v_OldDeptID VARCHAR(20);
    DECLARE v_NewDeptID VARCHAR(20);

    IF NOT (OLD.ClassID <=> NEW.ClassID) THEN
        SELECT DeptID INTO v_OldDeptID
        FROM Class
        WHERE ClassID = OLD.ClassID;

        SELECT DeptID INTO v_NewDeptID
        FROM Class
        WHERE ClassID = NEW.ClassID;

        UPDATE Class
        SET StudentCount = StudentCount - 1
        WHERE ClassID = OLD.ClassID;

        UPDATE Class
        SET StudentCount = StudentCount + 1
        WHERE ClassID = NEW.ClassID;

        IF NOT (v_OldDeptID <=> v_NewDeptID) THEN
            UPDATE Department
            SET StudentCount = StudentCount - 1
            WHERE DeptID = v_OldDeptID;

            UPDATE Department
            SET StudentCount = StudentCount + 1
            WHERE DeptID = v_NewDeptID;
        END IF;
    END IF;
END$$

DELIMITER ;
