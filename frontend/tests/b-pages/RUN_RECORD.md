# B 页面浏览器实际测试记录

- 日期：2026-12-21（本地时间）
- 分支：`feature/b-db-objects`（保留已有提交；未改 main/develop；已推送到个人 fork 并更新草稿 PR #7，未合并）
- 页面：`frontend/src/views/ClubStatistics.vue`、`frontend/src/views/ChangeClass.vue`
- 验证载体：`frontend/tests/b-pages/` 独立测试入口 + 真实 FastAPI 后端 + 真实 MySQL 测试库；不是 C 公共前端框架
- **结论：21 个浏览器场景全部通过（原 18 个 + 加载/刷新 + 公共 400 兼容 + 学生列表刷新失败）；B 页面独立验证通过，完整系统未集成。**

## 1. 远程与本地检查

- 上一轮开始测试前 HEAD：`eed084a`；本轮最终复查开始 HEAD：`4e54841`；工作树干净；已有 B 数据库/后端/页面成果保留。
- 再次 fetch 并核对 GitHub API：
  - `origin/develop` = `788159ecfa10`；
  - `origin/main` = `2f6ef9365886`（PR#6 revert 后 backend 为空）；
  - 没有新的 frontend 提交。
- C 的 frontend 树全部为空文件（0 字节），包括：
  - `package.json`、`vite.config.js`、`README.md`
  - `src/main.js`、`App.vue`、`router/index.js`、`api/index.js`
  - 四个基础管理页面、Dashboard、CheckDepartment、`ClubStatistics.vue`、`ChangeClass.vue` 原占位
- 详见 `logs/public_frontend_missing.txt`。因此不存在可复用的 C 布局/字体/颜色/路由/Axios 实例；B 只实现两个页面并在测试入口中验证。

## 2. 实现与测试入口

- `frontend/src/views/ClubStatistics.vue`：调用 `GET /api/clubs/statistics`，直接展示 `club_id`、`club_name`、`student_count`；空学会显示 0；刷新失败保留旧数据并明确标记为上次成功数据。
- `frontend/src/views/ChangeClass.vue`：通过 `GET /api/classes` 分页获取旧班级；调用 `POST /api/classes/change-id`；请求字段 `old_class_id`/`new_class_id`；保存实际提交的旧/新班号用于结果展示；提交前确认；确认和请求期间防重复；超时/不确定不自动重试；成功但班级/学生列表刷新失败分别提示；成功后请求 `GET /api/students?class_id=...` 并显示受影响学生，同时派发 `studentms:class-id-changed` 事件。
- `frontend/src/api/advanced.js`：按 C 约定从 `@/api/index` 导入 Axios 实例；测试入口通过 Vite alias 提供测试用实例。请求路径统一 `/api/...`；测试实例 baseURL 为空、代理到 8000；请求配置带 `silentError: true`，页面使用内联错误。已核对 `GET /api/classes`：query 为 `page`/`page_size`（1~1000），响应为 `data: {total, items}`，字段是 `class_id`、`major_name`、`enrollment_year`、`dept_id`、`student_count`；旧班号列表按 `total` 分页循环获取，不假设一次取完。
- `frontend/tests/b-pages/`：测试用 `package.json`、Vite 配置、独立布局/路由/Axios 实例、数据库校验脚本、构建日志、截图与浏览器测试。没有覆盖 C 的公共文件。
- 测试入口的页面路由（暂定）：`/clubs/statistics`、`/classes/change-id`；C 正式路由尚未提供，合并时需按 C 的 router 配置。

## 3. 构建

命令：`npm run build`（在 `frontend/tests/b-pages/`）。

- Vite 7.3.8；1685 modules transformed；构建成功；
- 输出 12 个 dist 资产；`build.txt` 记录完整输出；
- 只有 Element Plus 主包 >500 kB 的 chunk 提示，不是构建失败；
- 公共 `frontend/package.json` 为空，测试入口用 `--configLoader native` 和显式 PostCSS 配置规避空文件；这只适用于独立测试入口。

## 4. 浏览器测试

命令：`powershell -ExecutionPolicy Bypass -File .\run_browser_tests.ps1`

- 后端：`backend/.venv` 的 Python，uvicorn 127.0.0.1:8000，读仓库根 `.env`（测试库 `studentms_b_test_20261220`）；
- 前端：Vite preview 127.0.0.1:5173，代理 `/api` 到 8000；
- 浏览器：本机 Chrome 159.0.8154.58，playwright-core 1.66.1，headless；
- 结果：**21 passed, 0 failed**（见 `logs/browser_summary.txt`、`logs/browser_results.json`、`logs/browser_test.txt`、`logs/api_request_urls.txt`）。

覆盖实际通过：

