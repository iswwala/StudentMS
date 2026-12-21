# B 集成交接清单（A / C / D）

> 本清单中的“推荐/建议”均需 A/C 共同评审，B 不擅自覆盖 C 的过程或修改公共分支。

## 一、给 A：外键变更提案与同步位置

### 提案

将公共 `Student.ClassID → Class.ClassID` 外键调整为：

```sql
ON UPDATE CASCADE
ON DELETE RESTRICT
```

同时把 `ClassID` 的修改事务保留在 `sp_ChangeClassID` 中；`Class.DeptID` 仍按另一项业务处理，本轮未实现第四个班级改系触发器。

### 原因与影响

- 原因：同一个班改号时，`Student.ClassID` 需要随 `Class.ClassID` 同步；删除策略保持限制，避免误删仍有学生的班级。
- MySQL 级联更新不触发 `Student` 上的触发器；T14 已实际验证改号后班级/系人数不变、学生归属正确。
- 不关闭 `FOREIGN_KEY_CHECKS`，不删除唯一约束，不修改专业/年份/字段类型。

### 测试证据

- 测试库迁移与回滚：`database/tests/migrations/01_test_only_enable_student_class_cascade.sql`、`..._rollback.sql`
- 迁移前后定义：`database/tests/logs/before_migration.txt`、`after_migration.txt`、`after_rollback.txt`、`after_migration_reapply.txt`
- 改号/并发/回归证据：`database/tests/RUN_RECORD.md`、`database/tests/logs/40_procedure_tests_final.txt`、`concurrency_results.txt`
- 后端/页面改号后 MySQL 核验：`backend/tests/RUN_RECORD.md`、`frontend/tests/b-pages/logs/browser_results.json`

### 公共脚本/设计文档需同步的位置

1. `database/02_create_tables.sql`：`Student` 外键的 `ON UPDATE / ON DELETE` 策略。
2. `database/er/StudentMS.sql`：ER/建表等价脚本中的同一外键。
3. `docs/ER_Analysis.md`、`docs/Database_Design.md`：外键策略说明（如果由 A 维护）。
4. `database/README.md`：执行顺序/06 与外键 DDL 的职责说明。
5. 统一后的 `database/06_create_procedures.sql`：**不再由过程脚本修改外键**；保留 C 的游标过程和 B 的 `sp_ChangeClassID`。
6. `docs/API_Documentation.md`：B **没有**修改公共 API 文档；官方 v1.0 仍写 400/404/500。B 当前实现 404/409 的差异、推荐方案见下节，待 C 确认后再同步文档。

> 上述公共脚本修改需 A/C 批准后由 A 执行；B 的测试迁移只证明测试方案可行，**不是公共表结构已批准**。

## 二、给 C：06、后端、前端整合

### 1）06 逐对象差异与推荐统一方案

| 06 中的对象 | C 远程 develop | B 分支 | 推荐统一方案（待 A/C 确认） |
|---|---|---|---|
| `sp_ChangeClassID` | 2 IN，结果集返回 `student_count` | 2 IN + 1 OUT，返回 `@b_student_count`；先锁学生行再锁 Class；B 已通过并发/接口/页面测试 | 采用 B 的 3 参数 OUT 版本；C 的后端按 OUT 调用适配 |
| `sp_CheckDepartmentCount` | 包含 C 游标过程 | 不包含（B 不实现 C 游标过程） | **保留** C 的 `sp_CheckDepartmentCount`，追加到统一 06 |
| `Student.ClassID` 外键 DDL | 06 中用 ALTER 重建为 CASCADE | 06 不含 FK DDL；FK 仅测试迁移 | 外键变更由 A 在 `02`/ER 中审批后统一；06 不再做 FK DDL |
| 事务 | 过程负责事务 | 过程负责事务 | 统一为过程负责事务；接口用 AUTOCOMMIT；不外包事务 |
| 错误返回 | 中文 SIGNAL/2 参数 | `B_*` SIGNAL/3 参数；接口映射 400/404/409/500 | 推荐 B 的 404/409/400/500；官方 v1.0 目前写旧号/新号冲突为 400，待 C 确认后同步文档；B 前端已兼容 400/404/409 |

