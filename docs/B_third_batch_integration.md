# B 第三批 FastAPI 接口：C 集成说明

## 1. 远程核对结果

- 实际 fetch `origin` 后：
  - `origin/develop` = `788159ecfa10386757e3f741be4e6fcb8f9519f7`，包含 C 的 FastAPI 后端；
  - `origin/main` = `2f6ef9365886ca9b4e35299e6a0d5230d633d4dc`，是 PR#6 revert 后的状态，backend 为空；
  - 本地 `main`/`develop` 未修改；后续已推送到个人 fork 并创建草稿 PR #7（未合并，见 `B集成交接清单.md`）。
- C 已提供：`app/main.py`、`app/database.py`（engine / SessionLocal / get_db）、`app/response.py`、`app/exceptions.py`、`app/api/*`、`app/services/*`、`requirements.txt`、`docs/API_Documentation.md`。
- C 的接口约定：统一 `/api` 前缀、`{code,message,data}` 包装、请求/响应字段小写蛇形；两个 B 接口的请求字段是 `old_class_id`、`new_class_id`，统计字段是 `club_id`、`club_name`、`student_count`。

## 2. B 当前分支实际改动

为在同一分支验证，当前 `feature/b-db-objects` 引入了 C 的 backend 框架文件；第三批当时没有执行 Git merge，也没有修改 C 的公共分支。后续为生成可评审草稿 PR，分支合并了远程 `develop` 作为基线，远程文件保全和当前差异见 `B集成交接清单.md` §3.1。相对 C 的 `origin/develop`：

- 修改 `backend/app/api/classes.py`：只把 `/change-id` 路由的依赖从 `get_db` Session 改为 B 的 `get_procedure_connection`，仍调用 `class_service.change_class_id`。
- 修改 `backend/app/services/class_service.py`：只替换 `change_class_id` 及私有辅助函数，使其调用 3 参数 OUT 版过程、管理 OUT/结果集/错误映射；班级 CRUD 函数未改。
- 新增 `backend/app/procedure_db.py`：从 C 的 `engine` 获取 AUTOCOMMIT 连接。
- `backend/app/api/clubs.py`、`club_service.py`：C 的 `GET /api/clubs/statistics` 已符合约定，**未改**，B 验证并保留。
- 学生/系/学会路由与服务未接管。
- 新增 `backend/tests/**`：真实路由/服务/MySQL 的 pytest、日志、运行说明。
- 更新 C 的 `backend/README.md` 的 B 说明，记录 404/409/400 差异和 B 分支 06 冲突；公共 `docs/API_Documentation.md` 已恢复为官方 v1.0，B 没有保留对公共 API 文档的修改。
- 未修改 C 的 `backend/app/main.py`；它已经通过 `classes.router` / `clubs.router` 挂载这两个接口。

## 3. C 需要合入的最小代码

### 3.1 连接依赖

`backend/app/procedure_db.py`：

```python
from collections.abc import Generator
from contextlib import contextmanager

from sqlalchemy.engine import Connection, Engine

from app.database import engine


@contextmanager
def procedure_connection(bind: Engine | None = None) -> Generator[Connection, None, None]:
    target = bind or engine
    with target.connect().execution_options(isolation_level="AUTOCOMMIT") as conn:
        yield conn


def get_procedure_connection() -> Generator[Connection, None, None]:
    with procedure_connection() as conn:
        yield conn
```

使用 C 现有的 `engine` 配置，不新建正式公共 engine，不修改公共数据库连接配置。

### 3.2 改号路由

```python
from sqlalchemy.engine import Connection
from app.procedure_db import get_procedure_connection

@router.post("/change-id", response_model=ApiResponse[ChangeClassResult])
def change_class_id(
    payload: ChangeClassRequest,
    conn: Connection = Depends(get_procedure_connection),
):
    return success(
        {"student_count": class_service.change_class_id(
            conn, payload.old_class_id, payload.new_class_id
        )}
    )
```

`main.py` 当前已有：

```python
app.include_router(classes.router, prefix="/api")
app.include_router(clubs.router, prefix="/api")
```

因此当前结构**不需要新增 main.py 挂载行**。如果 C 将来拆成独立 B router，必须把静态路由 router 放在定义 `/{class_id}`、`/{club_id}` 的 router 之前，例如：

```python
app.include_router(classes_advanced.router, prefix="/api")  # /change-id 静态路由
app.include_router(clubs_advanced.router, prefix="/api")    # /statistics 静态路由
app.include_router(classes.router, prefix="/api")
app.include_router(clubs.router, prefix="/api")
```

无论采用哪种结构，都要保证 `/change-id` 在 `/{class_id}` 之前、`/statistics` 在 `/{club_id}` 之前。

