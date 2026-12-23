# Student Management System

## 1. 项目简介

本项目是数据库课程设计项目，旨在设计并实现一个学生管理系统，完成系、班级、学生、学会等信息的管理。

项目采用前后端分离架构，以 MySQL 作为数据库管理系统，通过 Python FastAPI 提供后端 API，使用 Vue 3 构建前端用户界面。

项目重点不仅包括基本数据的增删改查，还需要实现数据库视图、触发器、存储过程等功能。

### 主要功能

1. 学生信息管理：新增、查询、修改、删除学生。
2. 班级信息管理：维护班级及所属系的信息。
3. 系信息管理：维护系的基本信息。
4. 学会信息管理：维护学会基本信息。
5. 学会人数统计：通过数据库视图统计各学会的学生人数。
6. 班级及系人数维护：通过触发器自动维护人数。
7. 班号修改：通过存储过程修改班号及相关记录。
8. 系人数核验：通过游标存储过程检查并修正系人数。

---

## 2. 技术栈

| 模块           | 技术         |
| -------------- | ------------ |
| 数据库         | MySQL 8.0    |
| 数据库管理工具 | DBeaver      |
| E-R 图         | draw.io      |
| 后端语言       | Python       |
| 后端框架       | FastAPI      |
| 数据库连接     | SQLAlchemy   |
| 前端框架       | Vue 3        |
| 前端构建工具   | Vite         |
| UI 组件库      | Element Plus |
| HTTP 请求      | Axios        |
| API 测试       | Apifox       |
| 代码编辑器     | VS Code      |
| 版本管理       | Git          |
| 远程仓库       | Gitee        |

## 3. 项目目录

暂定的，可以根据自己任务需要修改。

```text
StudentManagementSystem/
├── README.md
├── .gitignore
├── .env.example
│
├── database/
│   ├── README.md
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   ├── 03_insert_data.sql
│   ├── 04_create_views.sql
│   ├── 05_create_triggers.sql
│   ├── 06_create_procedures.sql
│   ├── 07_create_cursor_procedures.sql
│   ├── 08_test.sql
│   └── er/
│
├── backend/
│   ├── README.md
│   ├── requirements.txt
│   ├── app/
│   │   ├── main.py
│   │   ├── database.py
│   │   ├── models/
│   │   ├── schemas/
│   │   ├── api/
│   │   └── services/
│   └── tests/
│
├── frontend/
│   ├── README.md
│   ├── package.json
│   ├── vite.config.js
│   └── src/
│       ├── main.js
│       ├── App.vue
│       ├── router/
│       ├── api/
│       ├── components/
│       ├── layouts/
│       ├── views/
│       └── assets/
│
├── docs/
│   ├── Database_Design.md
│   ├── ER_Analysis.md
│   ├── API_Documentation.md
│   ├── Development_Guide.md
│   ├── Test_Report.md
│   ├── User_Manual.md
│   └── Presentation/
│
└── tests/
    ├── test_cases.md
    └── test_records.md
```

## 4. 数据库设计

项目采用五张基本关系表：

| 表名         | 说明               | 主键               |
| ------------ | ------------------ | ------------------ |
| Student      | 学生信息           | StudentID          |
| Class        | 班级信息           | ClassID            |
| Department   | 系信息             | DeptID             |
| Club         | 学会信息           | ClubID             |
| Student_Club | 学生参加学会的联系 | StudentID + ClubID |

### 表之间的联系

- 一个系对应多个班级（1:N）。
- 一个班级对应多个学生（1:N）。
- 一个学生可以参加多个学会。
- 一个学会可以有多个学生（M:N）。

Student_Club 用于实现学生与学会之间的多对多联系，其中 JoinYear 表示入会年份。

### 数据库高级对象

| 对象     | 名称建议                | 功能                   |
| -------- | ----------------------- | ---------------------- |
| 视图     | v_ClubStudentCount      | 统计每个学会的学生人数 |
| 触发器   | trg_Student_Insert      | 新增学生时维护人数     |
| 触发器   | trg_Student_Delete      | 删除学生时维护人数     |
| 触发器   | trg_Student_Update      | 学生转班时维护人数     |
| 存储过程 | sp_ChangeClassID        | 修改班号并返回人数     |
| 存储过程 | sp_CheckDepartmentCount | 使用游标核验系人数     |

注意：以上数据库对象必须真实创建在 MySQL 中，不能使用后端代码模拟替代。

