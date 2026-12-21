# B 成员交付说明

> 交接日期：2026-12-21
> 交付包：`E:\大学文件\B成员交付包_20261221\`
> 定位：**B 成员交接材料，不是可以直接覆盖整个公共仓库的完整系统。**

## 1. 一句话状态

B 的数据库对象、两个 FastAPI 接口、两个 Vue 页面均已完成独立验证；**C 的公共前端尚未交付，B 的改动尚未进入公共分支；公共 06、外键变更和完整系统联调尚未完成，因此不能称为完整系统已验收。** 当前代码已推送到个人 fork `Kaleido0303/StudentMS` 的 `feature/b-db-objects`，并创建草稿 PR #7（<https://github.com/iswwala/StudentMS/pull/7>），未合并。

## 2. B 独立实现的内容

- 数据库：`v_ClubStudentCount` 视图、三个学生触发器、`sp_ChangeClassID`（3 参数 OUT/过程负责事务/学生行优先锁）；测试库外键测试迁移与回滚。
- 数据库测试：T01~T13、T20a、T21、T22，以及 T14~T19、T20b、T24a/b/c、T25、并发/超长/OUT/大小写/空格/空班场景和第一批回归。
- 后端：`sp_ChangeClassID` 的 AUTOCOMMIT 连接、OUT 读取、结果集关闭、错误映射、不自动重试；C 的 `class_service.change_class_id` 从 2 参数/`db.commit()` 适配到 B 的 3 参数 OUT 版本；`backend/app/procedure_db.py`。
- 前端：`ClubStatistics.vue`、`ChangeClass.vue`、`advanced.js`，以及 `frontend/tests/b-pages/` 独立测试入口。
- 证据：数据库/后端/前端测试日志、12 张修改后真实浏览器截图 + `screenshots/before/` 中 12 张修改前截图、构建日志、MySQL 快照。

## 3. 复用 C 实现并由 B 验证的内容

- C 的 FastAPI 公共框架：`app.main`、engine/Session/get_db、统一响应、统一异常处理、模型/CRUD 路由、API 文档。
- C 的 `GET /api/clubs/statistics` 实现（视图查询、排序、空学会）：B 保留并验证，页面直接调用；B 不重写前端统计。
- C 的班级改号路由/服务骨架：B 只替换其调用方式，学生/系/学会 CRUD 未接管。
- C 的 `backend/README.md`、`docs/API_Documentation.md` 已作为集成依据；B 没有修改公共 `docs/API_Documentation.md`（已恢复为官方 v1.0），只在 `backend/README.md` 的 B 说明中记录 404/409 与官方 400 的差异，待 C 确认。官方 v1.0 仍把旧号不存在/新号已存在列为 400；B 当前接口映射 404/409，前端同时兼容 400/404/409。

**C 的公共前端没有可复用代码**：`frontend/package.json`、`vite.config.js`、`main.js`、`App.vue`、`router/index.js`、`api/index.js` 及 C 的基础页面均为 0 字节；B 测试入口使用的是测试布局/路由/Axios，不是 C 的公共前端。

## 4. 独立测试入口已通过的内容

- **数据库**：第一批、第二批全部计划测试及补充场景实际执行；最终一致性 V1/V2/V3/V3b 为 0，基准夹具恢复。
- **后端接口**：28 项 pytest 通过；真实 uvicorn HTTP 通过；测试库为 `studentms_b_test_20261220`。
- **前端页面**：Vite 构建成功（1685 modules；Element Plus 主包 >500 kB 的提示不阻断构建）；21 个浏览器场景（原有 18 个 + 加载/刷新 + 400 兼容 + 学生列表刷新失败）通过；真实 Chrome 159；实际请求均走 `http://127.0.0.1:5173/api/...` 代理到 8000；页面改号后 MySQL 核验通过。
- **Axios/端口适配**：`advanced.js` 请求路径统一 `/api/...`，测试实例 baseURL 留空；测试入口 Vite 代理到 8000；测试入口错误拦截器支持 B 的 `silentError`，B 页面只显示内联错误，避免全局 toast 重复。
- **改号后学生列表**：成功结果卡新增“受影响学生”，通过 `GET /api/students?class_id=新班号` 刷新；另派发 `studentms:class-id-changed` 事件供 C 的 StudentView 订阅。学生列表刷新失败与改号成功分离显示。
- **代表证据**：
  - `backend/tests/RUN_RECORD.md`、`backend/tests/logs/pytest_final.txt`
  - `database/tests/RUN_RECORD.md`、`database/tests/logs/`
  - `frontend/tests/b-pages/RUN_RECORD.md`、`frontend/tests/b-pages/logs/browser_results.json`
  - `frontend/tests/b-pages/logs/build.txt`
  - `frontend/tests/b-pages/logs/api_request_urls.txt`（实际观察到的 4 个请求 URL）
  - `frontend/tests/b-pages/logs/browser_results.json`（21 个场景的请求 URL、状态断言与数据库快照）

