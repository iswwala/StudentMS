# B 成员数据库对象测试说明

## 1. 本轮范围

- `database/04_create_views.sql`：`v_ClubStudentCount`
- `database/05_create_triggers.sql`：`trg_Student_Insert`、`trg_Student_Delete`、`trg_Student_Update`
- `database/06_create_procedures.sql`：B 的 `sp_ChangeClassID`（第二批；C 的游标过程尚未加入）
- `database/tests/migrations/`：仅测试库的外键 `ON UPDATE CASCADE` 迁移与回滚（不是公共表结构）
- 本目录：测试库初始化、夹具、第一批测试、过程顺序测试、并发测试、一致性核验、运行记录
- **不包含**：`trg_Class_UpdateDept`（本批不实现）、C 主责的 `sp_CheckDepartmentCount` 与部门核验接口、C 的公共前端；B 的两个 FastAPI 接口和两个 Vue 页面已在独立测试入口验证，但不是完整系统集成

## 2. 实际环境状态（2026-12-20 更新）

- 已安装 **MySQL Community Server 8.0.46**（Win64 x86_64，Oracle 官方 MSI，签名验证通过）。
- 安装目录：`D:\MySQL\Server8.0`；数据目录：`D:\MySQL\data`。
- Windows 服务：`MySQL80`，正在运行，启动类型 Automatic；端口 3306，仅监听 `127.0.0.1`。
- 测试库 `studentms_b_test_20261220` 已创建；专用测试账号 `b_test` 已创建，仅有测试库级权限，不使用 root 跑日常测试。
- 第一批 **T01~T13、T20a、T21、T22** 已实际执行通过；第二批 **T14~T19、T20b、T24a/b/c、T25** 及大小写/空格/空班/超长/OUT 失败/并发增删转场景也已实际通过。第三批 B 的两个 FastAPI 接口已在当前分支的 C 框架上通过 28 项接口测试和 live HTTP；第四批两个 Vue 页面已在独立测试入口通过构建和 19 个浏览器场景。详见 `backend/tests/RUN_RECORD.md` 与 `frontend/tests/b-pages/RUN_RECORD.md`。T23 不在本批范围；C 公共前端和完整系统集成未完成。实际结果和日志见 `RUN_RECORD.md`、`backend/tests/RUN_RECORD.md`、`frontend/tests/b-pages/RUN_RECORD.md` 与 `logs/`。
- root 密码已由用户自行设置（未写入仓库/日志）；无密码登录已被拒绝（1045）。以后修改可运行 `D:\MySQL\set_root_password.bat`。

> 首次执行时 `05_create_triggers.sql` 因 binlog + 非 SUPER 账号返回 1419；已在服务器配置 `log_bin_trust_function_creators=1` 并重启，未给测试账号授予 SUPER。详见 `RUN_RECORD.md`。

## 3. 测试基线（main 56eb860）

当前开发分支是 `feature/b-db-objects`，基于 `develop`（`efa4f2e`）；develop 还没有 main 的 `database/er/StudentMS.sql`。

为了不改公共分支，测试使用只读副本：

- `database/tests/baseline/StudentMS.main-56eb860.sql`
- 来源：main `56eb86096ec6e28bc04a510f198d55eb96b82d53` 的 `database/er/StudentMS.sql`
- SHA-256：`f53fe70f65f17ac407251c2e073a5b28893a78f029383316574941a76f8fdaa9`
- 详见 `baseline/PROVENANCE.md`

该副本仅用于隔离测试；A 交付 `database/02_create_tables.sql` 并同步设计资料后，应切换到公共建表脚本并删除副本。不修改 main/develop 的公共表结构。

## 4. 测试库隔离