**不要直接覆盖 C 的 06**。建议合并顺序：

1. 以 B 的 3 参数 OUT `sp_ChangeClassID` 为基础；
2. 把 C 的 `sp_CheckDepartmentCount` 完整追加（保留 C 的游标逻辑）；
3. 移除 06 中的外键 DDL（由 A 在 02/ER 统一）；
4. 更新文件头、README、API 文档；
5. 由 A/C/D 共同跑数据库、后端、前端和完整系统回归。

### 2）与 3 参数版本对应的后端调用代码

B 已实现并测试：

- `backend/app/procedure_db.py`：从 C 的 engine 获取 AUTOCOMMIT 连接。
- `backend/app/api/classes.py`：`/change-id` 路由改用 `get_procedure_connection`。
- `backend/app/services/class_service.py`：`change_class_id` 使用：

```sql
SET @b_student_count = NULL;
CALL sp_ChangeClassID(:old_class_id, :new_class_id, @b_student_count);
SELECT @b_student_count;
```

要求：

- CALL 前清空 OUT；只在 CALL 成功后于**同一连接**读取；
- 关闭/消费 CALL 结果集；
- 不 commit/rollback（过程负责事务）；
- 不自动重试；
- 错误映射：旧号不存在 404、新号冲突/1205/1213 409、相同/非法 400；公共 API 文档 v1.0 仍把旧号不存在/新号已存在列为 400，差异待 C 确认；
- 不把 SQL、密码、连接信息返回给前端。

C 合并这组后端改动前，B 的 3 参数过程和 B 的接口测试不能与 C 的 2 参数调用混用。

### 3）前端文件与接入

B 文件：

- `frontend/src/views/ClubStatistics.vue`
- `frontend/src/views/ChangeClass.vue`
- `frontend/src/api/advanced.js`
- 测试入口：`frontend/tests/b-pages/**`（仅测试，不进入公共构建）

C 需提供/合并：

1. `frontend/package.json`、`vite.config.js`、`src/main.js`、`App.vue`、公共布局/导航/字体/颜色/间距；
2. `frontend/src/api/index.js`：按官方《前端对接要求与API文档》**baseURL 留空**，通过 Vite 代理 `/api`；所有 B 请求路径已经带 `/api` 前缀：
3. 路由注册：测试入口暂用 `/clubs/statistics`、`/classes/change-id`；C 可在自己的路由表中采用相同或显式映射的路径。
4. 菜单：建议两个入口——“学会人数统计”“班号修改”，沿用 C 的菜单结构/权限策略。
5. 依赖版本参考（测试入口实际）：Vue 3.5.48、Vue Router 4.6.5、Element Plus 2.14.10、Axios 1.22.0、Vite 7.3.8、@vitejs/plugin-vue 6.1.2、Node 24.19.0。C 如使用不同版本，需要重新跑构建/浏览器回归。
6. 页面样式：B 页面使用 Element Plus 组件 + SFC scoped 样式（统一标题层级、统计卡、表格/表单卡、当前班级卡、确认框、结果卡、受影响学生和窄窗口规则），没有创建公共全局主题；C 的公共字体/颜色/间距在布局层生效。视觉保留/替换说明见 `docs/B视觉优化说明.md`。
7. `CheckDepartment.vue` 归属待明确：README 总表写高级功能页面 B 主，B 详细任务只写“参与”，C 主责游标 SP/接口，且没有单独页面交接依据；B 本轮不接管，请 A/C 明确后再决定页面负责人。

公共 Axios 建议（与官方文档和 B 测试入口一致）：