## 5. 代表截图

**学会人数统计（正常、空学会 0）**

![学会人数统计](../frontend/tests/b-pages/screenshots/stats-normal.png)

**班号修改确认**

![班号修改确认](../frontend/tests/b-pages/screenshots/change-confirm-dialog.png)

**班号修改成功结果**

![班号修改成功结果](../frontend/tests/b-pages/screenshots/change-success.png)

**业务错误提示（新班号已存在）**

![业务错误提示](../frontend/tests/b-pages/screenshots/change-conflict.png)

**窄窗口学会统计**

![窄窗口学会统计](../frontend/tests/b-pages/screenshots/stats-narrow.png)

文件：[stats-normal.png](../frontend/tests/b-pages/screenshots/stats-normal.png)、[change-confirm-dialog.png](../frontend/tests/b-pages/screenshots/change-confirm-dialog.png)、[change-success.png](../frontend/tests/b-pages/screenshots/change-success.png)、[change-conflict.png](../frontend/tests/b-pages/screenshots/change-conflict.png)、[stats-narrow.png](../frontend/tests/b-pages/screenshots/stats-narrow.png)；全部截图：[screenshots/](../frontend/tests/b-pages/screenshots/)。

截图只包含 B 测试入口页面和测试数据，不含密码、账号配置、桌面或无关窗口。截图中的深色页头是独立测试入口布局，不是 C 的公共布局。

视觉优化后的页面与 `screenshots/before/` 中的修改前截图一一对应；本次只改 B 两个页面和测试入口的 scoped 样式/测试入口页头，没有修改 C 的公共全局样式。修改前/后对比可作为验收时的效果说明。

## 6. 尚未完成的公共集成事项

1. 公共 `database/06_create_procedures.sql`：C 的 2 参数结果集版与 B 的 3 参数 OUT 版冲突；必须保留 C 的 `sp_CheckDepartmentCount` 并统一 `sp_ChangeClassID`。
2. 公共 `Student.ClassID` 外键策略：`ON UPDATE CASCADE / ON DELETE RESTRICT` 尚未获 A/C 批准；公共 `02`/ER 未改，B 的测试迁移不能当公共变更。
3. C 公共后端合并：`procedure_db.py`、`class_service.change_class_id`、`api/classes.py` 改号路由尚未进入公共分支。
4. C 公共前端：package/main/App/router/layout/public Axios/基础页面缺失；B 两个页面尚未挂入 C 的正式路由和布局。公共 Axios 必须是 baseURL 留空 + `/api` 路径 + 8000 代理，并建议识别 `silentError` 以免与 B 内联错误重复。
5. 公共错误约定：B 当前 404/409 与官方 v1.0 的 400 仍有差异；推荐采用 404/409/400/500 并同步文档，需 C 确认。B 前端兼容 400/404/409；未修改公共 API 文档。
6. C 的 StudentView 需在改号后刷新学生列表（重新请求或订阅 `studentms:class-id-changed`），B 页面只能保证自身“受影响学生”刷新。
7. `CheckDepartment.vue` 归属待明确：总表说高级功能页面 B 主责，B 详细任务只写“参与”，C 主责游标 SP/接口；没有明确交接依据，B 本轮不接管。
8. 完整系统联调：C 的四个 CRUD、部门核验、B 两个页面、A 公共表结构审批后的迁移、P01~P14/A01~A16 完整矩阵和 P14 入会关联联调尚未完成。

## 7. 交付包结构

交付包 `B成员交付包_20261221` 包含：

- 本说明、测试对应关系、A/C/D 集成清单、06 冲突清单；
- 正式 Word：[B成员任务需求与开发交接说明.docx](B成员任务需求与开发交接说明.docx)、[B成员老师验收讲解与问答.docx](B成员老师验收讲解与问答.docx)；
- 视觉优化与修改前/后对比说明：[B视觉优化说明.md](B视觉优化说明.md)；
- B 的 SQL、测试迁移、基线来源与数据库测试；
- B 的后端文件、C 框架依赖说明、后端测试；
- B 的 Vue 页面、advanced.js、测试入口、lockfile 与依赖说明；
- 测试结果、日志、12 张修改后和 12 张修改前截图；
- 给 A/C/D 的集成说明、转发消息、PR 标题和说明草稿。

不包含：`.env`、密码、虚拟环境、`node_modules`、数据库数据目录、构建/系统缓存和无关桌面内容。

## 8. 给组员的简短结论

B 的数据库对象、两个接口、两个页面和独立测试已通过；**公共 06、外键、C 公共前端和后端合并仍未完成**。请按 `docs/B_final_integration.md`、`docs/B集成交接清单.md` 先完成 A/C 的共同确认，再由 D 按 `docs/B测试对应关系.md` 做公共集成后的复核。
