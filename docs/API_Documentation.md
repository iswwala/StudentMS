# 学生管理系统（StudentMS）前端对接要求与 API 文档

> 版本：v1.0　　更新日期：2026-12-20　　维护人：后端负责人
>
> 本文档是前端（Vue 3 + Element Plus + Axios）对接后端的统一约定，由后端按本文档实现。
> 前端开发、Apifox 接口测试、前后端联调都以本文档为准。
> 本文档中的接口路径、字段名、返回格式已在项目 README 第 8 节的基础上细化，任何一方不得单方面修改；
> 如确需变更，须先在小组内确认，并由后端同步更新本文档、前端同步调整。

---

## 1. 对接总体要求（前端必读）

### 1.1 技术栈与访问方式

- 前端：Vue 3 + Vite + Element Plus + Axios。**前端不得直连 MySQL**，所有数据都通过后端 HTTP API 获取和修改。
- 后端服务地址：`http://127.0.0.1:8000`
- 所有接口统一以 `/api` 开头。
- 在线接口文档（Swagger，可在线调试）：`http://127.0.0.1:8000/docs`
- 后端依赖数据库中的视图、触发器、存储过程，启动后端前须先按 `database/` 下的 SQL 脚本建库建表（详见 `backend/README.md`）。

### 1.2 跨域与 Axios 配置

后端已开启 CORS，允许以下来源访问：

```text
http://localhost:5173    http://127.0.0.1:5173
http://localhost:5174    http://127.0.0.1:5174
```

推荐在 `frontend/vite.config.js` 中配置代理（二选一，推荐使用代理）：

```js
export default defineConfig({
  server: {
    proxy: {
      '/api': { target: 'http://127.0.0.1:8000', changeOrigin: true }
    }
  }
})
```

- 使用代理时：axios 的 `baseURL` 留空，直接请求 `/api/xxx`。
- 不使用代理时：axios 的 `baseURL` 设为 `'http://127.0.0.1:8000'`，请求 `/api/xxx`。
- **统一在 `src/api/index.js` 中创建一个 axios 实例**（含 `baseURL`、`timeout: 10000`、响应拦截器），所有页面通过 `src/api/` 下的模块发请求，不要在 `.vue` 页面里散写 URL 和端口。
- 请求体一律为 JSON（`Content-Type: application/json; charset=utf-8`）；DELETE 请求不带请求体。

### 1.3 统一响应格式

所有接口（无论成功失败）都返回同一种 JSON 结构：

```json
{ "code": 200, "message": "success", "data": {} }
```

| 情况 | HTTP 状态码 | 响应体 | 说明 |
| ---- | ---- | ---- | ---- |
| 成功 | 200 | `{"code": 200, "message": "success", "data": ...}` | 业务数据在 `data` 中 |
| 业务错误 / 参数错误 | 400 | `{"code": 400, "message": "中文提示", "data": null}` | `message` 可直接展示给用户 |
| 记录不存在 | 404 | `{"code": 404, "message": "学生不存在", "data": null}` | 同上 |
| 服务器错误 | 500 | `{"code": 500, "message": "数据库操作失败，请稍后重试", "data": null}` | 同上 |

**前端必须在 axios 响应拦截器中统一处理**（示例，可自行调整写法，但行为要一致）：

```js
import axios from 'axios'
import { ElMessage } from 'element-plus'

const request = axios.create({ baseURL: '', timeout: 10000 })

request.interceptors.response.use(
  (response) => response.data,        // 成功：拿到 { code, message, data }
  (error) => {
    const msg = error.response?.data?.message || '无法连接服务器，请确认后端已启动'
    ElMessage.error(msg)               // 直接展示后端返回的中文提示
    return Promise.reject(error)
  }
)

export default request
```

- 业务代码里用 `const res = await api.getStudents(...)`，数据在 `res.data`，总数在 `res.data.total`。
- 失败情况一律带非 2xx 的 HTTP 状态码，**不要用 HTTP 200 里的 `code` 判断失败**。

### 1.4 字段命名与数据类型