---

## 5. 小组成员及任务分工

本项目采用四人协作开发模式。每位成员有明确的主要负责模块，同时需要配合其他成员完成接口联调和系统测试。

### 成员 A：数据库设计与数据库基础

**主要职责：数据库设计、关系模式及数据库基础实现。**

具体任务：

1. 根据课程需求分析实体、属性及实体之间的联系。
2. 使用 draw.io 绘制 E-R 图。
3. 完成 E-R 图到关系模式的转换。
4. 根据规范化理论分析函数依赖及关系模式分解。
5. 确定五张基本表的字段、数据类型、主键和外键。
6. 编写数据库创建、基本表创建 SQL。
7. 编写初始化测试数据。
8. 整理数据库设计文档。

协助任务：

- 协助其他成员检查 SQL。
- 协助排查数据库连接及数据完整性问题。
- 参与数据库测试和系统联调。

主要交付成果：

- E-R 图及源文件。
- 关系模式设计。
- 数据库建表脚本。
- 初始化数据脚本。
- 数据库设计说明文档。

### 成员 B：数据库高级对象与后端核心功能

**主要职责：MySQL 高级对象及相关后端接口。**

具体任务：

1. 创建学会人数统计视图。
2. 创建学生新增、删除、转班对应的触发器。
3. 实现班号修改存储过程。
4. 编写上述数据库对象的测试 SQL。
5. 使用 FastAPI 实现高级数据库对象的调用接口。
6. 配合成员 C 统一后端接口规范。
7. 参与高级功能页面的接口对接。

协助任务：

- 协助成员 C 调试后端数据库访问。
- 协助成员 D 验证数据库高级对象。
- 参与系统整体联调。

主要交付成果：

- 视图 SQL。
- 触发器 SQL。
- 班号修改存储过程 SQL。
- 对应 FastAPI 接口。
- 高级功能测试记录。

### 成员 C：后端基础业务与前端主要开发

**主要职责：基础 CRUD 后端及前端整体架构。**

具体任务：

1. 实现学生、班级、系、学会四个模块的基础 CRUD API。
2. 实现系人数核验存储过程的调用接口。
3. 创建 FastAPI 项目基础结构。
4. 使用 Vue 3 和 Vite 初始化前端项目。
5. 配置 Element Plus 和 Axios。
6. 设计系统整体布局、导航和页面路由。
7. 实现学生、班级、系、学会四个基本管理页面。
8. 负责前后端主要接口对接。

协助任务：

- 指导成员 D 完成分配的前端页面。
- 与成员 B 协调 API 规范。
- 参与系统集成和问题排查。

主要交付成果：

- FastAPI 基础业务接口。
- Vue 3 前端项目框架。
- 系统公共布局和路由。
- 四个基本信息管理页面。
- 前后端对接代码。

### 成员 D：系统测试、文档及前端协作

**主要职责：测试验证、项目文档与辅助开发。**

具体任务：

1. 整理和补充数据库测试数据。
2. 使用 DBeaver 检查表结构及完整性约束。
3. 使用 Apifox 测试后端 CRUD 接口。
4. 编写视图、触发器和存储过程的测试用例。
5. 验证学生新增、删除、转班后人数是否正确变化。
6. 验证没有学生的学会是否能够显示为 0。
7. 验证系人数核验及自动修正功能。
8. 在成员 C 的协助下，完成分配的前端业务页面或交互模块。
9. 配合前后端联调，记录和整理系统问题。
10. 整理系统测试报告、用户使用说明和课程设计报告。
11. 协助制作答辩 PPT 和演示流程。

主要交付成果：

- 数据库测试用例。
- API 测试记录。
- 系统测试报告。
- 辅助前端页面。
- 用户使用说明。
- 课程设计报告及答辩材料。

### 分工总览

| 工作内容         | A    | B    | C    | D    |
| ---------------- | ---- | ---- | ---- | ---- |
| E-R 图与关系模式 | 主   | 协助 |      |      |
| 数据库建表       | 主   | 协助 | 协助 | 协助 |
| 初始化数据       | 主   | 协助 |      | 协助 |
| 视图与触发器     | 协助 | 主   | 协助 | 测试 |
| 班号修改存储过程 |      | 主   | 协助 | 测试 |
| 游标存储过程     | 协助 | 协助 | 主   | 测试 |
| 基础 CRUD 后端   |      | 协助 | 主   | 测试 |
| 高级功能后端     |      | 主   | 协助 | 测试 |
| 前端整体架构     |      | 协助 | 主   |      |
| 基本管理页面     |      | 协助 | 主   | 协作 |
| 高级功能页面     |      | 主   | 协助 | 协作 |
| API 测试         |      | 协助 | 协助 | 主   |
| 系统联调         | 协助 | 主   | 主   | 协助 |
| 项目文档与答辩   | 协助 | 协助 | 协助 | 主   |

