# B 成员开发计划（学生管理系统）

> 文档性质：仓库核查 + 实施规划；本版按第二批要求修订，并记录本批（视图 + 三个触发器）的交付状态。新增数据库文件和测试脚本只放在个人功能分支，不修改公共表结构，不推送或合并。
>
> 核验时间：2026-12-20 19:27（UTC+8）；第二批修订与执行检查：2026-12-20（UTC+8）
>
> 核验对象：`https://github.com/iswwala/StudentMS.git`
> - `main`：`56eb86096ec6e28bc04a510f198d55eb96b82d53`（下称 main 56eb860）
> - `develop`：`efa4f2e8e39b00561cba56a78f7719a64b0a5a6b`（下称 develop efa4f2e）
>
> 本机可用仓库：`E:\大学文件\StudentMS`。第一版核查时工作树为 main 56eb860；本批已在本地创建并切换到 `feature/b-db-objects`（基于 develop efa4f2e）；main/develop 未改动。后续已推送到个人 fork `Kaleido0303/StudentMS` 并创建草稿 PR #7（未合并）。
> 本机没有可用的 `git` 命令行，因此通过 Python 读取/克隆/操作仓库；**没有执行** `reset --hard`、`git clean` 或任何会删除用户文件的命令。
>
> **执行状态（2026-12-21 更新）**：MySQL Community Server 8.0.46 已安装并运行（`D:\MySQL\Server8.0`，数据目录 `D:\MySQL\data`，服务 `MySQL80`，端口 3306）。第一批 T01~T13、T20a、T21、T22 已通过；第二批 `sp_ChangeClassID` 与仅测试库的外键迁移已在 `studentms_b_test_20261220` 实际通过 T14~T19、T20b、T24a/b/c、T25 及并发/超长/OUT 场景。第三批 B 的两个 FastAPI 接口已在当前分支的 C 框架（远程 `origin/develop` 788159e）上通过 28 项接口测试和 live HTTP。第四批两个 Vue 页面已在独立测试入口通过构建和 21 个真实浏览器场景、数据库改号核验；**不是完整系统集成**：C 公共前端仍为空，公共分支未合并 B 改动。`CheckDepartment.vue` 的归属没有明确交接依据，当前标为“归属待明确”；B 本轮不接管。公共表结构未改；C 远程 `database/06_create_procedures.sql` 是 2 参数结果集版，与 B 的 3 参数 OUT 版冲突，合并前必须协调。详见 `database/tests/RUN_RECORD.md`、`backend/tests/RUN_RECORD.md`、`frontend/tests/b-pages/RUN_RECORD.md` 与 `docs/B_final_integration.md`；root 密码已由用户自行设置并验证无密码登录失败。

标记约定：
- **【已核验事实】**：直接来自仓库文件、Git 历史或 GitHub 元数据。
- **【推荐方案】**：B 的建议，需按分工确认后实施。
- **【待确认】**：需要 A/C 或小组确认的事项，规划中不写成已完成。

---

## 1. 当前仓库实际状态

### 1.1 远程与分支【已核验事实】

- 远程地址：`https://github.com/iswwala/StudentMS.git`，默认分支 `main`。
- 远程只有两个分支：`main`（56eb860）、`develop`（efa4f2e）；**没有** `feature/*` 分支，没有 tag，没有 Pull Request。
- 仓库元数据：创建时间 `2026-12-13T15:01:56Z`，最近推送 `2026-12-14T10:13:18Z`，大小约 137 KB，非 fork。
- main 比 develop 领先 1 个提交，develop 不领先 main：
  - `56eb860`（2026-12-14T10:09:38Z，作者 iswwala，提交信息“增加设计图表与协作文档”）。
- main 的提交历史（最近 3 条）：
  1. `56eb860` 增加设计图表与协作文档
  2. `efa4f2e` docs: update README
  3. `55095c7` chore: initialize project structure
- develop 的提交历史：`efa4f2e`、`55095c7`（没有 56eb860）。
- 56eb860 相对 develop 的差异（GitHub compare `develop...main`，ahead 1 / behind 0）：
  - 新增 `database/er/StudentMS.sql`（57 行）
  - 新增 `docs/databese-design/StudentMS.png`（80,182 字节）
  - 新增 `docs/学生管理系统_项目实施方案与协作规范.docx`（54,214 字节）
  - 修改 `docs/ER_Analysis.md`（从 0 字节变为 590 行）
  - 修改 `README.md`（增加 2 行：一行空行和“暂定的，可以根据自己任务需要修改。”）
  - 删除 5 个空占位文档：`docs/API_Documentation.md`、`docs/Database_Design.md`、`docs/Development_Guide.md`、`docs/Test_Report.md`、`docs/User_Manual.md`

### 1.2 本地工作树状态【已核验事实】

- 本地路径：`E:\大学文件\StudentMS`（本轮核查时新建）。
- 当前检出：`main`，HEAD 为 `56eb860`；本地 `develop` 分支指向 `efa4f2e`。
- 核查时 `dulwich status`：无 staged、无 unstaged、无 untracked（干净）。
- 第一版核查时只新增 `docs/B成员开发计划.md`（当时未加入 Git、未提交、未推送）；第二批已在该功能分支上提交数据库文件和测试脚本（见 10.3）。
- `E:\大学文件\StudentMS` 下的 `.git` 是真实 Git 元数据，可在安装 Git 后直接使用；本机目前没有 `git.exe`，建议后续安装 Git for Windows 以按 README 的 Git 流程操作。

### 1.3 文件盘点【已核验事实】

- **main**：共 46 个文件，其中 7 个非空、39 个为 0 字节。
  - 非空文件：
    - `.env.example`（97 B）
    - `.gitignore`（191 B）
    - `README.md`（22,145 B）
    - `database/er/StudentMS.sql`（2,395 B）
    - `docs/ER_Analysis.md`（33,199 B）
    - `docs/databese-design/StudentMS.png`（80,182 B）
    - `docs/学生管理系统_项目实施方案与协作规范.docx`（54,214 B）
  - 空文件：`database/01_create_database.sql` ~ `07_test.sql`、`database/README.md`；`backend/` 下全部文件（含 `app/main.py`、`app/database.py`、四个 api 文件、models/schemas/services、`requirements.txt`、`tests/__init__.py` 等）；`frontend/` 下全部文件（含 `package.json`、`vite.config.js`、`src/main.js`、`App.vue`、`router/index.js`、`api/index.js`、8 个 view 文件）；`tests/test_cases.md`、`tests/test_records.md`。
- **develop**：共 48 个文件，其中 3 个非空、45 个为 0 字节。
  - 非空只有：`.env.example`、`.gitignore`、`README.md`（22,092 B）。
  - develop 保留了 main 已删除的 5 个空文档，并且没有 `database/er/StudentMS.sql`、`docs/ER_Analysis.md` 内容、设计图和 docx。
- 仓库树中**没有** `AGENTS.md`；适用规范主要是 `README.md` 第 7 节（Agent 使用约束）和第 9 节（Git 协作规范），以及 docx 第 7 节。

**已核验的结论（与提供的已知检查结果一致）**：
1. main 56eb860 确实包含实际建表 SQL（`database/er/StudentMS.sql`）和设计资料。
2. develop efa4f2e 仍是较早骨架，设计资料没有同步过去。
3. 实际建表 SQL 确实在 `database/er/StudentMS.sql`。
4. 编号 SQL（01~07）、前后端主要文件和测试文件在 main 和 develop 中均为 0 字节空文件。
5. 当前**没有任何可运行的后端/前端入口**：`backend/app/main.py`、`frontend/src/main.js`、`frontend/package.json`、`backend/requirements.txt` 都是空的；不能假设 C 已完成，也不能假设项目可以启动。

### 1.4 第一版读取范围与当时未执行事项【已核验事实】

- 已读取/解析：
  - `README.md` 全文（749 行）
  - `.env.example`、`.gitignore`
  - `database/er/StudentMS.sql` 全文（57 行）
  - `database/` 下 01~07 和 README（全部为空文件）
  - `backend/`、`frontend/`、`tests/` 下全部文件（全部为空文件，按文件大小与 Git 树核对）
  - `docs/ER_Analysis.md` 全文（590 行）
  - `docs/databese-design/StudentMS.png`（已查看图像；1298×516）
  - `docs/学生管理系统_项目实施方案与协作规范.docx`（已用 python-docx 提取正文与表格，共 433 行文本/表格行）
- 第一版核查时**没有执行**：安装项目依赖、连接或修改任何 MySQL 业务库、启动 FastAPI 或 Vue、执行任何 SQL、运行任何测试程序。后续已安装 MySQL 8.0.46、创建独立测试库，实际执行第一批 T01~T13、T20a、T21、T22 以及第二批班号修改过程测试；结果见 `database/tests/RUN_RECORD.md`。

### 1.5 文件分类汇总【已核验事实 + 少量判断】

| 类别 | 文件/内容 | 说明 |
|---|---|---|
| 已实现（仅数据库设计脚本） | `database/er/StudentMS.sql` | 可执行的 5 张表建表 SQL、索引和 4 个外键；不包含建库、字符集、初始化数据 |
| 已实现（文档/设计资料，不是运行功能） | `README.md`、docx、PNG、`docs/ER_Analysis.md`、`.env.example`、`.gitignore` | 约定/设计资料，不能等同于后端或前端功能 |
| 部分实现（内容有缺陷） | `docs/ER_Analysis.md` | 含新旧两版；第一版与 SQL 对齐但末尾截断；第二版缺少宿舍区字段且对若干字段描述过时 |
| 空占位 | `database/01`~`07`、`database/README.md`、`backend/**`、`frontend/**`、`tests/**` | 全部 0 字节；文件存在≠可运行 |
| 文档约定（未实现） | README 第 5、8、10 节；docx 第 4、5、6、8、12 节 | 视图/触发器/存储过程名称与行为、API 路径、页面清单、分工、验收标准 |
| 需要交接 | A 的 01/02/03 建库建表与初始化数据、设计资料同步；C 的 FastAPI 公共框架、数据库连接、基础 CRUD、前端脚手架/布局/路由/Axios、游标存储过程及接口；D 的测试用例/记录 | 详见第 2 节 |

---

## 2. B 可以立即开始、需要交接、需要确认的工作

> 本节描述**下一轮开发**的工作安排；本轮只写规划，不编码。

### 2.1 B 可以立即开始【推荐方案】

不依赖 C 的前后端框架，先做数据库侧：

1. 在个人独立测试库（建议 `student_management_test`，不与业务库混用）用 main 的 `database/er/StudentMS.sql` 建表（只读引用，不修改该文件）。
2. 起草 `database/04_create_views.sql`（`v_ClubStudentCount`）。
3. 起草 `database/05_create_triggers.sql`（3 个学生触发器；第 4 个班级触发器待确认）。
4. 编写视图/触发器的 SQL 测试脚本，在测试库执行并记录。
5. 起草 `sp_ChangeClassID`（`database/06_create_procedures.sql` 的 B 部分）；在“空班改号”场景下可先验证参数检查和返回人数；非空班改号要等外键 `ON UPDATE CASCADE` 决策落地。
6. 准备 `clubs_advanced.py` / `classes_advanced.py` 的路由、服务、Schema 草稿（不依赖 C 的 `main.py` 也可以先用临时 FastAPI 测试应用验证）。
7. 准备两个 Vue 页面（`ClubStatistics.vue`、`ChangeClass.vue`）的 SFC 草稿，等 C 的前端脚手架交付后接入。

### 2.2 需要交接的内容

| 交接方 | 需要交付/说明 | 对 B 的影响 |
|---|---|---|
| A | `01_create_database.sql`、`02_create_tables.sql`、`03_insert_data.sql`；最终确定的字段/约束；把 main 的设计资料同步到 develop | B 的 SQL 测试需要建库、建表、初始化数据；初始化顺序必须和触发器配合 |
| A/C | 是否允许把 `Student.ClassID` 外键改为 `ON UPDATE CASCADE`（当前是默认 RESTRICT） | 不解决则非空班改号无法在不违反外键的前提下完成 |
| A | `docs/ER_Analysis.md` 去重并修正 `EnrollmentYear` 等字段说明；PNG 的 `EnrollmentYear` 是否补 NN；docx 的 YEAR 类型是否改为 INT | 影响 B 的测试预期和答辩口径，B 不改这些文件 |
| C | FastAPI 公共骨架：`app/main.py`、`app/database.py`、`models/schemas/services` 基础约定、`requirements.txt`（含 MySQL 驱动及测试依赖） | B 的接口要挂到 C 的 app 上；需要 C 暴露 `engine`/连接依赖 |
| C | 四个基础 CRUD 接口（特别是 `GET /api/classes` 返回班级及 `StudentCount`，供班号修改页选择旧班号） | 班号修改页的“有效班级选择”依赖该接口 |
| C | 路由集成：在 `main.py` **先** include B 的高级路由器，再 include 基础 CRUD 路由器 | 否则 `/api/clubs/statistics` 可能被 `/api/clubs/{id}` 抢先匹配 |
| C | 前端脚手架：`package.json`、`vite.config.js`、`main.js`、`App.vue`、`router/index.js`、`api/index.js`（导出 Axios 实例）、布局/导航 | B 的两个页面必须沿用整体风格；B 不另做公共布局 |
| C | 游标存储过程 `sp_CheckDepartmentCount` 及其接口（`POST /api/departments/check-count`） | 这是 C 的主责；B 不实现。若系人数核验页面归 C，B 只协助联调 |
| C/A | 学生/学会删除涉及 `Student_Club` 的处理约定 | 影响 B 的触发器测试与高级页演示数据 |
| C/A | `Student_Club` 加入/移除学会的 API/页面是否在本项目范围内（当前文档没有安排这项） | 当前只有初始化数据能产生学会关联；若需要页面维护，应明确负责人 |
| D | `tests/test_cases.md`、`tests/test_records.md` 的记录格式；Apifox 接口测试安排 | B 提供可执行 SQL 回归脚本，D 独立复核并记录 |

### 2.3 需要确认的事项【待确认】

**A. 当前必须确认（只阻塞相应对接，不阻塞本批视图和三个学生触发器）**

1. **MySQL 测试环境（已解决）**：已安装 MySQL 8.0.46（≥8.0.16），服务 `MySQL80` 运行中；已创建测试库 `studentms_b_test_20261220` 与专用账号 `b_test`；视图/三个触发器已实际测试通过。root 密码已由用户自行设置并验证无密码登录失败。
2. **测试基线来源**：main 的 `database/er/StudentMS.sql`（56eb860）目前没有进入 develop。B 以只读方式保存其测试用副本并记录来源提交；等 A 交付 `02_create_tables.sql` 后切换为公共脚本，不改本次测试逻辑。需 A 确认此临时方式。
3. **初始化顺序**：本批测试使用“先建表、再装触发器、再插入学生，人数列默认/0”的顺序；最终 `03_insert_data.sql` 是否按此顺序由 A 确认（详见 4.6 / 5.2）。

**B. 后续开发班号修改存储过程时必须确认（不阻塞本批）**

4. `Student.ClassID` 外键是否改为 `ON UPDATE CASCADE ON DELETE RESTRICT`（详见 5.3.2）。
5. 班号修改的事务归属：推荐存储过程负责；后端用 AUTOCOMMIT 调用（详见 5.3.3）。
6. 过程参数长度与超长输入策略：推荐 IN 参数放宽为 `VARCHAR(64)` 以上 + 过程体内 `CHAR_LENGTH` 拒绝，API 层先校验 ≤20（详见 5.3.4）。
7. `Class.DeptID` 是否允许修改；允许则是否增补 `trg_Class_UpdateDept`（本批不实现）。
8. 班号修改过程中 `ROW_COUNT()` 在 `ON UPDATE CASCADE`/Class 触发器下的口径需要在目标 MySQL 8.0 实测；修订方案不依赖它，改用“锁定旧行 + 当前读复核旧行消失/新行属性一致”（详见 5.3.3）。

**C. 后续接口/页面集成时确认（不阻塞本批）**

9. API 字段命名与返回包装：PascalCase + `{code,message,data}`；校验错误用 400 还是 422（详见第 6 节）。
10. 路由归属与顺序：B 使用独立高级路由器文件，由 C 在 `main.py` 中按“静态路径先于 `/{id}`”的顺序 include。
11. 删除有 `Student_Club` 关联的学生/学会：保留 DB RESTRICT，服务层事务先删关联（前端明确提示）还是返回 409。
12. `Student_Club` 是否需要最小维护接口/页面；当前分工未覆盖。
13. C 的公共框架交付：`database.py`/`engine`、路由集成、异常包装、前端脚手架/布局/路由/Axios、`GET /api/classes` 返回 `StudentCount`。
14. 系人数核验页面 `CheckDepartment.vue` 的主责：推荐随 C 的游标 SP+接口归 C，B 协助联调。
15. 两个 B 页面的路由路径/菜单名称；测试依赖（pytest/httpx/MySQL 驱动）如何加入。
16. 数据库名统一（`student_management` 与 `StudentManagementSystem`）、测试库命名；B 的代码只读环境变量。
17. 设计文档修订（`ER_Analysis.md` 去重、年份类型、唯一约束、宿舍区）；main 设计资料同步到 develop 的负责人和时间。
18. 测试记录格式与验收时间（与 D 确认）。

