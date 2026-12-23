# StudentMS 前端 v2 —— 内部工具风格

这一版是为了和现有 `frontend/`（v1，B 成员的蓝白渐变风格）**并行对比**而单独做的第二套前端。
两套前端共用同一个后端（`backend/`，端口 8000）和同一个数据库，互不影响。

| | v1（现有） | v2（本目录） |
| ---- | ---- | ---- |
| 目录 | `frontend/` | `frontend-v2/` |
| 端口 | 5173 | **5175** |
| 风格 | 蓝白渐变、大圆角卡片、装饰性概览 | 内部工具、低饱和、细边框、无装饰 |
| 启动 | `npm run dev`（在 frontend/） | `npm run dev`（在 frontend-v2/） |

---

## 一、启动

```powershell
cd D:\CODE\XDstudy\DataBase\StudentMS\frontend-v2
npm install        # 首次需要；依赖与 v1 相同
npm run dev        # 默认 http://127.0.0.1:5175
```

后端仍需先在 8000 端口运行（可用根目录的 `.\start.ps1`，或手动 `uvicorn app.main:app`）。
v2 的 `vite.config.js` 已配置 `/api` 代理到 `http://127.0.0.1:8000`。

> 两版可以同时开着：v1 在 5173，v2 在 5175，访问同一份数据。

---

## 二、v2 的设计原则（与本目录所有页面一致）

这是按你给的那套「学生管理系统前端风格」规范实现的：

**做了什么**

- **有序优先**：信息层级靠字号、字重、留白和边框区分。页面结构统一为
  `标题行（标题+主操作）→ 筛选区（一行内联）→ 表格 → 分页`。
- **低饱和**：主色 `#2F6FED` 只出现在主按钮、链接、选中态、焦点环；
  其余全部中性灰（`#1F2329` / `#5C6370` / `#A0A6B0`）。
- **少装饰**：无渐变、无玻璃拟态、无卡片阴影、无装饰插画。
- **密度适中**：表格行高 42px，控件高 32px，圆角 4–6px。
- **分组靠分割线与留白**：学生详情弹窗内用 `border-top` 分组，不套卡片。

**明确没有做**

- 无紫蓝渐变、无霓虹、无毛玻璃
- 无大圆角（>8px）卡片/按钮
- 无装饰性 emoji/插画/3D 图标
- 无多层阴影、无悬浮卡片（唯一 `box-shadow` 是弹层，符合规范）
- 无营销文案式标题（用「学生列表」「系列表」这类功能性标题）
- 无多余动效（仅 150ms hover/focus 过渡）

---

## 三、页面与功能（与 v1 对等）

### 菜单结构：5 个业务页面

三个高级数据库对象功能已**并入对应业务页面的标签页**，不再占用独立菜单项：

| 菜单 | 页面 | 标签页 | 功能 |
| ---- | ---- | ---- | ---- |
| 系统首页 | `/dashboard` | — | 学生/班级/系/学会总数 + 各学会、各系人数 |
| 学生管理 | `/students` | — | 搜索、按班级筛选、分页、新增、编辑（含转班）、删除、**详情** |
| 班级管理 | `/classes` | 班级列表 / **班号修改** | CRUD + 跳转「学生」；班号修改调用 `sp_ChangeClassID` |
| 系管理 | `/departments` | 系列表 / **系人数核验** | CRUD + 跳转「班级」；核验调用 `sp_CheckDepartmentCount` |
| 学会管理 | `/clubs` | 学会列表 / **学会人数统计** | CRUD；统计读取视图 `v_ClubStudentCount` |

### 旧地址仍可用（自动跳转到对应标签页）

| 旧地址 | 跳转到 |
| ---- | ---- |
| `/classes/change-id` | `/classes?tab=change-id` |
| `/departments/check-count` | `/departments?tab=check-count` |
| `/clubs/statistics` | `/clubs?tab=statistics` |

这样已有的书签、文档里的链接不会失效。

### 课程要求 4—7 条对应的位置

| 要求 | 在哪个页面 | 操作 |
| ---- | ---- | ---- |
| 4. 视图 | 学会管理 → 学会人数统计 | 直接看到各学会人数（含 0 人学会） |
| 5. 触发器 | 学生管理 | 新增/修改/删除学生后，班级和系人数自动变 |
| 6. 班号修改 | 班级管理 → 班号修改 | 选旧班号、输新班号、确认，显示该班人数 |
| 7. 系人数核验 | 系管理 → 系人数核验 | 点「开始核验」，显示差异并被修正 |

### 与 v1 相同的交互细节

- **学生详情**：一次看全 学生 → 班级 → 系（含最终宿舍区与来源说明）
- **跨表筛选**：班级行「学生」→ `/students?class_id=C01` 自动筛选；
  系行「班级」→ `/classes?dept_id=D01` 自动筛选；带筛选提示条和「清除筛选」
- 所有请求走 `/api` 代理，统一响应 `{code, message, data}`

---

## 四、目录结构

```text
frontend-v2/
├── index.html
├── package.json
├── vite.config.js          # 端口 5175，代理 /api → 8000
└── src/
    ├── main.js             # 入口：Element Plus + 中文 locale + 图标
    ├── App.vue             # 左侧 210px 导航 + 56px 顶栏（无装饰）
    ├── assets/main.css     # 设计令牌（颜色/尺寸/圆角/间距）+ 全局基础样式
    ├── router/index.js     # 5 个业务页面路由 + 3 个旧地址重定向 + 404
    ├── api/                # 与 v1 同构的接口封装（v2 独立副本）
    │   ├── index.js        # Axios 实例
    │   ├── students.js / classes.js / departments.js / clubs.js
    └── views/
        ├── Dashboard.vue          系统首页
        ├── StudentView.vue        学生管理（含详情弹窗）
        ├── ClassView.vue          班级管理（含「班号修改」标签页）
        ├── DepartmentView.vue     系管理（含「系人数核验」标签页）
        ├── ClubView.vue           学会管理（含「学会人数统计」标签页）
        └── NotFound.vue           404
```

> 原来的 `ChangeClass.vue`、`CheckDepartment.vue`、`ClubStatistics.vue` 三个独立页面已删除，
> 它们的全部逻辑分别合并进了 `ClassView.vue`、`DepartmentView.vue`、`ClubView.vue` 的标签页中。

---

## 五、与 v1 的关系

- v2 **没有修改** v1 的任何文件，两套共存。
- v2 的 `api/` 是独立副本（不 import v1 的模块），删除或移动 `frontend/` 不影响 v2 运行。
- 后端接口、数据库、`start.ps1`（只启动 v1）均未改动。
- 如果最终选定 v2 作为主前端，只需把本目录的内容替换到 `frontend/`，并把 v1 的
  `ChangeClass.vue`、`ClubStatistics.vue`、`advanced.js` 相关旧代码移除即可。
