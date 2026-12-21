-- ============================================================
-- 05_create_triggers.sql
-- 人数维护触发器：学生新增 / 删除 / 转班时自动维护 Class.StudentCount 与 Department.StudentCount
-- 执行前请先选中 student_management 数据库
--
-- 说明：
--   - 触发器以 Student 表的实际数据变化为依据，覆盖 INSERT / DELETE / UPDATE（转班）；
--   - StudentCount 是派生字段，所有人数变化都由本文件的触发器完成，后端代码不再手动加减；
--   - 跨系转班：原系 -1、新系 +1；同系转班：系人数不变。
-- ============================================================

DELIMITER $$

-- ------------------------------------------------------------
-- 1. 新增学生：所在班级 +1，该班所属系 +1
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_Student_Insert$$
CREATE TRIGGER trg_Student_Insert
AFTER INSERT ON Student
FOR EACH ROW
BEGIN
    UPDATE Class
       SET StudentCount = StudentCount + 1
     WHERE ClassID = NEW.ClassID;

    UPDATE Department d
      JOIN Class c ON c.DeptID = d.DeptID
       SET d.StudentCount = d.StudentCount + 1
     WHERE c.ClassID = NEW.ClassID;
END$$

-- ------------------------------------------------------------
-- 2. 删除学生：原班级 -1，原班级所属系 -1
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_Student_Delete$$
CREATE TRIGGER trg_Student_Delete
AFTER DELETE ON Student
FOR EACH ROW
BEGIN
    UPDATE Class
       SET StudentCount = StudentCount - 1
     WHERE ClassID = OLD.ClassID;

    UPDATE Department d
      JOIN Class c ON c.DeptID = d.DeptID
       SET d.StudentCount = d.StudentCount - 1
     WHERE c.ClassID = OLD.ClassID;
END$$

-- ------------------------------------------------------------
-- 3. 修改学生（转班）：原班级 -1、新班级 +1；跨系时原系 -1、新系 +1
--    只修改姓名、年龄、宿舍区等不改变班级时，不调整人数
-- ------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_Student_Update$$
CREATE TRIGGER trg_Student_Update
AFTER UPDATE ON Student
FOR EACH ROW
BEGIN
    IF OLD.ClassID <> NEW.ClassID THEN
        -- 班级人数：旧班 -1，新班 +1
        UPDATE Class
           SET StudentCount = StudentCount - 1
         WHERE ClassID = OLD.ClassID;

        UPDATE Class
           SET StudentCount = StudentCount + 1
         WHERE ClassID = NEW.ClassID;

        -- 系人数：只有跨系转班才需要调整；同系转班系人数不变
        IF (SELECT DeptID FROM Class WHERE ClassID = OLD.ClassID)
           <> (SELECT DeptID FROM Class WHERE ClassID = NEW.ClassID) THEN
            UPDATE Department
               SET StudentCount = StudentCount - 1
             WHERE DeptID = (SELECT DeptID FROM Class WHERE ClassID = OLD.ClassID);

            UPDATE Department
               SET StudentCount = StudentCount + 1
             WHERE DeptID = (SELECT DeptID FROM Class WHERE ClassID = NEW.ClassID);
        END IF;
    END IF;
END$$

DELIMITER ;