---

## 6. 开发流程

项目按照以下顺序推进：

### 第一阶段：统一设计

- 确认 E-R 图。
- 确认关系模式和字段。
- 确认主键、外键和完整性约束。
- 确认技术栈和 API 规范。

### 第二阶段：数据库实现

- 创建数据库和基本表。
- 插入测试数据。
- 创建视图、触发器和存储过程。
- 验证数据库对象功能。

### 第三阶段：后端开发

- 创建 FastAPI 项目。
- 配置 MySQL 连接。
- 实现基础 CRUD。
- 实现高级数据库对象调用接口。
- 使用 Apifox 测试接口。

### 第四阶段：前端开发

- 创建 Vue 项目。
- 配置 Element Plus。
- 实现页面布局及路由。
- 开发基本管理页面。
- 开发高级功能页面。
- 对接后端 API。

### 第五阶段：系统联调

- 检查前后端通信。
- 检查数据库操作结果。
- 检查触发器及存储过程。
- 处理异常和边界情况。

### 第六阶段：验收准备

- 完成测试报告。
- 完成用户使用说明。
- 完成课程设计报告。
- 准备答辩 PPT 和系统演示。

---

## 7. Agent 辅助开发规范

本项目允许使用 Claude Code、Codex、Cursor 等 Agent 辅助开发。

但必须遵循以下约束：

1. Agent 必须先阅读本项目 README 和相关模块文档。
2. 不得擅自修改已经确定的数据库表结构。
3. 不得擅自修改字段名称、主外键关系和数据类型。
4. 不得擅自修改已经约定的 API 路径及参数。
5. 不得擅自更换项目技术栈。
6. 不得使用程序模拟 MySQL 视图、触发器和存储过程。
7. 修改公共模块前必须与相关负责人沟通。
8. 生成的代码必须经过实际运行和测试。
9. 完成任务后必须说明修改文件、实现方式和测试结果。

Agent 负责辅助实现，项目成员必须理解并能够解释自己负责的代码。

---

## 8. API 统一规范

后端接口统一使用 `/api` 前缀。

| 功能         | 方法                | 路径                         |
| ------------ | ------------------- | ---------------------------- |
| 学生列表     | GET                 | /api/students                |
| 学生详情     | GET                 | /api/students/{id}           |
| 新增学生     | POST                | /api/students                |
| 修改学生     | PUT                 | /api/students/{id}           |
| 删除学生     | DELETE              | /api/students/{id}           |
| 班级管理     | GET/POST/PUT/DELETE | /api/classes                 |
| 系管理       | GET/POST/PUT/DELETE | /api/departments             |
| 学会管理     | GET/POST/PUT/DELETE | /api/clubs                   |
| 学会人数统计 | GET                 | /api/clubs/statistics        |
| 班号修改     | POST                | /api/classes/change-id       |
| 系人数核验   | POST                | /api/departments/check-count |

所有接口的请求参数和返回格式应在 API 文档中统一记录。

前端不得直接连接 MySQL，只能通过后端 API 获取和修改数据。

## 9. GitHub 协作规范

本项目使用 **Git 进行版本控制，GitHub 进行代码托管和团队协作**。所有成员通过个人功能分支完成开发，再通过 Pull Request 将代码合并到团队集成分支 `develop`。

基本原则：

- `main`：项目稳定版本，不直接在此分支开发。
- `develop`：团队日常集成分支。
- `feature/*`：每位成员进行具体任务开发的分支。
- 所有功能代码必须经过 Pull Request 才能合并到 `develop`。
- 不允许成员直接向 `main` 或 `develop` 推送个人开发代码。

### 9.1 获取项目代码（Clone）

```bash
git clone https://github.com/iswwala/StudentMS.git
```

进入项目目录：

```bash
cd StudentMS
```

查看当前分支：

```bash
git branch
```

首次克隆后，通常会自动处于 `main` 分支。

