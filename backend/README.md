# StudentMS 后端（FastAPI + SQLAlchemy + MySQL）

> **B 第三批集成说明（2026-12-20）**：本 README 来自 C 的远程 `origin/develop`（788159e）。B 分支的 `sp_ChangeClassID` 是第二批确定的 **3 参数（2 IN + 1 OUT）版本**；C 的远程 `database/06_create_procedures.sql` 目前还是 2 参数、结果集版本，两边的 06 尚未合并/统一。合并公共数据库脚本时必须协调，不能直接覆盖。B 的接口测试与运行命令见 `backend/tests/README.md`，集成差异见 `docs/B_third_batch_integration.md`。

本文档说明后端如何配置、启动和测试。**前端对接要求与接口文档见 `docs/API_Documentation.md`**（所有接口路径、字段、返回格式以该文档为准）。

## 1. 环境要求

| 软件 | 版本 | 说明 |
| ---- | ---- | ---- |
| Python | 3.10 及以上 | 开发时使用 3.13 |
| MySQL | 8.0.16 及以上 | 8.0.16 起 CHECK 约束才会真正执行 |

## 2. 准备数据库

1. 创建数据库（字符集 `utf8mb4`）：

```sql
CREATE DATABASE IF NOT EXISTS student_management DEFAULT CHARACTER SET utf8mb4;
```

2. 在 DBeaver 中选中 `student_management` 数据库，按顺序执行 `database/` 下的脚本：

```text
01_create_database.sql  →  02_create_tables.sql  →  03_insert_data.sql
→ 04_create_views.sql   →  05_create_triggers.sql →  06_create_procedures.sql
→ 07_create_cursor_procedures.sql
```

- `04_create_views.sql` 创建学会人数统计视图 `v_ClubStudentCount`；
- `05_create_triggers.sql` 创建学生新增 / 删除 / 转班的人数维护触发器；
- `06_create_procedures.sql` 创建存储过程 `sp_ChangeClassID`（3 参数：2 IN + 1 OUT）；
- `07_create_cursor_procedures.sql` 创建游标存储过程 `sp_CheckDepartmentCount`（系人数核验）；
  **两个过程文件都要执行**，否则「系人数核验」接口会报存储过程不存在；
- `Student.ClassID -> Class.ClassID` 的 `ON UPDATE CASCADE` 已直接写在 `02_create_tables.sql` 中；
- 可选：执行 `08_test.sql` 按注释中的“期望结果”验证视图、触发器、存储过程；
- 注意：`StudentCount` 由触发器维护。如果 `03_insert_data.sql` 在 `05_create_triggers.sql` 之前执行，数据脚本里的 `StudentCount` 必须与插入的学生数一致；该脚本末尾也会按实际数据统一重算一遍，因此两种顺序都可以。

## 3. 配置并启动后端

在 `backend/` 目录下：

```powershell
# 1) 复制环境变量模板并填写自己的数据库密码（.env 已被 .gitignore 忽略，不会提交）
Copy-Item .env.example .env
notepad .env

# 2) 创建并激活虚拟环境
python -m venv venv
.\venv\Scripts\Activate.ps1
# 若 PowerShell 提示禁止运行脚本，可在 cmd 中执行 venv\Scripts\activate.bat

# 3) 安装依赖
pip install -r requirements.txt

# 4) 启动（默认 8000 端口）
uvicorn app.main:app --reload
```

启动后：

- 接口文档（Swagger，可在线调试）：<http://127.0.0.1:8000/docs>
- 健康检查：<http://127.0.0.1:8000/api/health>

`.env` 内容：

```dotenv
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=你的数据库密码
DB_NAME=student_management
```

## 4. 目录结构

```text
backend/
├── requirements.txt          # Python 依赖
├── .env.example              # 环境变量模板（.env 不提交）
├── README.md
└── app/
    ├── main.py               # FastAPI 入口：CORS、异常处理、路由注册、/api/health
    ├── database.py           # 读取 .env、创建引擎 / 会话、get_db 依赖
    ├── response.py           # 统一响应 {code, message, data} 的辅助函数
    ├── exceptions.py         # 全局异常处理：HTTP / 参数校验 / MySQL 错误 → 统一 JSON
    ├── models/__init__.py    # 五张表的 ORM 映射（Department / Class / Student / Club / Student_Club）
    ├── schemas/              # Pydantic 请求/响应模型：student、department、class_info、club、common
    ├── services/             # 业务逻辑与数据库访问：student / department / class / club
    └── api/                  # 路由：students.py、classes.py、departments.py、clubs.py
```