---

## 3. B 的开发依据核对

### 3.1 五张表的字段、类型、可空性、主外键、默认值和唯一约束

**依据**：`database/er/StudentMS.sql`（main）第 1~57 行；`docs/ER_Analysis.md` 第一版（与 SQL 基本一致）和 docx 第 3.2 节（实施初稿）。下表以 **SQL 为准**。

#### Department（系）

| 字段 | 类型 | 可空 | 默认值 | 键/约束 | 说明 |
|---|---|---|---|---|---|
| DeptID | VARCHAR(20) | 否 | 无 | PRIMARY KEY | 系编号 |
| DeptName | VARCHAR(100) | 否 | 无 | — | 系名称 |
| OfficeLocation | VARCHAR(200) | 是 | NULL | — | 系办公室地点 |
| StudentCount | INT | 否 | 0 | CHECK `StudentCount >= 0` | 系内学生总数（派生） |
| DormArea | VARCHAR(100) | 否 | 无 | — | 宿舍区（**没有默认值**，新增系必须提供） |

- 索引：`PRIMARY (DeptID)`。
- 外键：无。

#### Class（班级）

| 字段 | 类型 | 可空 | 默认值 | 键/约束 | 说明 |
|---|---|---|---|---|---|
| ClassID | VARCHAR(20) | 否 | 无 | PRIMARY KEY | 班号 |
| MajorName | VARCHAR(100) | 否 | 无 | — | 专业名称 |
| EnrollmentYear | INT | 否 | 无 | — | 入学年份（SQL 为 INT NOT NULL） |
| DeptID | VARCHAR(20) | 否 | 无 | FK → Department(DeptID)，默认 ON UPDATE/DELETE RESTRICT | 所属系 |
| StudentCount | INT | 否 | 0 | CHECK `StudentCount >= 0` | 班级人数（派生） |

- 索引：`PRIMARY (ClassID)`；`idx_class_dept (DeptID)`；唯一索引 `uk_class_dept_major_year (DeptID, MajorName, EnrollmentYear)`。
- 唯一约束含义：同系、同专业、同入学年份只能有一个班。

#### Student（学生）

| 字段 | 类型 | 可空 | 默认值 | 键/约束 | 说明 |
|---|---|---|---|---|---|
| StudentID | VARCHAR(20) | 否 | 无 | PRIMARY KEY | 学号 |
| StudentName | VARCHAR(50) | 否 | 无 | — | 姓名 |
| Age | INT | 是 | NULL | CHECK `Age IS NULL OR Age BETWEEN 0 AND 150` | 年龄 |
| ClassID | VARCHAR(20) | 否 | 无 | FK → Class(ClassID)，默认 ON UPDATE/DELETE RESTRICT | 所属班级 |
| DormAreaOverride | VARCHAR(100) | 是 | NULL | — | 特殊学生宿舍区；为空时继承系默认宿舍区 |

- 索引：`PRIMARY (StudentID)`；`idx_student_class (ClassID)`。
- 没有 `DeptID` 列；学生所属系通过 `Student.ClassID → Class.DeptID` 得到。

#### Club（学会）

| 字段 | 类型 | 可空 | 默认值 | 键/约束 | 说明 |
|---|---|---|---|---|---|
| ClubID | VARCHAR(20) | 否 | 无 | PRIMARY KEY | 学会编号 |
| ClubName | VARCHAR(100) | 否 | 无 | — | 学会名称 |
| EstablishYear | INT | 是 | NULL | — | 成立年份 |
| Location | VARCHAR(200) | 是 | NULL | — | 地点 |

- 索引：`PRIMARY (ClubID)`。
- 没有 `StudentCount` 列；学会人数必须由视图计算。

#### Student_Club（学生-学会关联）

| 字段 | 类型 | 可空 | 默认值 | 键/约束 | 说明 |
|---|---|---|---|---|---|
| StudentID | VARCHAR(20) | 否 | 无 | PK、FK → Student(StudentID)，默认 RESTRICT | 学号 |
| ClubID | VARCHAR(20) | 否 | 无 | PK、FK → Club(ClubID)，默认 RESTRICT | 学会编号 |
| JoinYear | INT | 否 | 无 | — | 入会年份 |

- 索引：`PRIMARY (StudentID, ClubID)`；`idx_student_club_club (ClubID)`。
- 联合主键保证同一学生不能重复加入同一学会。

#### 外键与删除/更新策略汇总（已核验）

| 外键 | 引用 | ON UPDATE / ON DELETE（SQL 未写，按 InnoDB 默认） |
|---|---|---|
| Class.DeptID | Department.DeptID | RESTRICT / RESTRICT |
| Student.ClassID | Class.ClassID | RESTRICT / RESTRICT |
| Student_Club.StudentID | Student.StudentID | RESTRICT / RESTRICT |
| Student_Club.ClubID | Club.ClubID | RESTRICT / RESTRICT |

**结论【已核验事实】**：
- 当前外键策略下，删除有学生的班级、删除有班级的系、删除有学会关联的学生或学会都会被拒绝；删除班级/系必须先清空下级数据。
- 当前外键策略下，**不能**用 `UPDATE Class SET ClassID = 新班号` 修改非空班的班号；`Student.ClassID` 的 `ON UPDATE` 是 RESTRICT。
- 所有外键都没有 `ON DELETE CASCADE`；这与 docx §3.4 第 6 条“删除策略应谨慎、不建议随意使用 CASCADE”的方向一致。

### 3.2 人数维护规则

**依据**：`docs/ER_Analysis.md` §9（第一版，行 239~268；第二版重复内容在行 533~562）；docx §4.2；README 第 4 节。

| 操作 | Class.StudentCount | Department.StudentCount |
|---|---|---|
| 新增学生 | 所属班级 +1 | 所属班级的系 +1 |
| 删除学生 | 所属班级 -1 | 所属班级的系 -1 |
| 同系转班（UPDATE Student.ClassID） | 原班级 -1，新班级 +1 | 不变 |
| 跨系转班（UPDATE Student.ClassID） | 原班级 -1，新班级 +1 | 原系 -1，新系 +1 |
| 修改姓名/年龄/宿舍区等普通属性（ClassID 不变） | 不变 | 不变 |
| 新增班级 | 新班为 0 | 不变 |
| 删除班级 | 只能删除空班（外键阻止删有学生的班） | 不变 |
| 修改班级的 DeptID | 不变（学生仍在同班） | **需要额外处理**：旧系 -N，新系 +N；当前没有定义触发器，详见 4.2 |
| 修改 Student_Club 关联 | 不变 | 不变 |

**规则要点**：
- 人数是派生数据，必须由 MySQL 触发器维护；后端不允许再手动加减，否则会重复计算。
- 普通属性修改必须不影响人数；触发器中要判断 `OLD.ClassID` 与 `NEW.ClassID` 是否真的变化。
- 跨系转班要同时更新两个系；同系转班时系人数不变。
- 班级/系的 `StudentCount` 有 `CHECK >= 0`（MySQL 8.0.16 及以上强制执行），触发器不应产生负数；若产生负数，语句会失败并回滚，起到保护作用。
- 初始化顺序必须明确，详见 4.6；否则可能出现“初始数据写了人数 + 触发器又加一遍”的错误。

### 3.3 Student_Club 的删除与引用规则

**依据**：SQL 第 36~41、55~57 行；`docs/ER_Analysis.md` §6；README/docx 未定义删除策略。

- `Student_Club` 的主键是 `(StudentID, ClubID)`；两个外键均为默认 RESTRICT。
- 删除 `Student` 或 `Club` 时，只要存在引用它的 `Student_Club` 行，数据库会报外键错误（MySQL 1451），删除失败。
- 删除 `Student_Club` 的关联行本身是允许的；它不影响 Class/Department 人数，只影响 `v_ClubStudentCount` 的统计结果。
- 文档没有规定 `Student_Club` 的增删接口或页面；README 的 API 清单只有四个实体的 CRUD，没有“加入/退出学会”。这是当前分工的一个缺口。

**【推荐方案】**
1. 保留数据库层的 RESTRICT，不擅自改成 ON DELETE CASCADE（符合 docx 的删除策略）。
2. 与 C 约定 `DELETE /api/students/{id}` 的行为：如果存在学会关联，在同一事务中先删除该学生的 `Student_Club` 行，再删除 `Student`；前端删除确认框必须明确提示“该学生有 N 条学会关联，会一并删除”。删除 `Student` 后，B 的 `trg_Student_Delete` 负责班级/系人数减 1；删除 `Student_Club` 不触发人数变化。
   - 备选：直接返回 409“该学生已加入学会，不能直接删除”。但当前没有会员管理接口，会导致学生无法删除，因此不推荐作为默认方案。
3. `DELETE /api/clubs/{id}` 同理：如果存在会员关联，要么在同一事务中先清理会员再删除学会，要么返回 409。两者由 C/D 按课程演示需要确定，但必须在 API 文档中写清楚。
4. `Student_Club` 是否需要页面维护：建议补一个最小接口（加入学会/退出学会）或明确“仅用初始化数据演示学会统计”。如果补，建议由 C 负责基础 CRUD 范围；B 只负责统计视图和页面。**需要 A/C 确认，B 不擅自接管。**

### 3.4 班号修改需要满足的约束

**依据**：SQL 第 10~17、36~41、51~57 行；docx §4.3；README 第 8 节 API 表。

这里的“班号修改”**是给同一个班改编号（rename）**，不是把学生转到另一个已存在的班（transfer）。两者的区别必须写进页面说明和接口文档：

- rename：原班号不存在了，新班号出现；该班的专业/入学年份/所属系/学生数不变；学生仍然属于“同一个班”，只是班号变了。
- transfer：学生从班 A 转到班 B；班 A、班 B 都存在；应通过 `UPDATE Student SET ClassID = ...` 完成，由 B 的学生转班触发器维护人数；**不能**用 `sp_ChangeClassID` 代替。

约束清单：
1. 旧班号必须存在；否则失败（建议 404）。
2. 新班号必须不存在；否则失败（建议 409），**不得合并到已有班级**。
3. 新班号不等于旧班号；否则失败（建议 400）。
4. 旧/新班号不能为 NULL、空串、纯空白；长度不超过 VARCHAR(20) 的 20 个字符；否则失败（建议 400）。
5. 新班号不得违反主键唯一性（即第 2 条）。
6. 必须同步修改所有引用旧班号的 `Student.ClassID`；否则外键会阻止旧班号被删除/修改。
7. `Class` 行的其他字段（MajorName、EnrollmentYear、DeptID、StudentCount）保持不变；`Student_Club` 以 StudentID 为外键，不受班号修改影响。
8. `Class.StudentCount`、`Department.StudentCount` 在改号前后不变（学生没有增减、没有换系）。
9. 返回“该班人数”：改号后该班实际学生数；空班返回 0。
10. 整个操作要么全部成功，要么回滚；失败后不能出现“部分学生已换班号、部分还在旧班号”的中间状态。
11. 不能通过 `SET FOREIGN_KEY_CHECKS=0`、删除外键、临时禁用触发器来实现；这些做法会掩盖问题，不符合项目约束。
12. 组合唯一约束 `(DeptID, MajorName, EnrollmentYear)` 与 ClassID 无关；单纯改号不会引入新的组合冲突（除非同时改其他字段，这不在本过程范围内）。
13. 并发下要保证：两个请求同时把同一个旧班号改成不同新班号时，只能有一个成功；把不同旧班号改成同一个新班号时，也只能有一个成功；失败方不能留下半成品。
14. 字符串比较遵循列的排序规则（MySQL 8 默认 `utf8mb4_0900_ai_ci`，通常大小写不敏感）；测试数据应避免依赖大小写区分班号。是否要求大小写敏感，需要 A 确认（不建议为此改表结构）。

**结论【已核验事实】**：在当前 `ON UPDATE RESTRICT` 外键下，**只有空班**可以执行 `UPDATE Class SET ClassID=...`；非空班无法在“不违反外键”的前提下完成改号。事务本身不能绕过外键，必须调整外键更新策略（见 4.3）或采用不合理的绕过手段（本项目禁止）。

### 3.5 API 路径、参数和返回结构（文档已有部分）

**依据**：README 第 8 节（行 349~369）；docx §5.2、§5.3。
- 统一前缀 `/api`；前端不得直接访问 MySQL。
- 文档已给出的路径：

| 功能 | 方法 | 路径 | B 相关 |
|---|---|---|---|
| 学生列表/详情/新增/修改/删除 | GET/POST/PUT/DELETE | `/api/students`、`/api/students/{id}` | 否（C 主责；B 依赖其触发效果） |
| 班级管理 | GET/POST/PUT/DELETE | `/api/classes`（具体 `{id}` 形式文档未展开） | 部分（班号修改页需要列表） |
| 系管理 | GET/POST/PUT/DELETE | `/api/departments` | 否 |
| 学会管理 | GET/POST/PUT/DELETE | `/api/clubs` | 部分（统计页需要学会名，但数据来自视图） |
| 学会人数统计 | GET | `/api/clubs/statistics` | **是（B 主责）** |
| 班号修改 | POST | `/api/classes/change-id` | **是（B 主责）** |
| 系人数核验 | POST | `/api/departments/check-count` | 否（C 主责） |

- 返回包装（docx §5.3）：

```json
// 成功
{ "code": 200, "message": "success", "data": {} }
// 失败
{ "code": 400, "message": "Invalid parameter", "data": null }
```

- 文档没有给出 `/api/clubs/statistics` 的字段名、`/api/classes/change-id` 的请求字段名、验证失败用 422 还是 400 等细节。B 在 6.1 提出草案，必须由 C 确认后再定。
- 触发器**不应有**手动执行接口；触发器的效果通过 C 的学生新增/修改/删除接口自然触发。B 不设计 `POST /api/.../trigger` 之类的接口。

### 3.6 B、C、D 在高级功能页面上的责任边界

**依据**：
- README §5 分工总览（行 257~274）：“高级功能页面”一行是 **B 主、C 协助、D 协作**；“前端整体架构”是 C 主；“游标存储过程”是 A 协助、B 协助、C 主、D 测试。
- README §5 B 的具体任务（行 173~200）只写到“参与高级功能页面的接口对接”，与总表“B 主”措辞不完全一致。
- docx §8.5 任务总览同样是“高级功能页面：B 主、C 协助、D 协作开发”；docx §8.2 B 的交付成果明确包含“高级功能页面及接口对接”；docx §8.3 C 的职责是游标 SP、基础 CRUD、前端脚手架、四个基本管理页面、主要接口对接，没有单独把系人数核验页面写给 C。
- 当前仓库骨架：`ClubStatistics.vue`、`ChangeClass.vue`、`CheckDepartment.vue` 三个文件都存在但为空。

**已核验事实**：两份文档的总表都写“高级功能页面 B 主责”；但 B 的详细任务用了“参与”，C 的详细任务没有提“高级功能页面”。存在措辞不一致，且系人数核验页（依赖 C 的游标 SP+接口）归属没有单独写明。

> **当前交接结论（2026-12-21 复核）**：`CheckDepartment.vue` 归属**待明确**。现有总表说高级功能页面 B 主责，B 的详细任务只写“参与”，C 的详细任务没有单列该页面，也没有看到单独把该页面交给 C 的交接依据。下面的划分只是推荐方案，需 A/C 共同确认；B 本轮不接管该页面、也不接管 C 的游标存储过程和接口。

**【推荐方案】**（需要 A/C 确认，并同步修正文档）：
| 页面/功能 | B | C | D |
|---|---|---|---|
| 学会人数统计页 `ClubStatistics.vue` | **主责**：页面 + 对接 `GET /api/clubs/statistics` | 协助：提供公共布局/路由/Axios 实例，接口规范 | 协作：测试、记录 |
| 班号修改页 `ChangeClass.vue` | **主责**：页面 + 对接 `POST /api/classes/change-id`，旧班级选择依赖 C 的班级列表 | 协助：班级列表接口、公共框架、联调 | 协作：测试、记录 |
| 系人数核验页 `CheckDepartment.vue` | 协助联调（不主写游标 SP/接口） | **主责**：游标存储过程 + `POST /api/departments/check-count` + 页面（如小组确认） | 协作：测试、记录 |
| 学会人数统计视图、学生触发器、`sp_ChangeClassID` | **主责** | 协助/评审 | 测试、验证 |
| 四个基础管理页面、系统公共布局/路由 | 协助，不接管 | **主责** | 协作 |

说明：
- 这样划分与用户本轮要求“B 做学会统计、班号修改；游标 SP 及接口由 C 主责，不把 C 的全部工作接过来”一致，同时明确“高级功能页面 B 主”的总表需要加一条例外：系人数核验页随其 SP+接口归 C。若小组决定按总表字面让 B 写系人数核验页，则 B 只写页面，不写游标 SP 和接口；该调整需要在下一轮开始前确认，避免 B 范围不清。
- B 不新增登录、权限、大屏等未要求功能。

---

## 4. 设计资料冲突与一致性清单

### 4.1 主要冲突与缺口