- 本次使用的测试库名：`studentms_b_test_20261220`（**已创建**）。
- 本机已创建专用测试账号 `b_test`@`localhost`、`b_test`@`127.0.0.1`，只有该测试库的权限；密码只保存在仓库根目录 `.env`（已忽略，不提交）。若重建账号，由管理员按 `RUN_RECORD.md` 中记录的权限授予，不使用 root 跑测试。
- `00_create_test_database.sql` 使用 `CREATE DATABASE`，**不使用 IF NOT EXISTS，也不 DROP**：如果同名库已经存在，脚本会失败，不会覆盖已有数据。若已存在，请改用新的唯一名称，并同步修改本目录各脚本中的 `USE` 以及 `sp_b_test_reset_fixture` 的 `DATABASE()` 护栏。
- 只能在这个测试库执行；不得连接或修改现有业务库。
- 每个脚本开头可用 `SELECT DATABASE();` 确认当前库。
- 测试夹具重置过程会删除测试库数据，**绝不能**在业务库或共享库执行。过程内有两个护栏：①默认库不是 `studentms_b_test_20261220` 时 SIGNAL `B_TEST_DATABASE_MISMATCH`；②三个学生触发器未全部存在时 SIGNAL `B_TRIGGERS_MISSING`，避免“触发器没装上但夹具看起来插入成功、人数全为 0”的假状态。若更改库名，第一个护栏也要同步修改。

## 5. 执行顺序

前提：MySQL 8.0 已启动；`mysql.exe` 可用（本机路径 `D:\MySQL\Server8.0\bin\mysql.exe`，如未加入 PATH 请使用完整路径）；第 1 步需要具有创建数据库权限的管理员账号，第 2~11 步使用专用测试账号 `b_test`（不要用 root 跑日常测试）。第 8 步的迁移**仅用于测试库**，不代表公共表结构已批准。

```text
# 1. 创建隔离测试库（若已存在会失败，请换名）；需管理员账号
mysql --default-character-set=utf8mb4 -u root -p < database/tests/00_create_test_database.sql

# 2. 建基线表（只读副本，内容与 main 56eb860 的 er SQL 相同）；使用测试账号
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/baseline/StudentMS.main-56eb860.sql

# 3. 安装视图、三个触发器；使用测试账号
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/04_create_views.sql
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/05_create_triggers.sql

# 4. 安装夹具/核验过程并首次灌入夹具（触发器必须已安装）；使用测试账号
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/02_fixture.sql

# 5. 正向测试（无预期错误）
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/10_positive_tests.sql

# 6. 负向测试（含预期失败，需要 --force 才能继续执行后续核验）
mysql --default-character-set=utf8mb4 --force -u b_test -p studentms_b_test_20261220 < database/tests/20_negative_tests.sql

# 7. 一致性核验
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/30_consistency_checks.sql

# 8. 第二批：测试库外键迁移（ON UPDATE CASCADE / ON DELETE RESTRICT；仅测试库）
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/migrations/01_test_only_enable_student_class_cascade.sql

# 9. 第二批：创建 sp_ChangeClassID
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/06_create_procedures.sql

# 10. 第二批：过程顺序测试（含预期错误，需要 --force）
mysql --default-character-set=utf8mb4 --force -u b_test -p studentms_b_test_20261220 < database/tests/40_procedure_tests.sql

# 11. 第二批：并发测试（第三连接作为行锁屏障；读取 .env，不打印密码）
python database/tests/run_concurrency_tests.py
```

回滚测试库外键迁移（恢复到 NO ACTION / NO ACTION）：

```text
mysql --default-character-set=utf8mb4 -u b_test -p studentms_b_test_20261220 < database/tests/migrations/01_test_only_enable_student_class_cascade_rollback.sql
```

说明：

- `04_create_views.sql` 是单条 CREATE VIEW，不需要 `DELIMITER`。
- `05_create_triggers.sql`、`02_fixture.sql` 有 `DELIMITER $$ ... DELIMITER ;`。DBeaver 请使用“执行脚本”并确认支持 DELIMITER；若不支持，改用 `mysql` 命令行。
- 测试脚本会 `USE studentms_b_test_20261220`；换库名时需修改 `00`/`02`/`10`/`20`/`30`。
- 负向测试中 `mysql --force` 只用于“预期失败后继续运行核验语句”，**不是**允许忽略非预期错误。必须逐条核对实际错误码，若不是预期错误则用例判失败。
- 每个测试用例前后调用 `sp_b_test_reset_fixture`；`10_positive_tests.sql` 已按用例调用。`20_negative_tests.sql` 也先 reset。
- `sp_b_test_check_counts` 输出为空表示 V1/V2/V3/V3b 通过；`30_consistency_checks.sql` 还输出 V4/V5 快照供人工核对。
- 不允许在测试中使用 `SET FOREIGN_KEY_CHECKS=0`、删除外键、禁用触发器，也不允许用“修复过程”把人数改对后再声称触发器通过。