- JSON 字段一律使用**小写 + 下划线**（`snake_case`），与数据库列名（PascalCase）的对照见第 3 节。前端提交和读取都必须用本文档中的字段名，不要自行改成驼峰。
- 所有编号（学号、班号、系号、学会号）都是**字符串**，例如 `"S001"`、`"C01"`、`"D01"`、`"CL01"`，**不是数字**；输入框请用普通文本框，不要用数字输入框。
- 年龄、年份、人数是**数字**；`age`、`enrollment_year`、`establish_year`、`office_location`、`dorm_area_override`、`location` 可以是 `null`。
- 字符串长度不要超过第 3 节表中的上限（超长后端会返回 400）。
- 列表无数据时返回 `[]`、`total` 为 0，不会返回 `null`。

### 1.5 分页与列表约定

- 所有列表接口统一支持以下查询参数：

| 参数 | 类型 | 默认值 | 说明 |
| ---- | ---- | ---- | ---- |
| `page` | int | 1 | 页码，从 1 开始 |
| `page_size` | int | 10 | 每页条数，范围 1~1000 |
| `keyword` | string | 无 | 模糊搜索（各模块搜索字段见第 4 节） |

- 列表统一返回：

```json
{ "code": 200, "message": "success", "data": { "total": 23, "items": [ /* 当前页记录 */ ] } }
```

- 列表固定按主键升序排序（学生按 `student_id`、班级按 `class_id`、系按 `dept_id`、学会按 `club_id`）。
- 分页组件使用 `data.total` 作为总条数。
- **下拉框（选择班级、选择系）需要全部数据时，请传 `page_size=1000`**（例如 `GET /api/classes?page_size=1000`），不要用默认的 10 条。

### 1.6 新增（POST）与修改（PUT）约定

- 新增：`POST /api/xxx`，请求体包含主键编号。
- 修改：`PUT /api/xxx/{主键}`，**全量提交**——把编辑表单里的所有可编辑字段都提交，主键放在 URL 中、不要放在 body 里。
- 可选字段传 `null` 表示清空该字段（例如清空学生宿舍区、清空学会地点）。
- 主键（学号 / 班号 / 系号 / 学会号）创建后不可修改。
- `student_count` 是数据库触发器 / 存储过程自动维护的派生字段：**前端只展示接口返回的值，新增和修改时都不要提交**，后端也不会接收它。
- 删除：`DELETE /api/xxx/{主键}`，不带请求体，成功时 `data` 为 `null`。

### 1.7 数据刷新要求（很重要）

后端不会主动向前端推送数据，以下操作成功后，前端**必须重新请求相关列表 / 统计接口**才能看到最新人数：

| 操作 | 需要重新请求 |
| ---- | ---- |
| 新增 / 修改（含转班）/ 删除学生 | 班级列表、系列表（如果当前页面展示了人数） |
| 修改班号（change-id）成功 | 班级列表、学生列表（班号已变） |
| 系人数核验（check-count）成功 | 系列表 |
| 任何新增 / 修改 / 删除成功 | 当前页面的列表 |

- 学会人数统计页面（`ClubStatistics.vue`）必须直接展示 `GET /api/clubs/statistics` 的返回结果，**不要在前端用学生、学会数据自己计算人数**。
- 学生管理页面新增 / 修改 / 删除成功后，班级和系的人数由数据库触发器自动维护，前端无需也不允许自己计算。

---

## 2. 页面与接口对应关系

| 前端页面（`frontend/src/views/`） | 调用的接口 |
| ---- | ---- |
| `Dashboard.vue` 系统首页 | 无专用接口：可分别调用 4 个列表接口并传 `page_size=1`，用返回的 `data.total` 显示学生 / 班级 / 系 / 学会总数；也可调用 `GET /api/clubs/statistics` 展示各学会人数 |
| `StudentView.vue` 学生管理 | `GET /api/students`、`GET /api/students/{student_id}`、`POST /api/students`、`PUT /api/students/{student_id}`、`DELETE /api/students/{student_id}`；班级下拉：`GET /api/classes?page_size=1000` |
| `ClassView.vue` 班级管理 | `GET /api/classes`、`GET /api/classes/{class_id}`、`POST /api/classes`、`PUT /api/classes/{class_id}`、`DELETE /api/classes/{class_id}`；系下拉：`GET /api/departments?page_size=1000` |
| `DepartmentView.vue` 系管理 | `GET /api/departments`、`GET /api/departments/{dept_id}`、`POST /api/departments`、`PUT /api/departments/{dept_id}`、`DELETE /api/departments/{dept_id}` |
| `ClubView.vue` 学会管理 | `GET /api/clubs`、`GET /api/clubs/{club_id}`、`POST /api/clubs`、`PUT /api/clubs/{club_id}`、`DELETE /api/clubs/{club_id}` |
| `ClubStatistics.vue` 学会人数统计 | `GET /api/clubs/statistics`（直接展示视图结果，含 0 人的学会） |
| `ChangeClass.vue` 班号修改 | `POST /api/classes/change-id` |
| `CheckDepartment.vue` 系人数核验 | `POST /api/departments/check-count` |

