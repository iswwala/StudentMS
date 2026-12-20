-- ============================================================
-- 01_create_database.sql
-- 创建学生管理系统数据库 student_management
-- 环境要求：MySQL 8.0.16 及以上（8.0.16 起 CHECK 约束才会真正执行）
-- 执行方式：在 DBeaver 中直接执行本脚本，或 mysql -u root -p < 01_create_database.sql
-- ============================================================

-- 字符集使用 utf8mb4，保证中文与 emoji 等 4 字节字符都能正常存储
CREATE DATABASE IF NOT EXISTS `student_management`
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `student_management`;