| 编号 | 主题 | 证据（路径/行号或章节） | 影响 | 推荐方案 | 需确认 |
|---|---|---|---|---|---|
| C-01 | `docs/ER_Analysis.md` 含新旧两版重复内容 | 文件行 1~297 为第一版，行 299~590 又从 `# 数据库字段说明（Data Dictionary）` 重新开始；第一版在行 296~297 截断于“避免遗漏原始需” | 两版对宿舍区、EnrollmentYear 的描述不同；答辩/开发容易引用错版本 | 以与 SQL 一致的第一版为准，删除第二版（行 299~590），补全截断句；同步检查行号引用 | A |
| C-02 | 宿舍区字段两版冲突 | 第一版：Department 有 `DormArea`（行 37）、Student 有 `DormAreaOverride`（行 108）；第二版 Department 表无 DormArea（行 329~334），Student 表无 DormAreaOverride（行 397~402），行 425、570 写“当前未设置对应字段 [待确认]” | 会误以为宿舍区不需要实现；与 SQL、PNG、docx 3.2 字段表冲突 | 以 SQL 为准：Department.DormArea NOT NULL + Student.DormAreaOverride NULL；在文档中解释“默认继承 + 特殊覆盖”的规范化处理；删除过时段落 | A |
| C-03 | `EnrollmentYear` 类型/可空性不一致 | SQL 第 13 行：`EnrollmentYear int NOT NULL`；PNG：`EnrollmentYear int`，无 NN 标记（按图例即可空）；第一版 ER 行 63：INT、允许 NULL=否、默认 NULL；第二版行 358：INT、允许 NULL=是；docx §3.2 字段表：`YEAR`；docx §3.4 第 5 条的唯一样式也未写 NOT NULL | 影响 C 的前端表单、B 的测试数据、答辩口径；MySQL YEAR 与 INT 的行为不同 | **保持 SQL 现状 `INT NOT NULL`**；PNG 补 NN；ER 第一版“默认 NULL”改为“无默认值/无”；docx 的 YEAR 改为 INT 并注明 NOT NULL。若小组坚持 YEAR，则 SQL/图片/文档/C 代码必须整体同步，不建议 | A/C |
| C-04 | 其他年份字段类型不一致 | SQL：`Club.EstablishYear int NULL`、`Student_Club.JoinYear int NOT NULL`；docx §3.2 两张表均写 `YEAR` | 与 C-03 同类；影响字段定义统一性 | 以 SQL 的 INT 为准，统一文档；YEAR 只作为业务语义展示 | A |
| C-05 | 班级唯一性约束口径不一致 | SQL 第 45 行：`UNIQUE (DeptID, MajorName, EnrollmentYear)`；第一版 ER 行 78~86 写三列组合；docx §3.4 第 5 条写“可通过 UNIQUE(MajorName, EnrollmentYear) 约束实现” | 若按 docx 建唯一约束，不同系同专业同年份会被错误限制；也与 ER 分析矛盾 | 按 SQL 的三列组合（同系内唯一）；修正 docx §3.4；B 的班号修改只改 ClassID，不会引入该组合冲突，但测试数据必须遵守 | A |
| C-06 | 班号修改的外键更新策略未定义 | SQL 第 53 行 `Student.ClassID` 外键为默认 RESTRICT；docx §4.3 第 4 步要求“修改班级主键及相关学生记录中的班号”，§3.4 第 7 条写“明确的级联更新策略，或在存储过程中通过事务完成”；但事务无法绕过 RESTRICT | 非空班改号无法完成；如果采取关闭外键检查或删外键，会违反项目规范并造成数据风险 | 把该唯一外键改为 `ON UPDATE CASCADE ON DELETE RESTRICT`（具体见 4.3），由 A 修改建表脚本；在存储过程中通过事务执行 `UPDATE Class SET ClassID=...`；不关闭外键、不删外键、不禁用触发器 | A/C |
| C-07 | 设计资料 main 未同步到 develop | main 有 SQL/PNG/docx/ER 全文；develop 的 `docs/ER_Analysis.md` 为 0 字节，且没有 `database/er/StudentMS.sql`、PNG、docx；compare 显示 develop 不含 56eb860 | B 从 develop 创建分支时拿不到设计依据，容易按旧文档开发；CI/PR 会看起来像 B 新增设计资料 | 在 B 开发前，由负责人（A 或项目负责人）把 main 56eb860 的设计资料同步到 develop（PR 或合并），并确认 develop 的 README 与 main 的口径一致 | A/负责人 |
| C-08 | 初始化顺序与触发器冲突 | README 第 10 节（行 679~693）的顺序是 01→02→03（插入数据）→04→05（触发器）→06→07；而触发器要在学生变化时维护人数 | 如果 03 写入了人数，之后触发器安装不会修复已有数据；如果 05 先装而 03 又写人数，则重复累加。初始人数可能错误 | 二选一：推荐 **01→02→04→05→06→03→07**，其中 03 不写 Class/Department 的 StudentCount（或写 0），学生插入由触发器累加；若保留编号顺序，则 03 必须写入正确人数，且之后不得在触发器已存在时重跑 03。并在 `database/README.md` 写明唯一顺序 | A |
| C-09 | API 字段级契约缺失 | README/docx 只给路径与包装；`/api/clubs/statistics` 的字段、`/api/classes/change-id` 的请求字段、错误状态码、地区分 400/422 未定义；`docs/API_Documentation.md` 在 main 被删除、develop 为空 | B/C 各自实现会产生字段名/状态码不一致；前端无法对接 | B 在 6.1 提交草案；由 C 确认并写入 API 文档；C 提供统一的 Axios 实例和错误处理器 | C |
| C-10 | 数据库名不一致 | 文档 ER 第 5 行及其它处写 `StudentManagementSystem`；`.env.example` 写 `DB_NAME=student_management`；docx §10.3 的示例也是 `student_management` | C 的连接配置、B 的测试库命名、演示脚本可能不一致 | 统一一个名字（建议小写 `student_management`，与 .env.example 一致；或由 A/C 定 `StudentManagementSystem`）；B 的代码只读环境变量，不硬编码数据库名 | A/C |
| C-11 | 高级功能页面分工措辞不一致 | README 行 257~274 / docx §8.5 总表“高级功能页面 B 主”；README 行 187~199 / docx §8.2 B 的详细任务用“参与”；docx §8.3 C 未单列系人数核验页；`CheckDepartment.vue` 存在但为空 | B 可能被要求写全部三个高级页，也可能只写两个；页面与 C 的游标 SP 接口衔接不清 | 按 3.6 推荐：B 主责学会统计页+班号修改页；系人数核验页随游标 SP+接口归 C，B 协助；同步修改文档总表/详细任务的措辞 | A/C |
| C-12 | `Student_Club` 没有维护接口/页面 | README 第 8 节 API 表只有四个实体 CRUD；docx §6.1 页面清单无会员管理；SQL 有 Student_Club 表和外键 | 系统无法通过页面让学生加入/退出学会；学会统计只能依赖初始化数据；删除学生/学会的关联处理没有接口依据 | 明确 Student_Club 的最小维护方式（建议 C 增加“加入学会/退出学会”接口或明确仅初始化数据）；保留数据库 RESTRICT；B 不实现会员 CRUD | A/C |
| C-13 | 前端实际骨架与文档目录约定不一致 | README/docx 目录有 `frontend/src/api/student.js`、`club.js` 等文件，以及 `components/layouts`；实际骨架只有 `frontend/src/api/index.js`（空）及 view 文件；`package.json`、`vite.config.js`、`App.vue`、`main.js` 全空 | B 不能按文档路径直接建文件，否则可能与 C 的脚手架冲突；Axios 实例位置不确定 | B 等 C 先交付脚手架后，按 C 的实际约定放置文件；B 需要 C 明确导出 Axios 实例（建议 `src/api/index.js`）和路由注册方式；本文的文件名只是建议 | C |
| C-14 | 工具/托管描述不一致（低优先级） | README 第 2 节写 E-R 图用 draw.io，PNG 实际由 dbdiagram.io 生成；docx §2.2/§10 写 Git + Gitee，实际仓库是 GitHub（README 第 9 节也用 GitHub） | 不影响功能，但答辩材料口径不一 | 统一文档描述；以实际 GitHub 仓库为准 | A |
| C-15 | 外键命名/CHECK 细节未在文档列出 | SQL 中外键没有显式 CONSTRAINT 名；docx/ER 提到四个外键和两个人数 CHECK；SQL 中 `Department.DormArea` NOT NULL 但无默认值 | C 的新增系接口若漏填 DormArea 会失败；外键名在迁移/错误信息中不稳定 | C 的系 CRUD 把 DormArea 设为必填；如需要可给外键命名，但属于表结构变更，需 A 确认；B 的代码不依赖外键名 | A/C |
| C-16 | 测试相关文件全空 | `tests/test_cases.md`、`tests/test_records.md` 均为 0 字节；`backend/tests/__init__.py` 为空 | 没有现成测试基线；用户要求的“测试充分”需从零建立 | B 提供 SQL 回归脚本；D 建立测试用例/记录格式；B 提供 API pytest（需 C 确认依赖）；见第 8 节 | D/C |

### 4.2 需要重点澄清的结论

1. **`EnrollmentYear`**：SQL 的 `INT NOT NULL` 与第一版 ER 基本一致；PNG 少了 NN，第二版 ER 写成可空，docx 写成 YEAR。**推荐以 SQL 为准**，不让 B 的测试围绕错误定义写。
2. **宿舍区**：SQL 和 PNG 都是“Department.DormArea（NOT NULL）+ Student.DormAreaOverride（NULL）”，第一版 ER 与 docx §3.2 的字段表也支持；第二版 ER 的“当前未设置对应字段”已过时。**推荐保留 SQL 的双字段设计**，用来解释“默认继承、特殊覆盖”。
3. **main/develop 同步**：目前 main 的设计资料没有进 develop。B 的开发分支应从 develop 建，但必须先有人把设计资料同步过去，否则 B 的 SQL 测试、页面字段会和仓库基线脱节。
4. **公共前后端**：目前全部为空，**不能默认 C 已完成**。B 的每个阶段都把 C 的交付列为依赖；在 C 交付前，B 只做数据库侧和可独立测试的草稿。

---

## 5. 技术方案（推荐方案，待确认后落地）

### 5.1 学会人数统计视图

**目标**：每个学会一行，包含没有成员的学会；空学会人数为 0，不能统计为 1。

**实际 SQL**（`database/04_create_views.sql`，已在测试库实际执行）：

```sql
CREATE OR REPLACE VIEW v_ClubStudentCount AS
SELECT
    c.ClubID,
    c.ClubName,
    COUNT(sc.StudentID) AS StudentCount
FROM Club AS c
LEFT JOIN Student_Club AS sc ON sc.ClubID = c.ClubID
GROUP BY c.ClubID, c.ClubName;
```

**为什么这样写**：
- 必须以 `Club` 为主表 `LEFT JOIN Student_Club`，才能保留没有成员的学会。
- 计数必须用 `COUNT(sc.StudentID)`（或 `COUNT(sc.ClubID)`），**不能用 `COUNT(*)`**；LEFT JOIN 没匹配时 `sc.StudentID` 为 NULL，`COUNT()` 不计 NULL，所以空学会为 0；`COUNT(*)` 会把空学会算成 1。
- 不需要再 join `Student`：`Student_Club` 的 `StudentID` 外键和联合主键已经保证每个（学生，学会）对唯一且有效。
- `GROUP BY c.ClubID, c.ClubName` 满足 MySQL 8 默认 `ONLY_FULL_GROUP_BY`。
- 视图提供 `ClubID`、`ClubName`、`StudentCount` 三列；接口按 `ClubID` 排序，便于页面稳定展示和测试。

**注意**：视图不缓存数据；成员变化后自动反映。前端不得自己再算一遍人数；后端直接查询该视图，不做“从 Student_Club 临时 count”的替代实现。

**验证点**：空学会（K03）行存在且为 0；单人/多人学会正确；删除全部成员后仍显示 0；增加/删除成员后自动变化。

### 5.2 人数维护触发器

**对象**（沿用 README 命名）：`trg_Student_Insert`、`trg_Student_Delete`、`trg_Student_Update`，均为 `AFTER` 触发器，逐行维护；同一个事务内与学生的 DML 原子执行。

**实际 SQL**（`database/05_create_triggers.sql`，已在测试库实际执行）：

```sql
DELIMITER $$

DROP TRIGGER IF EXISTS trg_Student_Insert$$
CREATE TRIGGER trg_Student_Insert
AFTER INSERT ON Student
FOR EACH ROW
BEGIN
    DECLARE v_DeptID VARCHAR(20);

    SELECT DeptID INTO v_DeptID
    FROM Class
    WHERE ClassID = NEW.ClassID;

    UPDATE Class
    SET StudentCount = StudentCount + 1
    WHERE ClassID = NEW.ClassID;

    UPDATE Department
    SET StudentCount = StudentCount + 1
    WHERE DeptID = v_DeptID;
END$$

DROP TRIGGER IF EXISTS trg_Student_Delete$$
CREATE TRIGGER trg_Student_Delete
AFTER DELETE ON Student
FOR EACH ROW
BEGIN
    DECLARE v_DeptID VARCHAR(20);

    SELECT DeptID INTO v_DeptID
    FROM Class
    WHERE ClassID = OLD.ClassID;

    UPDATE Class
    SET StudentCount = StudentCount - 1
    WHERE ClassID = OLD.ClassID;

    UPDATE Department
    SET StudentCount = StudentCount - 1
    WHERE DeptID = v_DeptID;
END$$

DROP TRIGGER IF EXISTS trg_Student_Update$$
CREATE TRIGGER trg_Student_Update
AFTER UPDATE ON Student
FOR EACH ROW
BEGIN
    DECLARE v_OldDeptID VARCHAR(20);
    DECLARE v_NewDeptID VARCHAR(20);

    IF NOT (OLD.ClassID <=> NEW.ClassID) THEN
        SELECT DeptID INTO v_OldDeptID
        FROM Class
        WHERE ClassID = OLD.ClassID;

        SELECT DeptID INTO v_NewDeptID
        FROM Class
        WHERE ClassID = NEW.ClassID;

        UPDATE Class
        SET StudentCount = StudentCount - 1
        WHERE ClassID = OLD.ClassID;

        UPDATE Class
        SET StudentCount = StudentCount + 1
        WHERE ClassID = NEW.ClassID;

        IF NOT (v_OldDeptID <=> v_NewDeptID) THEN
            UPDATE Department
            SET StudentCount = StudentCount - 1
            WHERE DeptID = v_OldDeptID;

            UPDATE Department
            SET StudentCount = StudentCount + 1
            WHERE DeptID = v_NewDeptID;
        END IF;
    END IF;
END$$

DELIMITER ;
```

**要点说明**：
- 触发器只维护派生列；UPDATE 中用 `<=>` 判断 ClassID 是否变化，修改姓名/年龄/宿舍区时不会动人数；`ClassID` 相同（包括显式更新为同值）时也不动人数。
- 用 `UPDATE ... SET StudentCount = StudentCount ± 1` 这种原子写法，避免“先读再写”被并发覆盖；不要用 `SET @x=...` 再由应用回写。
- 新增/删除因外键无效、主键重复、`Student_Club` 外键阻止删除等原因失败时，语句不会成功执行，AFTER 触发器不会执行，人数保持不变；测试中要专门验证。
- `CHECK (StudentCount >= 0)` 在 MySQL 8.0.16+ 生效；如果触发器推导出现负数，语句失败并回滚，不会留下负人数。当前开发环境需用 `SELECT VERSION()` 确认版本。
- 触发器与 SQLAlchemy/Python 无关；后端不重复加减人数；C 的学生 CRUD 也不得手动调整 `StudentCount`。
- 不要为任何触发器设计单独 API/手动执行按钮。

**可选第 4 个触发器（待确认）**：如果允许在班级管理中修改 `Class.DeptID`，需要同步调整两个系的人数。否则 C 的班级更新接口必须禁止修改 `DeptID`。若小组确认支持，推荐增加：

```sql
DELIMITER $$
DROP TRIGGER IF EXISTS trg_Class_UpdateDept$$
CREATE TRIGGER trg_Class_UpdateDept
AFTER UPDATE ON Class
FOR EACH ROW
BEGIN
    IF NOT (OLD.DeptID <=> NEW.DeptID) THEN
        IF OLD.StudentCount <> 0 THEN
            UPDATE Department
            SET StudentCount = StudentCount - OLD.StudentCount
            WHERE DeptID = OLD.DeptID;

            UPDATE Department
            SET StudentCount = StudentCount + OLD.StudentCount
            WHERE DeptID = NEW.DeptID;
        END IF;
    END IF;
END$$
DELIMITER ;
```

- 说明：这里使用 `OLD.StudentCount`（由学生触发器维护的班级人数），因为改号（ClassID 变化）时学生仍由外键级联移动，不应重复计数；只关心 `DeptID` 变化。该触发器是 B 主责范围之外的一处增补，需 A/C 确认；如果不同意增补，则 C 的班级编辑接口必须把 `DeptID` 设为不可修改，并在文档中写明。
- 班级改系时若违反 `(DeptID, MajorName, EnrollmentYear)` 唯一约束，整条 UPDATE 失败，触发器不执行，人数不变。