```js
import axios from 'axios'
import { ElMessage } from 'element-plus'
const api = axios.create({ baseURL: '', timeout: 10000 })
api.interceptors.response.use(
  (response) => response.data,
  (error) => {
    // B 页面用内联横幅展示详细错误；B API 请求带 silentError，避免重复 toast。
    if (!error?.config?.silentError) {
      const message = error?.response?.data?.message || '无法连接服务器，请确认后端已启动'
      ElMessage.error(message)
    }
    return Promise.reject(error)
  },
)
export default api
```

Vite 代理需为 `/api → http://127.0.0.1:8000`；B 独立测试入口也已统一为 `baseURL=''`、`/api` 前缀、后端/代理 8000。B 的 `advanced.js` 会兼容返回 envelope 或直接 data 的情况；C 可沿用自身拦截器，但必须保持 baseURL 为空、超时 10000ms、错误对象可被 `advanced.js` 识别，并建议识别 `silentError`。

### 3.1 前端对接核对结果与待 C 确认（2026-12-21）

官方依据：`D:\QQ文件\StudentMS_前端对接要求与API文档.md`（v1.0）。为遵守“未经确认不修改公共接口约定”，本分支已把 `docs/API_Documentation.md` 恢复为官方版本，未把 B 的 404/409 写进公共文档。

| 项目 | 官方要求 | B 已做的适配 | 仍需 C 确认/合并 |
|---|---|---|---|
| axios 实例/baseURL/前缀 | 公共 `src/api/index.js`，baseURL 留空或直连 8000；请求路径带 `/api`；代理 `/api → 8000` | `advanced.js` 全部改为 `/api/...`；测试入口 baseURL 为空；测试 Vite 代理到 8000 | 提供公共 `api/index.js` 与 Vite 代理；不要设置 `baseURL='/api'`，否则 B 路径会变成 `/api/api` |
| 端口 | 后端 8000、Swagger 8000/docs；联调前端 5173/5174 | B 独立测试入口改启动 8000、代理 8000；停止脚本按 8000/5173 | 公共启动脚本/README 与 C 后端端口需保持一致 |
| 错误码 | v1.0 表格写 400（旧号不存在/新号已存在），无 409；成功 200、404 记录不存在、500 服务器错误 | B 当前实现：旧号 404、新号/并发 409、相同/非法 400；前端同时兼容公共 400 旧号 message | **推荐 C 采用 404/409/400/500 并同步 API 文档**；若坚持 v1.0 的 400，B 前端也不会误显示成功，C 需明确并发/新号的最终映射 |
| 重复错误提示 | 文档示例响应拦截器统一 `ElMessage.error`；B 页面已有内联错误横幅 | B 所有 API 请求带 `silentError: true`；测试入口拦截器支持该配置；页面只显示内联错误 | 公共拦截器需检查 `error.config?.silentError`；否则 C 全局 toast 与 B 内联横幅会重复。推荐 B 页面内联优先 |
| 改号后学生列表刷新 | §1.7/§4.3 要求刷新班级列表、学生列表 | B 改号成功后：刷新班级列表 + 请求 `GET /api/students?class_id=新班号`，成功结果卡显示受影响学生；另外派发 `studentms:class-id-changed` 事件 | C 的 StudentView 需在公共路由中重新请求学生，或订阅该事件；B 页面自身的“受影响学生”已刷新 |
| 学生列表失败 | 成功结果不能因刷新失败被否定 | B 页面单独显示学生列表刷新失败和重试，保留成功结果；测试覆盖 | C StudentView 也需区分成功与刷新失败，不要合并成“改号失败” |

> 结论：B 已按官方文档统一前缀/端口/超时/成功响应处理，并兼容 400/404/409；公共接口约定（尤其 400/404/409）与是否读取 silentError 需要 C 确认。B 没有修改上游公共分支、公共 API 文档或公共前端文件；B 对公共后端的适配已在本分支提交，待 C 合并。

