# 实际测试运行记录

- 日期：2026-12-20（UTC+8）
- 分支：`feature/b-db-objects`（基于 develop `efa4f2e`；未修改 main/develop，未推送/合并）
- 目标：验证 main 56eb860 基线下的视图 `v_ClubStudentCount` 与三个学生触发器
- **结论：第一批 T01~T13、T20a、T21、T22 已通过；第二批 T14~T19、T20b、T24a/b/c、T25 及补充场景也已在独立测试库实际通过（MySQL 8.0.46）。第三批 B 的两个 FastAPI 接口已在当前分支的 C 框架上通过 28 项接口测试和 live HTTP，详见 `backend/tests/RUN_RECORD.md`；公共表结构仍未修改，Vue 页面和完整系统集成未完成。**

## 1. MySQL 实际环境

| 项目 | 实际值 |
|---|---|
| MySQL 版本 | **8.0.46**（MySQL Community Server - GPL，Win64 x86_64） |
| 安装目录（basedir） | `D:\MySQL\Server8.0` |
| 数据目录（datadir） | `D:\MySQL\data` |
| Windows 服务 | `MySQL80`，Running，Automatic，LocalSystem |
| 端口 / 监听地址 | 3306 / `127.0.0.1`（未监听 33060，`mysqlx=0`） |
| 默认存储引擎 | InnoDB |
| `sql_mode` | `ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION` |
| 事务隔离级别 | REPEATABLE-READ |
| 服务器字符集 / 排序规则 | utf8mb4 / utf8mb4_0900_ai_ci |
| `log_bin` | ON |
| `log_bin_trust_function_creators` | ON（为使非 SUPER 测试账号可创建触发器） |
| 测试库 | `studentms_b_test_20261220`（本次新建） |
| 测试账号 | `b_test`@`localhost`、`b_test`@`127.0.0.1`；caching_sha2_password；仅测试库级权限，无全局业务权限 |
| root 账号 | 仅 `root`@`localhost`；**密码已由用户自行设置**（不在聊天/日志/脚本/仓库记录）。验证：无密码连接返回 `ERROR 1045 (28000)`；测试账号仍可连接 |

测试账号实际授权（`SHOW GRANTS`）：

```text
GRANT USAGE ON *.* TO `b_test`@`127.0.0.1`
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, REFERENCES, INDEX, ALTER,
      EXECUTE, CREATE VIEW, SHOW VIEW, CREATE ROUTINE, ALTER ROUTINE, TRIGGER
ON `studentms_b_test_20261220`.* TO `b_test`@`127.0.0.1`
```

测试账号密码只保存在仓库根目录的 `.env`（被 `.gitignore` 忽略）；未提交、未打印到本记录或日志。后续测试均使用该账号执行，未使用 root 运行测试。

## 2. 实际执行过程中的问题与修复

### 2.1 第一次安装触发器失败（环境权限问题）

- 现象：首次以 `b_test` 执行 `database/05_create_triggers.sql` 失败：

```text
ERROR 1419 (HY000) at line 22: You do not have the SUPER privilege and binary logging is enabled
(you *might* want to use the less safe log_bin_trust_function_creators variable)
```

- 原因：MySQL 8.0.46 默认开启 binlog；创建触发器需要 SUPER，或开启 `log_bin_trust_function_creators`，或由 root 创建。
- 处理：**没有给测试账号授予 SUPER**；在 `D:\MySQL\my.ini` 增加 `log_bin_trust_function_creators=1` 并重启 `MySQL80`。复测 `05` 成功。
- 证据：`logs/00_initial_05_triggers_failure.txt`、`logs/01_05_triggers_retry.txt`。

### 2.2 触发器失败后夹具仍插入数据（测试脚本保护缺口）

- 现象：第一次 `05` 失败后，`02_fixture.sql` 仍执行；因为没有触发器，学生插入后 Class/Department 人数仍为 0，V1/V2 显示不一致。
- 处理：清理测试库数据后，在触发器修复后重新执行夹具；并给 `sp_b_test_reset_fixture` 增加“三个触发器必须全部存在”的护栏，触发器缺失时直接 `B_TRIGGERS_MISSING`，避免出现“夹具插入了、但人数没人维护”的假成功状态。
- 证据：`logs/00_initial_02_fixture_without_triggers.txt`、`logs/02_fixture_final.txt`。

### 2.3 服务重启验证