> 说明：README 的接口清单中没有“学生加入 / 退出学会”的接口，`Student_Club` 的入会记录由初始化数据产生；本阶段前端不需要实现入会管理页面。若后续需要该功能，须小组确认后由后端补充接口并更新本文档。

---

## 3. 数据字段总表

### 3.1 字段对照（数据库列 → JSON 字段）

**系 Department**

| JSON 字段 | 类型 | 新增 / 修改时 | 说明（长度上限） |
| ---- | ---- | ---- | ---- |
| `dept_id` | string | 新增必填，修改不可改 | 系编号，主键，≤20 |
| `dept_name` | string | 必填 | 系名称，≤100 |
| `office_location` | string \| null | 可选，可传 null | 系办公室地点，≤200 |
| `student_count` | int | **只读，不要提交** | 系内学生总人数（触发器维护） |
| `dorm_area` | string | 必填 | 系内学生默认宿舍区，≤100 |

**班级 Class**

| JSON 字段 | 类型 | 新增 / 修改时 | 说明（长度上限） |
| ---- | ---- | ---- | ---- |
| `class_id` | string | 新增必填，修改不可改 | 班级编号，主键，≤20 |
| `major_name` | string | 必填 | 专业名称，≤100 |
| `enrollment_year` | int | 必填 | 入学年份，如 `2024` |
| `dept_id` | string | 必填 | 所属系编号，必须是已存在的系 |
| `student_count` | int | **只读，不要提交** | 班级学生人数（触发器维护） |

**学生 Student**

| JSON 字段 | 类型 | 新增 / 修改时 | 说明（长度上限） |
| ---- | ---- | ---- | ---- |
| `student_id` | string | 新增必填，修改不可改 | 学号，主键，≤20 |
| `student_name` | string | 必填 | 学生姓名，≤50 |
| `age` | int \| null | 可选，可传 null | 年龄，0~150 或 null |
| `class_id` | string | 必填 | 所属班级编号，必须是已存在的班；修改它即“转班” |
| `dorm_area_override` | string \| null | 可选，可传 null | 特殊学生宿舍区，≤100；为空时继承所属系的 `dorm_area` |

**学会 Club**

| JSON 字段 | 类型 | 新增 / 修改时 | 说明（长度上限） |
| ---- | ---- | ---- | ---- |
| `club_id` | string | 新增必填，修改不可改 | 学会编号，主键，≤20 |
| `club_name` | string | 必填 | 学会名称，≤100 |
| `establish_year` | int \| null | 可选，可传 null | 成立年份 |
| `location` | string \| null | 可选，可传 null | 学会地点，≤200 |

### 3.2 请求体示例

**新增学生** `POST /api/students`

```json
{ "student_id": "S001", "student_name": "张三", "age": 20, "class_id": "C01", "dorm_area_override": null }
```

**修改学生** `PUT /api/students/S001`（全量提交，学号不放在 body；`class_id` 改成其他班即转班）

```json
{ "student_name": "张三", "age": 21, "class_id": "C02", "dorm_area_override": "3号楼" }
```

**新增系** `POST /api/departments`

```json
{ "dept_id": "D01", "dept_name": "计算机系", "office_location": "教学楼A-301", "dorm_area": "1号楼" }
```

**修改系** `PUT /api/departments/D01`

