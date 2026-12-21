# B 页面独立测试入口（不是 C 公共前端）

## 1. 为什么是“独立测试入口”

2026-12-21 实际检查本地与远程最新代码后，C 的公共前端尚未交付：

- `frontend/package.json`、`frontend/vite.config.js`、`frontend/src/main.js`、`App.vue`、`router/index.js`、`api/index.js` 均为 0 字节；
- C 的四个基础管理页面（StudentView/ClassView/DepartmentView/ClubView）以及 Dashboard/CheckDepartment 也均为 0 字节；
- 远程 `origin/develop`（`788159ecfa10`）和草稿 PR #7 的 C 公共 frontend 内容同样为空。

因此本目录是 **B 页面独立测试入口**，只用真实 B 页面/服务/测试库验证组件与交互，不修改 C 的公共 `package.json`、布局、路由、Axios 实例或基础页面，也不声称公共前端已完成集成。

## 2. B 页面文件

- `frontend/src/views/ClubStatistics.vue`：学会人数统计页（含学会总数/空学会/入会人次概览）
- `frontend/src/views/ChangeClass.vue`：班号修改页（含当前班级信息、旧/新/当前人数确认、成功结果卡、改号后的受影响学生列表）
- `frontend/src/api/advanced.js`：B 接口封装；按 C 的约定从 `@/api/index` 导入统一 Axios 实例（当前公共实例仍为空，测试入口通过 Vite alias 提供测试用实例）。请求路径统一 `/api/...`，并携带 `silentError` 避免与全局 toast 重复。

页面使用实际的接口字段：`club_id`、`club_name`、`student_count`；请求体 `old_class_id`、`new_class_id`。人数不由前端计算。

已核对 C 的 `GET /api/classes` 实际约定：请求 query 为 `page`、`page_size`（1~1000，默认 10）；响应包装为 `data: {total, items}`；每项字段为 `class_id`、`major_name`、`enrollment_year`、`dept_id`、`student_count`。B 的 `getAllClasses()` 不假设一次能取完：按 `total` 使用 `page_size=1000` 逐页请求并合并 `items`，测试入口用 Element Plus `filterable` 下拉提供搜索。

## 3. 实际版本

见 `logs/frontend_versions.txt`：

- Node v24.19.0
- npm 11.17.0
- Vue 3.5.48
- Vue Router 4.6.5
- Element Plus 2.14.10
- Axios 1.22.0
- Vite 7.3.8
- @vitejs/plugin-vue 6.1.2
- playwright-core 1.66.1
- Chrome 159.0.8154.58

## 4. 安装、构建与浏览器测试

依赖安装说明统一使用 **HTTPS 包源**，不使用 HTTP 源或 `--trusted-host`。默认 npm registry 即 HTTPS；如需镜像，请使用 HTTPS URL（例如 `https://registry.npmmirror.com/`）。

```powershell
cd E:\大学文件\StudentMS\frontend\tests\b-pages
npm install
npm run build
```

说明：公共 `frontend/package.json` 是空文件，测试入口通过 Vite 的 `--configLoader native` 和显式 PostCSS 配置避免 Vite 读取空 package.json；这个配置只服务独立测试入口。构建日志见 `logs/build.txt`，产物在 `dist/`（Git 忽略）。

启动真实后端和预览服务后运行浏览器测试：

```powershell
cd E:\大学文件\StudentMS\frontend\tests\b-pages
npm run build
powershell -ExecutionPolicy Bypass -File .\start_preview.ps1
```

`start_preview.ps1` 会启动真实 FastAPI 后端（`127.0.0.1:8000`，Vite 代理 `/api` 到 8000）和 Vite preview（`127.0.0.1:5173`），并保持进程，便于浏览器直接打开：

- 学会人数统计：`http://127.0.0.1:5173/clubs/statistics`
- 班号修改：`http://127.0.0.1:5173/classes/change-id`

停止预览：

```powershell
powershell -ExecutionPolicy Bypass -File .\stop_preview.ps1
```

浏览器自动化回归（会自行启动/停止服务，测试前/后重置测试库）：

```powershell
powershell -ExecutionPolicy Bypass -File .\run_browser_tests.ps1
```

run_browser_tests.ps1 会：

1. 启动真实 FastAPI 后端（`127.0.0.1:8000`，读取仓库根 `.env`，使用测试库）；
2. 启动 Vite preview（`127.0.0.1:5173`，代理 `/api` 到真实后端）；
3. 运行 `run_browser_tests.mjs`（playwright-core + 本机 Chrome）；
4. 结束后停止两个测试服务；测试前/后通过 `db_helper.py` 重置并核验测试库。

