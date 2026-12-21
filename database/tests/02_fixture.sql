-- ============================================================
-- B 成员测试夹具管理（仅用于隔离测试库）
-- 重要：
--   1. sp_b_test_reset_fixture 会删除测试库中的全部数据再重建夹具；
--      绝对不能在业务库执行。它通过正常的 DELETE/INSERT 触发学生触发器，
--      不手工修改 Class/Department 的 StudentCount，不做“错误人数修复”。
--   2. 运行前必须具备：测试库、基线表、v_ClubStudentCount、三个学生触发器。
--   3. 本文件已在 MySQL 8.0.46 的隔离测试库 studentms_b_test_20261220 实际执行；见 RUN_RECORD.md。
-- ============================================================

USE `studentms_b_test_20261220`;

DROP PROCEDURE IF EXISTS sp_b_test_reset_fixture;
DROP PROCEDURE IF EXISTS sp_b_test_check_counts;

DELIMITER $$

CREATE PROCEDURE sp_b_test_reset_fixture()
BEGIN
    DECLARE v_TriggerCount INT DEFAULT 0;

    -- 安全护栏：只允许在本次约定的隔离测试库执行，避免误删业务库数据。
    IF DATABASE() IS NULL OR DATABASE() <> 'studentms_b_test_20261220' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_TEST_DATABASE_MISMATCH';
    END IF;

    -- 触发器必须已存在；否则插入学生不会维护人数，夹具会“看起来成功但数据错误”。
    SELECT COUNT(*) INTO v_TriggerCount
    FROM information_schema.TRIGGERS
    WHERE TRIGGER_SCHEMA = DATABASE()
      AND TRIGGER_NAME IN ('trg_Student_Insert','trg_Student_Delete','trg_Student_Update');

    IF v_TriggerCount <> 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_TRIGGERS_MISSING';
    END IF;

    -- 子表 -> 父表；删除学生会触发 trg_Student_Delete。
    DELETE FROM Student_Club;
    DELETE FROM Student;
    DELETE FROM Class;
    DELETE FROM Department;
    DELETE FROM Club;

    -- 人数列不写，使用默认值 0；随后插入学生触发三个触发器，人数自动累加。
    INSERT INTO Department (DeptID, DeptName, OfficeLocation, DormArea) VALUES
        ('D01', '计算机系', '办公楼A', '北区'),
        ('D02', '电子系',   '办公楼B', '南区');

    INSERT INTO Class (ClassID, MajorName, EnrollmentYear, DeptID) VALUES
        ('C01', '计算机', 2024, 'D01'),
        ('C02', '软件',   2024, 'D01'),
        ('C03', '电子',   2023, 'D02'),
        ('C04', '通信',   2023, 'D02');

    INSERT INTO Student (StudentID, StudentName, Age, ClassID, DormAreaOverride) VALUES
        ('S01', '学生一', 20, 'C01', NULL),
        ('S02', '学生二', 21, 'C01', NULL),
        ('S03', '学生三', 20, 'C02', NULL),
        ('S04', '学生四', 22, 'C03', '南区B');

    INSERT INTO Club (ClubID, ClubName, EstablishYear, Location) VALUES
        ('K01', '计算机学会', 2020, '活动中心'),
        ('K02', '电子学会',   2021, '实验楼'),
        ('K03', '摄影学会',   2022, NULL);

    INSERT INTO Student_Club (StudentID, ClubID, JoinYear) VALUES
        ('S01', 'K01', 2024),
        ('S02', 'K01', 2024),
        ('S03', 'K02', 2025);
END$$

CREATE PROCEDURE sp_b_test_check_counts()
BEGIN
    -- V1：班级人数不一致
    SELECT 'V1_class_count_mismatch' AS CheckName,
           c.ClassID, c.StudentCount AS StoredCount, COUNT(s.StudentID) AS ActualCount
    FROM Class c
    LEFT JOIN Student s ON s.ClassID = c.ClassID
    GROUP BY c.ClassID, c.StudentCount
    HAVING c.StudentCount <> COUNT(s.StudentID);

    -- V2：系人数不一致
    SELECT 'V2_dept_count_mismatch' AS CheckName,
           d.DeptID, d.StudentCount AS StoredCount, COUNT(s.StudentID) AS ActualCount
    FROM Department d
    LEFT JOIN Class c ON c.DeptID = d.DeptID
    LEFT JOIN Student s ON s.ClassID = c.ClassID
    GROUP BY d.DeptID, d.StudentCount
    HAVING d.StudentCount <> COUNT(s.StudentID);

    -- V3：视图人数与独立计数的差异
    SELECT 'V3_club_view_mismatch' AS CheckName,
           v.ClubID, v.StudentCount AS ViewCount, COUNT(sc.StudentID) AS ActualCount
    FROM v_ClubStudentCount v
    LEFT JOIN Student_Club sc ON sc.ClubID = v.ClubID
    GROUP BY v.ClubID, v.StudentCount
    HAVING v.StudentCount <> COUNT(sc.StudentID);

    -- V3b：Club 中不在视图里的行
    SELECT 'V3b_club_missing_in_view' AS CheckName, c.ClubID
    FROM Club c
    LEFT JOIN v_ClubStudentCount v ON v.ClubID = c.ClubID
    WHERE v.ClubID IS NULL;
END$$

DELIMITER ;

-- 第一次建立夹具并输出基准人数（之后每个用例可再次调用 reset）。
CALL sp_b_test_reset_fixture();

SELECT 'baseline_class' AS Kind, ClassID AS ID, StudentCount AS Cnt FROM Class ORDER BY ClassID;
SELECT 'baseline_dept'  AS Kind, DeptID  AS ID, StudentCount AS Cnt FROM Department ORDER BY DeptID;
SELECT 'baseline_club_view' AS Kind, ClubID AS ID, StudentCount AS Cnt FROM v_ClubStudentCount ORDER BY ClubID;

CALL sp_b_test_check_counts();
