# 前端修改记录

> 记录本项目前端相对原始骨架（`frontend/` 目录原本为 0 字节文件）所做的修改，
> 便于小组成员了解改动范围，以及后续排查、答辩说明。

---

## 2026-12-22 · 第一批：补齐前端骨架与全部页面

### 背景

接手时 `frontend/` 下除 `tests/b-pages/`（B 成员的独立测试入口）外，
`package.json`、`vite.config.js`、`src/main.js`、`src/App.vue`、`src/router/index.js`、
`src/api/index.js` 以及 8 个页面文件全部是 **0 字节的空文件**，整套前端无法启动。
`ClubStatistics.vue`、`ChangeClass.vue`、`api/advanced.js` 由 B 成员写好但未接入。

### 新增 / 补全的文件

| 文件 | 说明 |
| ---- | ---- |
| `frontend/package.json` | 依赖：vue 3.5 / vue-router / element-plus / axios / vite |
| `frontend/vite.config.js` | 配置 `/api` 代理到 `http://127.0.0.1:8000` |
| `frontend/index.html` | 应用入口页 |
| `frontend/src/main.js` | 挂载 Element Plus（中文 locale）+ 全局注册图标 |
| `frontend/src/App.vue` | 侧边栏布局（8 个菜单项 + 折叠） |
| `frontend/src/assets/main.css` | 全局样式：卡片、页面头、工具栏、提示等 |
| `frontend/src/router/index.js` | 8 个页面路由 + 404 |
| `frontend/src/api/index.js` | Axios 实例（统一响应 `{code, message, data}`，支持 `silentError`） |
| `frontend/src/api/students.js` | 学生模块接口 |
| `frontend/src/api/classes.js` | 班级模块接口（含班号修改） |
| `frontend/src/api/departments.js` | 系模块接口（含系人数核验） |
| `frontend/src/api/clubs.js` | 学会模块接口（含学会人数统计） |
| `frontend/src/views/StudentView.vue` | 学生管理：列表 / 搜索 / 筛选 / 分页 / 新增 / 编辑（转班）/ 删除 |
| `frontend/src/views/ClassView.vue` | 班级管理：CRUD + 查看该班学生 |
| `frontend/src/views/DepartmentView.vue` | 系管理：CRUD + 查看该系班级 |
| `frontend/src/views/ClubView.vue` | 学会管理：CRUD |
| `frontend/src/views/CheckDepartment.vue` | **系人数核验（第 7 条）**，原为 0 字节 |
| `frontend/src/views/Dashboard.vue` | 系统首页：统计卡片 + 各系/各学会人数 |
| `frontend/src/views/NotFound.vue` | 404 页面 |

### 配套修复（数据库 / 脚本）

| 文件 | 说明 |
| ---- | ---- |
| `database/07_create_cursor_procedures.sql` | **补回被移除的游标存储过程 `sp_CheckDepartmentCount`**。B 成员重写 `06_create_procedures.sql` 时该过程被删掉，而后端 `department_service.py` 仍在调用，导致 `/api/departments/check-count` 报 500。按 `06` 注释里的约定“由 C 使用独立文件承载”，单独放在本文件，未改动 B 的 `06`。（原文件名 `06b_...`，后统一改为 `07_...`，原 `07_test.sql` 顺延为 `08_test.sql`） |
| `start.ps1` / `stop.ps1` | 一键启动/停止前后端（检查 MySQL、拉起 uvicorn 与 vite、打印访问地址） |
| `.gitignore` | 补充 `.runtime/`、`.npm-cache/`、`frontend-build/node_modules/` 等运行时目录 |

### 验证

- 后端 24 个接口经前端代理验证：**49/49 通过**
- 第 7 条专项（改坏人数 → 核验 → 自动修正）：**10/10 通过**
- 前端构建：10 个页面全部编译通过

---

## 2026-12-22 · 第二批：学生「详细信息」弹窗

### 需求

数据库里学生的宿舍区需要沿 `Student → Class → Department` 两级才能查到
（学生表只有 `DormAreaOverride`，为空时取所属系的 `DormArea`），
希望在页面上**一次显示全**，不用手工查三张表。

### 改动文件

- `frontend/src/views/StudentView.vue`

### 具体内容

**表格新增两列**（不点弹窗也能看到）：

- 「所属系」：`class_id → dept_id` 关联出系号与系名
- 「宿舍区」：显示最终宿舍区；有个人覆盖的橙色高亮并标「特殊」，否则标注「继承系默认」

**新增「详情」按钮 + 弹窗**，分三块展示：

1. 基本信息：学号、姓名、年龄、**最终宿舍区**（标注「个人特殊宿舍区」/「继承所属系默认宿舍区」）
2. 所属班级信息：班号、专业名称、入学年份、班级人数
3. 所属系信息：系号、系名称、办公室地点、系人数、系默认宿舍区

底部一行说明**宿舍区来源**：
- 有覆盖：`学生个人设置 DormAreaOverride = xxx`
- 无覆盖：`沿 Student → Class → Department 取默认值 = xxx`

**实现方式（未改后端接口）**：

按 README 第 7 条“不得擅自修改已约定的 API 路径及参数”，
**没有改后端 `StudentOut`**。前端并行拉取 `GET /api/classes` 与 `GET /api/departments`
的全量表，在前端按 `student.class_id → class.dept_id → department.dorm_area` 关联计算。

### 验证

- 33 名学生全部能关联到班级与系，无断链
- 抽样核对：S001 张伟（继承 1号楼）、S003 李娜（覆盖 3号楼）、S018 高洁（覆盖 4号楼）均正确
- 构建通过；接口回归 49/49 + 第 7 条 10/10 仍通过