- 重启 `MySQL80` 后，测试账号可以重新连接并查询，版本 8.0.46。
- 证据：`logs/restart_after_install.txt`、`logs/environment.txt`。

## 3. 实际测试结果

> 以下“实际结果”均来自实际执行日志；`mysql` 客户端以 `--default-character-set=utf8mb4` 运行，测试账号为 `b_test`。预期值来自测试脚本注释。T23 班级改系不在本批范围；第二批（T14~T19、T20b、T24a/b/c、T25）见第 8 节。

| 用例 | 预期 | 实际结果 | 判定 |
|---|---|---|---|
| T01 空学会 | K03=0 | K03=0 | 通过 |
| T02 单个成员 | K02=1 | K02=1 | 通过 |
| T03 多个成员 | K01=2 | K01=2 | 通过 |
| T04 新增学生 | C02=2、D01=4 | C02=2、D01=4 | 通过 |
| T05 删除无关联学生 | C03=0、D02=0 | C03=0、D02=0 | 通过 |
| T06 同系转班 | C02=0、C01=3、D01=3 | C02=0、C01=3、D01=3 | 通过 |
| T07 跨系转班 | C03=0、C01=3、D02=0、D01=4 | C03=0、C01=3、D02=0、D01=4 | 通过 |
| T08 普通属性修改 | 人数不变 | C01=2、D01=3 | 通过 |
| T09 更新为原班号 | 人数不变 | C01=2、D01=3 | 通过 |
| T10 无效外键新增 | 错误 1452；人数不变 | 错误 1452；S06 不存在；C01=2、D01=3 | 通过 |
| T11 重复主键新增 | 错误 1062；人数不变 | 错误 1062；学生总数=4；C01=2、D01=3 | 通过 |
| T12 无效外键更新 | 错误 1452；人数不变 | 错误 1452；S01 仍为 C01；C01=2、D01=3 | 通过 |
| T13 删除有学会关联的学生 | 第一次 1451；清理后删除成功 | 错误 1451；S01 仍在；C01=2、D01=3；清理关联后删除成功：C01=1、D01=2、K01=1 | 通过 |
| T20a 事务回滚 | 回滚后学生/人数恢复 | S05=0；S04 仍为 C03；C01=2、C02=1、C03=1；D01=3、D02=1 | 通过 |
| T21 删除全部学会成员 | K01 仍存在且人数 0 | K01 视图人数=0；K01 学会仍存在（计数 1） | 通过 |
| T22 初始化顺序 | V1/V2/V3/V3b 无不一致 | 夹具基准：C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0；V1=0、V2=0、V3=0、V3b=0；触发器数=3 | 通过 |

负向测试的实际错误码与预期一致：

```text
T10: ERROR 1452 (23000) — foreign key constraint fails (Student.ClassID -> Class.ClassID)
T11: ERROR 1062 (23000) — Duplicate entry 'S01' for key 'student.PRIMARY'
T12: ERROR 1452 (23000) — foreign key constraint fails (Student.ClassID -> Class.ClassID)
T13: ERROR 1451 (23000) — foreign key constraint fails (Student_Club.StudentID -> Student.StudentID)
```

一致性核验：

- 正向测试后执行 `30_consistency_checks.sql`：V1/V2/V3/V3b 无不一致行；V4/V5 为基准夹具数据。
- 负向测试后执行 `30_consistency_checks.sql`：T13 清理后状态为 C01=1、D01=2、K01=1，V1/V2/V3/V3b 无不一致行。
- 最终重置夹具后：`v1_class_mismatches=0`、`v2_dept_mismatches=0`、`v3_club_mismatches=0`、`v3b_missing_clubs=0`、`trigger_count=3`。

关键日志（已复制到 `database/tests/logs/`）：

- `logs/environment.txt`：版本、引擎、`sql_mode`、隔离级别、字符集、账号、视图/触发器定义
- `logs/00_initial_05_triggers_failure.txt`：首次 1419 错误
- `logs/00_initial_02_fixture_without_triggers.txt`：无触发器时人数为 0 的错误状态
- `logs/01_05_triggers_retry.txt`：修复后触发器创建
- `logs/02_fixture_final.txt`：夹具基准人数
- `logs/10_positive_final.txt`：T01~T09、T20a、T21 的实际输出
- `logs/20_negative_final.txt`：T10~T13 的实际错误码与状态核验
- `logs/30_consistency_after_positive.txt`、`logs/30_consistency_final.txt`
- `logs/final_consistency_counts.txt`：最终计数值
- `logs/restart_after_install.txt`：服务重启记录