**初始化数据与触发器安装顺序（推荐，需 A 确认）**：
- 推荐执行顺序：`01_create_database → 02_create_tables → 04_create_views → 05_create_triggers → 06_create_procedures → 03_insert_data → 07_test`。
- `03_insert_data.sql` 中 `Class.StudentCount`、`Department.StudentCount` 不要写具体人数（或写 0），让插入学生时由触发器累加；否则会重复计数。
- 如果小组坚持按编号 01→02→03→04→05→06→07 执行，则 03 必须写入正确人数，并且 05 安装后**不得**在已有数据上再次重跑 03；无论采用哪种，都要在 `database/README.md` 写清楚，并在初始化后执行一致性查询（第 8.1 节 V1/V2）确认无差异。
- 如果中途重装触发器：DDL 不会自动重算已有数据；只影响之后的变化。已有数据的人数应在安装触发器前正确，或另行一次性修正（不在 B 的触发器职责内；可由 C 的系人数核验过程处理系人数，班级人数需单独核对）。

### 5.3 班号修改存储过程与可行方案

#### 5.3.1 方案对比

| 方案 | 做法 | 可行性 | 结论 |
|---|---|---|---|
| A. 修改外键为 ON UPDATE CASCADE，过程只改 Class 主键 | `ALTER TABLE` 调整 `Student.ClassID` 外键；过程执行 `UPDATE Class SET ClassID=新 WHERE ClassID=旧`，由 InnoDB 级联更新 Student.ClassID | 非空班、空班均可；一条 UPDATE 原子；不需要关闭外键检查；不删除外键 | **推荐**，但属于表结构变更，需 A/C 确认 |
| B. 关闭 FOREIGN_KEY_CHECKS/删除外键/禁用触发器 | 先关约束，改主键，再改学生，再恢复 | 违反 README §7、docx §7.1 的禁止项；并发风险大；可能产生孤儿数据 | **禁止** |
| C. 先插入新班级行，再改学生，再删旧班级 | 新建 Class 行（复制属性）→ 改学生 → 删旧 Class | 新行与原行有相同的 `(DeptID, MajorName, EnrollmentYear)`，会被 `uk_class_dept_major_year` 唯一约束拒绝；删除旧行又会被外键阻止；顺序无解 | **不可行**（除非临时改专业/年份等属性，属于掩盖问题，不采用） |
| D. 先删除旧班级再插新班级 | 删除旧班 → 插新班 → 改学生 | 非空班删除会被 Student 外键阻止；空班可，但属于“删除再新建”，丢失对象语义，且不满足“同一班改号” | **不推荐** |
| E. 先改学生 ClassID 到新班号，再改 Class | 学生先指向新班号，但新班级尚不存在 → 外键失败；先建新班 → 唯一约束冲突 | 顺序无解 | **不可行** |

**结论【已核验事实】**：方案 C/E 在当前组合唯一约束 + 外键下走不通；方案 B 违规；在当前表结构下，非空班改号**没有**既不改约束又能通过的合法路径。因此要么按方案 A 调整外键更新策略，要么把“班号修改”限制为空班（不满足课程要求）。**推荐方案 A**。

#### 5.3.2 方案 A 的具体变更与影响（待 A/C 确认）

- 变更对象：`Student.ClassID` 外键（SQL 第 53 行）：
  - 现在：`ALTER TABLE Student ADD FOREIGN KEY (ClassID) REFERENCES Class (ClassID);`（默认 RESTRICT/RESTRICT）
  - 建议：`... REFERENCES Class (ClassID) ON UPDATE CASCADE ON DELETE RESTRICT;`
- 需要同步的文件（均属 A 的建表文件，B 不擅自修改）：
  - `database/er/StudentMS.sql` 第 53 行
  - 待 A 编写的 `database/02_create_tables.sql`
- 影响：
  1. 只有 `Class.ClassID` 被更新时，InnoDB 会自动把 `Student.ClassID` 从旧班号改为新班号；`Student_Club` 引用的是 `StudentID`，不受影响。
  2. `ON DELETE` 保持 RESTRICT：有学生的班级仍不能删除；删除行为不变。
  3. MySQL 的级联外键动作**不会激活触发器**（需在 MySQL 8.0 实测确认，见测试 T14）；因此改号时 `trg_Student_Update` 不会把这次“班号变化”误当成学生转班，班级/系人数保持不变——这正是改号需要的效果。如果测试发现当前 MySQL 版本会触发，则必须重新评估触发器条件，不能直接上线。
  4. 任何直接执行 `UPDATE Class SET ClassID=...` 的调用都会级联改学生；应约定只有 `sp_ChangeClassID` 用于改班号，避免普通班级编辑接口直接改主键（C 的班级更新接口不应修改 ClassID）。这属于约定/权限层面，数据库不会区分调用者。
  5. 该变更只调整外键更新策略，不改表名、字段名、数据类型、唯一约束或人数维护规则；但仍属于公共表结构变更，必须 A/C 确认并同步文档。
  6. 如果 A 不同意改外键：B 的 `sp_ChangeClassID` 只能对空班成功；非空班改号功能无法交付，需要小组重新决策。不能绕过。

#### 5.3.3 存储过程方案（第二轮已实测；以 `06_create_procedures.sql` 为准）

> **第二轮实测更新**：为与学生触发器 `Student -> Class` 的加锁顺序一致，最终实现采用**先锁旧班学生行、再锁 Class 行**；否则与并发删除/转班会产生死锁。实际实现以 `database/06_create_procedures.sql` 为准，并已在独立测试库通过 T14~T19、T20b、T24a/b/c、T25 及并发测试。

**语义**：输入旧班号、新班号；把**同一个班**的 ClassID 改为新班号；学生随外键级联保持归属；不改变班级其他属性，不改变学生总数，不改变学会关联；返回改号后该班实际学生人数。空班返回 0。

**对上一版草案的修正（重要）**：

1. **普通 `SELECT` 后再 `UPDATE` 不能直接保证并发正确**。在默认 REPEATABLE READ 下，普通 SELECT 是快照读，不持有行锁；两个事务可能都看到“旧班号存在、新班号不存在”，随后都执行 UPDATE。上一版依赖这种先查后改的写法，不能作为并发正确性的依据。
2. **“新班号存在”不能代替“本次 UPDATE 确实修改成功”**。新班号可能存在是因为另一个事务刚创建了同名班，也可能旧班号根本不存在；后置查询到新班号存在并不能证明本次操作成功了。成功判据应是：事务中已锁定旧行；`UPDATE` 无错误；再用当前读复核旧班号已消失、新班号存在且其属性与旧行一致。不能只查新班号是否存在，也不能把 `ROW_COUNT()` 当作唯一判据（`ON UPDATE CASCADE`/Class 触发器会影响受影响行数的口径，需实测）。
3. **先做一致读会建立快照，影响后续人数读取**。如果先做普通 SELECT 做前置检查，再更新，再普通 SELECT 数人数，在 REPEATABLE READ 下可能读到旧快照。人数核验应放在取得班级行锁之后，并采用一致读/锁定读的明确顺序；测试要记录隔离级别。
4. **并发测试必须补齐三种场景**：同一旧班号改成不同新班号、同一旧班号改成同一新班号、不同旧班号改成同一新班号；分别验证成功方和失败方的数据状态（见 T24a/T24b/T24c）。

**修订后的设计要点（推荐）**：

- **输入校验先于事务**：先 trim、判空、判长度（≤20）、判旧新相同；超长问题的专门分析见 5.3.4。参数类型放宽（草案用 `VARCHAR(64)`），避免 `VARCHAR(20)` 参数在进入过程体前就截断/报错而绕过过程内校验。
- **先锁旧班行**：`SELECT ClassID FROM Class WHERE ClassID = 旧班号 FOR UPDATE`。这是当前读并取得排他行锁；若没有旧班行则返回“旧班号不存在”。这一步让同一旧班号的并发改号串行化。
- **不预锁新班号**：不在 UPDATE 之前用普通 SELECT 判定新班号不存在；新班号是否冲突由 `UPDATE Class` 的主键唯一约束（1062）作为权威判据。这样避免“先查后改”的竞态，也避免为新班号做不必要的间隙锁。
- **UPDATE 及成功判据**：在事务中执行 `UPDATE Class SET ClassID=新 WHERE ClassID=旧`。
  - 旧行已被本事务锁定且存在，UPDATE 无错误 ⇒ 本事务把旧行改成了新行；若新班号冲突，会报 1062 并回滚。
  - 更新后用当前读复核：旧班号不存在；新班号存在；新行的 `DeptID`、`MajorName`、`EnrollmentYear`、`StudentCount` 与旧行一致。不要只用“新班号存在”判断成功。
  - `ROW_COUNT()` 在 `ON UPDATE CASCADE` 或 Class 触发器存在时的口径需要在目标 MySQL 8.0 实测；本方案不把它作为唯一判据，只可作为诊断信息。
  - 若报 1062（主键重复）：新班号已存在，回滚并返回 409。
  - 若报 1451/1452：外键未按方案 A 调整为 `ON UPDATE CASCADE` 或存在其他约束问题；回滚，按配置错误处理。
- **人数核验**：
  - 旧班行锁取得后，再读取旧班学生数（一致读；锁定旧班行后，引用该班的 INSERT/转班等外键操作会被串行化）。
  - UPDATE 成功后再读取新班实际 `COUNT(*)`；与旧班人数比较，作为“没有意外丢失/多出学生”的断言。
  - 返回实际 `COUNT(*)`；不修改 `Class.StudentCount`（它由学生触发器维护）。
  - 在测试中同时运行 V1/V2，核对 `Class.StudentCount`、`Department.StudentCount` 与实际学生数一致；过程不自动修复错误人数（避免用修复过程掩盖触发器测试失败）。
- **隔离级别**：测试时记录 `@@transaction_isolation`（默认 `REPEATABLE-READ`）。上述锁定读/UPDATE 属于当前读；一致读人数统计在取得锁之后进行。READ COMMITTED 下同样成立；READ UNCOMMITTED 不作为测试/生产假设。不要通过修改全局隔离级别掩盖并发问题。
- **并发学生变更的边界**：锁定旧班行会阻止引用旧班的 FK 检查，但不能仅凭这一点声称“学生转出本班”的并发操作也一定被串行化。若要求返回人数与并发学生转班严格一致，可在计数前对旧班学生行做锁定读（`SELECT ... FOR UPDATE`，其聚合/锁定行为需在目标 MySQL 8.0 实测），或明确返回的是操作瞬间人数并记录隔离级别。本轮必测并发是班级改号三场景；并发学生变更作为后续扩展测试，不冒充已验证。
- **并发预期**：
  - 同一旧班号 → 不同新班号：两个事务都尝试锁旧行；先到者成功并提交；后到者在旧行上等待后发现旧行不存在（当前读），返回 404（或 UPDATE 0 行后失败）。
  - 同一旧班号 → 同一新班号：先到者成功；后到者同样因旧班号不存在而失败（404），不会重复执行。
  - 不同旧班号 → 同一新班号：两个事务各自锁自己的旧行，分别 UPDATE；一个成功，另一个因主键 1062 失败并回滚（409）；不得留下两个班合并或半成品。
  - 死锁/锁等待（1213/1205）由 InnoDB 回滚败方；API 映射 409，明确提示“操作冲突，请刷新后重试”，**不自动重试**（避免重复提交）。
- **事务归属**：**推荐由存储过程负责事务**（`START TRANSACTION` / `COMMIT`，`EXIT HANDLER` 中 `ROLLBACK; RESIGNAL`），与 docx §4.3 “对整个操作使用事务；发生异常时回滚”一致。FastAPI 必须用 AUTOCOMMIT 连接调用，不能再把 `CALL` 包在 SQLAlchemy 的显式事务里，否则过程里的 `START TRANSACTION` 会隐式提交外层事务。若 C 坚持由后端管理事务，则过程内部去掉 START/COMMIT，由后端事务包裹；两种方式不能混用，且直接 CALL 的原子性说明要同步修改。此项在实现存储过程前必须确认。
- **参数与超长输入**：见 5.3.4。结论是：API 层必须先用 ≤20 的规则拦住超长输入；过程 IN 参数放宽后，在过程体内再用 `CHAR_LENGTH(TRIM(...)) > 20` 拒绝。不能把“过程体里写了检查”当成一定能执行到。

**修订后的过程草案（仍未在 MySQL 上执行；不在本批交付范围内）**：

```sql
DROP PROCEDURE IF EXISTS sp_ChangeClassID;
DELIMITER $$

CREATE PROCEDURE sp_ChangeClassID(
    IN p_OldClassID VARCHAR(64),
    IN p_NewClassID VARCHAR(64),
    OUT p_StudentCount INT
)
BEGIN
    DECLARE v_OldRow VARCHAR(64) DEFAULT NULL;
    DECLARE v_NotFound TINYINT DEFAULT 0;
    DECLARE v_BeforeCount INT DEFAULT 0;
    DECLARE v_AfterCount INT DEFAULT 0;
    DECLARE v_OldDeptID VARCHAR(20);
    DECLARE v_OldMajor VARCHAR(100);
    DECLARE v_OldYear INT;
    DECLARE v_OldClassCount INT;
    DECLARE v_NewMatch INT DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_NotFound = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_StudentCount = NULL;
    SET p_OldClassID = TRIM(p_OldClassID);
    SET p_NewClassID = TRIM(p_NewClassID);

    IF p_OldClassID IS NULL OR p_OldClassID = ''
       OR p_NewClassID IS NULL OR p_NewClassID = ''
       OR CHAR_LENGTH(p_OldClassID) > 20
       OR CHAR_LENGTH(p_NewClassID) > 20 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_INVALID_CLASS_ID';
    END IF;

    IF p_OldClassID = p_NewClassID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_SAME_CLASS_ID';
    END IF;

    START TRANSACTION;

    -- 1) 锁定旧班行（当前读），并保存旧行属性
    SET v_NotFound = 0;
    SELECT ClassID, DeptID, MajorName, EnrollmentYear, StudentCount
      INTO v_OldRow, v_OldDeptID, v_OldMajor, v_OldYear, v_OldClassCount
    FROM Class
    WHERE ClassID = p_OldClassID
    FOR UPDATE;

    IF v_NotFound = 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_OLD_CLASS_NOT_FOUND';
    END IF;

    -- 2) 取人数快照（在锁定旧班之后，避免提前建立旧快照）
    SELECT COUNT(*) INTO v_BeforeCount
    FROM Student
    WHERE ClassID = p_OldClassID;

    -- 3) 唯一的权威修改；新班号冲突由主键 1062 暴露
    UPDATE Class
    SET ClassID = p_NewClassID
    WHERE ClassID = p_OldClassID;

    -- 4) 用当前读确认旧行已经消失（旧行曾被本事务加锁，不能被其他事务悄悄删除）
    SET v_NotFound = 0;
    SELECT ClassID INTO v_OldRow
    FROM Class
    WHERE ClassID = p_OldClassID
    FOR UPDATE;

    IF v_NotFound = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_UPDATE_NOT_APPLIED';
    END IF;

    -- 5) 复核新行存在且属性与旧行一致（不只是“新班号存在”）
    SELECT COUNT(*) INTO v_NewMatch
    FROM Class
    WHERE ClassID = p_NewClassID
      AND DeptID = v_OldDeptID
      AND MajorName = v_OldMajor
      AND EnrollmentYear = v_OldYear
      AND StudentCount = v_OldClassCount;

    IF v_NewMatch <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_RENAME_VERIFY_FAILED';
    END IF;

    -- 6) 人数核验（返回实际人数；不依赖“新班号存在”证明成功）
    SELECT COUNT(*) INTO v_AfterCount
    FROM Student
    WHERE ClassID = p_NewClassID;

    IF v_AfterCount <> v_BeforeCount THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'B_RENAME_COUNT_MISMATCH';
    END IF;

    SET p_StudentCount = v_AfterCount;
    COMMIT;
END$$

DELIMITER ;
```

**说明**：

- 成功判据是“锁定旧行成功 + UPDATE 无错误 + 当前读复核旧行消失 + 新行属性与旧行一致”，不是“新班号存在”，也不以 `ROW_COUNT()` 为唯一判据。`ROW_COUNT()` 在 `ON UPDATE CASCADE`/Class 触发器下的口径需实测，最多作为诊断信息。
- 失败时按以下错误处理：`B_UPDATE_NOT_APPLIED`（旧行未被更新，500/回滚）、`B_RENAME_VERIFY_FAILED`（新行属性不一致，500/回滚）、`B_RENAME_COUNT_MISMATCH`（人数不一致，500/回滚）；这些都属于“本过程未按预期完成”，不能当作成功。
- 新班号冲突时，MySQL 1062 由通用 SQLEXCEPTION handler 回滚后 `RESIGNAL`；API 按其 MySQL 错误码映射 409（如果后续想在过程内改成 `B_NEW_CLASS_EXISTS`，需用专门 handler 并在 MySQL 上验证 handler 优先级）。
- 空班：`v_BeforeCount=0`、UPDATE 成功、`v_AfterCount=0`，返回 0。
- 非空班：必须已存在 `Student.ClassID → Class.ClassID` 的 `ON UPDATE CASCADE`；级联不触发学生触发器（需在 MySQL 8.0 实测），人数不变。
- 本过程不修改 `ClassID` 以外字段，不修改 `Student_Club`，不关闭外键检查、不删外键、不禁用触发器。
- 本过程不用于“把学生转到另一个已有班级”；转班用 `UPDATE Student SET ClassID=...`，由触发器维护人数。

