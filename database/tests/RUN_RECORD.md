# 实际测试运行记录

- 日期：2026-12-20（UTC+8）
- 分支：`feature/b-db-objects`（基于 develop `efa4f2e`；未修改 main/develop，未推送/合并）
- 目标：验证 main 56eb860 基线下的视图 `v_ClubStudentCount` 与三个学生触发器
- **结论：T01~T13、T20a、T21、T22 已在真实 MySQL 8.0.46 上实际执行并通过；T14 及之后不在本批实现范围**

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
| root 账号 | 当前仅 `root`@`localhost`，**密码仍为空**（未在聊天/日志/脚本/仓库记录；由用户按本文第 6 节自行设置） |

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

> 以下“实际结果”均来自实际执行日志；`mysql` 客户端以 `--default-character-set=utf8mb4` 运行，测试账号为 `b_test`。预期值来自测试脚本注释。T14~T19、T20b、T23、T24a/b/c、T25 属于后续批次，本批未实现、未执行。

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

未修改：A 的建表脚本、公共表结构、C 的公共后端/前端、`database/06_create_procedures.sql`（仍为空）。

## 5. 尚未完成 / 剩余问题

1. **`sp_ChangeClassID` 未实现**：需 A/C 确认 `Student.ClassID` 外键的 `ON UPDATE CASCADE` 更新策略、事务归属和参数长度策略后，再在真实 MySQL 验证。
2. **第四个班级改系触发器未实现**（需确认是否纳入）。
3. **T14~T19、T20b、T23、T24a/b/c、T25 未执行**：依赖上述存储过程/外键策略。
4. **FastAPI 接口、Vue 页面未开始**：依赖 C 的公共框架。
5. **root 密码尚未设置**：当前 `root@localhost` 为空密码；这是需要用户自行完成的手动步骤（见第 6 节）。测试账号和日常测试不以 root 运行。

## 6. root 密码设置（用户自行完成）

本机已生成一个不含密码的批处理文件：

```text
D:\MySQL\set_root_password.bat
```

双击后，在窗口出现 `New password:` 和 `Confirm new password:` 时各输入一次（输入不会显示）。完成后可验证：

```text
D:\MySQL\Server8.0\bin\mysql.exe --protocol=TCP --host=127.0.0.1 --port=3306 --user=root -p
```

输入您设置的密码后能进入 `mysql>` 即成功。root 密码未写入仓库、本文或日志。

## 7. 结论：是否具备进入班号修改存储过程开发的条件

- **数据库运行环境已经具备**：MySQL 8.0.46 可用，测试库/测试账号/权限已就绪，视图和三个触发器已实际通过测试。
- **进入 `sp_ChangeClassID` 正式开发前仍需确认**：`Student.ClassID` 外键是否改为 `ON UPDATE CASCADE ON DELETE RESTRICT`、事务归属、`Class.DeptID` 处理；这些属于 A/C 的分工决策，未确认前不把过程草案当正式实现。当前**尚不具备**在公共表结构不变的前提下完成非空班改号的条件。