```json
{ "dept_name": "计算机系", "office_location": null, "dorm_area": "1号楼" }
```

**新增班级** `POST /api/classes`

```json
{ "class_id": "C01", "major_name": "计算机科学与技术", "enrollment_year": 2024, "dept_id": "D01" }
```

**修改班级** `PUT /api/classes/C01`

```json
{ "major_name": "计算机科学与技术", "enrollment_year": 2024, "dept_id": "D01" }
```

**新增学会** `POST /api/clubs`

```json
{ "club_id": "CL01", "club_name": "篮球社", "establish_year": 2015, "location": "体育馆" }
```

**修改学会** `PUT /api/clubs/CL01`

```json
{ "club_name": "篮球社", "establish_year": 2015, "location": "体育馆" }
```

**班号修改** `POST /api/classes/change-id`

```json
{ "old_class_id": "C01", "new_class_id": "C10" }
```

---

## 4. 接口清单与说明

### 4.0 接口总览

| 模块 | 方法 | 路径 | 说明 |
| ---- | ---- | ---- | ---- |
| 系统 | GET | `/api/health` | 健康检查（确认后端已启动） |
| 学生 | GET | `/api/students` | 学生列表（分页） |
| 学生 | GET | `/api/students/{student_id}` | 学生详情 |
| 学生 | POST | `/api/students` | 新增学生 |
| 学生 | PUT | `/api/students/{student_id}` | 修改学生（修改 `class_id` 即转班） |
| 学生 | DELETE | `/api/students/{student_id}` | 删除学生 |
| 班级 | GET | `/api/classes` | 班级列表（分页） |
| 班级 | GET | `/api/classes/{class_id}` | 班级详情 |
| 班级 | POST | `/api/classes` | 新增班级 |
| 班级 | PUT | `/api/classes/{class_id}` | 修改班级 |
| 班级 | DELETE | `/api/classes/{class_id}` | 删除班级 |
| 班级 | POST | `/api/classes/change-id` | 修改班号（调用存储过程 `sp_ChangeClassID`） |
| 系 | GET | `/api/departments` | 系列表（分页） |
| 系 | GET | `/api/departments/{dept_id}` | 系详情 |
| 系 | POST | `/api/departments` | 新增系 |
| 系 | PUT | `/api/departments/{dept_id}` | 修改系 |
| 系 | DELETE | `/api/departments/{dept_id}` | 删除系 |
| 系 | POST | `/api/departments/check-count` | 系人数核验（调用游标存储过程 `sp_CheckDepartmentCount`） |
| 学会 | GET | `/api/clubs` | 学会列表（分页） |
| 学会 | GET | `/api/clubs/statistics` | 学会人数统计（读取视图 `v_ClubStudentCount`） |
| 学会 | GET | `/api/clubs/{club_id}` | 学会详情 |
| 学会 | POST | `/api/clubs` | 新增学会 |
| 学会 | PUT | `/api/clubs/{club_id}` | 修改学会 |
| 学会 | DELETE | `/api/clubs/{club_id}` | 删除学会 |

> 注意：`GET /api/clubs/statistics` 和 `POST /api/classes/change-id`、`POST /api/departments/check-count` 是固定路径，请按原样调用。

### 4.1 系统

| 方法 | 路径 | 请求参数 | 返回 `data` |
| ---- | ---- | ---- | ---- |
| GET | `/api/health` | 无 | `{"status": "ok"}` |

### 4.2 学生模块

| 方法 | 路径 | 请求参数 / 请求体 | 返回 `data` |
| ---- | ---- | ---- | ---- |
| GET | `/api/students` | Query：`page`、`page_size`、`keyword`（按学号或姓名模糊）、`class_id`（按班级精确筛选，可选） | `{"total": n, "items": [StudentOut, ...]}` |
| GET | `/api/students/{student_id}` | 路径参数：学号 | `StudentOut` |
| POST | `/api/students` | Body：`student_id`、`student_name`、`age`?、`class_id`、`dorm_area_override`? | 新增后的 `StudentOut` |
| PUT | `/api/students/{student_id}` | Body：`student_name`、`age`?、`class_id`、`dorm_area_override`? | 修改后的 `StudentOut` |
| DELETE | `/api/students/{student_id}` | 路径参数：学号 | `null` |