#### 5.3.4 参数超长输入校验（修订）

**问题**：上一版把过程参数声明为 `VARCHAR(20)`，并在过程体内写 `CHAR_LENGTH(...) > 20`。但如果直接 CALL 传入 21 个以上字符，MySQL 可能在参数绑定阶段就报错（严格模式，通常 1406）或截断到 20 个字符（非严格模式，带 warning），过程体里的检查可能根本不会执行，甚至把截断后的 20 字符值当成合法班号。因此不能假设超长值一定进入过程体。

**可靠方案**：

1. **API 层先校验**：请求模型/服务层对 `OldClassID`、`NewClassID` 做 trim、判空、`max_length=20` 校验；超长直接返回 400（或 C 统一的 422），**不调用存储过程**。前端 `maxlength=20` 只是体验优化，不能替代后端校验。
2. **过程 IN 参数放宽**：把 `p_OldClassID`、`p_NewClassID` 声明为 `VARCHAR(64)` 或更宽（例如 255），使 21~64 字符这类超长值能进入过程体，再由过程体内的 `CHAR_LENGTH(TRIM(...)) > 20` 拒绝并 `SIGNAL B_INVALID_CLASS_ID`。
3. **超过参数宽度的输入**：在严格模式下 MySQL 可能在进入过程体前就报 1406；在非严格模式下可能截断到参数宽度（仍大于 20），随后过程体检查仍会拒绝。两种情况都不会被当成合法班号接受；区别只是错误来源/错误码不同。
4. **直接 CALL 与 API 调用的错误表现要分别记录**（MySQL 8.0.46 已实测直接 CALL；第三批已实测 API）：

| 输入方式 | 当前环境 | 严格 sql_mode（实际） | 非严格 sql_mode |
|---|---|---|---|
| API 提交 21 字符 | **已实测** | HTTP 400，`code=400`，参数校验拒绝，不调用过程；数据库不变 | 未实测；当前 API 先拒绝，不进入数据库 |
| 直接 CALL，过程参数原为 VARCHAR(20) | 未直接测试（最终参数形态未采用） | 可能在进入过程体前报 1406；过程内检查不执行 | 可能截断为 20 字符后继续；有把截断值当合法班号的风险 |
| 直接 CALL，过程参数放宽为 VARCHAR(64) | **已实测** | 21/64 字符 → 1644 `B_INVALID_CLASS_ID`；65 字符 → 1406 `Data too long for column 'p_NewClassID'` | 未实测 |

> 实测环境：MySQL 8.0.46，`sql_mode` 含 `STRICT_TRANS_TABLES`；数据库侧结果见 `database/tests/RUN_RECORD.md` 第 8 节和 `logs/40_procedure_tests_final.txt`；API 侧结果见 `backend/tests/RUN_RECORD.md`（21/65 字符均 400，未进入数据库）。

**与错误映射的关系**：无论 MySQL 在参数绑定阶段报 1406，还是过程体报 `B_INVALID_CLASS_ID`（1644），API 最终都应映射为 400；但测试必须区分“预期业务错误”和“参数绑定/语法/环境错误”，不能把 1406 当成通过业务校验。

### 5.4 系人数核验（C 主责，B 边界）

- 依据 docx §4.4 与 README 分工：`sp_CheckDepartmentCount` 使用游标遍历 Department，比较 `Department.StudentCount` 与实际学生数（Department→Class→Student），不一致时修正并返回 DeptID、DeptName、OriginalCount、ActualCount；接口为 `POST /api/departments/check-count`。**由 C 主责实现，B 不接管。**
- B 的依赖与接口边界：
  - B 的 `Database` 触发器维护的系人数应与该核对逻辑一致；C 的核验过程可作为初始化/异常修复手段。
  - B 的测试不把“调用游标过程修复”当作通过触发器测试的替代；触发器测试必须直接验证触发器效果。
  - 如果 `Class.DeptID` 修改被允许（见 5.2 可选触发器），系人数由 `trg_Class_UpdateDept` 自动调整；C 的游标核验作为兜底校验。
  - 若 C 未在约定时间交付，B 不临时实现 `sp_CheckDepartmentCount` 或 `check-count` 接口；B 的高级页面（两个）不依赖该接口。

### 5.5 接口与数据库异常处理的技术要点（详细契约见第 6 节）

- 统计接口：`GET /api/clubs/statistics` 只读视图，`SELECT ... FROM v_ClubStudentCount ORDER BY ClubID`；不计算、不缓存；SQL 使用 SQLAlchemy `text()` + 绑定参数（统计接口无参数）。
- 班号修改接口：`POST /api/classes/change-id`；使用 SQLAlchemy `text("CALL sp_ChangeClassID(:old_id, :new_id, @b_student_count)")`，参数绑定，不拼接 SQL；使用 AUTOCOMMIT 连接，调用成功后再 `SELECT @b_student_count`（同一连接）；调用前 `SET @b_student_count = NULL`；调用失败不读取旧值。
- 连接清理：`with engine.connect() as conn:` 或 FastAPI 依赖中获取连接，退出上下文归还连接池；不把用户变量值保存到连接池之外；不依赖同一请求外的连接状态。C 的 `database.py` 需导出可用的 `engine`（或等价对象）。
- 异常转换：捕获 `sqlalchemy.exc.DBAPIError`（含 `IntegrityError`/`OperationalError`），从 `e.orig.args` 提取 MySQL 错误码和 message，按 6.2 映射；未识别错误 → 500，记录日志，返回统一的失败包装，不返回 SQL 细节。
- **CALL 结果集清理与 OUT 参数**：存储过程通过 `SELECT ... INTO` 不产生额外结果集，但驱动/数据库仍可能按多结果集协议返回 OK/结果；实现时必须显式消费完 `CALL` 返回的所有结果集（例如 SQLAlchemy 2.x 的 `result.nextset()` 循环到 None，或 PyMySQL 的 `cursor.nextset()`），再进行 `SELECT @b_student_count`；OUT 用户变量必须在同一连接读取；读取完再执行下一条 SQL。否则可能出现 `Commands out of sync` 或旧 `@b_student_count` 被误读。连接必须通过上下文归还，调用前可 `SET @b_student_count = NULL`，失败时不读 OUT。该行为列入接口测试 A15。
- 触发器不提供手动接口；B 不新增任何 `/api/.../trigger` 路由。

---

## 6. 与 C 对接的接口约定草案及公共文件边界

### 6.1 接口草案（B 提交，C 确认）

> 说明：路径沿用文档；字段名和状态码是 B 的草案，因为现有文档没有字段级定义。若 C 已确定其他命名，B 服从并同步测试/页面。

#### 6.1.1 `GET /api/clubs/statistics`

- 权限/登录：本项目未要求，不做。
- 请求：无参数。可选（不强制）：无分页；如需排序，固定按 `ClubID` 升序。
- 成功响应：HTTP 200
```json
{
  "code": 200,
  "message": "success",
  "data": [
    { "ClubID": "K01", "ClubName": "计算机学会", "StudentCount": 2 },
    { "ClubID": "K03", "ClubName": "摄影学会", "StudentCount": 0 }
  ]
}
```
- 数据来源：`v_ClubStudentCount`；必须包含人数为 0 的学会。
- 失败：数据库不可用/其他异常 → HTTP 500
```json
{ "code": 500, "message": "查询学会统计失败", "data": null }
```
- 注意：该路径是**静态路径**，必须在 `GET /api/clubs/{id}`（C 的详情路由）之前注册；见 6.3。

#### 6.1.2 `POST /api/classes/change-id`

