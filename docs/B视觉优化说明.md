# B 页面视觉优化与前后对比

> 日期：2026-12-21
> 范围：`frontend/src/views/ClubStatistics.vue`、`frontend/src/views/ChangeClass.vue`；测试入口 `frontend/tests/b-pages/src/App.vue` 仅做“B独立演示”标识与页头样式调整。
> 定位：B 独立演示入口的视觉优化；**不是 C 公共前端已集成**。

## 1. 改了什么

- 统一轻量的蓝白渐变页面背景、圆角、阴影和间距；没有改全局样式，所有 B 页面样式都在 SFC 的 `scoped` 中。
- 统一标题/副标题/标签层级，增加小图标、克制渐变、卡片阴影和入场动效；尊重 `prefers-reduced-motion`。
- 学会统计页增加基于真实返回值的“学会总数 / 空学会 / 入会人次”概览；入会人次明确标注“同一学生可加入多个学会，非去重学生数”。
- 班号修改页增加“当前班级”信息卡（专业、入学年份、当前人数）；下拉项显示当前人数；确认框显示旧/新班号和当前人数；成功结果突出实际提交值、系统返回人数和“同一班”说明；本次对接适配在成功结果卡内增加“受影响学生”小列表（按新班号重新请求 `GET /api/students?class_id=...`），沿用同一卡片/胶囊样式，不改变原页面主结构。
- 统一加载、失败、旧数据、成功、冲突/超时提示的视觉形式；保留原有防重复提交、失败保留输入、列表刷新失败单独提示等交互。
- 页面可见文案去掉外键/存储过程/事务/视图等技术实现术语，改为用户能理解的“同一班、学生随行、人数不变、系统最终判定”等说明；实现细节保留在文档和代码中。

## 2. 修改前/后对比截图

### 2.1 学会人数统计（正常与空学会）

修改前：

![学会人数统计-修改前](../frontend/tests/b-pages/screenshots/before/stats-normal.png)

修改后：

![学会人数统计-修改后](../frontend/tests/b-pages/screenshots/stats-normal.png)

### 2.2 班号修改确认

修改前：

![班号修改确认-修改前](../frontend/tests/b-pages/screenshots/before/change-confirm-dialog.png)

修改后：

![班号修改确认-修改后](../frontend/tests/b-pages/screenshots/change-confirm-dialog.png)

### 2.3 班号修改成功结果

修改前：

![班号修改成功-修改前](../frontend/tests/b-pages/screenshots/before/change-success.png)

修改后：

![班号修改成功-修改后](../frontend/tests/b-pages/screenshots/change-success.png)

### 2.4 业务错误提示

修改前：

![班号修改错误-修改前](../frontend/tests/b-pages/screenshots/before/change-conflict.png)

修改后：

![班号修改错误-修改后](../frontend/tests/b-pages/screenshots/change-conflict.png)

### 2.5 窄窗口

修改前：

![窄窗口-修改前](../frontend/tests/b-pages/screenshots/before/stats-narrow.png)

修改后：

![窄窗口-修改后](../frontend/tests/b-pages/screenshots/stats-narrow.png)

班号修改窄窗口：

修改前：

![班号修改窄窗口-修改前](../frontend/tests/b-pages/screenshots/before/change-narrow.png)

修改后：

![班号修改窄窗口-修改后](../frontend/tests/b-pages/screenshots/change-narrow.png)

## 3. 正式接入 C 公共前端时保留/替换什么

**保留（B 页面 SFC 内）**

- 页面标题、副标题、步骤标签、统计卡、表格/表单卡片、当前班级卡、确认框内容、结果卡、错误/旧数据提示的 scoped 样式和响应式规则。
- 按钮层级（主操作渐变、次操作描边/文本）、图标、间距、圆角、阴影、动效降级规则。
- `ClubStatistics.vue` 和 `ChangeClass.vue` 的全部接口调用、状态管理和交互逻辑。

**替换/移除（测试布局与测试入口）**

- 测试入口 `src/App.vue` 的页头、导航、页脚与“B独立演示”标识；正式接入使用 C 的布局和导航。
- 测试入口 `src/router/index.js` 的路由名称/路径按 C 的 router 注册。
- 测试入口 `src/api/index.js` 与 Vite alias：正式接入必须提供 C 的 `frontend/src/api/index.js`，不要把测试 alias 复制到公共构建。
- 如果 C 的公共内容区已有背景/内边距，可在公共布局中覆盖 B 页面根`.b-page`的外部背景和 padding；不要覆盖组件内部表格、表单、确认/结果卡的样式。
- 公共 `src/api/index.js` 按官方文档 baseURL 留空、请求 `/api/...`、代理 8000；建议识别 B 请求的 `silentError`，否则全局 toast 会与页面内联错误重复。
- 未改 C 的公共 package.json/main/App/router/layout/全局样式；B 没有创建公共主题或全局 CSS。

## 4. 验证

- 真实后端 + B 独立测试入口预览；真实 MySQL 测试库。
- Vite 构建成功（1685 modules；>500 kB chunk 提示不阻断）。
- 21 个浏览器场景通过（原有 18 个 + 加载/刷新状态 + 公共 400 旧班号兼容 + 学生列表刷新失败）；`pageErrors=0`；控制台错误仅来自测试主动注入的失败/冲突/超时。
- 本次按官方对接文档统一 `/api` 前缀、测试实例 baseURL 留空、代理/后端 8000；页面只显示内联错误，`silentError` 避免重复 toast。
- 页面改号后 MySQL 核验：C01R=2、C01 不存在、S01/S02 更新、D01=3、K01=2、V1/V2/V3/V3b=0；测试后恢复基准夹具。
- 截图由真实 Chrome 在真实页面上生成；修改前截图保存在 `screenshots/before/`。
