# B 最终集成材料：冲突、推荐方案与待确认事项

> 日期：2026-12-21
> 结论：B 的数据库对象、后端两个接口、两个 Vue 页面均已有独立验证；**公共 06、外键变更、C 公共前端/后端整合和完整系统联调尚未完成，不能称为完整系统已验收。**
>
> 配套交接文档：[B成员交付说明.md](B成员交付说明.md)、[B测试对应关系.md](B测试对应关系.md)、[B集成交接清单.md](B集成交接清单.md)、[B_转发消息与PR草稿.md](B_转发消息与PR草稿.md)。

## 1. 当前分支与远程事实

- 本地分支：`feature/b-db-objects`；保留已有提交；未改本地 `main`（`56eb860`）和 `develop`（`efa4f2e`）；未 push、未 merge。
- 最近一次远程核对：
  - `origin/develop` = `788159ecfa10`，包含 C 的 FastAPI 后端和 C 的 `sp_CheckDepartmentCount`；
  - `origin/main` = `2f6ef9365886`，PR#6 revert 后 backend/frontend 为空；
  - 当前分支已引入 C 的 backend 框架、文档和 `docs/API_Documentation.md` 用于验证；C 的公共分支未被修改。
- C 的**公共前端仍为空**：`frontend/package.json`、`vite.config.js`、`src/main.js`、`App.vue`、`router/index.js`、`api/index.js` 及 C 的基础页面均为 0 字节。B 只实现了 `ClubStatistics.vue` 与 `ChangeClass.vue`，并用 `frontend/tests/b-pages/` 独立测试入口验证。详见 `frontend/tests/b-pages/RUN_RECORD.md` 与 `logs/public_frontend_missing.txt`。

## 2. 06 存储过程冲突（必须由 A/C 共同确认，B 不擅自选择）

C 的远程 `origin/develop` 中 `database/06_create_procedures.sql` 与 B 分支不一致：

| 项目 | C 远程 develop 06 | B 分支 06 |
|---|---|---|
| `sp_ChangeClassID` 签名 | 2 参数 `(IN old, IN new)` | 3 参数 `(IN old, IN new, OUT student_count)` |
| 返回人数方式 | SELECT 结果集 `student_count` | OUT 参数 `@b_student_count` |
| 过程事务 | `START TRANSACTION / COMMIT / ROLLBACK` | 同左 |
| 锁/并发处理 | 未有 B 的学生行锁顺序与完整验证 | 先锁旧班学生行再锁 Class；T24 等已验证；仅代表已覆盖场景不保证所有路径无死锁 |
| `sp_CheckDepartmentCount` | 包含 | B 分支未包含（B 不实现该游标过程） |
| 外键 `ON UPDATE CASCADE` | 在 06 中通过 ALTER 重建 | 通过 `database/tests/migrations/` 的测试迁移实现，公共 02 未改 |

**推荐方案（仅供 A/C 共同确认，不是 B 已决定）**：

1. 保留 B 的 **3 参数 OUT 版** `sp_ChangeClassID`（后端接口按 OUT/事务约定适配、已通过真实 MySQL/接口/页面验证）；
2. 由 C 将其 `sp_CheckDepartmentCount` 追加到统一后的 06，保留 C 的游标过程；
3. 不在 06 中再做外键 DDL；外键变更由 A 在公共建表脚本/ER 文档中按审批结果统一修改，B 的测试迁移仅保留在测试库；
4. 统一后必须重跑：数据库 T01~T25、后端 28 项接口测试、前端页面回归、完整系统联调。

**尚待共同确认的决定**：

- 公共 06 最终采用哪个 `sp_ChangeClassID`（推荐 B 的 3 参数 OUT，但需 C 同意并更新 C 的调用方/文档）；
- `Student.ClassID` 外键是否批准改为 `ON UPDATE CASCADE ON DELETE RESTRICT`，以及 A 修改 `02_create_tables.sql`/ER 文档的时间点；
- 06 是否保留外键 DDL（推荐移除，外键由 02 统一管理）；
- C 的 `sp_CheckDepartmentCount` 与 B 的过程合并后的文件头和文档归属。

## 3. 后端/接口冲突与适配

- C 的远程 `class_service.change_class_id` 原为 `CALL sp_ChangeClassID(:old,:new)` + `db.commit()`，与 B 3 参数 OUT/过程负责事务不一致。B 当前分支已修改为 `get_procedure_connection` + 3 参数 CALL + 清空/读取 OUT + 关闭结果集 + 不 commit + 不自动重试；C 必须合并这组改动，否则会与 B 的 06 不兼容。
- C 的 `GET /api/clubs/statistics` 实现符合约定（视图、排序、空学会），B 保留并验证；B 页面直接使用。当前 B 页面为真实接口封装，不是用前端重新统计人数。
- 错误状态：B 当前接口把旧号不存在映射 404、新号冲突/并发冲突映射 409、相同/非法映射 400、未知数据库错误 500；C 的公共 API 文档/B 分支文档已补充 409。C 需要同步其公共文档并确认最终状态码。
- B 分支已包含 C 的 `sp_CheckDepartmentCount` 调用接口，但当前测试库/06 未安装该过程；该 C 接口不在 B 本轮验证范围，合并 06 后由 C/D 验证。

