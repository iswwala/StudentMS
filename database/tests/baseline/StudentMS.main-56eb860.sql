CREATE TABLE `Department` (
  `DeptID` varchar(20) PRIMARY KEY NOT NULL COMMENT '系编号',
  `DeptName` varchar(100) NOT NULL COMMENT '系名称',
  `OfficeLocation` varchar(200) COMMENT '系办公室地点',
  `StudentCount` int NOT NULL DEFAULT 0 COMMENT '系内学生总人数',
  `DormArea` varchar(100) NOT NULL COMMENT '宿舍区',
  CONSTRAINT `chk_department_student_count` CHECK (StudentCount >= 0)
);

CREATE TABLE `Class` (
  `ClassID` varchar(20) PRIMARY KEY NOT NULL COMMENT '班级编号',
  `MajorName` varchar(100) NOT NULL COMMENT '专业名称',
  `EnrollmentYear` int NOT NULL COMMENT '入学年份',
  `DeptID` varchar(20) NOT NULL COMMENT '所属系编号',
  `StudentCount` int NOT NULL DEFAULT 0 COMMENT '班级学生人数',
  CONSTRAINT `chk_class_student_count` CHECK (StudentCount >= 0)
);

CREATE TABLE `Student` (
  `StudentID` varchar(20) PRIMARY KEY NOT NULL COMMENT '学生学号',
  `StudentName` varchar(50) NOT NULL COMMENT '学生姓名',
  `Age` int COMMENT '学生年龄',
  `ClassID` varchar(20) NOT NULL COMMENT '所属班级编号',
  `DormAreaOverride` varchar(100) COMMENT '特殊学生宿舍区；为空时继承所属系的默认宿舍区',
  CONSTRAINT `chk_student_age` CHECK (Age IS NULL OR Age BETWEEN 0 AND 150)

);

CREATE TABLE `Club` (
  `ClubID` varchar(20) PRIMARY KEY NOT NULL COMMENT '学会编号',
  `ClubName` varchar(100) NOT NULL COMMENT '学会名称',
  `EstablishYear` int COMMENT '学会成立年份',
  `Location` varchar(200) COMMENT '学会地点'
);

CREATE TABLE `Student_Club` (
  `StudentID` varchar(20) NOT NULL COMMENT '学生学号',
  `ClubID` varchar(20) NOT NULL COMMENT '学会编号',
  `JoinYear` int NOT NULL COMMENT '加入学会年份',
  PRIMARY KEY (`StudentID`, `ClubID`)
);

CREATE INDEX `idx_class_dept` ON `Class` (`DeptID`);

CREATE UNIQUE INDEX `uk_class_dept_major_year` ON `Class` (`DeptID`, `MajorName`, `EnrollmentYear`);

CREATE INDEX `idx_student_class` ON `Student` (`ClassID`);

CREATE INDEX `idx_student_club_club` ON `Student_Club` (`ClubID`);

ALTER TABLE `Class` ADD FOREIGN KEY (`DeptID`) REFERENCES `Department` (`DeptID`);

ALTER TABLE `Student` ADD FOREIGN KEY (`ClassID`) REFERENCES `Class` (`ClassID`);

ALTER TABLE `Student_Club` ADD FOREIGN KEY (`StudentID`) REFERENCES `Student` (`StudentID`);

ALTER TABLE `Student_Club` ADD FOREIGN KEY (`ClubID`) REFERENCES `Club` (`ClubID`);