## 4. 本轮修复/改动的文件

- `database/04_create_views.sql`：视图（本批实现）
- `database/05_create_triggers.sql`：三个学生触发器（本批实现）
- `database/tests/02_fixture.sql`：增加“触发器必须存在”护栏（本轮实际执行后修复）
- `database/tests/README.md`：更新环境状态/护栏说明
- `database/tests/RUN_RECORD.md`：本文件
- `database/tests/logs/**`：实际执行日志
- `database/tests/baseline/StudentMS.main-56eb860.sql` + `PROVENANCE.md`：只读测试基线
- `database/06_create_procedures.sql`：B 的 `sp_ChangeClassID`（第二轮）
- `database/tests/migrations/**`：仅测试库的外键迁移/回滚（第二轮）
- `database/tests/40_procedure_tests.sql`：过程顺序测试（第二轮）
- `database/tests/run_concurrency_tests.py`：双连接并发测试脚本（第二轮）

未修改：A 的建表脚本、公共表结构、C 的公共后端/前端。`database/06_create_procedures.sql` 已加入 B 的 `sp_ChangeClassID`（C 的游标过程尚未加入）；测试库的 `ON UPDATE CASCADE` 只通过 `database/tests/migrations/` 迁移，公共建表脚本未改。

## 5. 尚未完成 / 剩余问题

1. **公共表结构尚未批准**：`Student.ClassID` 的 `ON UPDATE CASCADE` 只在测试库通过测试迁移验证，公共建表脚本、main/develop 和业务库未改。
2. **T23 班级改系不在本批范围**；第四个班级改系触发器未实现。
3. **FastAPI 接口、Vue 页面未开始**：依赖 C 的公共框架。
4. ~~`sp_ChangeClassID` 未实现~~ **已完成**：已在测试库实际执行并通过 T14~T19、T20b、T25；公共表结构和接口仍未完成。
5. ~~root 密码尚未设置~~ **已完成**：root 密码由用户自行设置；无密码连接已被拒绝（1045）。测试账号和日常测试不以 root 运行。

## 6. root 密码状态（用户自行完成）

- root 密码已由用户自行设置，未写入仓库、本文或日志。
- 验证：`mysql -u root`（不带密码）返回 `ERROR 1045 (28000) Access denied ... (using password: NO)`；使用 root 交互式登录需输入用户设置的密码。
- 以后修改 root 密码可运行 `D:\MySQL\set_root_password.bat`（会提示输入当前密码，然后新密码两次；输入不显示）。该文件不含任何密码。

## 7. 第一轮结论（归档）

- 第一轮结束时，仅视图和三个触发器完成验证；`sp_ChangeClassID` 尚未实现。
- 第二轮已在独立测试库验证外键更新策略与班号修改过程，见第 8、9 节；公共表结构仍未修改。


## 8. 第二批：班号修改存储过程（独立测试库验证）

### 8.1 外键测试迁移（仅 `studentms_b_test_20261220`）

- 迁移前：`Student.ClassID` 外键 `student_ibfk_1`，`UPDATE_RULE=NO ACTION`、`DELETE_RULE=NO ACTION`（InnoDB 默认，等价于 RESTRICT）。
- 迁移后：`fk_student_class_test`，`UPDATE_RULE=CASCADE`、`DELETE_RULE=RESTRICT`。
- 迁移脚本：`database/tests/migrations/01_test_only_enable_student_class_cascade.sql`（数据库护栏 + 迁移前状态护栏）。
- 回滚脚本：`01_test_only_enable_student_class_cascade_rollback.sql`；已验证可恢复为 `student_ibfk_1 / NO ACTION / NO ACTION`，随后再次迁移回 `fk_student_class_test / CASCADE / RESTRICT`。
- 未关闭 `FOREIGN_KEY_CHECKS`；未删除唯一约束；未修改 MajorName/EnrollmentYear 等属性；未改公共建表脚本、main/develop 或业务库。
- 证据：`logs/before_migration.txt`、`logs/after_migration.txt`、`logs/after_rollback.txt`、`logs/after_migration_reapply.txt`。

### 8.2 过程实现与锁顺序