`StudentOut` 示例：

```json
{ "student_id": "S001", "student_name": "张三", "age": 20, "class_id": "C01", "dorm_area_override": null }
```

列表响应示例 `GET /api/students?page=1&page_size=10&keyword=张`：

```json
{
  "code": 200,
  "message": "success",
  "data": {
    "total": 1,
    "items": [
      { "student_id": "S001", "student_name": "张三", "age": 20, "class_id": "C01", "dorm_area_override": null }
    ]
  }
}
```

可能的错误：

- 400：`学号已存在`、`所属班级不存在`、`参数错误：...`
- 404：`学生不存在`

说明：

- 新增学生后，所在班级和所属系的人数由数据库触发器自动 +1；修改 `class_id`（转班）后旧班 -1、新班 +1，跨系时两个系同步调整；删除学生后对应班级和系人数 -1。**前端不需要也不能手动改人数**。
- 删除学生时会同时删除该学生在 `Student_Club` 中的入会记录（后端在事务中处理）。

### 4.3 班级模块

| 方法 | 路径 | 请求参数 / 请求体 | 返回 `data` |
| ---- | ---- | ---- | ---- |
| GET | `/api/classes` | Query：`page`、`page_size`、`keyword`（按班号或专业名称模糊）、`dept_id`（按系筛选，可选） | `{"total": n, "items": [ClassOut, ...]}` |
| GET | `/api/classes/{class_id}` | 路径参数：班号 | `ClassOut` |
| POST | `/api/classes` | Body：`class_id`、`major_name`、`enrollment_year`、`dept_id` | 新增后的 `ClassOut` |
| PUT | `/api/classes/{class_id}` | Body：`major_name`、`enrollment_year`、`dept_id` | 修改后的 `ClassOut` |
| DELETE | `/api/classes/{class_id}` | 路径参数：班号 | `null` |
| POST | `/api/classes/change-id` | Body：`{"old_class_id": "C01", "new_class_id": "C10"}` | `{"student_count": 2}` |

`ClassOut` 示例：

```json
{ "class_id": "C01", "major_name": "计算机科学与技术", "enrollment_year": 2024, "dept_id": "D01", "student_count": 2 }
```

可能的错误：

- 400：`班号已存在`、`所属系不存在`、`该系下相同专业和入学年份的班级已存在`、`参数错误：...`
- 400（修改时）：`该班级还有学生，不能修改所属系`（班级里仍有学生时不允许改 `dept_id`；改专业名或年份可以）
- 400（删除时）：`该班还有学生，不能删除`
- 404：`班级不存在`
- 400（班号修改）：`参数错误：...`、`新旧班号不能相同`、`班号不能为空且长度不能超过20`
- 404（班号修改）：`班级不存在`
- 409（班号修改）：`新班号已存在`、`操作冲突，请刷新后重试`（并发冲突不自动重试）

班号修改说明：

- 前端在 `ChangeClass.vue` 提供“旧班号”（可用下拉框选择现有班级，传 `class_id`）和“新班号”（文本输入）两个输入，提交 `{"old_class_id": "...", "new_class_id": "..."}`。
- 成功后返回 `data.student_count` 即该班人数，页面展示“班号修改成功，该班共 N 人”，并刷新班级列表、学生列表。
- 该操作会同步修改 `Class` 表和 `Student` 表中所有相关学生的班号，班级人数不变。

### 4.4 系模块

| 方法 | 路径 | 请求参数 / 请求体 | 返回 `data` |
| ---- | ---- | ---- | ---- |
| GET | `/api/departments` | Query：`page`、`page_size`、`keyword`（按系号或系名模糊） | `{"total": n, "items": [DepartmentOut, ...]}` |
| GET | `/api/departments/{dept_id}` | 路径参数：系号 | `DepartmentOut` |
| POST | `/api/departments` | Body：`dept_id`、`dept_name`、`office_location`?、`dorm_area` | 新增后的 `DepartmentOut` |
| PUT | `/api/departments/{dept_id}` | Body：`dept_name`、`office_location`?、`dorm_area` | 修改后的 `DepartmentOut` |
| DELETE | `/api/departments/{dept_id}` | 路径参数：系号 | `null` |
| POST | `/api/departments/check-count` | 无请求体 | `[DepartmentCheckItem, ...]` |

