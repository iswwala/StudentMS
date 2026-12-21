# 第三批接口实际测试运行记录

- 日期：2026-12-20（UTC+8）
- 分支：`feature/b-db-objects`（基于本地 develop `efa4f2e`；未修改本地 main/develop，未推送、未合并）
- 测试对象：B 的 `GET /api/clubs/statistics`、`POST /api/classes/change-id`
- 测试栈：真实 FastAPI 路由/服务、C 的公共 engine/响应/异常处理、真实 MySQL 8.0.46 测试库 `studentms_b_test_20261220`
- **结论：28 项接口测试通过；真实 uvicorn HTTP 冒烟通过。该结论只代表当前 B 分支上的 C 框架集成测试，不代表完整系统已集成。**

## 1. 远程 C 框架核对

实际 fetch 了 `https://github.com/iswwala/StudentMS.git`：

- `origin/develop` = `788159ecfa10386757e3f741be4e6fcb8f9519f7`，含 C 的 FastAPI 后端。
- `origin/main` = `2f6ef9365886ca9b4e35299e6a0d5230d633d4dc`，是 PR#6 revert 后的状态，backend 文件为空。
- 本地 `main` 仍为 `56eb860`，本地 `develop` 仍为 `efa4f2e`；只更新了 remote-tracking refs，没有 merge、没有 push。
- C 的框架已提供：
  - FastAPI 入口 `backend/app/main.py`；
  - 数据库 engine/Session/get_db：`backend/app/database.py`；
  - 统一响应 `backend/app/response.py`（`{code,message,data}`）；
  - 异常处理 `backend/app/exceptions.py`；
  - 依赖清单 `backend/requirements.txt`。
- C 的 API 文档/字段约定：`docs/API_Documentation.md`，请求字段为小写蛇形（`old_class_id`、`new_class_id`），统计字段为 `club_id`、`club_name`、`student_count`。B 的接口按此约定实现。

## 2. 实际集成与修复

- 为在同一分支验证，B 当前分支引入了 C 的 `backend/app` 公共框架、`requirements.txt`、`.env.example`（未执行 `git merge`；未改 C 公共分支）。
- C 的远程 `clubs.py`/`club_service.py` 已有 `GET /api/clubs/statistics`，其实现符合视图/排序/空学会约定，B 保留并在真实 MySQL 上验证。
- C 的远程 `class_service.change_class_id` 原来是 **2 参数、结果集** 调用：
  - `CALL sp_ChangeClassID(:old, :new)`；
  - 之后 `db.commit()`。
  这与 B 第二批确定的 **3 参数（2 IN + 1 OUT）、过程负责事务** 不一致，且外包事务。B 已修改为：
  - 新增 `backend/app/procedure_db.py`：从 C 的 engine 获取 AUTOCOMMIT 连接；
  - `backend/app/api/classes.py` 的改号路由改用 `get_procedure_connection`；
  - `backend/app/services/class_service.py` 的 `change_class_id` 使用 3 参数 CALL、CALL 前清空 `@b_student_count`、成功后同连接读取 OUT、关闭 CALL 结果集、不 commit/rollback、不自动重试。
- C 的四个 CRUD 模块未接管：学生/系/学会路由和服务未改；`classes.py` 只改 `change-id` 路由；`class_service.py` 只改 `change_class_id` 及其私有辅助函数。
- **未解决冲突**：C 远程 `database/06_create_procedures.sql` 仍定义 2 参数、返回结果集的 `sp_ChangeClassID`，并含 `sp_CheckDepartmentCount`；B 分支的 `database/06_create_procedures.sql` 是 3 参数 OUT 版且不含 C 的游标过程。合并公共 06 前必须协调；本轮未修改 C 远程 06，也未把 B 的测试迁移称为公共变更。

## 3. 实际版本

见 `logs/versions.txt`：

- Python 3.12.14
- FastAPI 0.168.3
- Uvicorn 0.58.0
- SQLAlchemy 2.1.10
- PyMySQL 1.2.4
- cryptography 51.0.1
- python-dotenv 1.2.4
- pytest 9.2.0
- httpx 0.29.0
- Starlette 1.11.2
- Pydantic 2.14.4
- MySQL 8.0.46

## 4. 实际测试结果