如果浏览器测试需要单独运行，脚本也可显式传入 `B_WEB_BASE`、`B_API_BASE`、`CHROME_PATH`；默认 Chrome 路径为 `C:\Program Files\Google\Chrome\Application\chrome.exe`。

## 5. 测试覆盖

- 导航、直接访问 Vite preview 路由、刷新；
- 统计：正常、空学会 K03=0、无学会 `[]`、视图查询失败、重试；
- 统计刷新失败时保留旧数据并明确显示“上次成功”的警告；
- 班级列表：分页循环加载（C 的 `GET /api/classes` 返回 `{total, items}`）、筛选搜索、加载失败与重试；
- 改号：非空班、空班、缺字段/空白/超长前端校验、旧新相同、旧号不存在（先删除测试库 C04 制造真实陈旧列表）、新号冲突、公共 v1.0 的 400 旧班号兼容；
- 确认取消、确认/请求防重复点击、正常改号、成功结果展示、成功后班级列表与**学生列表**刷新、表单更新；
- 改号成功但班级/学生列表刷新失败：成功结果和刷新失败分别提示，学生列表可单独重试；
- 实际请求 URL 均以 `http://127.0.0.1:5173/api/` 开头，代理到 8000；B 页面内联错误不重复出现全局 toast；
- 网络超时/断连：提示“结果尚未确认，请刷新核对”，只请求一次，不自动重试；
- 新一次输入/操作不沿用上一次成功结果；
- 窄窗口（600x900）可用且页面无横向溢出；
- 结束后测试库恢复基准夹具并核验一致性。

失败/超时场景通过 Playwright route 注入 HTTP 500、超时/断连或刷新失败；成功数据、无学会、旧号不存在、冲突、相同、正常改号均走真实后端与真实 MySQL 测试库，没有用模拟数据替代验收成功路径。

## 6. 结果与证据

- `logs/browser_summary.txt`：21 个场景全部 PASS（原 18 个 + 加载/刷新 + 公共 400 兼容 + 学生列表刷新失败）；
- `logs/browser_results.json`：场景、console/page error、失败请求、API 请求、改号后数据库快照；
- `logs/browser_test.txt`：逐场景执行记录；
- `logs/api_request_urls.txt`：实际观察到的 4 个请求 URL（均经由 5173 的 `/api` 代理）；
- `logs/build.txt`：Vite 构建结果（1685 modules transformed，成功；仅有 >500 kB chunk 提示）；
- `logs/db_base_after_tests.json`：测试后基准夹具与一致性结果；
- `screenshots/`：修改后真实浏览器截图（含正常、刷新失败、无学会、成功、确认、冲突、旧号不存在、列表刷新失败、超时、窄窗口）；`screenshots/before/` 保留修改前截图；对比说明见 `docs/B视觉优化说明.md`。

浏览器测试没有 pageerror；console error 仅来自测试主动注入的 400/404/409/500/超时网络失败。`navigation-direct-reload` 有一次 GET /api/classes 在页面刷新/导航时被浏览器取消（net::ERR_ABORTED），不产生业务错误，也不影响后续页面。

## 7. 公共前端仍缺什么（C 合并前需要提供）

- `frontend/package.json` 与 `vite.config.js`（依赖、启动、代理配置）；
- `frontend/src/main.js`、`App.vue`、`router/index.js`（Vue/Element Plus 初始化、布局、路由、导航）；
- `frontend/src/api/index.js`（统一 Axios 实例；按官方文档 baseURL 留空、timeout 10000、响应/错误拦截器，建议识别 B 的 `silentError`）；
- C 的四个基础管理页面及其他公共页面（当前均为空）；
- 全局字体、颜色、间距和布局约定（当前无可复用的样式代码；B 页面使用 Element Plus 组件 + SFC scoped 样式并做了视觉优化，未另建公共全局主题；正式接入保留/替换说明见 `docs/B视觉优化说明.md`）。

## 8. 集成边界

- **B 页面独立测试通过**，不是 C 公共前端已集成，更不是完整系统已验收。
- B 的两个页面可以直接放进 C 的布局/router 后使用；C 需提供 `@/api/index` 实例，并把页面路由加入其路由表。
- 公共 06/外键/游标过程/后端改动合并问题见 `docs/B_final_integration.md`。
- 本次未修改 C 的公共 package.json、前端入口、布局、路由、其他基础页面，也未改 A 的公共建表文件/业务库；代码已推送到个人 fork 并更新草稿 PR #7，未合并。