- 请求体：
```json
{ "OldClassID": "C01", "NewClassID": "C01R" }
```
- 校验：两个字段必填、字符串；去除首尾空白后非空；长度 ≤ 20；`OldClassID` 与 `NewClassID` 不得相同；新班号不得已存在（业务检查，由过程判断）。
- 成功响应：HTTP 200
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "OldClassID": "C01",
    "NewClassID": "C01R",
    "StudentCount": 2
  }
}
```
  - `StudentCount` 为改号后该班实际学生数；空班为 0。
- 失败响应（保持统一包装，`data` 为 `null`）：
  - 400：空/纯空白/超过 20 字符/旧新相同 → `{ "code": 400, "message": "班号不能为空或超过20个字符" / "新旧班号不能相同", "data": null }`
  - 404：旧班号不存在 → `{ "code": 404, "message": "旧班号不存在", "data": null }`
  - 409：新班号已存在/并发冲突 → `{ "code": 409, "message": "新班号已存在", "data": null }`
  - 422：请求体缺字段/类型错误（FastAPI 校验）→ 由 C 的全局异常处理包装为统一结构；建议 `code=422`，`message` 说明字段错误。若 C 统一把校验错误转成 400，则按其约定，B 的测试同步。
  - 500：未预期的数据库错误 → 统一失败包装；日志保留原始错误。
- 幂等性：本操作不是幂等的；重复提交同一请求时，第二次因旧班号不存在返回 404，数据不会再次改变；前端必须防重复点击。
- 输入示例中的班号大小写/空格：按列的排序规则比较；B 建议 API 先 trim；不做其他规范化。

#### 6.1.3 与 C 的其他接口依赖（B 只读不写）

- `GET /api/classes`：B 的班号修改页“旧班级”下拉框需要。建议返回数组，字段至少包含：
```json
{ "ClassID": "...", "MajorName": "...", "EnrollmentYear": 2024, "DeptID": "...", "StudentCount": 2 }
```
  字段大小写/包装遵循 C 的统一约定；B 只读取展示，不修改。
- C 的 `GET /api/clubs` 等 CRUD 接口不得返回触发器的“手动执行”接口；B 不依赖。
- C 的 `POST /api/departments/check-count` 属于 C，不在 B 的计划范围内。
- C 的公共异常处理需保证 `RequestValidationError` 也返回 `{code,message,data}` 结构（如果决定采用统一包装）。若 C 尚未实现，B 在临时测试 app 中自行提供，最终集成时以 C 的实现为准。

### 6.2 错误映射表（B 服务层）

| MySQL 情况 | 过程/驱动信号 | HTTP 状态 | 页面提示 |
|---|---|---|---|
| 参数非法 | API 校验 / `B_INVALID_CLASS_ID` | 400 | 请输入长度不超过 20 的非空班号 |
| 旧新相同 | API 校验 / `B_SAME_CLASS_ID` | 400 | 新旧班号不能相同 |
| 旧班号不存在 | `B_OLD_CLASS_NOT_FOUND` | 404 | 旧班号不存在，请刷新班级列表 |
| 新班号已存在 | `B_NEW_CLASS_EXISTS` / 1062 | 409 | 新班号已被占用，请换一个 |
| 改号后人数不一致 | `B_RENAME_COUNT_MISMATCH` | 500 | 班号修改失败，请联系管理员（不应出现） |
| 旧行未被更新 | `B_UPDATE_NOT_APPLIED` | 500 | 班号修改未完成，请刷新核对（不应出现） |
| 新行属性复核失败 | `B_RENAME_VERIFY_FAILED` | 500 | 班号修改校验失败，请联系管理员 |
| 并发死锁/锁等待 | 1213/1205 | 409 | 操作冲突，请刷新后重试（不自动重试） |
| 外键/关联冲突 | 1451/1452 | 409（兜底） | 存在关联数据，无法完成（正常应被前置检查覆盖） |
| 其他数据库错误 | — | 500 | 服务器错误，请稍后重试 |

**说明**：实际驱动（PyMySQL 还是 mysqlclient）对 SIGNAL 错误码/SQLSTATE 的暴露形式需要在第 2 阶段实测后微调；B 的映射逻辑集中在服务层，不改页面。

### 6.3 静态路径与 `/{id}` 路由的匹配冲突

- FastAPI 按**注册顺序**匹配路由。如果 `GET /api/clubs/{id}` 先注册，则 `GET /api/clubs/statistics` 会被当成 `id="statistics"` 的详情请求：
  - 若 `{id}` 声明为 `str`，会进入详情处理（通常返回 404 或错误数据）；
  - 若声明为 `int`，会在参数解析阶段返回 422；
  - 两种都不是我们想要的统计接口。
- 同理，`POST /api/classes/change-id` 是静态路径；当前文档没有 `POST /api/classes/{id}`，但仍要保证静态路由先注册，避免未来新增动态 POST 路由后出现同样问题。
- 推荐做法：
  1. B 使用独立路由器文件（建议 `backend/app/api/clubs_advanced.py`、`classes_advanced.py`，最终文件名按 C 脚手架确认），路由前缀 `/api/clubs`、`/api/classes`，分别声明 `GET /statistics`、`POST /change-id`。
  2. C 在 `backend/app/main.py` 中**先** `include_router` B 的高级路由器，**再** include C 的 `clubs`/`classes` 基础 CRUD 路由器；或者在同一路由器中把固定路径声明在 `/{id}` 之前。
  3. 增加回归测试：在测试 app 中同时注册 B 的 `GET /api/clubs/statistics` 和 C 的 `GET /api/clubs/{club_id}`，断言调用统计接口不会进入详情处理。
  4. 若 C 的实现方式是把统计路由直接写进 `clubs.py`，则必须放在 `/{club_id}` 前面，并且 B 与 C 在合入前对齐文件冲突。
- `/api/departments/check-count` 是 C 的 POST 静态路径，同样应注意与 `/{id}` 的匹配；由 C 处理，B 在联调时提醒。

### 6.4 公共文件边界

| 归属 | 文件/目录 | 说明 |
|---|---|---|
| B（建议 B 新建/维护） | `database/04_create_views.sql`、`database/05_create_triggers.sql`、`database/06_create_procedures.sql` 中 `sp_ChangeClassID` 段落、`database/tests/**`（B 的 SQL 测试） | 04/05 只含 B 的对象；06 与 C 共享，追加不覆盖 |
| B（建议 B 新建/维护） | `backend/app/api/clubs_advanced.py`、`backend/app/api/classes_advanced.py`、`backend/app/services/advanced_service.py`、`backend/app/schemas/advanced.py`、`backend/tests/test_advanced_api.py` | 最终文件名按 C 交付的脚手架调整；不与 C 的基础 CRUD 文件混写 |
| B（建议 B 新建/维护） | `frontend/src/views/ClubStatistics.vue`、`frontend/src/views/ChangeClass.vue`、`frontend/src/api/advanced.js` | 页面沿用 C 的布局；不新建公共布局/路由文件；`api/advanced.js` 导出两个请求函数，依赖 C 的 Axios 实例 |
| B（文档） | `docs/B成员开发计划.md`（本文件）；`docs/API_Documentation.md` 中 B 的两个接口段落（需 C/负责人同意） | 文档记录接口字段、状态码、测试结果 |
| C（公共，B 不擅自修改） | `backend/app/main.py`、`backend/app/database.py`、`backend/app/models/**`、`backend/app/schemas/**` 中基础模型、C 的四个基础 CRUD api/services/schemas、`backend/requirements.txt` | B 需要 C 提供 `engine`/连接依赖和路由集成；如 C 尚未交付，B 不直接创建这些公共文件 |
| C（公共，B 不擅自修改） | `frontend/package.json`、`vite.config.js`、`src/main.js`、`src/App.vue`、`src/router/index.js`、`src/api/index.js`、布局/导航、四个基础管理页面、`CheckDepartment.vue`、`frontend/README.md` | B 需要 C 提供 Axios 实例、路由服务、公共布局；B 的页面通过 C 的路由注册进入系统 |
| A（公共，B 不擅自修改） | `database/er/StudentMS.sql`、`database/01_create_database.sql`、`02_create_tables.sql`、`03_insert_data.sql`、`docs/ER_Analysis.md`、`docs/databese-design/StudentMS.png`、docx、`database/README.md` 的执行顺序约定 | 外键 ON UPDATE CASCADE、字段说明修正、初始化顺序由 A 负责；B 只提出需求并验证 |
| A/C | `docs/API_Documentation.md`、`README.md` 的 API/分工/运行顺序段落 | 需同步更新 B 的接口字段、测试库说明、B 与 C 的页面分工 |

**集成方式**：
- 后端：C 的 `main.py` include B 的两个 router；B 的服务使用 C 的 `engine`；B 的测试可以构造一个只包含 B 路由和测试用动态 `/{id}` 路由的 FastAPI app，不依赖 C 的完整 app。
- 前端：C 的 router 添加 B 的两个页面路由；C 的布局菜单加两个入口（或按 C 的菜单配置）；B 的页面引入 C 导出的 Axios 实例。
- **临时测试方式**（在 C 未交付时）：
  - 后端：`backend/tests/` 中使用临时 FastAPI app 挂载 B 的路由 + 测试库连接；测试通过后再接入 C 的 app。临时 app 不进业务主入口。
  - 前端：在仓库外的临时目录（不提交）建一个最小 Vite + Vue 3 + Element Plus 工程，复制两个 SFC 做界面与交互验证；接口用 mock 或本地测试后端；最终集成时改用 C 的 `package.json`/Vite 工程和 `api/index.js` 实例，删除临时 mock。不得把临时工程提交进仓库。
  - 不擅自补写 C 的四个基础 CRUD 页面或公共布局；缺失时等待/协助 C。

> **第三批实际集成更新（2026-12-20）**：C 的远程 `origin/develop`（788159e）已经提供 `backend/app/api/classes.py`、`clubs.py` 及对应服务，其中 `GET /statistics` 已按约定实现；B **没有**新建上述 `clubs_advanced.py`、`classes_advanced.py`、`advanced_service.py`、`schemas/advanced.py`。B 实际修改的是 C 的 `api/classes.py`（仅 change-id 路由）、`services/class_service.py`（仅 change_class_id）并新增 `procedure_db.py`；未接管 C 的四个 CRUD 模块。真实测试使用 C 的 `app.main`，没有使用临时桩 app。详见 `docs/B_third_batch_integration.md` 与 `backend/tests/RUN_RECORD.md`。

---

## 7. 两个高级页面的简要设计（沿用公共风格）

> 前提：公共框架（布局、路由、Element Plus、Axios）由 C 提供。B 不另做一套布局。页面只用 Element Plus 组件，遵循 README/docx 的交互约定（搜索区/操作区/表格/分页只用于基础管理页；这两个高级页按功能需要简化）。

### 7.1 学会人数统计页（`frontend/src/views/ClubStatistics.vue`）

**目的**：展示 `v_ClubStudentCount` 的结果，所有学会都要显示，空学会人数显示 0。

**页面结构**：
1. 页头：标题“学会人数统计”，右侧“刷新”按钮（`el-button`，带加载状态）。
2. 状态区：
   - 首次加载/刷新：`v-loading` 表格，避免误以为“没有数据”；
   - 加载失败：`el-alert`（error）显示“加载失败，请重试”，并提供“重试”按钮；不得显示上一次的假数据作为新结果；
   - 成功且无学会（数据为空数组）：`el-empty` 提示“暂无学会数据”；
   - 成功且有数据：表格。
3. 表格列：学会编号（`ClubID`）、学会名称（`ClubName`）、学生人数（`StudentCount`）。人数为 0 时直接显示“0”（可用浅色 tag“暂无成员”，但数值必须可见）。可按需显示“共 N 个学会”摘要；不需要分页（数据量小）和复杂图表。
4. 数据来源：`getClubStatistics()`（`frontend/src/api/advanced.js`）→ `GET /api/clubs/statistics`；不自行根据会员数据计算人数。
5. 刷新按钮：重新请求并更新；刷新期间禁用重复点击；成功后更新渲染时间（可选）。

**验收点**：
- 空学会（K03）行存在且人数为 0，不是缺失，也不是 1。
- 单个/多个成员学会人数正确。
- 后端失败时显示明确错误，可重试；加载期间有加载态。
- 页面不直接连接数据库，不生成假的统计数据。

### 7.2 班号修改页（`frontend/src/views/ChangeClass.vue`）

**目的**：选定一个已有班级，把**同一个班**的班号改为新班号；调用存储过程并展示返回人数。

**页面结构**：
1. 说明文字：“此操作只修改班级的班号。该班学生仍属于同一个班，学会关联不变；不会把学生转到另一个已有班级。”（避免和“学生转班”混淆）。
2. 表单：
   - “旧班级”下拉框：数据来自 C 的班级列表接口（`GET /api/classes`）；显示 `ClassID · MajorName · EnrollmentYear · 当前 N 人`；下拉框中只有有效班级；加载中/加载失败有状态提示；加载失败时不能提交。
   - “新班号”输入框：`maxlength=20`，显示字数（`show-word-limit`）；占位提示“请输入新班号（最多20个字符）”；自动去除首尾空格。
   - 提示/前置校验：新班号非空；长度 ≤ 20；不能与旧班号相同；如果已加载的班级列表中存在该班号，前端先提示“新班号已存在”（仍由后端最终判定，不能只靠前端）。
   - “修改班号”按钮：旧班级未选、新班号未通过校验、正在提交时禁用；提交时 `loading`，显示“修改中…”。
3. 提交前确认：点击按钮后用 `ElMessageBox.confirm` 弹出确认框，内容包含旧班号、新班号、当前人数（来自列表）和“学生仍属于该班”的说明；用户取消则不发送请求。
4. 提交：
   - `POST /api/classes/change-id`，请求体 `{ OldClassID, NewClassID }`；
   - 防重复提交：`submitting` 状态 + 禁用按钮 + 请求期间不重复触发；不在服务端做自动重试（避免重复修改）；
   - 成功后：
     - 使用结果面板（`el-descriptions` 或 `el-result`，**不是只弹一个“成功”**）展示：旧班号、新班号、返回的 `StudentCount`、完成时间；
     - 提示成功（可选的 `ElMessage` 作为辅助）；
     - 重新加载班级列表（刷新下拉框和人数），并清空/保留结果面板按设计选择；推荐保留结果面板；
     - 如果接口返回 `StudentCount` 与列表显示不一致，以接口返回为准，并在页面标注实际结果。
   - 失败：
     - 4xx（400/404/409/422）表示服务端已拒绝：显示对应的中文错误（优先使用后端 `message`，否则使用本地映射）；表单保留，不展示成功结果；仍建议刷新列表确认。
     - 5xx：服务端报错不等于数据库一定没提交（可能已 COMMIT 后响应失败）；按“结果尚未确认”处理，不展示成功结果，提醒用户手动刷新核对。
     - **网络超时或连接断开**：不能保证数据库未提交。提示“**操作结果尚未确认，请刷新核对**”；**不自动重试改号请求**；按钮恢复可用，用户手动刷新班级列表并用旧/新班号核对。不得提示“数据未改变”或“失败，未修改”。
     - 任何失败都保留表单中已填写的班号，方便用户修改或核对；不清空输入。
5. 交互细节：
   - 修改成功后，旧班号已不存在，若用户不刷新仍点击提交会得到 404/400；显示友好提示，提示刷新列表。
   - 重复点击：同一时间只允许一个请求；页面按钮禁用；确认框不重复弹出。

**验收点**：
- 旧班级下拉框只显示有效班级；列表加载失败时无法提交。
- 校验覆盖空值、过长、与旧班号相同、与列表已有班号冲突。
- 二次确认；提交期间防重复点击。
- 成功必须展示实际返回的 `StudentCount`，并刷新班级列表；不能只有弹窗提示。
- 失败（不存在/冲突/参数错误）有清晰提示且不显示成功结果；服务端 4xx 拒绝时不修改数据库。
- 5xx、网络超时或断连时显示“操作结果尚未确认，请刷新核对”，不自动重试，不展示成功结果；用户刷新后可核对数据库真实状态。
- 与 `CheckDepartment.vue` 区分：本页只做班号修改，不做游标核验，不做会员管理。

---

## 8. 分阶段实施计划

> 估算按 B 单人有效工作时间；不含等待 A/C 交付的时间。总有效工作量约 **5~5.5 人日**，日历时间取决于 C/A 的交接速度。

### 8.0 分支与提交策略【推荐方案】

- 严格按 README §9：不直接修改 `main`/`develop`，使用功能分支，通过 PR 合入 develop；不提交密码/.env。
- 建议分三个顺序分支（每个相对独立，便于评审）：
  1. `feature/b-db-objects`：`database/04_create_views.sql`、`05_create_triggers.sql`、`06_create_procedures.sql`（B 段）、`database/tests/**`、相关文档（含本计划）。
  2. `feature/b-advanced-api`：后端 B 的路由/服务/Schema/测试（依赖第 1 个分支合入 develop）。
  3. `feature/b-advanced-pages`：两个 Vue 页面、`frontend/src/api/advanced.js`、前端文档（依赖第 2 个分支合入 develop）。
- 如果小组要求每个成员一个分支，也可以合并在一个功能分支，但每个提交按模块分开，便于回滚和答辩说明。
- 当前已从 `develop`（efa4f2e）创建并使用 `feature/b-db-objects` 做本批视图/触发器/测试；本批完成后仅做本地提交，不推送、不合并。
- 原 `docs/B成员开发计划.md` 仍保留为待提交文档；`feature/b-db-objects` 上会一并带上本版修订。

### 8.1 阶段计划与验收编号映射

| 阶段 | 时间 | 主要工作/修改文件 | 依赖 | 完成标准（DoD） |
|---|---|---|---|---|
| P0 协调与基线 | 0.5 人日（可并行等待） | 本文件修订；确认第 2.3 节 A 类事项；准备测试基线副本；确认 MySQL 8.0（≥8.0.16）与测试库 | 环境/测试库权限；A 确认测试基线方式 | 测试基线来源记录清楚；MySQL 可用、版本/sql_mode/隔离级别已记录（当前本机未满足） |
| **P1a 本轮：视图+三个触发器** | 0.5~1 人日 | `database/04_create_views.sql`、`05_create_triggers.sql`、`database/tests/**`；本批测试记录 | MySQL 8.0.46 测试库（已就绪）；不依赖 C 的框架；不依赖外键策略确认 | 视图/触发器在真实 MySQL 中创建成功；**T01~T13、T20a、T21、T22 已实际执行通过并记录**；无关闭外键/删外键/禁用触发器；初始化先触发器后数据，人数列不重复写 |
| **P1b 第二轮：班号修改存储过程** | 0.5~1 人日 | `06_create_procedures.sql`（B 段）；测试库外键测试迁移；`40_procedure_tests.sql`、`run_concurrency_tests.py` | 测试库已就绪；公共表结构变更仍待 A/C 确认（测试迁移已授权） | **T14~T19、T20b、T24a/T24b/T24c、T25 已在独立测试库实际通过**；超长/大小写/空格/空班/OUT 失败/并发增删转通过；T23 不在本批范围；公共表结构未改 |
| P2 后端接口 | 1 人日 | `backend/app/api/clubs_advanced.py`、`classes_advanced.py`、`services/advanced_service.py`、`schemas/advanced.py`、`backend/tests/test_advanced_api.py`；由 C 接入 `main.py` | C 的 `database.py`/`engine`、C 的路由集成与异常包装；P1a/P1b 合入 | **A01~A16 通过**（含 A15 的 CALL 结果集清理/OUT 读取/连接复用）；静态路由顺序、错误码/包装；无触发器手动接口 |
| P3 前端页面 | 1 人日 | `frontend/src/views/ClubStatistics.vue`、`ChangeClass.vue`、`frontend/src/api/advanced.js`；由 C 接入路由/菜单 | C 的前端脚手架、`GET /api/classes` 返回 `StudentCount`；P2 接口可用 | **B 两个页面在独立测试入口通过构建、21 个浏览器场景和数据库改号核验；P01~P14 完整页面矩阵未执行；C 公共前端/路由未集成** |
| P4 联调与验收 | 0.5~1 人日 | 修复联调问题；补充 `docs/API_Documentation.md` 的 B 段落、`database/README.md` 执行顺序/测试说明；向 D 提交测试材料和记录 | C、D、A 配合；完整系统可运行 | 端到端：C 的学生 CRUD 触发 B 的触发器；班号修改通过页面完成；D 的测试记录完整；答辩能解释对象/接口/页面/测试；PR 评审通过 |
| **合计** | **约 5~6 人日（不含等待）** | | | |

**验收范围以编号为准**：
- P1a：T01~T13、T20a、T21、T22。
- P1b：T14~T19、T20b、T23、T24a/T24b/T24c、T25。
- P2：A01~A16。
- P3：P01~P14（含 P11a/P11b）。
- P4：D 的测试记录与端到端联调；编号不新增重复项，只引用上述结果。

**阶段注意事项**：
- P1a 已实际执行：MySQL 8.0.46 已安装，测试库 `studentms_b_test_20261220` 与专用账号 `b_test` 已创建；首次 `05_create_triggers.sql` 因 binlog 且账号无 SUPER 返回 1419，已通过 `log_bin_trust_function_creators=1` 解决（未授予 SUPER），随后完成全部测试。首轮无触发器夹具暴露出测试保护缺口，已给 `sp_b_test_reset_fixture` 增加触发器存在性护栏。详见 `database/tests/RUN_RECORD.md`。
- P1b 已实际执行（独立测试库）：测试迁移、`sp_ChangeClassID`、T14~T19/T20b/T24a/b/c/T25 与并发测试通过；首版“先锁 Class 再锁 Student”在删除并发中出现 1213 死锁，已改为先锁 Student 再锁 Class 并复测通过（仅代表已覆盖场景，不声称彻底消除所有死锁）。公共表结构仍未批准。
- P1b 不能把“空班通过”当成完成；非空班成功路径依赖外键变更。过程事务归属、锁/隔离、参数超长策略按 5.3.3/5.3.4 修订后实施。
- P2 在 C 的 `database.py` 未交付前，可先写可注入 `engine` 的服务和测试用临时 app；不要在 B 的路由里硬编码数据库连接。
- P3 在 C 的页面框架未交付前，可按 6.4 的临时 Vite 工程验证 SFC；不得把临时工程、mock 或公共布局提交进仓库。
- 每个阶段完成后按 README 的 commit 规范提交；提交信息要能对应本计划（如 `feat: add club statistics view`、`test: add B database object tests`、`feat: add club statistics API`、`feat: add advanced pages`）。不写无意义的 `update`。

---

## 9. 测试计划与测试矩阵

### 9.1 测试环境与总则

- 数据库：MySQL 8.0（建议 ≥ 8.0.16，使 CHECK 真正生效）；`SELECT VERSION()` 记录版本。
- 使用**独立测试库**：建议 `student_management_test`（需 A/C 确认名称和权限）；不连接、不修改现有业务库；“默认测试方式”不是改业务数据。本批实际脚本使用 `studentms_b_test_20261220`，且 `sp_b_test_reset_fixture` 内置 `DATABASE()` 护栏，只在默认库等于该测试库时才删除/重建夹具；换库名必须同步改护栏。
- 测试库初始化建议顺序：先建库/表/视图/触发器/存储过程，再灌入夹具数据（测试数据脚本中人数列写 0 或不写，由触发器累加）。测试数据使用固定 ID（见 9.2），每次用例前重置到基准夹具；重置时按子表→父表顺序 DELETE（`Student_Club → Student → Class → Department → Club`），**不使用** `SET FOREIGN_KEY_CHECKS=0`。
- 字符集：连接使用 `utf8mb4`；中文名称/错误信息不出现乱码。
- 测试结果的断言方式：所有“人数不变/变化”断言用 9.1.1 的 V1/V2/V3/V4 查询。
- **负向测试的判定规则**：每个负向用例必须同时验证两件事：①实际错误码/错误信息与预期一致（例如 1452、1062、1451 或过程自定义的 1644/`B_...`）；②数据库状态（V1/V2/V3/V4/V5）与预期一致。只看到“有报错”不算通过。
- **语法错误、对象不存在、权限不足、连接中断、环境错误不能算业务测试通过**：这些属于测试环境/脚本错误，必须修复后重测；不能把它们记录为“预期失败”。预期失败用例若出现非预期错误码，用例判失败。
- 预期失败语句可能中断客户端脚本；执行时须使用逐条执行、`mysql --force` 或带异常捕获的测试过程，确保每个失败语句之后都继续执行状态核验。若使用 DBeaver 的“忽略错误”，也必须逐条核对错误码，不能只看脚本是否跑完。
- 严禁在测试中：关闭 `FOREIGN_KEY_CHECKS`、删除外键、临时禁用业务触发器、用后端代码模拟触发器/视图/存储过程。
- 回滚测试可以临时创建一个**仅测试库使用**的 `AFTER UPDATE ON Class` 触发器来制造失败，测试后立即删除；这是为了验证过程的回滚，不是绕过约束。
- 测试记录：B 提供 SQL 测试脚本/结果；D 在 `tests/test_cases.md`、`tests/test_records.md` 记录；接口测试可用 pytest 或 Apifox（按 C/D 最终约定）。

#### 9.1.1 通用核验 SQL

```sql
-- V1：班级人数一致性（无返回行 = 通过）
SELECT c.ClassID, c.StudentCount, COUNT(s.StudentID) AS ActualCount
FROM Class c
LEFT JOIN Student s ON s.ClassID = c.ClassID
GROUP BY c.ClassID, c.StudentCount
HAVING c.StudentCount <> COUNT(s.StudentID);

-- V2：系人数一致性（无返回行 = 通过）
SELECT d.DeptID, d.StudentCount, COUNT(s.StudentID) AS ActualCount
FROM Department d
LEFT JOIN Class c ON c.DeptID = d.DeptID
LEFT JOIN Student s ON s.ClassID = c.ClassID
GROUP BY d.DeptID, d.StudentCount
HAVING d.StudentCount <> COUNT(s.StudentID);

-- V3：学会视图与我方独立计数一致（无返回行 = 通过）
SELECT v.ClubID, v.ClubName, v.StudentCount
FROM v_ClubStudentCount v
WHERE v.StudentCount <>
      (SELECT COUNT(*) FROM Student_Club sc WHERE sc.ClubID = v.ClubID);

-- V3b：确认每个 Club 都在视图里（无返回行 = 通过）
SELECT c.ClubID
FROM Club c
LEFT JOIN v_ClubStudentCount v ON v.ClubID = c.ClubID
WHERE v.ClubID IS NULL;

-- V4：学生归属/学会关联快照
SELECT StudentID, ClassID FROM Student ORDER BY StudentID;
SELECT StudentID, ClubID, JoinYear FROM Student_Club ORDER BY StudentID, ClubID;

-- V5：总人数快照（改号/普通属性修改前后应完全一致）
SELECT 'Class' AS Kind, ClassID AS ID, StudentCount AS Cnt FROM Class
UNION ALL
SELECT 'Department', DeptID, StudentCount FROM Department
UNION ALL
SELECT 'ClubView', ClubID, StudentCount FROM v_ClubStudentCount
ORDER BY Kind, ID;
```

### 9.2 基准夹具数据

（测试脚本可调整名称，但应保持以下结构；所有 ID ≤ 20 字符；Department 必须提供 `DormArea`。）

| 表 | 数据 |
|---|---|
| Department | `D01`（DormArea='北区'，人数 3）、`D02`（DormArea='南区'，人数 1） |
| Class | `C01`（D01，专业=计算机，2024，人数 2）、`C02`（D01，专业=软件，2024，人数 1）、`C03`（D02，专业=电子，2023，人数 1）、`C04`（D02，专业=通信，2023，人数 0） |
| Student | `S01`、`S02` 在 C01；`S03` 在 C02；`S04` 在 C03 |
| Club | `K01`、`K02`、`K03` |
| Student_Club | `(S01,K01)`、`(S02,K01)`、`(S03,K02)`；K03 无成员 |

基准预期：C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0。V1/V2/V3/V3b 无返回行。

### 9.3 SQL 测试矩阵（数据库对象）

> 每个用例开始前重置到 9.2 基准夹具。核验 SQL 见 9.1.1；表内“V1/V2”表示运行该查询应无返回行，“V5 相等”表示前后快照完全一致。

| 编号 | 前置数据 | 操作 | 预期结果 | 核验 SQL / 期望值 |
|---|---|---|---|---|
| T01 空学会 | 基准；K03 无成员 | `SELECT * FROM v_ClubStudentCount WHERE ClubID='K03'` | 行存在，人数 0（不是缺行、不是 1） | V3/V3b 无返回行；K03 StudentCount=0 |
| T02 单个成员 | 基准；K02 有 S03 | 查询 K02 | 显示 1 | V3；K02=1 |
| T03 多个成员 | 基准；K01 有 S01、S02 | 查询 K01 | 显示 2 | V3；K01=2 |
| T04 新增学生 | 基准 | `INSERT INTO Student(StudentID,StudentName,Age,ClassID) VALUES('S05','新增学生',20,'C02')` | 插入成功；C02=2，D01=4；其他不变 | V1/V2 无返回行；C02=2、D01=4 |
| T05 删除学生（无学会关联） | 基准 | `DELETE FROM Student WHERE StudentID='S04'`（S04 无 Student_Club） | 删除成功；C03=0，D02=0；K 视图不变 | V1/V2；C03=0、D02=0 |
| T06 同系转班 | 基准 | `UPDATE Student SET ClassID='C01' WHERE StudentID='S03'` | 成功；C02=0、C01=3；D01 仍为 3 | V1/V2；C02=0、C01=3、D01=3 |
| T07 跨系转班 | 基准 | `UPDATE Student SET ClassID='C01' WHERE StudentID='S04'` | 成功；C03=0、C01=3；D02=0、D01=4 | V1/V2；C03=0、C01=3、D02=0、D01=4 |
| T08 普通属性修改 | 基准 | `UPDATE Student SET StudentName='改名', Age=21, DormAreaOverride='北区A' WHERE StudentID='S01'` | 成功；所有人数不变 | V5 前后一致；V1/V2/V3 无返回行 |
| T09 显式更新为原班号 | 基准 | `UPDATE Student SET ClassID='C01' WHERE StudentID='S01'` | 成功；人数不变（触发器应跳过） | V5 前后一致 |
| T10 无效外键-新增 | 基准 | `INSERT INTO Student(StudentID,StudentName,ClassID) VALUES('S06','无效班', 'CNOPE')` | 失败（1452）；S06 不存在；人数不变 | V5 前后一致；`SELECT COUNT(*) FROM Student WHERE StudentID='S06'`=0 |
| T11 重复主键-新增 | 基准 | 再次插入 `StudentID='S01'` | 失败（1062）；人数不变 | V5 前后一致 |
| T12 无效外键-更新 | 基准 | `UPDATE Student SET ClassID='CNOPE' WHERE StudentID='S01'` | 失败（1452）；人数不变；S01 仍属 C01 | V5 前后一致；V1/V2 无返回行 |
| T13 删除有学会关联的学生 | 基准 | 先 `DELETE FROM Student WHERE StudentID='S01'` → 预期 1451；再删除 S01 的 `Student_Club` 行后重试删除 | 第一次失败且人数不变；清理关联后删除成功；C01=1、D01=2、K01=1（S02 仍在 K01） | V5 第一次前后一致；V1/V2/V3；K01=1 |
| T14 非空班改号成功 | 基准 | `CALL sp_ChangeClassID('C01','C01R',@b_cnt); SELECT @b_cnt;`（需外键级联就绪） | 成功；@b_cnt=2；Class 中 C01 不存在、C01R 存在且其他属性/人数不变；S01/S02 的 ClassID=C01R；D01 仍 3；学会关联不变；视图不变 | V1/V2/V3/V4；`SELECT COUNT(*) FROM Student WHERE ClassID='C01R'`=2；`SELECT COUNT(*) FROM Class WHERE ClassID='C01'`=0 |
| T15 空班改号成功 | 基准 | `CALL sp_ChangeClassID('C04','C04R',@b_cnt); SELECT @b_cnt;` | 成功；@b_cnt=0；C04R 存在；无学生受影响；D02 人数不变 | V1/V2；C04R 的 StudentCount=0；C04 不存在 |
| T16 新班号冲突 | 基准 | `CALL sp_ChangeClassID('C01','C02',@b_cnt)` | 失败：主键重复 1062（或经专门映射的 B_NEW_CLASS_EXISTS/409）；C01、C02 及学生均不变；不合并班级 | V5 前后一致；V1/V2 |
| T17 旧班号不存在 | 基准 | `CALL sp_ChangeClassID('CNOPE','C99',@b_cnt)` | 失败（B_OLD_CLASS_NOT_FOUND/404）；无数据变化 | V5 前后一致 |
| T18 旧新班号相同 | 基准 | `CALL sp_ChangeClassID('C01','C01',@b_cnt)` | 失败（B_SAME_CLASS_ID/400）；无数据变化 | V5 前后一致 |
| T19 非法参数 | 基准 | 分别以 `NULL`、`''`、`'   '`、21 个字符的新/旧班号 CALL | 均失败（B_INVALID_CLASS_ID/400）；无数据变化 | V5 前后一致 |
| T20a 事务回滚（本轮） | 基准 | `START TRANSACTION; INSERT S05 到 C02; UPDATE S04 到 C01; ROLLBACK;` | 事务内触发器已改人数；回滚后 S05 不存在、S04 回 C03；C01=2、C02=1、C03=1、D01=3、D02=1，人数全部恢复 | V5 与基准一致；V1/V2/V3 无返回行；S05 不存在 |
| T20b 过程失败回滚（后续） | 基准 | 在测试库创建临时触发器 `AFTER UPDATE ON Class` → SIGNAL 'TEST_FAIL'；CALL C01→C01X；删除临时触发器 | CALL 失败；C01 存在、C01X 不存在、S01/S02 仍为 C01、人数/学会关联不变；无半成品 | V1/V2/V3/V4；`SELECT COUNT(*) FROM Class WHERE ClassID IN ('C01','C01X')`=1 |
| T21 删除全部成员后的空学会 | 基准；K01 有 S01、S02 | `DELETE FROM Student_Club WHERE ClubID='K01'` | 删除成功；K01 仍有 0 行显示为 0；K01 学会不消失；仅影响统计 | V3；V3b 无返回行；K01=0 |
| T22 初始化顺序 | 全新测试库 | 按 `database/tests/README.md` 顺序：建库 → 基线表 → 04 视图 → 05 触发器 → 02 夹具（触发器先于学生、人数列默认/0） | V1/V2/V3/V3b 无返回行；夹具人数正确 | V1/V2/V3/V3b |
| T23 班级改系（若确认增补触发器） | 基准 | `UPDATE Class SET DeptID='D02' WHERE ClassID='C01'` | C01 人数不变（2）；D01=1（仅 S03 在 C02）、D02=3（S04+C01 两人）；若触发唯一约束冲突则失败且无变化 | V1/V2；D01=1、D02=3 |
| T24a 并发：同旧班号→不同新班号 | 基准 | 双会话同时 CALL `sp_ChangeClassID('C01','C01A')` 与 `('C01','C01B')` | 恰好一个成功；另一个返回 404（旧班号不存在）且不产生 C01A/C01B 之外的变化；学生只落到成功的新班号；无半成品 | V1/V2/V3/V4；`SELECT COUNT(*) FROM Class WHERE ClassID IN ('C01','C01A','C01B')`=1；学生数=2 |
| T24b 并发：同旧班号→同一新班号 | 基准 | 双会话同时 CALL `sp_ChangeClassID('C01','C01R')` | 恰好一个成功；另一个返回 404；只生成一个 C01R；学生只移动一次；返回人数一致；无重复计数 | V1/V2/V3/V4；C01R 存在且学生数=2；C01 不存在；`SELECT @b_cnt` 两次中成功的一次为 2 |
| T24c 并发：不同旧班号→同一新班号 | 基准 | 双会话同时 CALL `sp_ChangeClassID('C01','C09')` 与 `('C02','C09')` | 恰好一个成功；另一个因 1062 失败并回滚（409）；只存在一个 C09；失败方旧班号、学生归属、人数保持原状；无合并后的数据 | V1/V2/V3/V4；`SELECT COUNT(*) FROM Class WHERE ClassID='C09'`=1；失败方原 ClassID 仍存在；学生数分别正确 |
| T25 改号与普通属性/学会关联核对 | 基准 | 执行 T14 后，再修改 S01 姓名；查询 V4 | 改号后 S01/S02 的学会关联保持原样；普通属性修改后人数不变 | V4 与基准相比仅 ClassID 变化；V5（除改号涉及的 C01/C01R 名称）一致 |

**预期失败用例执行说明**：T10~T13（第一次）、T16~T19、T20b、T24a/T24b 的失败方、T24c 的失败方预期报错。必须同时记录：①实际错误码/消息，且与预期一致；②失败后的 V1/V2/V3/V4/V5 状态。语法错误、对象不存在、权限/连接问题等环境错误不算通过。使用 DBeaver 时建议逐条执行并记录错误信息；或使用 `mysql --force`；测试脚本中应保留失败后的状态核验。

**第一批覆盖 T01~T13、T20a、T21、T22；第二批覆盖 T14~T19、T20b、T24a/b/c、T25，并补充大小写/空格/空班/超长/OUT 失败/并发增删转；第三批 B 的两个接口已通过真实路由/服务/MySQL 测试；第四批 B 的两个 Vue 页面已通过独立测试入口构建、21 个浏览器场景和数据库改号核验（含加载/刷新状态补测）。** T23 班级改系不在本批范围，未执行；C 公共前端、Vue 页面 P01~P14 完整矩阵和完整系统集成尚未完成，A01~A16 的完整接口矩阵未执行。

### 9.4 接口测试矩阵（FastAPI）

> 运行方式：建议 pytest + FastAPI TestClient（httpx），使用独立测试库；依赖 C 的 `requirements.txt`/测试依赖确认。若小组只用 Apifox，则按同样的用例由 D 执行。基础路径和响应包装按 6.1；每个用例后执行 V1/V2/V3 核对数据库。

| 编号 | 前置数据 | 请求 | 预期 HTTP/响应 | 核验 |
|---|---|---|---|---|
| A01 统计成功 | 基准夹具 | `GET /api/clubs/statistics` | 200；`code=200`；`data` 含 K01=2、K02=1、K03=0；按 ClubID 排序；字段名符合 6.1 | 与 V3 一致 |
| A02 空学会显示 | 基准 | 同上 | K03 在列表中且 `StudentCount` 为数字 0（不是缺行/字符串） | `data` 中 K03 的值为 0 |
| A03 统计加载失败（可选） | 测试库不可用/连接错误时 | 同上 | 500；统一失败包装；前端页面显示错误+重试（手工） | 日志有原因，不泄露 SQL |
| A04 改号成功-非空班 | 基准 | `POST /api/classes/change-id`，`{"OldClassID":"C01","NewClassID":"C01R"}` | 200；`data.StudentCount=2`；C01→C01R，学生 ClassID 同步，人数/学会关联不变 | 同 T14 的 V1/V2/V3/V4 |
| A05 改号成功-空班 | 基准 | `{"OldClassID":"C04","NewClassID":"C04R"}` | 200；`StudentCount=0` | 同 T15 |
| A06 旧班号不存在 | 基准 | `{"OldClassID":"CNOPE","NewClassID":"C99"}` | 404；`code=404`；`data=null`；数据库无变化 | V5 前后一致 |
| A07 新班号冲突 | 基准 | `{"OldClassID":"C01","NewClassID":"C02"}` | 409；`code=409`；无变化 | V5 |
| A08 旧新相同 | 基准 | `{"OldClassID":"C01","NewClassID":"C01"}` | 400；无变化 | V5 |
| A09 空/空白/过长 | 基准 | 分别提交空串、纯空白、21 字符的字段 | 400；无变化 | V5 |
| A10 缺字段/类型错误 | 基准 | 只传 `OldClassID`；或 `OldClassID` 传对象/数字 | 422（或 C 的统一 400）；统一包装；无变化 | 错误信息指出字段 |
| A11 重复提交 | 基准 | 连续两次 A04 请求（同一旧/新） | 第一次 200；第二次 404；数据只改变一次，无半成品 | 同 T14；旧班号第二次不存在 |
| A12 过程失败/回滚映射 | 基准；临时测试触发器制造失败 | 调用 A04 | 500（或约定的错误码）；统一包装；C01 仍在、C01X 不存在、学生未变 | V1/V2/V3 |
| A13 静态路径优先级 | 测试 app 同时注册 `GET /api/clubs/statistics` 与 `GET /api/clubs/{club_id}`（顺序正确）；再做一个故意反向的顺序验证 | 请求 statistics | 正确顺序：返回统计；反向顺序：暴露冲突并在集成评审前修正 | 响应包含 K03=0；不进入详情处理 |
| A14 SQL 注入/参数绑定 | 基准 | 传 `OldClassID="C01;--"`、含引号的字符串（长度 ≤20） | 不执行注入 SQL；按旧班号不存在/非法参数返回 400/404；数据库未被破坏 | 表/数据仍完整；V1/V2/V3 |
| A15 CALL结果集清理/OUT读取/连接复用 | 基准 | ①成功调用 A04 的 `CALL`，读取 OUT 参数（同一连接 `SELECT @b_cnt`）；②读取/消费掉 `CALL` 可能返回的所有结果集；③再在同一连接/连接池上执行 A01 或第二次业务调用；④制造一次业务错误后再次执行 A01 | OUT 参数从同一连接读取为 2；所有结果集已消费，不出现 `Commands out of sync`；无残留事务；错误后连接仍可正常查询/调用，连接归还连接池后不污染下一个请求 | `@b_cnt`=2；下一次统计/调用返回正常；应用日志无连接/协议错误；V1/V2/V3 |
| A16 无触发器手动接口 | — | 检查/请求任何 `/api/.../trigger` 路由 | 不存在（404）；系统没有手动执行触发器接口 | 路由列表无此类接口 |

### 9.5 页面手工测试矩阵

> 可使用浏览器开发者工具模拟慢网络/失败；在 C 的完整前端框架下执行，结果记录到 `tests/test_records.md`。

| 编号 | 页面 | 操作 | 预期 |
|---|---|---|---|
| P01 | 学会统计 | 打开页面 | 显示加载状态；不先显示空表/错误数据 |
| P02 | 学会统计 | 加载成功 | 表格显示所有学会；K01=2、K02=1、K03=0；列名为学会名/人数等清晰可读 |
| P03 | 学会统计 | 查看空学会 | K03 行存在，人数为 0（可见）；不是缺失也不是 1 |
| P04 | 学会统计 | 点击“刷新” | 重新请求；刷新期间按钮禁用；数据更新；成功后无重复行 |
| P05 | 学会统计 | 模拟接口失败（停后端/断网） | 显示错误提示和重试按钮；不把旧数据当作新成功结果；重试可恢复 |
| P06 | 班号修改 | 打开页面/加载班级列表 | 显示加载态；下拉框列出有效班级（含人数/专业/年份）；加载失败时禁止提交并给出提示 |
| P07 | 班号修改 | 校验：不选旧班；新班号留空/空白/超 20 字符/等于旧班号/等于列表已有班号 | 不能提交或提示对应错误；不发送请求 |
| P08 | 班号修改 | 选择 C01，输入 C01R，点击修改 | 弹出二次确认，显示旧/新班号和当前人数；点取消不发送请求；点确认才发送 |
| P09 | 班号修改 | 确认并成功 | 提交中按钮 loading/禁用；成功后显示结果面板（旧班号、新班号、返回人数 2）；班级列表刷新；结果不是只有“成功”弹窗 |
| P10 | 班号修改 | 快速连续点击修改按钮 | 只能发送一次；按钮禁用；不会出现两次成功或第二次误操作 |
| P11a | 班号修改 | 提交后服务端返回 400/404/409/422 | 显示对应中文错误；表单保留可修改；不显示成功结果；刷新核对数据未变 |
| P11b | 班号修改 | 模拟服务端 500、网络超时或断连 | 显示“操作结果尚未确认，请刷新核对”；不显示成功结果；不自动重试；按钮恢复；刷新班级列表并用旧/新班号核对真实状态 |
| P12 | 班号修改 | 成功后再用旧班号提交 | 返回“旧班号不存在”；页面提示刷新；不产生新的数据变化 |
| P13 | 两个页面 | 通过 C 的导航进入；刷新页面 | 路由可访问；沿用公共布局；无控制台报错（至少无未捕获异常） |
| P14 | 系统联调 | 在 C 的学生管理接口中删除/修改学生并同步维护 `Student_Club` 关联，然后回到统计页刷新 | **删除学生并清理其入会关联后，对应学会人数应减少**；没有入会关联的删除不影响学会统计；新增学生本身不改变学会统计，除非同时建立入会关联；班级/系人数由 SQL 验证 V1/V2 正确 |

**说明**：加载状态、失败提示、重复点击必须覆盖；如果 C 尚未提供公共布局/路由/axios，P01~P13 在第 3 阶段 C 的脚手架交付后进行；B 可先用临时工程验证组件行为，但不能把临时工程作为最终交付。

### 9.6 测试记录与 D 的协作

- B 交付：`database/tests/**` 的可执行 SQL 与预期结果；`backend/tests/test_advanced_api.py`（如采用 pytest）的用例与运行说明；本文测试矩阵。
- D 负责/协助：在 `tests/test_cases.md` 汇总用例、在 `tests/test_records.md` 记录实际结果（执行时间、MySQL 版本、通过/失败、证据）；用 Apifox 复核接口；整理问题。
- 失败处理：若测试失败，先判断是代码问题还是测试夹具/环境问题；修复后重跑相关矩阵和一致性查询；不得通过关闭外键/禁用触发器让测试通过。

---

## 10. 最终交付文件清单

### 10.1 B 直接交付（实际/计划）

| 文件 | 内容 | 状态/阶段 |
|---|---|---|
| `docs/B成员开发计划.md` | 本规划（已按第二批修订并更新执行状态；本地分支未合并） | 本轮 |
| `database/04_create_views.sql` | `v_ClubStudentCount` | **本批已实现；T01/T02/T03 等实际执行通过** |
| `database/05_create_triggers.sql` | 3 个学生触发器 | **本批已实现；T04~T13/T20a/T21 实际执行通过** |
| `database/tests/00_create_test_database.sql` | 创建隔离测试库 | **已实际执行**（以 root 创建测试库） |
| `database/tests/02_fixture.sql` | 测试夹具重置/一致性过程；含 DATABASE/触发器护栏 | **已实际执行；T01~T13/T20a/T21/T22 通过** |
| `database/tests/10_positive_tests.sql` | T01~T09、T20a、T21、T22 | **已实际执行通过** |
| `database/tests/20_negative_tests.sql` | T10~T13（错误码+数据状态） | **已实际执行通过**（1452/1062/1452/1451） |
| `database/tests/30_consistency_checks.sql` | V1/V2/V3/V3b + V4/V5 | **已实际执行**；最终 V1/V2/V3/V3b 不一致计数均为 0 |
| `database/tests/baseline/StudentMS.main-56eb860.sql` | main 56eb860 只读测试基线副本（SHA-256 见 PROVENANCE） | **本批已写** |
| `database/tests/baseline/PROVENANCE.md` | 基线来源/哈希/迁移说明 | **本批已写** |
| `database/tests/README.md`、`RUN_RECORD.md` | 运行说明与实际执行记录 | **已更新为实际 MySQL 8.0.46 结果** |
| `database/tests/logs/**` | 实际执行日志 | **已记录**（无密码） |
| `database/06_create_procedures.sql`（B 段） | `sp_ChangeClassID`；不覆盖 C 的 `sp_CheckDepartmentCount` | **已实现；独立测试库验证通过**；公共表结构待确认 |
| `backend/app/api/classes.py` | 仅修改 `/change-id` 路由为 B 的连接依赖（C 的 CRUD 路由未改） | **第三批已实现/测试通过** |
| `backend/app/services/class_service.py` | 仅修改 `change_class_id`：3 参数 OUT/错误映射/结果集；CRUD 未改 | **第三批已实现/测试通过** |
| `backend/app/procedure_db.py` | 从 C 的 engine 获取 AUTOCOMMIT 连接 | **第三批新增** |
| `backend/app/api/clubs.py`、`services/club_service.py` | C 的 `GET /api/clubs/statistics`（已符合约定，B 未改、仅验证） | **第三批验证通过** |
| `backend/tests/test_b_advanced_api.py`、`README.md`、`RUN_RECORD.md`、`logs/**` | 真实路由/服务/MySQL 接口测试、运行说明与实际记录 | **第三批 28 项通过；live HTTP 通过** |
| `docs/B_third_batch_integration.md` | C 集成差异、最小挂载、06 冲突说明 | **第三批已写** |
| `frontend/src/views/ClubStatistics.vue` | 学会人数统计页 | **第四批已实现；独立测试入口构建/浏览器通过；C 公共布局/路由未集成** |
| `frontend/src/views/ChangeClass.vue` | 班号修改页 | **第四批已实现；独立测试入口构建/浏览器通过；C 公共布局/路由未集成** |
| `frontend/src/api/advanced.js` | 两个页面的 Axios 请求函数（按 C 约定导入 `@/api/index`） | **第四批已实现；公共 `api/index.js` 仍为空** |
| `frontend/tests/b-pages/**` | B 页面独立测试入口、构建/浏览器/数据库日志与截图 | **21 场景通过；不是公共前端集成** |
| `docs/API_Documentation.md`（B 的两个接口段落） | 接口字段/状态码/示例；B 当前 404/409 与官方 v1.0 的 400 存在差异 | **未修改公共文档；已恢复官方 v1.0；推荐 404/409 待 C 确认** |
| `tests/test_cases.md` / `tests/test_records.md` | D 汇总记录；B 提供测试材料 | P4 |
| `docs/README` 相关更新（`database/README.md` 执行顺序、`README.md` 的分工/运行说明） | 执行顺序、测试库、B 的对象说明（需 A/C 同意） | P4 |

### 10.2 依赖交付（不是 B 的成果，但不完成会阻塞 B）

| 文件/事项 | 负责 | B 需要它做什么 |
|---|---|---|
| `database/er/StudentMS.sql` 第 53 行外键改为 `ON UPDATE CASCADE ON DELETE RESTRICT`；`database/02_create_tables.sql` 同步 | A（经 A/C 确认） | 非空班改号的前提 |
| `database/01_create_database.sql`、`03_insert_data.sql` | A | 建库与测试夹具/初始化顺序 |
| `docs/ER_Analysis.md` 去重、EnrollmentYear/宿舍区修正；PNG 补 NN；docx 年份类型/唯一约束口径 | A | 测试预期和答辩口径一致 |
| main 的设计资料同步到 develop | A/项目负责人 | B 从 develop 建分支后能读到设计依据 |
| `backend/app/main.py`、`database.py`、`requirements.txt`、`models/**`、C 的四个基础 CRUD 及异常包装 | C | B 的接口挂载、数据库连接、班级列表、统一响应 |
| `frontend/package.json`、`vite.config.js`、`main.js`、`App.vue`、`router/index.js`、`api/index.js`、布局/导航、四个基础页面、`CheckDepartment.vue` | C | B 的页面集成和风格一致 |
| `sp_CheckDepartmentCount` 与 `POST /api/departments/check-count` | C | 与 B 的触发器维护人数形成“自动维护 + 核验”的闭环；B 不接管 |
| `Student_Club` 维护接口/页面是否纳入系统 | A/C 决策；如纳入由 C | 学会统计的演示数据和删除关联处理 |
| `tests/test_cases.md`、`tests/test_records.md`、Apifox 用例 | D | 测试记录与验收 |

### 10.3 本轮（第二批）仓库状态说明

- 已在本地从 develop（efa4f2e）创建并切换到 `feature/b-db-objects`；`main`、`develop` 未修改。后续已推送到个人 fork 并创建草稿 PR #7，未合并。
- 本批新增/修改：`docs/B成员开发计划.md`、`database/04_create_views.sql`、`database/05_create_triggers.sql`、`database/06_create_procedures.sql`、`database/tests/**`（含 baseline 只读副本、测试迁移、过程测试、并发脚本、日志、README、RUN_RECORD）。公共表结构、A 的建表脚本、C 的公共框架均未修改。
- 已安装 MySQL 8.0.46（服务器+命令行客户端），未改动 SQL Server；未安装项目依赖（Python/npm）。已连接的是本次新建的 MySQL 测试库 `studentms_b_test_20261220`，未连接现有业务库；已实际执行第一批 T01~T13、T20a、T21、T22 和第二批 T14~T19、T20b、T24a/b/c、T25 及并发/超长/OUT 场景并记录。root 密码已由用户自行设置并验证无密码登录失败。
- 第四个班级改系触发器仍未开始；T23 不在本批范围。B 的两个 FastAPI 接口已在第三批实现/验证，两个 Vue 页面已在第四批独立测试入口完成构建/浏览器/数据库核验；C 的公共前端框架仍为空，页面尚未挂入 C 的正式布局/路由。
- 本批在 `feature/b-db-objects` 做本地提交（不推送、不合并）；提交号见最终交付说明。公共表结构的 `ON UPDATE CASCADE` 仅测试迁移，仍待 A/C 批准；C 的公共分支尚未合并 B 改动，C 的远程 `06_create_procedures.sql`（2 参数结果集版）与 B 的 `06`（3 参数 OUT 版）需先协调；公共前端、06 统一、外键确认和完整系统联调见 `docs/B_final_integration.md`。

---

## 11. 给学生的说明（答辩可用）

**B 整体做了什么**：可以把系统想成三层。最底层是 MySQL，里面有三样“自动工具”：一个视图像一张自动更新的统计报表，列出每个学会和它的人数；三个触发器像自动计数器，学生一入学、退学或转班，班级和系的人数就自动改对；一个存储过程像“班号更名窗口”，把旧班号换成新班号，同时把学生档案里的班号一起换掉，最后告诉你这个班还有多少人。中间一层是 FastAPI，它只负责把页面请求转成对数据库的调用：统计页读视图，改号页调用存储过程；它不自己算人数，也不代替数据库执行高级对象。最上层是两个 Vue 页面：一个展示学会统计，一个提交班号修改并显示数据库返回的真实结果。最后再加测试，证明这些自动工具在边界情况下也正确。

**为什么分这些步骤**：
1. **先做数据库对象，再做接口，最后做页面**。因为人数、统计和改号的权威结果都在 MySQL 里。如果先写页面再“补”数据库，容易出现页面显示对了、数据库其实错了的情况；反过来，数据库对象先通过 SQL 测试，接口只是把已经验证的结果传出来，页面只是展示，出错时也容易定位。
2. **人数只让触发器维护，后端绝不重复加减**。触发器在数据库内部、和学生的新增/删除/转班在同一个事务里执行，即使从不同入口操作（页面、接口、DBeaver）也能保持一致；如果后端也加减一次，同一个学生就会被算两次。
3. **改班号必须改外键策略，而不是关约束**。当前数据库规定“学生必须指着一个存在的班级”。如果直接把班级的主键改掉，数据库会拒绝，因为学生还在指着旧班号。正确做法是让“班级主键更新”自动带上学生（ON UPDATE CASCADE），再在存储过程里用事务一次性完成。关闭外键检查、删外键、临时关触发器虽然能让演示暂时“跑通”，但会留下不一致数据，也违反项目规范。
4. **改班号和学生转班是两件事**。改班号是“同一个班换个名字”，班级不变、学生数不变；转班是“学生从 A 班去 B 班”，两个班都存在，人数会变。分开做，才能分别测试、分别解释。
5. **先准备初始化顺序，再导入数据**。如果先插入学生并写好人数、后来才装触发器，或者装了触发器又重新插入带人数的数据，都会把人数算错。所以要规定“先建对象，再装触发器，再导入数据（人数列不写，让触发器自动加）”，并在导入后跑一致性查询。
6. **测试用独立测试库**。测试会故意制造错误（重复主键、无效外键、改班号冲突、强制中断等），不能用真实业务数据来试。每个用例都写清楚前置数据、操作、预期结果和核验 SQL，这样答辩时能指着结果说“为什么正确”，而不是只说“页面显示成功”。

**答辩时可主动说的三点**：
- 学会统计视图用 `Club LEFT JOIN Student_Club`，并用 `COUNT(sc.StudentID)`，所以空学会不会丢、人数不会变成 1。
- 触发器只在 `Student` 的 INSERT/DELETE/UPDATE 上维护人数；普通属性修改不触发人数变化；后端不重复加减。
- 班号修改的困难在于外键：事务本身不能绕过 RESTRICT，所以需要外键 `ON UPDATE CASCADE`；存储过程负责事务，修改 Class 主键后学生自动跟随；MySQL 的级联更新不会触发学生触发器，所以人数不会被误改（实际环境测试验证）。

---

## 12. 待确认事项（分组，避免全部阻塞视图/触发器）

### 12.1 当前必须确认（只影响本批验证/基线切换）

| 事项 | 建议/推荐 | 需要谁 |
|---|---|---|
| MySQL 8.0 测试环境与测试库权限 | **已解决**：MySQL 8.0.46 已安装，测试库/专用账号已建，T01~T13/T20a/T21/T22 已通过；详见 RUN_RECORD | 已完成 |
| 测试基线副本方式 | 当前用 main 56eb860 的只读副本（SHA-256 已记录）；A 交付 `02_create_tables.sql` 后切换并删除副本 | A |
| 初始化顺序 | 本批测试用“表→视图→触发器→夹具（人数列默认 0）”；最终 `03_insert_data.sql` 是否按此，需 A 确认 | A |

### 12.2 `sp_ChangeClassID` 公共化/接口集成时必须确认

| 事项 | 建议/推荐 | 需要谁 |
|---|---|---|
| `Student.ClassID` 外键更新策略 | `ON UPDATE CASCADE ON DELETE RESTRICT`；否则非空班改号无法合法完成 | A、C |
| 班号修改事务归属 | 推荐存储过程负责；后端 AUTOCOMMIT 调用；不混用两套事务 | C |
| 过程参数超长策略 | IN 参数放宽（≥`VARCHAR(64)`）+ 过程体内 `CHAR_LENGTH` 拒绝；API 先校验 ≤20；实测直接 CALL/API 错误码 | A/C（确认设计） |
| `Class.DeptID` 是否可修改 | 可修改则增补 `trg_Class_UpdateDept`；否则 C 接口禁止修改 | A、C |
| `ROW_COUNT()` 与级联/Class 触发器 | 不依赖 `ROW_COUNT()`；用锁定旧行+当前读复核旧行消失/新行属性一致；`ROW_COUNT` 仅诊断，需实测 | A/C（环境） |
| 并发三场景 | T24a/T24b/T24c 必须实测；失败方数据状态也要核验 | B/D |

### 12.3 后续接口/页面集成时确认

| 事项 | 建议/推荐 | 需要谁 |
|---|---|---|
| API 字段/包装/状态码 | PascalCase + `{code,message,data}`；校验失败 400/422 统一约定 | C |
| 路由顺序与共享文件边界 | B 独立路由器；C 在 main.py 先挂 B 路由器；06 文件追加不覆盖 | C |
| 删除有 `Student_Club` 关联的学生/学会 | 保留 DB RESTRICT；事务内先删关联（前端明确提示）或返回 409 | C、D |
| `Student_Club` 维护接口/页面 | 建议最小加入/退出接口或明确仅初始化数据；B 不接管 | A、C |
| 系人数核验页 `CheckDepartment.vue` | 推荐随 C 的游标 SP+接口归 C；B 协助联调 | A、C |
| 两个 B 页面的路由/菜单 | 由 C 的 router/layout 定义；B 按实际约定接入 | C |
| 公共框架交付 | `database.py`/engine、异常包装、前端脚手架/布局/Axios、`GET /api/classes` 返回 `StudentCount` | C |
| 数据库名/测试库命名 | 统一命名；B 只读环境变量 | A、C |
| 测试依赖 | pytest/httpx/MySQL 驱动如何加入 requirements | C |
| 设计文档与同步 | ER 去重/年份/唯一约束/宿舍区；main→develop 同步负责人和时间 | A/负责人 |
| 高级功能页面分工 | 总表需要加“系人数核验页归 C”的例外说明 | A、C |
| 测试记录格式/验收时间 | 与 D 确认；B 提供 SQL/API 材料 | D |

---

*本版到此结束。视图、三个学生触发器、`sp_ChangeClassID`、仅测试库的外键迁移已在 MySQL 8.0.46 隔离测试库通过第一、二批测试；B 的两个 FastAPI 接口已在当前分支的 C 框架上通过第三批 28 项接口测试和 live HTTP；B 的两个 Vue 页面已在独立测试入口通过构建、21 个真实浏览器场景和数据库改号核验。详见 `database/tests/RUN_RECORD.md`、`backend/tests/RUN_RECORD.md`、`frontend/tests/b-pages/RUN_RECORD.md` 与 `docs/B_final_integration.md`。C 的公共前端仍未交付、公共表结构/06/外键/游标过程/完整系统联调仍未完成；C 的远程 `06` 与 B 的 3 参数 OUT 过程冲突必须在合并前解决。*