## 4. 前端冲突与最小集成

C 的公共前端缺失，B 没有另建正式公共前端；B 已交付：

- `frontend/src/views/ClubStatistics.vue`
- `frontend/src/views/ChangeClass.vue`
- `frontend/src/api/advanced.js`
- `frontend/tests/b-pages/**`（独立测试入口、截图、构建/浏览器/数据库记录）

C 将来需要补：

- `frontend/package.json`、`vite.config.js`、`src/main.js`、`App.vue`；
- 公共布局/导航、全局字体/颜色/间距；
- `frontend/src/router/index.js` 中注册 B 的两个页面（建议路径 `/clubs/statistics`、`/classes/change-id`，以 C 的路由表为准）；
- `frontend/src/api/index.js` 统一 Axios 实例。B 的 `advanced.js` 已按 `@/api/index` 导入；测试入口用 alias 提供测试实例；
- 其他 C 基础页面。

B 页面使用 Element Plus 组件和 scoped 样式，未新建公共布局/全局主题；页面标题、统计卡、表格、表单、当前班级卡、确认框和成功结果已做视觉优化，并针对窄窗口测试。它们可以直接在 C 的布局内渲染，但需要 C 提供公共 Axios 实例和路由挂载后才能称为公共前端集成完成。视觉前后对比与“保留/替换”说明见 [B视觉优化说明.md](B视觉优化说明.md)。

**高级功能页面归属补充**：README 分工总览写“高级功能页面 B 主”，但 B 的详细任务只写“参与高级功能页面的接口对接”，C 的详细任务没有单列系人数核验页面，也没有看到单独的页面交接依据。因此 `CheckDepartment.vue` 当前标记为**归属待明确**；B 本轮只完成 `ClubStatistics.vue`、`ChangeClass.vue`，不接管 C 的游标存储过程、`POST /api/departments/check-count` 或该页面。需要 A/C 在交接时明确。

## 5. 贡献归属（准确标注）

- **学会统计接口**：C 的远程 `api/clubs.py` + `club_service.get_club_statistics` 实现；B 保留、复核并验证视图/排序/空学会行为，B 页面负责展示、加载/失败/刷新状态。
- **班号修改接口**：数据库过程与 3 参数 OUT/事务/锁顺序由 B 完成；C 提供初始路由/服务骨架，B 将其从 2 参数 + `db.commit()` 适配为 B 的调用与 AUTOCOMMIT 连接；B 页面负责列表加载、输入校验、确认、结果和失败状态。
- **页面**：两个 Vue 页面及 B API 模块由 B 编写；测试入口、构建日志、截图、浏览器测试和数据库核验由 B 完成。
- **C 公共前端**：尚未交付，不能把 B 的独立测试入口算作 C 的布局/路由/Axios 集成。

## 6. 依赖安装说明

交付命令使用 HTTPS 包源，不使用 HTTP 源或 `--trusted-host`：

```powershell
# 后端
cd backend
.\.venv\Scripts\python.exe -m pip install -r tests\requirements-test.txt

# 前端独立测试入口
cd frontend\tests\b-pages
npm install
npm run build
```

如 npm 默认源不可用，使用 HTTPS 镜像（示例 `https://registry.npmmirror.com/`），不要使用 HTTP 加 `--trusted-host`。`package-lock.json` 中的 tarball URL 已统一为 HTTPS。

## 7. 最终尚未完成事项

1. 公共 `database/06_create_procedures.sql` 统一：保留 C 的 `sp_CheckDepartmentCount`，决定 `sp_ChangeClassID` 最终版，统一外键 DDL/迁移。
2. 公共外键变更审批：A 的 `02_create_tables.sql`/ER 文档是否修改，B 测试迁移仍仅为测试用途。
3. C 公共后端合并：把 B 的 `procedure_db.py`、`class_service.change_class_id`、`api/classes.py` 改号路由和相应文档合并到公共分支；确认 C 的部门核验接口。
4. 公共前端框架：C 的 package/main/App/router/layout/Axios 实例和基础页面；把 B 两个页面注册进 C 的路由和布局，使用 C 的 `api/index.js`。
5. 完整前后端联调、C 的四个 CRUD + 部门核验 + B 两个页面的端到端测试、D 的验收记录。
6. 全量回归：数据库 T01~T25（含 C 游标过程）、后端接口、前端浏览器、公共表结构审批后的迁移。

上述事项未完成前，不把 B 独立测试结果表述为“公共系统已合并”或“全部验收通过”。