### 4）测试入口 alias 与正式 `@/api/index` 的替换关系

B 测试入口的 `frontend/tests/b-pages/vite.config.js` 配置了：

```js
{ find: '@/api/index', replacement: frontend/tests/b-pages/src/api/index.js }
```

这只是独立测试入口的 alias。**正式 C 前端不能复制这个 alias**，而应：

- 提供真实的 `frontend/src/api/index.js`（统一 Axios 实例）；
- 保留 B 的 `frontend/src/api/advanced.js` 对 `@/api/index` 的导入；
- 在正式 Vite 配置中使用 C 的别名/路径解析，不指向 `frontend/tests/b-pages/`；
- 测试入口的 `App.vue`/`router`/布局仅用于测试，不复制到公共入口。

### 5）测试入口与公共前端边界

- 测试入口通过 `frontend/tests/b-pages/` 独立构建/预览；公共 `frontend/package.json` 仍为空。
- 测试入口使用测试用 Axios 实例替代公共 `api/index.js`；公共 `api/index.js` 尚未实现。
- 本轮未修改 C 的基础管理页面、公共 package.json、main.js、App.vue、router/index.js 或 api/index.js。

## 三、给 D：测试材料、运行方法与公共集成后复核

### 现有测试与运行方法

- 数据库：`database/tests/README.md`、`database/tests/RUN_RECORD.md`；测试库 `studentms_b_test_20261220`；夹具重置为 `sp_b_test_reset_fixture`。
- 后端：`backend/tests/README.md`；测试命令：

```powershell
cd backend
.\.venv\Scripts\python.exe -m pytest tests -vv
```

- 前端：`frontend/tests/b-pages/README.md`；运行：

```powershell
cd frontend/tests/b-pages
npm run build
powershell -ExecutionPolicy Bypass -File .\run_browser_tests.ps1
```

- B 独立演示预览：`start_preview.ps1` 启动真实后端(8000)+测试入口预览(5173)，`stop_preview.ps1` 关闭；预览页头明确标记“B独立演示 · 非公共前端”。

- 测试数据：基准夹具 C01=2、C02=1、C03=1、C04=0；D01=3、D02=1；K01=2、K02=1、K03=0；学生 4、学会关联 3。
- 当前回归：28 项接口测试 + **21** 个浏览器场景；实际请求 URL 在 `frontend/tests/b-pages/logs/api_request_urls.txt`，状态断言和数据库快照在 `browser_results.json`。
- 快照/结果：`backend/tests/logs/`、`database/tests/logs/`、`frontend/tests/b-pages/logs/`、`frontend/tests/b-pages/screenshots/`。

### 公共集成后必须复核

- 数据库全量 T01~T25（含 C 的游标过程、C 的 06 合并后外键迁移/确认）。
- A01~A16 完整矩阵：特别 A13 反向路由、A14 SQL 注入/绑定、A16 无手动触发接口；C 的四个 CRUD 和部门核验。
- P01~P14 完整矩阵：特别 P01 初始加载、P04 刷新禁用、P06 下拉显示人数、P08 确认框当前人数、P11a 404 表单行为、P12 成功后立即旧号提交、P13 C 公共布局/路由、P14 学生删除/入会关联/统计联动。
- C 的公共前端 `package.json` 构建、正式 `@/api/index` 替换测试入口 alias、B 页面进入 C 的布局/菜单/路由。
- C 后端合并 B 的 3 参数 OUT 调用、C 的 `sp_CheckDepartmentCount` 与 B 的 `sp_ChangeClassID` 共存。
- 公共表结构审批后重新执行测试迁移/初始化，并重新跑数据库/后端/前端/完整系统回归。

> 本轮没有发现代码失败需要补测，因此没有新增功能代码或重复跑全部测试；以上复核项来自公共集成尚未完成的客观状态和计划矩阵中的未覆盖子项，详见 `docs/B测试对应关系.md`。