`DepartmentOut` 示例：

```json
{ "dept_id": "D01", "dept_name": "计算机系", "office_location": "教学楼A-301", "student_count": 2, "dorm_area": "1号楼" }
```

可能的错误：

- 400：`系编号已存在`、`参数错误：...`
- 400（删除时）：`该系下还有班级，不能删除`
- 404：`系不存在`

系人数核验 `POST /api/departments/check-count`：

- 调用游标存储过程 `sp_CheckDepartmentCount`，遍历所有系核验人数；不一致的系会被自动修正。
- 返回**存在差异并被修正的系**列表（没有差异时返回空数组 `[]`）：

```json
{
  "code": 200,
  "message": "success",
  "data": [
    { "dept_id": "D01", "dept_name": "计算机系", "original_count": 99, "actual_count": 2 }
  ]
}
```

字段：`dept_id` 系号、`dept_name` 系名、`original_count` 修正前人数、`actual_count` 实际人数。

- 前端展示建议：结果为空时提示“核验完成，所有系人数一致，无需修正”；有结果时用表格展示四列，并提示“已自动修正”。
- 调用成功后请重新请求系列表以显示修正后的人数。

### 4.5 学会模块

| 方法 | 路径 | 请求参数 / 请求体 | 返回 `data` |
| ---- | ---- | ---- | ---- |
| GET | `/api/clubs` | Query：`page`、`page_size`、`keyword`（按学会号或学会名模糊） | `{"total": n, "items": [ClubOut, ...]}` |
| GET | `/api/clubs/statistics` | 无 | `[ClubStatistic, ...]` |
| GET | `/api/clubs/{club_id}` | 路径参数：学会号 | `ClubOut` |
| POST | `/api/clubs` | Body：`club_id`、`club_name`、`establish_year`?、`location`? | 新增后的 `ClubOut` |
| PUT | `/api/clubs/{club_id}` | Body：`club_name`、`establish_year`?、`location`? | 修改后的 `ClubOut` |
| DELETE | `/api/clubs/{club_id}` | 路径参数：学会号 | `null` |

`ClubOut` 示例：

```json
{ "club_id": "CL01", "club_name": "篮球社", "establish_year": 2015, "location": "体育馆" }
```

学会人数统计 `GET /api/clubs/statistics` 返回示例（读取视图 `v_ClubStudentCount`，**包含所有学会，没有学生的学会也会返回且 `student_count` 为 0**）：

```json
{
  "code": 200,
  "message": "success",
  "data": [
    { "club_id": "CL01", "club_name": "篮球社", "student_count": 2 },
    { "club_id": "CL02", "club_name": "棋艺社", "student_count": 0 },
    { "club_id": "CL03", "club_name": "计算机协会", "student_count": 1 }
  ]
}
```

可能的错误：

- 400：`学会编号已存在`、`参数错误：...`
- 404：`学会不存在`

说明：删除学会时，后端会在事务中同时删除该学会的 `Student_Club` 入会记录。

---

## 5. 常见错误提示一览（前端直接展示 `message`）

| 状态码 | message 示例 | 触发场景 |
| ---- | ---- | ---- |
| 404 | `学生不存在` / `班级不存在` / `系不存在` / `学会不存在` | 查询、修改、删除的记录不存在 |
| 400 | `学号已存在` / `班号已存在` / `系编号已存在` / `学会编号已存在` | 新增时主键重复 |
| 400 | `该系下相同专业和入学年份的班级已存在` | 班级唯一约束冲突 |
| 400 | `所属班级不存在` / `所属系不存在` | 外键引用的记录不存在 |
| 400 | `该系下还有班级，不能删除` | 删除仍有班级的系 |
| 400 | `该班还有学生，不能删除` | 删除仍有学生的班级 |
| 400 | `该班级还有学生，不能修改所属系` | 修改有学生的班级的 `dept_id` |
| 400 | `新旧班号不能相同` / `班号不能为空且长度不能超过20` | 班号修改的参数/业务校验 |
| 404 | `班级不存在` | 班号修改时旧班号不存在 |
| 409 | `新班号已存在` / `操作冲突，请刷新后重试` | 班号修改冲突（并发死锁/锁等待不自动重试） |
| 400 | `参数错误：xxx` | 缺少必填字段、类型不对、超长、年龄超出 0~150 等 |
| 500 | `数据库操作失败，请稍后重试` / `班号修改失败，请刷新核对` | 后端或数据库异常，检查后端终端日志 |

