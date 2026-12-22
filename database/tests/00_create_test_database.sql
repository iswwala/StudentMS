-- ============================================================
-- B 成员测试库初始化（独立测试库，禁止用于业务库）
-- 说明：
--   1. 本脚本创建一个本次专用的测试库：studentms_b_test_20261220。
--   2. 不使用 IF NOT EXISTS，也不 DROP：如果同名库已存在，脚本会失败，
--      不会覆盖已有数据。若已存在，请把下面的库名改成一个新的唯一名称。
--   3. 本脚本已在 MySQL 8.0.46 实际执行；见 database/tests/RUN_RECORD.md。
-- ============================================================

CREATE DATABASE `studentms_b_test_20261220`
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE `studentms_b_test_20261220`;

SELECT DATABASE() AS CurrentDatabase;