## 6. 本轮预期结果（T01~T13、T20a、T21、T22）

> 以下是预期值；**本批实际执行结果已写入 `RUN_RECORD.md`，这些用例已实际通过**（MySQL 8.0.46）。

| 用例 | 预期 |
|---|---|
| T01 空学会 | K03 存在于视图；人数 0 |
| T02 单个成员 | K02=1 |
| T03 多个成员 | K01=2 |
| T04 新增学生 | 插入成功；C02=2，D01=4 |
| T05 删除无关联学生 | 删除成功；C03=0，D02=0 |
| T06 同系转班 | C02=0、C01=3；D01 仍为 3 |
| T07 跨系转班 | C03=0、C01=3；D02=0、D01=4 |
| T08 普通属性修改 | 所有人数不变（C01=2、D01=3） |
| T09 更新为原班号 | 人数不变 |
| T10 无效外键新增 | 错误 1452；S06 不存在；人数不变 |
| T11 重复主键新增 | 错误 1062；学生数仍为 4；人数不变 |
| T12 无效外键更新 | 错误 1452；S01 仍属 C01；人数不变 |
| T13 删除有学会关联的学生 | 第一次错误 1451，S01 仍在且人数不变；清理关联后删除成功：C01=1、D01=2、K01=1 |
| T20a 事务回滚 | 事务内新增 S05、跨系转班 S04 后 ROLLBACK；S05 不存在、S04 回 C03，班级/系人数全部恢复基准 |
| T21 删除全部学会成员 | K01 仍存在且视图人数 0；C01/D01 人数不变 |
| T22 初始化顺序 | 先装触发器、后插入学生（人数列默认 0）后，V1/V2/V3/V3b 无返回行 |

基准夹具人数：C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0（K03 空学会）。

## 7. 文件说明

| 文件 | 用途 |
|---|---|
| `00_create_test_database.sql` | 创建隔离测试库 |
| `baseline/StudentMS.main-56eb860.sql` | main 56eb860 的建表 SQL 只读副本 |
| `02_fixture.sql` | 重置夹具 `sp_b_test_reset_fixture`、一致性核验 `sp_b_test_check_counts` |
| `10_positive_tests.sql` | 正向测试 T01~T09、T20a、T21、T22 |
| `20_negative_tests.sql` | 负向测试 T10~T13（核对错误码和数据状态） |
| `30_consistency_checks.sql` | V1/V2/V3/V3b + V4/V5 快照 |
| `migrations/01_test_only_enable_student_class_cascade.sql` | 仅测试库：Student→Class 外键 ON UPDATE CASCADE / ON DELETE RESTRICT |
| `migrations/01_test_only_enable_student_class_cascade_rollback.sql` | 恢复原外键（NO ACTION） |
| `40_procedure_tests.sql` | T14~T19、T20b、T25 及重名/空格/超长/OUT 失败场景 |
| `run_concurrency_tests.py` | 可复现并发测试（行锁屏障 + 双连接） |
| `README.md` | 本说明 |
| `RUN_RECORD.md` | 实际执行记录（第一批 + 第二批） |

## 8. 已完成 / 后续事项

- **第一批已完成并实际通过**：T01~T13、T20a、T21、T22。
- **第二批已完成并实际通过**：T14~T19、T20b、T24a/b/c、T25；大小写/首尾空格/空班/超长参数/OUT 失败状态；改号与学生新增、转班、删除并发（双连接协调）；第一批回归。证据见 `RUN_RECORD.md` 第 8、9 节和 `logs/`。
- **公共表结构尚待小组确认**：测试库的 `ON UPDATE CASCADE` 迁移不代表公共表结构已批准；`database/er/StudentMS.sql`、`02_create_tables.sql`、main/develop 未改。
- **T23 班级改系不在本批范围**；第四个班级改系触发器未实现。
- B 的两个 Vue 页面已在第四批独立测试入口通过构建和 19 个浏览器场景；但 C 的公共前端仍为空，P01~P14 完整页面矩阵和完整系统集成未完成；C 的公共分支尚未合并 B 改动。
- root 密码已由用户自行设置并验证无密码登录被拒绝；详见 `RUN_RECORD.md` 第 6 节。不影响测试账号的日常使用。
