# 实际执行日志说明

这些日志来自 2026-12-20 在 MySQL 8.0.46（测试库 `studentms_b_test_20261220`、测试账号 `b_test`）上的实际执行。
日志中不包含任何数据库密码；测试账号密码只保存在仓库根目录 `.env`（被 `.gitignore` 忽略），未提交。

| 文件 | 内容 |
|---|---|
| `environment.txt` | 版本、引擎、`sql_mode`、隔离级别、字符集、账号、视图/触发器定义 |
| `00_initial_05_triggers_failure.txt` | 首次创建触发器失败：ERROR 1419（非 SUPER 且 binlog 开启） |
| `00_initial_02_fixture_without_triggers.txt` | 触发器未装上时的错误夹具：班级/系人数为 0，V1/V2 不一致 |
| `01_05_triggers_retry.txt` | 配置 `log_bin_trust_function_creators=1` 后重试触发器（无错误输出） |
| `02_fixture_final.txt` | 夹具基准人数（C01=2、C02=1、C03=1、C04=0；D01=3、D02=1） |
| `10_positive_final.txt` | T01~T09、T20a、T21 的实际输出 |
| `30_consistency_after_positive.txt` | 正向测试后的 V4/V5 快照（V1/V2/V3 无不一致行） |
| `20_negative_final.txt` | T10~T13 的实际错误码以及失败后的数据状态核验 |
| `30_consistency_final.txt` | 负向测试后的 V4/V5 快照（V1/V2/V3 无不一致行） |
| `final_consistency_counts.txt` | 最终夹具基准 + V1/V2/V3/V3b 不一致计数（均为 0）+ 触发器数 3 |
| `restart_after_install.txt` | 服务重启后的状态；测试账号重连验证在 RUN_RECORD 中 |
| `before_migration.txt` | 迁移前外键定义（student_ibfk_1 / NO ACTION）与基准数据 |
| `after_migration.txt` | 迁移后外键定义（fk_student_class_test / CASCADE / RESTRICT） |
| `after_rollback.txt` | 回滚迁移后的外键定义（student_ibfk_1 / NO ACTION） |
| `after_migration_reapply.txt` | 再次应用迁移后的定义（CASCADE / RESTRICT） |
| `procedure_definition.txt` | `SHOW CREATE PROCEDURE sp_ChangeClassID` |
| `40_procedure_tests_final.txt` | T14~T19、T20b、T25、大小写/空格/超长/OUT 失败的实际输出 |
| `concurrency_results.txt` | T24a/b/c 与改号并发增删转的执行顺序、结果和一致性检查 |
| `60_first_batch_regression_positive.txt` | 迁移/过程加入后第一批正向回归 |
| `60_first_batch_regression_negative.txt` | 第一批负向回归（1452/1062/1452/1451） |
| `60_first_batch_regression_consistency*.txt` | 第一批回归一致性快照 |
| `final_second_batch_state.txt` | 第二轮结束后的最终测试库状态（FK、人数、触发器数、过程数） |

说明：`20_negative_final.txt` 与 `40_procedure_tests_final.txt` 含预期失败的错误（1452、1062、1451、1644、1406 等），不是未处理的脚本错误；每条错误后都有对应的数据状态输出或一致性检查。`concurrency_results.txt` 中 A/B 均为独立连接，第三连接 H 用 `SELECT ... FOR UPDATE` + `SLEEP` 作为屏障。
