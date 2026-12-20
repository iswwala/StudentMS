-- ============================================================
-- 02_create_tables.sql
-- 创建五张基本表：Department / Class / Student / Club / Student_Club
-- 包含主键、外键、索引与 CHECK 约束
-- 执行前请先执行 01_create_database.sql 并选中 student_management 数据库
--
-- 注意：
--   1. 本脚本开头会先删除同名旧表再重建，会清空已有数据；已有正式数据时请先备份；
--   2. 与 database/er/StudentMS.sql 的字段、类型、约束保持一致；
--   3. Student.ClassID 外键带 ON UPDATE CASCADE（级联更新），这是 06_create_procedures.sql
--      中 sp_ChangeClassID 修改班号的前提，已与 06 脚本保持同步。
-- ============================================================

SET NAMES utf8mb4;

-- 按外键依赖的逆序删除，保证可重复执行
DROP TABLE IF EXISTS `Student_Club`;
DROP TABLE IF EXISTS `Student`;
DROP TABLE IF EXISTS `Club`;
DROP TABLE IF EXISTS `Class`;
DROP TABLE IF EXISTS `Department`;

-- ------------------------------------------------------------
-- 1. 系信息表 Department
-- ------------------------------------------------------------
CREATE TABLE `Department` (
    `DeptID`         VARCHAR(20)  NOT NULL COMMENT '系编号',
    `DeptName`       VARCHAR(100) NOT NULL COMMENT '系名称',
    `OfficeLocation` VARCHAR(200) NULL     COMMENT '系办公室地点',
    `StudentCount`   INT          NOT NULL DEFAULT 0 COMMENT '系内学生总人数（由触发器维护）',
    `DormArea`       VARCHAR(100) NOT NULL COMMENT '系内学生默认宿舍区',
    PRIMARY KEY (`DeptID`),
    CONSTRAINT `chk_department_student_count` CHECK (`StudentCount` >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '系信息表';

-- ------------------------------------------------------------
-- 2. 班级信息表 Class
--    StudentCount 由触发器维护，不接收客户端直接修改
-- ------------------------------------------------------------
CREATE TABLE `Class` (
    `ClassID`        VARCHAR(20)  NOT NULL COMMENT '班级编号',
    `MajorName`      VARCHAR(100) NOT NULL COMMENT '专业名称',
    `EnrollmentYear` INT          NOT NULL COMMENT '入学年份',
    `DeptID`         VARCHAR(20)  NOT NULL COMMENT '所属系编号',
    `StudentCount`   INT          NOT NULL DEFAULT 0 COMMENT '班级学生人数（由触发器维护）',
    PRIMARY KEY (`ClassID`),
    KEY `idx_class_dept` (`DeptID`),
    UNIQUE KEY `uk_class_dept_major_year` (`DeptID`, `MajorName`, `EnrollmentYear`),
    CONSTRAINT `fk_class_dept` FOREIGN KEY (`DeptID`) REFERENCES `Department` (`DeptID`),
    CONSTRAINT `chk_class_student_count` CHECK (`StudentCount` >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '班级信息表';

-- ------------------------------------------------------------
-- 3. 学生信息表 Student
--    DormAreaOverride 为空时，默认宿舍区取所属系的 Department.DormArea
--    ClassID 外键使用 ON UPDATE CASCADE，配合 sp_ChangeClassID 级联修改班号
-- ------------------------------------------------------------
CREATE TABLE `Student` (
    `StudentID`        VARCHAR(20)  NOT NULL COMMENT '学生学号',
    `StudentName`      VARCHAR(50)  NOT NULL COMMENT '学生姓名',
    `Age`              INT          NULL     COMMENT '学生年龄（0~150 或 NULL）',
    `ClassID`          VARCHAR(20)  NOT NULL COMMENT '所属班级编号',
    `DormAreaOverride` VARCHAR(100) NULL     COMMENT '特殊学生宿舍区；为空时继承所属系的默认宿舍区',
    PRIMARY KEY (`StudentID`),
    KEY `idx_student_class` (`ClassID`),
    CONSTRAINT `fk_student_class` FOREIGN KEY (`ClassID`) REFERENCES `Class` (`ClassID`) ON UPDATE CASCADE,
    CONSTRAINT `chk_student_age` CHECK (`Age` IS NULL OR `Age` BETWEEN 0 AND 150)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '学生信息表';

-- ------------------------------------------------------------
-- 4. 学会信息表 Club
-- ------------------------------------------------------------
CREATE TABLE `Club` (
    `ClubID`        VARCHAR(20)  NOT NULL COMMENT '学会编号',
    `ClubName`      VARCHAR(100) NOT NULL COMMENT '学会名称',
    `EstablishYear` INT          NULL     COMMENT '学会成立年份',
    `Location`      VARCHAR(200) NULL     COMMENT '学会地点',
    PRIMARY KEY (`ClubID`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '学会信息表';

-- ------------------------------------------------------------
-- 5. 学生-学会关联表 Student_Club（多对多联系，含入会年份 JoinYear）
-- ------------------------------------------------------------
CREATE TABLE `Student_Club` (
    `StudentID` VARCHAR(20) NOT NULL COMMENT '学生学号',
    `ClubID`    VARCHAR(20) NOT NULL COMMENT '学会编号',
    `JoinYear`  INT         NOT NULL COMMENT '加入学会年份',
    PRIMARY KEY (`StudentID`, `ClubID`),
    KEY `idx_student_club_club` (`ClubID`),
    CONSTRAINT `fk_student_club_student` FOREIGN KEY (`StudentID`) REFERENCES `Student` (`StudentID`),
    CONSTRAINT `fk_student_club_club` FOREIGN KEY (`ClubID`) REFERENCES `Club` (`ClubID`)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '学生-学会关联表';