---

## 6. 前端表单与交互检查清单

开发完成后按此清单自查：

- [ ] 学生表单：`student_id`（文本）、`student_name`（文本）必填；`class_id` 用下拉框（数据来自 `GET /api/classes?page_size=1000`）必填；`age` 允许为空，用 `el-input-number` 限制 0~150 且可清空为 `null`；`dorm_area_override` 可选
- [ ] 班级表单：`class_id`、`major_name`、`enrollment_year`（数字）、`dept_id`（下拉框，数据来自 `GET /api/departments?page_size=1000`）必填；编辑有学生的班级时 `dept_id` 不可修改或给出提示
- [ ] 系表单：`dept_id`、`dept_name`、`dorm_area` 必填；`office_location` 可选
- [ ] 学会表单：`club_id`、`club_name` 必填；`establish_year`（数字，可空）、`location` 可选
- [ ] 所有编辑表单：打开弹窗时回显原有数据；提交时主键不在请求体中
- [ ] 所有删除操作：`ElMessageBox.confirm` 二次确认
- [ ] 所有提交按钮：请求期间 loading / 禁用，防止重复提交
- [ ] 编号类输入框（学号、班号、系号、学会号）：普通文本框，字符串
- [ ] 列表页：搜索区 + 操作按钮 + 表格 + 分页（使用 `data.total`）
- [ ] 新增 / 修改 / 删除成功后：`ElMessage.success` 并刷新列表
- [ ] 学生新增 / 修改 / 转班 / 删除成功后：刷新班级、系的展示数据
- [ ] 接口失败时：展示后端返回的 `message`（不要只写“操作失败”）
- [ ] 学会人数统计页：直接请求 `/api/clubs/statistics` 并展示，包含人数为 0 的学会
- [ ] 班号修改页：显示返回的 `student_count`，成功后刷新班级列表
- [ ] 系人数核验页：空数组有提示文案；有差异时表格展示 `dept_id / dept_name / original_count / actual_count`
- [ ] 首页 Dashboard：能展示学生、班级、系、学会总数（无专用接口，用列表接口的 `total`）

---

## 7. 联调步骤与常见问题排查

1. 启动 MySQL，按顺序执行数据库脚本（详见 `backend/README.md`）。
2. 在 `backend/` 目录激活虚拟环境后运行：`uvicorn app.main:app --reload`
3. 浏览器打开 `http://127.0.0.1:8000/docs`，确认接口都在并且可以直接调试。
4. 前端：`cd frontend` → `npm install` → `npm run dev`，按 Vite 提示打开页面。
5. 联调时打开浏览器 F12 → Network，按顺序排查：
   - **Network 里没有请求**：页面的点击事件 / axios 调用没触发
   - **404**：路径写错（少了 `/api` 前缀、多写了斜杠）或后端不是 8000 端口
   - **CORS 报错**：请求没经过代理或直接请求了后端，检查 `vite.config.js` 代理与 axios `baseURL`
   - **400**：看响应里的 `message`，再核对请求字段名和类型是否与本文档一致
   - **操作成功但人数没变**：前端操作后要重新请求列表；同时确认数据库的 `04_create_views.sql`、`05_create_triggers.sql`、`06_create_procedures.sql` 已执行
   - **500**：看后端终端报错

---

## 8. 接口变更约定

- 本文档所有路径、字段名、返回格式以本文档为准，前端不得自行更改字段名或请求方式。
- 如确需变更（新增接口、修改字段、修改返回结构），须在小组群说明，由后端更新本文档并通知前端、测试同学。
- 后端实现文件：`backend/app/api/*.py`、`backend/app/schemas/*.py`、`backend/app/services/*.py`。