### 9.2 创建个人功能分支

**不要直接在 main 或 develop 上编写代码。**

每次开始新任务前，先切换到 `develop`，并获取最新代码：

```bash
git switch develop
git pull origin develop
```

然后创建自己的功能分支：

```bash
git switch -c feature/你的任务名称
```

例如：

```bash
git switch -c feature/student-api
```

常见分支命名：

| 开发内容     | 分支名称示例                |
| ------------ | --------------------------- |
| 数据库设计   | `feature/database-design` |
| 学生管理接口 | `feature/student-api`     |
| 班级管理接口 | `feature/class-api`       |
| 前端学生页面 | `feature/student-page`    |
| 测试功能     | `feature/api-test`        |

查看当前分支：

```bash
git branch
```

带有 `*` 的分支就是当前所在分支。

一个成员可以创建多个功能分支，但不同任务尽量分开管理。

### 9.3 开发完成后提交代码（Commit）

在自己的功能分支上修改代码。

完成一项相对独立的工作后，执行：

**第一步：查看修改情况**

```bash
git status
```

**第二步：将需要提交的文件加入暂存区**

```bash
git add .
```

也可以只添加指定文件：

```bash
git add backend/app/api/students.py
```

**第三步：提交修改**

```bash
git commit -m "feat: add student CRUD API"
```

**第四步：将本地提交推送到 GitHub**

第一次推送该分支时：

```bash
git push -u origin feature/student-api
```

后续继续在同一分支提交时，只需要：

```bash
git push
```

注意：

- `git add`：选择本次准备提交的文件。
- `git commit`：将修改保存为本地版本记录。
- `git push`：将本地提交上传到 GitHub。
- Commit 不等于 Push，只有 Push 后其他成员才能在 GitHub 上看到这次提交。

### 9.5 Commit 提交信息规范

统一采用以下格式：

```text
<type>: <简短的英文描述>
```

常用类型：

| 类型         | 含义               | 示例                                   |
| ------------ | ------------------ | -------------------------------------- |
| `feat`     | 新增功能           | `feat: add student CRUD API`         |
| `fix`      | 修复问题           | `fix: correct class count update`    |
| `docs`     | 修改文档           | `docs: update database design`       |
| `test`     | 添加测试           | `test: add procedure test cases`     |
| `refactor` | 重构代码           | `refactor: optimize student service` |
| `style`    | 代码格式调整       | `style: format Python code`          |
| `chore`    | 工程配置或依赖调整 | `chore: update project dependencies` |

提交信息应当简洁、具体，避免使用 `update`、`modify` 等无法说明具体内容的描述。

### 9.6 创建 Pull Request（PR）

**Pull Request（PR）是将个人功能分支的代码提交给团队审查，并申请合并到目标分支的过程。**

代码推送到 GitHub 后，按照以下步骤操作：

1. 打开 GitHub 项目仓库。
2. 进入 `Pull requests` 页面。
3. 点击 `New pull request`。
4. 设置分支：

   - `base`：`develop`（准备合并到哪个分支）。
   - `compare`：自己的功能分支（从哪个分支提交代码）。
5. 检查代码差异，确认提交内容正确。
6. 填写 PR 标题和说明。
7. 点击 `Create pull request`。

PR 标题建议与 Commit 保持一致。PR 描述建议包含：

```text
## 本次修改
- 新增学生信息查询接口
- 新增学生信息添加、修改和删除接口

## 测试情况
- 已完成接口基本测试
- 已验证数据库连接

## 相关说明
- 无数据库结构变更
```

**提交 PR 后不要立即自行合并。** 由其他成员检查代码，重点关注：

- 是否符合项目统一的数据库结构和接口约定。
- 是否存在明显错误或重复代码。
- 是否影响其他模块。
- 是否完成必要的测试。
- 是否同步更新相关文档。

检查通过后，由项目负责人将代码合并到 `develop`。

### 9.7 合并前同步最新代码

如果开发期间其他成员已经向 `develop` 合并了新代码，你的功能分支可能落后于最新版本。

此时建议先同步：

```bash
git switch develop
git pull origin develop
```

再切回自己的功能分支：

```bash
git switch feature/student-api
```

将最新的 `develop` 合并进当前功能分支：

```bash
git merge develop
```

如果出现冲突：

1. Git 会提示发生冲突的文件。
2. 使用 VS Code 打开冲突文件。
3. 检查冲突内容，保留正确的代码，删除 Git 自动添加的冲突标记。
4. 保存修改后执行：