- 正式过程：`database/06_create_procedures.sql` 中的 `sp_ChangeClassID`（B 段；当前 06 中未发现 C 的游标过程）。
- 参数：`IN OldClassID VARCHAR(64)`、`IN NewClassID VARCHAR(64)`、`OUT StudentCount INT`。
- 事务：过程内 `START TRANSACTION / COMMIT / ROLLBACK`。
- 锁顺序：先 `SELECT COUNT(*) ... FROM Student WHERE ClassID=旧 FOR UPDATE` 锁旧班学生行，再锁旧班 Class 行。原因：学生触发器的更新顺序是 `Student -> Class`；若过程先锁 Class 再级联 Student，会与并发的学生删除/转班形成死锁。第一次并发测试曾出现 1213，改为该顺序后已覆盖场景复测通过；这不等于所有并发路径都不会出现死锁。
- 失败回滚：`SQLEXCEPTION` handler 执行 `ROLLBACK` 后 `RESIGNAL`；1062 handler 映射为 `B_NEW_CLASS_EXISTS`；成功后校验旧行消失、新行属性一致、人数一致。

### 8.3 顺序测试实际结果（`40_procedure_tests_final.txt`）

| 用例 | 实际结果 | 判定 |
|---|---|---|
| T14 非空班改号 | OUT=2；C01 消失、C01R 出现；S01/S02 变为 C01R；D01=3；K01=2；Class.StudentCount=2；V1/V2/V3 无不一致 | 通过 |
| T15 空班改号 | OUT=0；C04→C04R；D02=1；无不一致 | 通过 |
| T16 新班号冲突 | `B_NEW_CLASS_EXISTS`；C01/C02 均存在，人数不变；会员关联不变 | 通过 |
| T17 旧班号不存在 | `B_OLD_CLASS_NOT_FOUND`；无变化 | 通过 |
| T18 旧新相同/大小写等价 | `B_SAME_CLASS_ID`（C01→C01 与 C01→c01 均如此） | 通过 |
| T19 参数非法/超长 | NULL/空串/纯空白/21 字符/64 字符 → `B_INVALID_CLASS_ID`；65 字符 → MySQL `1406 Data too long for column 'p_NewClassID'`（参数绑定阶段，过程体未执行） | 通过 |
| 大小写/首尾空格 | `' c01 '` → `' C01R '`：TRIM 后成功，OUT=2，新类 C01R | 通过 |
| T20b 过程失败回滚 | 测试触发器 SIGNAL `B_TEST_RENAME_FAIL`；C01 仍在、C01X 不存在、S01/S02 仍属 C01；人数/关联不变 | 通过 |
| T25 改号后属性/关联 | S01 仍属 K01（2024）；改姓名后人数不变（C01R=2、D01=3） | 通过 |

上述 `B_*` 错误均为 MySQL `ERROR 1644 (45000)`；65 字符参数为 `ERROR 1406 (22001)`；T24c 中 1062 冲突由过程映射为 `B_NEW_CLASS_EXISTS`。

失败后的 OUT 参数实际状态：

- 调用前 `@b_cnt = NULL`：失败后仍为 `NULL`（不会变成结果）。
- 调用前 `@b_cnt = 999`：失败后仍为 `999`（不会自动清空）。
- 结论：过程内的 `SET p_StudentCount = NULL` 不会在 SIGNAL 后写回调用方；调用方必须在 CALL 前初始化 `@b_cnt = NULL`，且只在 CALL 成功时读取。接口层不得在异常分支使用 OUT 参数。

### 8.4 并发测试实际结果（`logs/concurrency_results.txt`）

协调方式：第三连接 H 开启事务，对旧班行 `SELECT ... FOR UPDATE`；H 在 SLEEP 5 秒期间持有行锁；A、B 为独立连接；记录启动/阻塞/结束顺序。A/B 在 H 提交前均被记录为 `blocked_at_barrier=True`。

| 场景 | 实际结果 | 一致性 |
|---|---|---|
| T24a 同一旧班号→不同新班号 | A 成功（OUT=2），B 返回 `B_OLD_CLASS_NOT_FOUND`；C01A/C01B 仅一个存在 | V1/V2/V3/V3b=0 |
| T24b 同一旧班号→同一新班号 | A 成功（OUT=2），B 返回 `B_OLD_CLASS_NOT_FOUND`；C01R 仅一个 | 0 |
| T24c 不同旧班号→同一新班号 | A 返回 `B_NEW_CLASS_EXISTS`，B 成功（OUT=1）；C01/C02 仅剩一个，C09 一个 | 0 |
| 改号与新增学生并发 | 改号成功（OUT=2）；INSERT S05→C01 失败 1452；C01R=2、D01=3 | 0 |
| 改号与学生转班并发 | 改号成功（OUT=2）；UPDATE S03→C01 失败 1452；C01R=2、C02=1、D01=3 | 0 |
| 改号与删除学生并发 | 改号成功（OUT=2）；B 删除 S02 成功；C01R=1、D01=2、K01=1 | 0 |