### 4.1 pytest

命令（在 `backend/` 目录）：

```text
.\.venv\Scripts\python.exe -m pytest tests -vv
```

结果：`logs/pytest_final.txt` 显示 **28 passed**（3.17s）。

覆盖并实际通过：

- 统计正常、空学会 K03、无学会 `[]`、视图缺失 500、静态路由不被详情路由抢占。
- 非空班改号 200/OUT=2；空班 200/OUT=0。
- 旧班号不存在 404；新班号冲突 409；旧新相同/大小写等价 400；重复请求第二次 404；连续不同改号 200。
- 缺字段、错误类型数组、NULL、空白、21 字符、65 字符 → 400；直接服务调用 21 字符得到 400 业务错误，65 字符触发数据库 1406 后由服务层映射为 400“输入内容过长”。
- 服务层失败后 `@b_student_count` 保持 NULL，不取旧值 999。
- 过程失败（测试库临时触发器）回滚，C01/C01X 与人数保持正确；响应不含 SQL/password。
- 1213/1205 测试触发器 → 409 “操作冲突，请刷新后重试”；日志只出现一次失败（无自动重试）。
- 同一连接 CALL 后继续查询、连续改号、结果集关闭；连接池强制 `pool_size=1` 复用后 `@@autocommit=0`、隔离级别 `REPEATABLE-READ`，Session 事务可回滚。

### 4.2 真实 uvicorn HTTP

命令（在 `backend/` 目录）：

```text
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8010 --env-file ..\.env
```

结果见 `logs/live_http.txt`：

- `GET /api/health` → 200
- `GET /api/clubs/statistics` → 200，返回 K01=2、K02=1、K03=0
- `POST /api/classes/change-id`（C01→C01R）→ 200，`data.student_count=2`

### 4.3 测试库最终状态

见 `logs/test_db_state.txt`：

- 外键 `fk_student_class_test / CASCADE / RESTRICT`
- C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0
- 学生 4、学会关联 3、学生触发器 3、`sp_ChangeClassID` 1
- `sp_b_test_check_counts` 无不一致行

### 4.4 测试过程中发现并修正的问题

- C 原 `class_service.change_class_id` 与 B 的 3 参数 OUT 过程不匹配，且调用后 `db.commit()`；已按 B 过程事务归属修正。这是本轮实际修复的集成代码问题。
- 首轮 pytest 有 4 条断言失败，原因不是接口数据错误：
  1. 用 SQLAlchemy `Connection.in_transaction()` 判断数据库事务；在 `AUTOCOMMIT` execution option 下 SQLAlchemy 仍可能保留逻辑事务对象，已改为断言数据库 `@@autocommit=1`（并保留失败后连接可查询验证）。
  2. 公共 engine 连接池不保证测试中取回同一物理连接；已用同一 URL、`pool_size=1` 的测试 engine 强制验证复用与隔离级别恢复。
- 修正断言/复用验证方式后 28 项通过；未用“只改预期结果”掩盖接口数据错误。

## 5. 日志

- `logs/versions.txt`：实际版本
- `logs/pytest_final.txt`：28 passed 的完整测试输出
- `logs/live_http.txt`：live HTTP 结果
- `logs/test_db_state.txt`：最终测试库状态
- 测试代码：`tests/conftest.py`、`tests/test_b_advanced_api.py`
- 测试依赖：`tests/requirements-test.txt`

所有日志不含数据库密码；测试连接配置来自仓库根目录 `.env`（Git 忽略）。

## 6. 结论与边界

- **B 的两个接口已在当前分支的真实 C FastAPI 框架/路由/服务 + 真实 MySQL 测试库上通过**；不是仅用模拟函数或桩路由。
- **不是完整系统集成**：C 的公共 `main`/`develop` 没有合并 B 改动；B 分支只是引入 C 框架做集成验证。C 的远程 `06` 与 B 的 `06` 冲突未解决，C 的 `sp_CheckDepartmentCount` 未纳入；B 的两个 Vue 页面已在第四批独立测试入口完成，但 C 的公共前端仍为空，A01~A16 的完整接口矩阵和完整系统联调未执行。
- 公共表结构未变；测试库仍使用第二批的测试迁移；未修改业务库；未 push/merge。