```bash
git add .
git commit -m "fix: resolve merge conflicts"
git push
```

然后回到 GitHub 对应的 PR 页面，检查是否已经更新。

如果没有冲突，`git merge develop` 可能会直接完成合并，不需要额外 Commit。

### 9.8 PR 合并完成后的清理

PR 成功合并到 `develop` 后，个人本地可以切回 `develop` 并同步最新代码：

```bash
git switch develop
git pull origin develop
```

删除已经完成的本地功能分支：

```bash
git branch -d feature/student-api
```

如果 GitHub 页面提供 `Delete branch` 按钮，也可以删除远程功能分支。

开始下一项任务时，再从最新的 `develop` 创建新的功能分支。

### 9.9 项目最终版本发布

当所有模块开发完成，并且完成整体联调和测试后，由项目负责人创建从 `develop` 到 `main` 的 Pull Request：

- `base`：`main`
- `compare`：`develop`

经过最终检查后合并，形成项目稳定版本。

### 9.10 团队协作注意事项

1. 每个人只在自己的功能分支上开发，不要直接修改 `main` 或 `develop`。
2. 开始新任务前，先同步最新的 `develop`。
3. 一次 Commit 尽量只包含一个相对独立的功能。
4. 不要将其他成员尚未完成的代码直接覆盖。
5. `.env` 等包含个人数据库密码的文件禁止提交，统一使用 `.env.example` 提供配置模板。
6. 数据库表结构、字段名称、接口路径或返回格式发生变化时，必须及时通知其他成员并同步更新文档。
7. PR 合并前必须确保代码能够运行，并完成相应测试。
8. 不确定某项修改是否会影响其他模块时，先与相关负责人沟通。
9. 使用 Claude Code、Codex 等 AI 编程工具时，也必须遵循本节规定，不允许 AI 未经确认直接修改公共分支或擅自改变项目约定。

### 9.11 完整协作流程速查

每次开发任务按照以下顺序执行：

```bash
# 1. 切换到 develop 并同步最新代码
git switch develop
git pull origin develop

# 2. 创建个人功能分支
git switch -c feature/student-api

# 3. 开发代码……

# 4. 查看修改情况
git status

# 5. 提交代码
git add .
git commit -m "feat: add student CRUD API"

# 6. 推送到 GitHub
git push -u origin feature/student-api
```

接下来：

1. 打开 GitHub 仓库。
2. 创建 Pull Request，目标分支选择 `develop`。
3. 等待其他成员检查代码。
4. 检查通过后合并 PR。
5. 删除已完成的功能分支。
6. 同步最新 `develop`，开始下一项任务。

**记住：Clone → Switch → Pull → Branch → Add → Commit → Push → Pull Request → Review → Merge。**

---

## 10. 本地运行方式

### 数据库

使用 MySQL 8.0 创建数据库，按照以下顺序执行 SQL：

```text
01_create_database.sql
02_create_tables.sql
03_insert_data.sql
04_create_views.sql
05_create_triggers.sql
06_create_procedures.sql
07_create_cursor_procedures.sql
08_test.sql
```

### 后端

进入 backend 目录：

```bash
python -m venv venv
```

激活虚拟环境后：

```bash
pip install -r requirements.txt
```

配置数据库连接环境变量，然后运行：

```bash
uvicorn app.main:app --reload
```

FastAPI 接口文档默认可以通过：

```text
http://127.0.0.1:8000/docs
```

访问。

### 前端

进入 frontend 目录：

```bash
npm install
npm run dev
```

根据 Vite 启动提示访问前端页面。

具体数据库账号、密码和连接地址以本地 `.env` 配置为准。

---

## 11. 项目共同约定

- 数据库设计是整个项目的基础，所有成员必须遵循统一的关系模式。
- 数据库高级对象必须由 MySQL 实际执行。
- 后端负责数据库访问和业务逻辑。
- 前端负责界面展示及用户交互。
- 所有前后端交互通过统一 API 完成。
- 各模块负责人需要维护对应的 README 或技术文档。
- 涉及公共接口、数据库结构的修改必须经过小组确认。
- Agent 生成的代码必须经过人工检查和测试。

**项目开发原则：先统一设计，再分模块开发；先保证数据库正确，再实现后端接口；接口稳定后进行前端开发；最后完成系统联调和测试。**