## 5. 接口与约定（摘要）

- 所有接口统一 `/api` 前缀，统一返回 `{code, message, data}`：
  - 成功：HTTP 200，`{"code": 200, "message": "success", "data": ...}`；
  - 失败：HTTP 400 / 404 / 409 / 500，`{"code": 同一状态码, "message": "中文提示", "data": null}`。B 当前班号修改实现把旧班号不存在映射为 404、新班号冲突/并发死锁或锁等待映射为 409；公共 API 文档 v1.0 目前仍将旧班号不存在/新班号已存在列为 400，**该差异待 C 确认，B 未单方面改公共文档**。前端已兼容 400/404/409。
- 列表接口统一支持 `page`、`page_size`（1~1000，默认 10）、`keyword`，返回 `data: {total, items}`。
- 字段名统一小写加下划线（`student_id`、`dept_id`…），编号为字符串，人数类字段为数字。
- 完整接口清单、请求体、响应示例、错误提示见 `docs/API_Documentation.md`。

| 模块 | 接口 |
| ---- | ---- |
| 学生 | `GET/POST /api/students`，`GET/PUT/DELETE /api/students/{student_id}` |
| 班级 | `GET/POST /api/classes`，`GET/PUT/DELETE /api/classes/{class_id}`，`POST /api/classes/change-id` |
| 系 | `GET/POST /api/departments`，`GET/PUT/DELETE /api/departments/{dept_id}`，`POST /api/departments/check-count` |
| 学会 | `GET/POST /api/clubs`，`GET/PUT/DELETE /api/clubs/{club_id}`，`GET /api/clubs/statistics` |

## 6. 关键实现说明

1. **人数由数据库维护**：`Class.StudentCount`、`Department.StudentCount` 由 `05` 的触发器在新增 / 删除 / 转班时自动加减；后端代码中没有任何手动修改人数的逻辑。
2. **删除学生 / 学会**：`Student_Club` 外键没有级联删除，删除学生或学会时后端在同一事务中先删除对应入会记录，再删除主记录。
3. **修改班级所属系**：当班级里还有学生时禁止修改 `dept_id`（返回 400“该班级还有学生，不能修改所属系”），避免系人数失真。
4. **学会人数统计**：`GET /api/clubs/statistics` 直接查询视图 `v_ClubStudentCount`（`LEFT JOIN` + `COUNT(sc.StudentID)`，没有学生的学会显示 0）。
5. **班号修改**：`POST /api/classes/change-id` 使用 AUTOCOMMIT 连接调用 B 的 3 参数 `sp_ChangeClassID(IN 旧班号, IN 新班号, OUT 人数)`；过程自行负责事务，修改 `Class.ClassID` 后 `Student.ClassID` 由外键级联同步。B 接口服务清空 OUT、只在成功后于同一连接读取，并把过程错误映射为 400/404/409/500；不泄露原始 SQL，不自动重试。当前状态码差异见上一节，最终约定由 C 确认后同步公共文档。
6. **系人数核验**：`POST /api/departments/check-count` 调用游标存储过程 `sp_CheckDepartmentCount`，返回被修正的系列表（无差异时为空数组）。
7. **名称以字母开头**：请求体字段名全部与 `docs/API_Documentation.md` 一致，前端无需做字段转换。

## 7. 常见问题

| 现象 | 排查 |
| ---- | ---- |
| `1045 Access denied for user` | `backend/.env` 里的 `DB_USER` / `DB_PASSWORD` 不对 |
| `Can't connect to MySQL server`（2003） | MySQL 服务没启动，或 `DB_HOST` / `DB_PORT` 不对 |
| `cryptography` 相关报错 | 执行 `pip install -r requirements.txt`（PyMySQL 连接 MySQL 8 默认认证方式需要 `cryptography`） |
| 接口 500，提示存储过程不存在 | `database/06_create_procedures.sql` 没执行 |
| 新增 / 删除学生后人数不变 | `database/05_create_triggers.sql` 没执行，或没有先执行 `04/05/06` 就导入了数据 |
| 前端请求报 CORS | 确认后端已启动、前端地址是 `http://localhost:5173` / `127.0.0.1:5173`（或 5174），或在 Vite 中配置 `/api` 代理 |
| 中文乱码 | 数据库 / 表 / 连接字符集需要是 `utf8mb4`（连接串已带 `charset=utf8mb4`） |
