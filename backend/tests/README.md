# B 第三批接口测试（FastAPI + 真实 MySQL 测试库）

## 1. 测试对象

- `GET /api/clubs/statistics`：读取真实视图 `v_ClubStudentCount`。
- `POST /api/classes/change-id`：调用真实 `sp_ChangeClassID`（B 的 3 参数 OUT 版）。

测试使用 C 在远程 `origin/develop`（788159e）提供的 FastAPI 入口、engine、统一响应和异常处理；没有另起一套正式公共框架，没有使用桩路由。B 只修改了班级改号路由/服务并新增存储过程连接依赖；C 的学生/系/学会 CRUD 及学会统计实现未接管。

## 2. 前提与护栏

- 必须使用独立测试库 `studentms_b_test_20261220` 和专用账号 `b_test`。
- 必须已执行第二批的测试库迁移：`Student.ClassID` 外键 `ON UPDATE CASCADE / ON DELETE RESTRICT`。
- 测试库必须已有 `sp_ChangeClassID`（3 参数 OUT）、`v_ClubStudentCount` 和三个学生触发器。
- 测试从仓库根目录 `.env` 读取连接配置；`backend/tests/conftest.py` 会拒绝其他 `DB_NAME`/`DB_USER`。不会在测试代码/日志中打印密码，也不需要把密码写入 `backend/.env`。
- `conftest.py` 会在会话开始核对测试库、外键、触发器、过程、视图；每个用例前调用 `sp_b_test_reset_fixture()`，测试后清理临时触发器并恢复夹具。**不要在业务库或共享库运行。**

## 3. 实际环境与版本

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
- MySQL 8.0.46（测试库 `studentms_b_test_20261220`）

版本记录见 `logs/versions.txt`。FastAPI/Starlette 的 TestClient 会对 httpx 给出弃用提示；测试结果不受影响，最终测试日志使用 `--disable-warnings`。

## 4. 可复现命令

```powershell
cd E:\大学文件\StudentMS\backend

# 首次准备（本机已创建 .venv；用户可重建）
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r tests\requirements-test.txt

# 接口测试
.\.venv\Scripts\python.exe -m pytest tests -vv
```

如果 PyPI 直连不可用，可使用 HTTP 镜像（按环境替换）：

```powershell
.\.venv\Scripts\python.exe -m pip install -i http://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com -r tests\requirements-test.txt
```

启动真实 HTTP 服务（测试库配置从仓库根 `.env` 读取；`--env-file` 由 uvicorn 在导入 app 前加载）：

```powershell
cd E:\大学文件\StudentMS\backend
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8010 --env-file ..\.env
```

可用 `GET http://127.0.0.1:8010/api/health` 确认服务启动。当前分支没有修改 C 的 `main.py`；C 原有四类路由和 `/api/health` 保持不变。

## 5. 覆盖范围

- 统计：正常夹具（K01=2、K02=1、K03=0）、空学会 K03 保留、无学会时 `data=[]`、视图缺失时 500 不泄露 SQL、`/statistics` 不被 `/{club_id}` 抢占。
- 改号：非空班、空班、旧班号不存在、新班号冲突、旧新相同/大小写等价、重复请求、连续不同旧新、大小写与首尾空格。
- 输入：缺字段、错误类型、NULL、空白、21 字符、65 字符；另直接测试 21 字符得到 400 业务错误、65 字符触发数据库 1406 后由服务层映射为 400“输入内容过长”。
- 过程：失败回滚、错误信息不泄露、1213/1205 映射 409 且不自动重试。
- OUT：调用前清空；失败后保持 NULL，不沿用旧值；失败后同连接可继续查询。
- 连接：CALL 后继续查询、同连接连续改号、结果集关闭、连接归还连接池、复用后 `@@autocommit`/隔离级别/显式事务回滚恢复。
- 路由：两个静态路径均命中真实路由；**未使用**与 C 动态路由冲突的桩路由。

## 6. 结果

- `pytest_final.txt`：**28 passed**。
- `live_http.txt`：真实 uvicorn + HTTP 请求，`/api/health`、`/api/clubs/statistics`、`/api/classes/change-id` 均 200。
- `test_db_state.txt`：测试结束后的测试库基准状态（C01=2、D01=3、K01=2、触发器 3、过程 1，一致性检查无行）。
- `logs/` 还记录实际版本和测试输出。

## 7. 边界（必须明确）

- **已通过的是当前 B 分支上、复用 C 远程框架的接口测试**，不是完整系统集成。
- C 的公共 `main`/`develop` 未合并 B 改动；C 的远程 `database/06_create_procedures.sql` 仍是 2 参数结果集版 `sp_ChangeClassID` 且含 `sp_CheckDepartmentCount`，与 B 的 3 参数 OUT 版 `06` **冲突**，合并前必须统一。
- C 的 `sp_CheckDepartmentCount` 未在本分支实现/测试；C 的部门核验接口不在本轮范围。
- Vue 页面、完整前端联调、A 的公共建表文件均未在本轮完成或修改。
- 详细集成差异和最小挂载代码见 `docs/B_third_batch_integration.md`。
