# 数据库脚本说明

数据库名：`student_management`，字符集 `utf8mb4`，MySQL 8.0.16 及以上。

## 脚本执行顺序

在 DBeaver 中连接 MySQL，**选中 `student_management` 数据库**后按顺序执行：

| 顺序 | 文件 | 内容 | 编写 |
| ---- | ---- | ---- | ---- |
| 1 | `01_create_database.sql` | 创建数据库（`utf8mb4`） | 数据库负责成员 |
| 2 | `02_create_tables.sql` | 创建 5 张基本表、主外键、索引、CHECK 约束 | 数据库负责成员 |
| 3 | `03_insert_data.sql` | 初始化测试数据 | 数据库负责成员 |
| 4 | `04_create_views.sql` | 学会人数统计视图 `v_ClubStudentCount` | 后端 |
| 5 | `05_create_triggers.sql` | 学生新增 / 删除 / 转班的 3 个触发器 | 后端 |
| 6 | `06_create_procedures.sql` | 存储过程 `sp_ChangeClassID`（班号修改） | 后端（B） |
| 7 | `07_create_cursor_procedures.sql` | 游标存储过程 `sp_CheckDepartmentCount`（系人数核验） | 后端（C） |
| 8 | `08_test.sql` | 视图、触发器、存储过程测试脚本（可选执行，数据自动清理） | 后端 / 测试 |

> `07_create_cursor_procedures.sql` 与 `06_create_procedures.sql` 分开存放：
> B 成员维护 `06`（只含 `sp_ChangeClassID`），C 的游标过程按 `06` 注释里的约定由独立文件承载，
> 两个文件互不覆盖，**两个都要执行**，否则「系人数核验」接口会报存储过程不存在。

## 注意事项

1. **`StudentCount` 由触发器维护**：如果 `03_insert_data.sql` 在 `05_create_triggers.sql` 之前执行，`03` 中写入的 `StudentCount` 必须与学生数据一致；也可以改为先执行 `04/05/06` 再执行 `03`，插入学生时触发器会自动累加人数。
2. **外键 `ON UPDATE CASCADE` 已在 `02_create_tables.sql` 中定义**：`Student.ClassID -> Class.ClassID` 带 `ON UPDATE CASCADE`（级联更新），这是 `sp_ChangeClassID` 修改班号的前提，属于《实施方案与协作规范》3.4 第 7 条允许的“级联更新策略”。`06` 脚本本身不再修改外键定义；若你的库是旧版建表，请重新执行 `02` 或单独确认该外键带 `ON UPDATE CASCADE`。
3. `05`、`06`、`07` 使用了 `DELIMITER`（mysql 客户端 / DBeaver 脚本执行支持）。如果逐段执行报语法错误，请使用“执行脚本”整文件执行，或按 `DELIMITER` 分段。
4. `08_test.sql` 会在 `student_management` 库中插入以 `TD/TC/TS/TCL` 开头的测试数据并在最后清理；其中存储过程调用会真实提交修改，请勿在正式演示库上随意执行。
5. `database/er/StudentMS.sql` 是 E-R 设计导出的建表参考（位于 `main` 分支），字段以此为准，最终建表以 `02_create_tables.sql` 为准。