### 3.3 事务与调用边界

- 过程负责 `START TRANSACTION / COMMIT / ROLLBACK`。
- 后端使用 AUTOCOMMIT 连接；不能外包 SQLAlchemy `Session` 事务，不能在 CALL 后 `commit()`/`rollback()`。
- CALL 前 `SET @b_student_count = NULL`；只在 CALL 成功后在**同一连接**读取。
- 关闭/消费 CALL 返回结果集后再读 OUT。
- 不自动重试改号请求。
- 错误映射：
  - `B_OLD_CLASS_NOT_FOUND` → 404 `班级不存在`
  - `B_NEW_CLASS_EXISTS` / 1062 → 409 `新班号已存在`
  - `B_SAME_CLASS_ID` → 400 `新旧班号不能相同`
  - `B_INVALID_CLASS_ID` → 400 `班号不能为空且长度不能超过20`
  - 1213/1205 → 409 `操作冲突，请刷新后重试`（仅提示，不自动重试）
  - 1406 → 400 `输入内容过长`
  - 1318（旧版 2 参数过程）→ 500 `班号修改过程版本不匹配，请联系管理员`
  - 其他 → 500 `数据库操作失败，请稍后重试`
- 响应不包含 SQL、密码、连接地址或原始数据库异常。

### 3.4 必须同时解决的 06 冲突

C 的 `origin/develop` 中 `database/06_create_procedures.sql` 仍是：

- 2 参数 `sp_ChangeClassID(IN old, IN new)`，通过结果集返回人数；
- 包含 `sp_CheckDepartmentCount`；
- 通过脚本重建 `Student.ClassID` 外键为 `ON UPDATE CASCADE`。

B 分支的同一文件是：

- 3 参数 `sp_ChangeClassID(IN old, IN new, OUT student_count)`，过程负责事务；
- 不包含 C 的 `sp_CheckDepartmentCount`；
- FK 的 `CASCADE` 只通过 `database/tests/migrations/` 的测试迁移实现，公共 `02` 未改。

**合并公共数据库脚本前必须由 A/C 统一 06 版本**：保留 B 的 3 参数 OUT 过程，再由 C 追加 `sp_CheckDepartmentCount`；不能直接用 C 的 2 参数结果集版覆盖 B 的过程。否则 B 接口会出现 1318，或退回“过程不返回 OUT”的旧约定。公共表结构变更仍待 A/C 批准。

## 4. 接口示例

### GET /api/clubs/statistics

```json
{
  "code": 200,
  "message": "success",
  "data": [
    {"club_id": "K01", "club_name": "计算机学会", "student_count": 2},
    {"club_id": "K02", "club_name": "电子学会", "student_count": 1},
    {"club_id": "K03", "club_name": "摄影学会", "student_count": 0}
  ]
}
```

排序固定 `ORDER BY ClubID`；没有学生的学会保留且为 0；没有学会时 `data` 为 `[]`。前端不自行计算人数。

### POST /api/classes/change-id

请求：

```json
{"old_class_id": "C01", "new_class_id": "C01R"}
```

成功：

```json
{"code": 200, "message": "success", "data": {"student_count": 2}}
```

- 请求层 `str_strip_whitespace` 去掉首尾空格；数据库过程再 TRIM。
- 大小写比较由 `utf8mb4_0900_ai_ci` 决定；`C01` 与 `c01` 视为同一标识符。前端不能用简单的字符串比较替代数据库规则。
- 超长（>20）在 API 参数校验阶段返回 400；不会进入过程。
- 非空/空班都返回 200；空班 `student_count=0`。
- 并发/锁等待返回 409 冲突提示，不自动重试。

## 5. 实际测试与版本

- 28 项 pytest 通过；真实 uvicorn HTTP 冒烟通过。详见 `backend/tests/RUN_RECORD.md`、`backend/tests/logs/`。
- 以下版本为实际安装：Python 3.12.14、FastAPI 0.168.3、Uvicorn 0.58.0、SQLAlchemy 2.1.10、PyMySQL 1.2.4、cryptography 51.0.1、python-dotenv 1.2.4、pytest 9.2.0、httpx 0.29.0、Starlette 1.11.2、Pydantic 2.14.4、MySQL 8.0.46。

## 6. 结论边界

- **B 分支集成测试通过**：真实 C `app.main` 路由、B 服务、真实 MySQL 测试库；没有使用桩路由。
- **不是完整系统集成**：C 的公共 `main`/`develop` 未合并 B 改动；C 的 06 冲突未解决；C 的 `sp_CheckDepartmentCount` 未在本分支；Vue 页面和完整系统联调未完成。
- 公共表结构、业务库、A 的公共建表文件均未修改。