说明：上述“新增/转班失败 1452”是改号先提交后的预期外键拒绝，失败方没有留下半成品；不是测试脚本错误。第一次使用“先锁 Class 再锁 Student”的实现时，改号与删除学生并发出现 `ERROR 1213 Deadlock`；改为“先锁 Student 再锁 Class”后，本批已覆盖并发场景复测通过，并已更新 `database/06_create_procedures.sql`。这只说明已覆盖场景通过，不能据此声称所有并发路径永远不会再出现死锁。

### 8.5 第一批回归（迁移与过程加入后）

- `10_positive_tests.sql`：T01~T09、T20a、T21、T22 仍通过。
- `20_negative_tests.sql`：1452/1062/1452/1451 仍符合预期。
- `30_consistency_checks.sql`：V1/V2/V3/V3b 无不一致行。
- 证据：`logs/60_first_batch_regression_positive.txt`、`..._negative.txt`、`..._consistency*.txt`。

### 8.6 第二轮日志清单

- `logs/before_migration.txt`、`logs/after_migration.txt`、`logs/after_rollback.txt`、`logs/after_migration_reapply.txt`
- `logs/procedure_definition.txt`
- `logs/40_procedure_tests_final.txt`
- `logs/concurrency_results.txt`
- `logs/60_first_batch_regression_positive.txt`、`logs/60_first_batch_regression_negative.txt`、`logs/60_first_batch_regression_consistency.txt`、`logs/60_first_batch_regression_consistency_after_negative.txt`

## 9. 第二轮结论（明确区分）

- **独立测试库验证通过**：`sp_ChangeClassID`、测试迁移、T14~T19、T20b、T24a/b/c、T25、大小写/空格/空班/超长/OUT 失败状态、改号与学生增删转并发、第一批回归，均在 MySQL 8.0.46 的 `studentms_b_test_20261220` 实际执行通过。
- **公共表结构尚待小组确认**：`ON UPDATE CASCADE` 只是测试迁移，公共 `database/er/StudentMS.sql`、`02_create_tables.sql`、main/develop、业务库未改。
- **接口和页面**：第二轮时尚未实现；第三批已实现并验证 B 的 `GET /api/clubs/statistics` 和 `POST /api/classes/change-id`，第四批已在独立测试入口验证两个 Vue 页面，详见 `backend/tests/RUN_RECORD.md` 与 `frontend/tests/b-pages/RUN_RECORD.md`。C 的公共前端仍为空，页面尚未挂入正式公共布局/路由；`database/tests/run_concurrency_tests.py` 是数据库并发测试脚本，不是业务接口。
- **最终测试库状态**：`fk_student_class_test / CASCADE / RESTRICT`；C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0；学生 4、学会关联 3、触发器 3、过程 1；`sp_b_test_check_counts` 无不一致行。证据：`logs/final_second_batch_state.txt`。

未来后端调用边界（供 C 确认）：

- 过程负责事务；后端必须用 AUTOCOMMIT 连接调用，不能再包 SQLAlchemy 显式事务，不能与过程内 START TRANSACTION 嵌套/混用；调用后不要手动 COMMIT。
- CALL、`SELECT @b_student_count`、以及必要的错误判断必须在**同一连接**上完成；不能 CALL 用一个连接、读 OUT 用连接池中的另一个连接。
- 调用前 `SET @b_student_count = NULL`；只有 CALL 成功才读取 `SELECT @b_student_count`；失败分支不得使用 OUT 值。
- 1062/`B_NEW_CLASS_EXISTS` → 409；`B_OLD_CLASS_NOT_FOUND` → 404；`B_INVALID_CLASS_ID`/`B_SAME_CLASS_ID` → 400；1213/1205 死锁/锁等待 → 409，明确提示“操作冲突，请刷新后重试”，不自动重试；其他 500。
- 参数超过 20 字符（21~64）会得到 1644 `B_INVALID_CLASS_ID`；直接 CALL 超过 64 字符会得到 1406（参数绑定阶段）。API 必须在调用前校验 ≤20，不能依赖过程体处理超长。
- 当前过程不做缓存/连接状态清理之外的额外调度；后端不得并发复用同一连接执行嵌套事务。