1. 导航、直接访问、刷新；实际请求为 `http://127.0.0.1:5173/api/...`，无 `/api/api`；
2. 统计正常、空学会 K03=0；
3. 统计刷新失败保留旧数据并标记上次成功；
4. 统计初始失败与重试；
5. 实际删除全部学会后无学会 `[]`，恢复后重试成功；
6. 班级列表实际加载、筛选搜索；
7. 班级列表加载失败与重试；
8. 空白/21 字符新班号前端校验；
9. 确认取消、无 POST；
10. 非空班正常改号、结果展示、表单更新、数据库核验；
11. 提交/确认重复点击只产生一次 POST；
12. 新一次操作清除上次成功结果；
13. 新班号已存在（409）；
14. 旧新班号相同（400）；
15. 旧班号不存在（先删除 C04 制造真实陈旧列表，404）；
16. 改号成功但班级列表刷新失败：成功结果保留、列表刷新失败单独提示；
17. 改号成功但学生列表刷新失败：成功结果和班级列表保留，学生列表错误单独显示并可重试；
18. 旧班号不存在（400，公共 v1.0 路径）：页面仍识别并标记列表需刷新；
19. 网络超时：显示“结果尚未确认，请刷新核对”，只请求一次、不自动重试；
20. 加载/刷新状态：统计初始加载期间概览不提前出现、按钮禁用、遮罩显示；刷新按钮禁用；班级列表加载期间按钮禁用；
21. 600x900 窄窗口可用，页面无横向溢出。

成功路径、无学会、旧号不存在、冲突/相同和正常改号均通过真实后端/真实 MySQL；加载失败、列表刷新失败和超时通过 Playwright route 注入 HTTP 500/超时，不使用模拟成功数据。

## 5. 页面改号后的数据库核验

在“正常改号”场景中，页面提交 `C01 → C01R`，`logs/browser_results.json` 记录的数据库快照为：

- `Class`：C01 不存在，C01R=2；
- `Student`：S01、S02 的 ClassID=C01R；
- `Department`：D01=3；
- `Club` 视图：K01=2；
- 学生 4、学会关联 3、触发器 3、`sp_ChangeClassID` 1、外键 CASCADE/RESTRICT；
- V1/V2/V3/V3b 不一致计数全为 0。

测试全部结束后恢复基准夹具，`logs/db_base_after_tests.json`：

- C01=2、C02=1、C03=1、C04=0；
- D01=3、D02=1；
- K01=2、K02=1、K03=0；
- V1/V2/V3/V3b 均为 0。

## 6. 控制台与网络

- 所有场景 `pageErrors=0`，没有未捕获的页面异常。
- console error 仅为测试主动注入/真实接口的 400/404/409/500/超时请求；`navigation-direct-reload` 有一次 GET /api/classes 在刷新/导航时被浏览器取消（net::ERR_ABORTED），不是业务失败。
- 成功/失败场景均断言了 HTTP 状态：成功 200、新号冲突 409、同号 400、旧号 404、公共 400 旧号兼容、500 注入/超时；B 页面没有重复全局 toast。
- 详细逐场景 console/page error、失败请求、API 请求见 `logs/browser_results.json`；实际 URL 汇总在 `logs/api_request_urls.txt`。

## 7. 截图

`screenshots/`（修改后）与 `screenshots/before/`（修改前）：

- `stats-normal.png`、`stats-stale.png`、`stats-empty.png`、`stats-initial-error.png`、`stats-narrow.png`
- `change-success.png`、`change-confirm-dialog.png`、`change-conflict.png`、`change-old-missing.png`、`change-list-refresh-failure.png`、`change-uncertain.png`、`change-narrow.png`
- 修改前后对比和正式接入保留/替换说明见 `docs/B视觉优化说明.md`。

## 8. 视觉优化与预览

- 两个页面改为蓝白轻量渐变、卡片/表格/表单/确认/成功结果统一样式，增加真实数据概览（学会总数/空学会/入会人次）、当前班级信息卡、下拉项当前人数、确认框当前人数和成功结果“受影响学生”；技术实现术语已从页面可见文案移除。
- 样式全部在 B 页面 SFC 的 `scoped` 中；测试入口 `App.vue` 只增加“B独立演示 · 非公共前端”标识和测试页头样式。
- 修改前截图保存在 `screenshots/before/`；修改后截图在 `screenshots/`；对比说明见 `docs/B视觉优化说明.md`。
- 真实预览命令：`npm run build` 后执行 `start_preview.ps1`；停止使用 `stop_preview.ps1`。地址：`http://127.0.0.1:5173/clubs/statistics`、`http://127.0.0.1:5173/classes/change-id`。
- 预览页头标记为“B独立演示 · 非公共前端”；这不是 C 公共前端集成。

## 9. 明确边界

- 这是 **B 页面独立测试入口通过**，不是 C 公共前端已合并，不是完整系统已验收。
- C 公共前端 package.json/main/App/router/api/index、布局和样式仍未实现；B 页面暂未挂到 C 的正式路由/布局。
- 公共 06、外键迁移、C 游标过程、C 后端接口改动和完整前后端联调仍未统一；详见 `docs/B_final_integration.md`。
- 测试使用专用测试库，未改业务库；未改公共表结构；代码已推送到个人 fork 并更新草稿 PR #7，未合并。
