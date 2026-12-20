# 实际测试运行记录

- 日期：2026-12-20（UTC+8）
- 分支：`feature/b-db-objects`（从 develop `efa4f2e` 创建；未修改 main/develop）
- 目标：验证 main 56eb860 基线下的视图 `v_ClubStudentCount` 与三个学生触发器
- 结论：**环境阻塞，未执行任何 MySQL 语句，不能给出通过/失败结论**

## 1. 环境检查（实际执行）

| 检查项 | 实际结果 |
|---|---|
| `mysql` / `mysqld` / `mysqladmin` 命令 | 未找到 |
| Windows 服务中 MySQL/MariaDB | 无 |
| `127.0.0.1:3306` | 连接失败/无监听 |
| 常见安装目录、注册表卸载项 | 未发现 MySQL/MariaDB |
| `mysql.exe` / `mysqld.exe` 搜索（C:/D:/E:） | 未找到 |
| Docker / Podman | 未安装 |
| WSL | 没有已安装的 Linux 发行版，无法在 WSL 中运行 MySQL |
| 随附 Python 的 PyMySQL / SQLAlchemy | 未安装 |

## 2. MySQL 环境信息

| 项目 | 实际值 |
|---|---|
| MySQL 版本 | 未获取（无 MySQL） |
| 默认存储引擎 | 未获取 |
| `sql_mode` | 未获取 |
| 事务隔离级别 | 未获取 |
| 本批测试库 | 计划名 `studentms_b_test_20261220`；**未创建** |

## 3. 实际执行结果

| 用例 | 预期（摘要） | 实际结果 | 判定 |
|---|---|---|---|
| T01 空学会 | K03=0 | 未执行 | 未判定（环境阻塞） |
| T02 单个成员 | K02=1 | 未执行 | 未判定（环境阻塞） |
| T03 多个成员 | K01=2 | 未执行 | 未判定（环境阻塞） |
| T04 新增学生 | C02=2、D01=4 | 未执行 | 未判定（环境阻塞） |
| T05 删除无关联学生 | C03=0、D02=0 | 未执行 | 未判定（环境阻塞） |
| T06 同系转班 | C02=0、C01=3、D01=3 | 未执行 | 未判定（环境阻塞） |
| T07 跨系转班 | C03=0、C01=3、D02=0、D01=4 | 未执行 | 未判定（环境阻塞） |
| T08 普通属性修改 | 人数不变 | 未执行 | 未判定（环境阻塞） |
| T09 更新为原班号 | 人数不变 | 未执行 | 未判定（环境阻塞） |
| T10 无效外键新增 | 1452；人数不变 | 未执行 | 未判定（环境阻塞） |
| T11 重复主键新增 | 1062；人数不变 | 未执行 | 未判定（环境阻塞） |
| T12 无效外键更新 | 1452；人数不变 | 未执行 | 未判定（环境阻塞） |
| T13 删除有关联学生 | 第一次 1451；清理后删除成功并减人数 | 未执行 | 未判定（环境阻塞） |
| T20a 事务回滚 | 回滚后学生与人数恢复 | 未执行 | 未判定（环境阻塞） |
| T21 删除全部学会成员 | K01 仍存在且人数 0 | 未执行 | 未判定（环境阻塞） |
| T22 初始化顺序 | V1/V2/V3/V3b 无返回行 | 未执行 | 未判定（环境阻塞） |

> 本表“实际结果”不是通过；只是如实记录无法执行。语法错误、环境错误均未被当作测试通过。T14~T19、T20b、T23、T24a/b/c、T25 属于后续批次，不在本轮。

## 4. 已交付的文件（feature/b-db-objects 本地提交，未推送）

- `database/04_create_views.sql`
- `database/05_create_triggers.sql`
- `database/tests/00_create_test_database.sql`
- `database/tests/02_fixture.sql`
- `database/tests/10_positive_tests.sql`
- `database/tests/20_negative_tests.sql`
- `database/tests/30_consistency_checks.sql`
- `database/tests/baseline/StudentMS.main-56eb860.sql`（SHA-256 `f53fe70f65f17ac407251c2e073a5b28893a78f029383316574941a76f8fdaa9`）
- `database/tests/baseline/PROVENANCE.md`
- `database/tests/README.md`
- `database/tests/RUN_RECORD.md`
- `docs/B成员开发计划.md`（已按本轮要求修订）

## 5. 继续执行所需

1. 安装/启动 MySQL 8.0（建议 ≥ 8.0.16），提供可创建独立测试库的账号；不要使用现有业务库。
2. 执行 `SELECT VERSION(), @@default_storage_engine, @@sql_mode, @@transaction_isolation;` 并把实际值补到本文件。
3. 按 `database/tests/README.md` 的顺序建库、建表、装视图/触发器、灌夹具、跑 T01~T13/T20a/T21/T22；把每个用例的实际结果、错误码、关键输出补充到本文件。
4. 负向用例必须同时核对错误码与数据状态；非预期错误/环境错误判失败。