---

## 2026-12-23 · 数据库脚本重编号（06b → 07，测试脚本顺延）

| 原文件 | 新文件 |
| ---- | ---- |
| `database/06b_create_cursor_procedures.sql` | `database/07_create_cursor_procedures.sql` |
| `database/07_test.sql` | `database/08_test.sql` |

执行顺序变为：`01 → 02 → 03 → 04 → 05 → 06 → 07 → 08`（08 为可选测试脚本）。

同步更新了以下文件中的引用：

- `database/README.md`（脚本顺序表、注意事项；顺带修正两处过时描述：`06` 不再修改外键、`06` 只含 `sp_ChangeClassID`）
- `database/03_insert_data.sql`（注释里引用的 `07_test.sql` → `08_test.sql`）
- `database/07_create_cursor_procedures.sql`（文件头注释）
- `database/08_test.sql`（文件头注释）
- `frontend/README.md`、`frontend/CHANGELOG.md`
- `README.md`（目录树、执行顺序）
- `backend/README.md`（执行顺序、说明）
- `start.ps1`（提示文案 `01~06b` → `01~07`）

### 顺带修复：`08_test.sql` 的存储过程调用

改名后实际执行发现 `08_test.sql` 原第 80/86 行仍是旧版 2 参数调用
`CALL sp_ChangeClassID('TC03', 'TC09')`，而 B 成员已将 `sp_ChangeClassID` 改为
3 参数版本（2 IN + 1 OUT），导致脚本执行到第 80 行报
`ERROR 1318: Incorrect number of arguments ... expected 3, got 2`。

已改为用会话变量接收 OUT 参数：

```sql
SET @student_count = NULL;
CALL sp_ChangeClassID('TC03', 'TC09', @student_count);
SELECT @student_count AS student_count;
```

并同步修改了 3 行注释掉的异常用例。修复后 `08_test.sql` 完整执行通过、无 ERROR，
测试数据自动清理干净（执行前后均为 33 名学生，无 TD/TC/TS/TCL 残留）。

> 未改动 `docs/API_Documentation.md`：它只提到仍然存在的 `06_create_procedures.sql`，
> 不涉及本次改名的文件；且该文档曾被专门提交为“保持原样”，因此未触碰。

---

## 2026-12-22 · 上传前清理（安全）

推送 GitHub 前自查发现并修复：

| 问题 | 处理 |
| ---- | ---- |
| `start.ps1` 里**硬编码了数据库密码** | 改为从环境变量 `DB_PASSWORD` 或 `backend/.env` 读取，脚本内不再出现密码；未配置时给出明确提示 |
| `frontend-build/`（沙箱内构建副本，与 `frontend/` 重复）会被提交 | 已加入 `.gitignore`，整个目录不入库 |
| `start.ps1` / `stop.ps1` 重新编辑后丢失 UTF-8 BOM，Windows PowerShell 下中文可能乱码 | 已恢复为 UTF-8 BOM，并做语法检查 |

`frontend/README.md` 补充了“数据库密码怎么给”的说明。

---

## 2026-12-22 · 第三批：跨表筛选（班级↔学生、系↔班级）

### 需求

从班级看本班学生、从系看本系班级时，跳转过去后**要自动筛选出对应数据**，
而不是打开一个未筛选的完整列表。

### 问题根因

`ClassView`、`DepartmentView` 里的跳转已经带了 query
（`router.push({ path: '/students', query: { class_id: row.class_id } })`），
但**目标页面从未读取 `route.query`**，所以筛选条件丢失。

### 改动文件

- `frontend/src/views/StudentView.vue`
- `frontend/src/views/ClassView.vue`

### 具体内容

**StudentView**：

- `onMounted` 先调用 `applyRouteQuery()`，从 `route.query.class_id` 读取并写入筛选条件
- 用 `watch(() => route.query.class_id, ...)` 处理同一页面内 query 变化
- 新增 `clearFilter()`：清空筛选、`router.replace('/students')` 去掉地址栏 query、刷新列表
- 工具栏下方新增**筛选提示条**：`当前筛选班级：C01（计算机科学与技术 2024）` + 本班人数 + 「清除筛选」

**ClassView**：

- 同上，从 `route.query.dept_id` 读取并筛选
- 提示条显示 `当前筛选系：D01（计算机科学与技术系）` + 班级数 + 「清除筛选」

### 验证

- `GET /api/students?class_id=C01` → 4 人（S001–S004）
- `GET /api/classes?dept_id=D01` → 3 个班（C01、C02、C03）
- 各系班级数：D01=3、D02=3、D03=2、D04=2
- 构建通过

### 尚待确认：学会 → 学生 的筛选

后端目前**没有任何接口能返回“某个学会有哪些学生”**：

- `GET /api/clubs`、`GET /api/clubs/{id}` 只返回学会自身字段
- `GET /api/clubs/statistics` 只返回人数汇总
- `GET /api/students` 的返回字段里没有 `club_id`，也不支持按学会筛选
- `Student_Club` 表只在“删除学生/学会时一并清理入会记录”时被后端使用

按 README 第 7 条“不得擅自修改已约定的 API 路径及参数”，未擅自新增接口。
若要支持「学会 → 查看成员」，需要小组确认后由后端新增接口（例如
`GET /api/clubs/{club_id}/students` 或在 `/api/students` 增加 `club_id` 查询参数），
并同步更新 `docs/API_Documentation.md`。
