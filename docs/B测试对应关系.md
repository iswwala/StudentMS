# B 测试对应关系（28 项接口测试 + 21 个浏览器场景 → A01~A16 / P01~P14）

> 状态说明：**已执行**＝有实际测试和证据；**部分覆盖**＝有相关测试，但计划条目中的部分子项未执行/与最新要求有差异；**等待公共集成**＝依赖 C 公共前端/后端或 A 的公共表结构；**本轮不适用**＝B 本轮没有对应变更或不属于 B 范围。
>
> 测试通过不等于完整矩阵通过：28 项接口测试和 21 个浏览器场景是 B 在独立测试条件下实际执行的集合；A01~A16、P01~P14 是原计划矩阵，包含 C 的公共 CRUD、公共前端布局/路由、部门核验、完整系统联调等本轮未集成的内容。21 个浏览器场景＝原有 18 个场景 + 加载/刷新状态 + 公共 400 旧班号兼容 + 学生列表刷新失败。

## 1. A01~A16 汇总

| 项 | 状态 | 对应测试/证据 | 说明 |
|---|---|---|---|
| A01 统计成功 | 已执行 | `test_statistics_normal_and_empty_club`；`backend/tests/logs/pytest_final.txt` | K01=2、K02=1、K03=0，按 ClubID；证据真实 MySQL |
| A02 空学会显示 | 已执行 | 同上 | K03 保留且为数字 0 |
| A03 统计加载失败 | 已执行 | `test_statistics_database_error`；同上 | 视图缺失时 500、统一包装、无 SQL 泄露；另 `test_statistics_no_clubs` 覆盖无学会 |
| A04 改号成功-非空班 | 已执行 | `test_change_nonempty_class`；同上；db 快照 `backend/tests/logs/test_db_state.txt` | 200、student_count=2、S01/S02 跟随、D01=3、K01=2 |
| A05 改号成功-空班 | 已执行 | `test_change_empty_class`；同上 | OUT=0 |
| A06 旧班号不存在 | 已执行 | `test_change_old_missing`；同上；`change-old-class-missing`、`change-old-class-missing-400-doc` | B 当前 404、无变化；官方 v1.0 写 400，页面已通过 message 兼容 400；C 需确认最终状态码 |
| A07 新班号冲突 | 已执行 | `test_change_new_conflict`；同上；`change-new-exists` | B 当前 409；官方 v1.0 写 400；推荐 B 方案，待 C 确认；页面两种都会展示 message |
| A08 旧新相同 | 已执行 | `test_change_same_and_case_equivalent`；同上 | 400；额外覆盖 C01→c01 大小写等价 |
| A09 空/空白/过长 | 部分覆盖 | `test_change_validation_errors[payload5/6/7]`；`test_direct_service_overlong_values_map_explicitly`；同上 | 纯空白、21、65 已测；**空字符串未单独用例**；21/64/65 直接服务错误也覆盖 |
| A10 缺字段/类型错误 | 已执行 | `test_change_validation_errors[payload0~4]`、`test_change_missing_body`；同上 | 400；缺字段、null、数组；计划中的 422 未出现，C 统一为 400 |
| A11 重复提交 | 已执行 | `test_change_duplicate_requests`；同上 | 第一次 200、第二次 404、数据只改一次 |
| A12 过程失败/回滚 | 已执行 | `test_procedure_failure_rolls_back_and_does_not_leak`；同上 | 测试库触发器制造失败；C01 保留、C01X 不存在、无 SQL 泄露 |
| A13 静态路径优先级 | 部分覆盖 | `test_statistics_static_route_not_captured`；同上 | 真实 C main 中 `/statistics` 正确命中；**故意反向注册的对照测试未执行** |
| A14 SQL 注入/参数绑定 | 部分覆盖 | 无专门注入用例；代码审查见 `backend/app/services/class_service.py` | 使用 SQLAlchemy 绑定参数；没有专门注入测试，不能声称已执行 A14 |
| A15 CALL 结果集/OUT/连接复用 | 已执行 | `test_failed_call_does_not_use_old_out_value`、`test_same_connection_continues_after_call`、`test_pool_reuse_resets_transaction_and_isolation`、`test_consecutive_different_requests`；同上 | OUT 清空/同连接读取、结果集关闭、连续调用、连接池复用/隔离级别恢复 |
| A16 无触发器手动接口 | 本轮不适用 | 代码未新增 `/api/.../trigger` 路由；未单独做路由清单断言 | B 本轮没有新增触发器手动接口；公共路由清单检查留待完整集成 |

> A 矩阵执行字段说明：原计划的 A04~A12 使用 `OldClassID`/`NewClassID`；当前 C 的 API 文档与实际实现使用 `old_class_id`/`new_class_id`。B 按 C 的实际约定测试，未使用计划中的大写字段。

## 2. 28 项接口测试逐项对应

证据总说明：下表 28 项均在真实 MySQL 8.0.46 测试库、C 的真实 `app.main` 上执行，完整输出为 `backend/tests/logs/pytest_final.txt`（28 passed）；最终测试库状态为 `backend/tests/logs/test_db_state.txt`。

| # | 测试 | 对应 A | 状态/说明 |
|---:|---|---|---|
| 1 | `test_statistics_normal_and_empty_club` | A01、A02 | 已执行 |
| 2 | `test_statistics_no_clubs` | 额外（无学会） | 已执行；补充 A01/A02 的空数据边界 |
| 3 | `test_statistics_database_error` | A03 | 已执行 |
| 4 | `test_statistics_static_route_not_captured` | A13 | 部分覆盖（只验证正确路由顺序） |
| 5 | `test_change_nonempty_class` | A04 | 已执行 |
| 6 | `test_change_empty_class` | A05 | 已执行 |
| 7 | `test_change_old_missing` | A06 | 已执行 |
| 8 | `test_change_new_conflict` | A07 | 已执行 |
| 9 | `test_change_same_and_case_equivalent` | A08 | 已执行；额外 C01→c01 |
| 10 | `test_change_duplicate_requests` | A11 | 已执行 |
| 11 | `test_change_case_and_leading_trailing_spaces` | 额外（大小写/空格） | 已执行；对应最新数据库排序规则要求 |
| 12 | `test_consecutive_different_requests` | 额外（连续调用） | 已执行；A15 相关 |
| 13 | `test_change_validation_errors[payload0]` | A10 | 已执行（缺字段） |
| 14 | `test_change_validation_errors[payload1]` | A10 | 已执行（缺 new） |
| 15 | `test_change_validation_errors[payload2]` | A10 | 已执行（缺 old） |
| 16 | `test_change_validation_errors[payload3]` | A10 | 已执行（NULL） |
| 17 | `test_change_validation_errors[payload4]` | A10 | 已执行（错误类型数组） |
| 18 | `test_change_validation_errors[payload5]` | A09 | 已执行（纯空白） |
| 19 | `test_change_validation_errors[payload6]` | A09 | 已执行（21 字符） |
| 20 | `test_change_validation_errors[payload7]` | A09 | 已执行（65 字符 API 校验） |
| 21 | `test_change_missing_body` | A10 | 已执行 |
| 22 | `test_procedure_failure_rolls_back_and_does_not_leak` | A12 | 已执行 |
| 23 | `test_deadlock_maps_to_conflict_without_auto_retry[1213...]` | 额外（并发冲突） | 已执行；A12/A15 相关 |
| 24 | `test_deadlock_maps_to_conflict_without_auto_retry[1205...]` | 额外（并发冲突） | 已执行；A12/A15 相关 |
| 25 | `test_failed_call_does_not_use_old_out_value` | A15 | 已执行 |
| 26 | `test_direct_service_overlong_values_map_explicitly` | A09、A15 | 已执行；21/65 直接服务 |
| 27 | `test_same_connection_continues_after_call` | A15 | 已执行 |
| 28 | `test_pool_reuse_resets_transaction_and_isolation` | A15 | 已执行 |

## 3. P01~P14 汇总

| 项 | 状态 | 对应场景/证据 | 说明 |
|---|---|---|---|
| P01 学会统计加载 | 已执行 | `loading-and-refresh-states`；`browser_results.json` | 断言加载期间概览不提前出现、刷新按钮禁用/加载、加载遮罩存在，释放后才出现表格 |
| P02 统计成功 | 已执行 | `statistics-normal-empty-club`；`screenshots/stats-normal.png` | 3 行、K01=2、K02=1、K03=0 |
| P03 空学会 | 已执行 | 同上；`screenshots/stats-normal.png` | K03 为数字 0 |
| P04 刷新 | 已执行 | `loading-and-refresh-states`、`statistics-no-clubs`、`statistics-refresh-failure-keeps-old-data` | 加载态场景断言刷新期间按钮禁用/加载；无学会恢复场景验证刷新后数据更新且无重复行 |
| P05 统计失败/重试 | 已执行 | `statistics-initial-failure-retry`、`statistics-refresh-failure-keeps-old-data` | route 注入 500；失败提示/重试；旧数据保留并标记 |
| P06 班级列表加载 | 已执行 | `loading-and-refresh-states`、`change-class-list-and-search`、`change-class-list-failure-retry` | 加载态断言通过；下拉项现显示 `ClassID · 专业 · 年份 · 当前 N 人`；搜索和失败重试通过 |
| P07 新班号校验 | 已执行（按最新约定） | `change-validation-empty-and-overlong`、`change-new-exists`、`change-same-id` | 空字符串、纯空白、21 字符前端拒绝且不请求；相同/已存在按**最新要求**发给数据库并得到 400/409（原计划“同/已存在不发送请求”已调整为数据库最终判定） |
| P08 二次确认 | 已执行 | `change-confirm-cancel`、`change-confirm-dialog.png` | 确认框显示旧/新班号与当前人数；取消不请求、确认才请求；旧/新值取自本次提交 |
| P09 成功结果/刷新 | 已执行 | `change-success-form-update-db-check`、`change-success.png`、`db_base_after_tests.json` | 结果面板旧/新/人数；班级列表刷新；**受影响学生列表刷新**（S01/S02）；表单更新；DB 核验；改号事件派发 |
| P10 防重复点击 | 已执行 | `change-double-click-and-request-guard` | 提交/确认双击只产生 1 次 POST |
| P11a 业务错误映射 | 部分覆盖 | `change-new-exists`、`change-same-id`、`change-old-class-missing`、`change-old-class-missing-400-doc` | 400/404/409 已覆盖；官方 v1.0 的 400 旧班号路径通过 route 注入验证，页面同样标记列表需刷新；422 未出现（C 用 400）；404/400 后表单暂禁用（输入仍保留），与“始终可编辑”有差异 |
| P11b 500/超时/断连 | 已执行 | `change-timeout-uncertain-no-auto-retry`、`change-success-list-refresh-failure` | 超时提示“结果尚未确认，请刷新核对”，不自动重试；成功但刷新失败单独提示 |
| P12 成功后再用旧号 | 部分覆盖 | `change-old-class-missing`；API `test_change_duplicate_requests` | 旧号不存在的页面路径已覆盖；**“成功后立即用旧号提交”的 UI 路径未单独执行**（API 覆盖后端 404） |
| P13 公共导航/刷新 | 部分覆盖 | `navigation-direct-reload`、`narrow-viewport-usable` | 独立测试入口的导航/直接访问/刷新通过；**C 公共布局/router/menu 尚不存在**，不能算公共导航集成 |
| P14 完整系统联调 | 等待公共集成 | B 数据库测试 T13/T20a 覆盖部分删除/关联行为；本轮无 C CRUD/Student_Club 前端路径 | 依赖 C 的学生管理、入会关联维护、公共前端与完整系统；未执行 |

## 4. 21 个浏览器场景逐项对应

证据总说明：21 个场景均在 `frontend/tests/b-pages/logs/browser_results.json`（21 passed、pageErrors=0）中记录；逐场景输出 `browser_test.txt`，实际请求 URL 在 `api_request_urls.txt`，截图在 `screenshots/`。

| # | 场景 | 对应 P | 状态/说明 |
|---:|---|---|---|
| 1 | `navigation-direct-reload` | P13 | 部分覆盖；测试入口导航/直接访问/刷新，无 C 公共布局；断言全部请求为 `<web>/api/...` 且无 `/api/api` |
| 2 | `statistics-normal-empty-club` | P02、P03 | 已执行；显示概览 3/1/3、K03=0 |
| 3 | `statistics-refresh-failure-keeps-old-data` | P04、P05 | 已执行；刷新失败保留旧数据并标记 |
| 4 | `statistics-initial-failure-retry` | P05 | 已执行；route 500；无重复全局 toast |
| 5 | `statistics-no-clubs` | 额外（无学会） | 已执行；真实删除全部学会后 `[]`，恢复后重试成功 |
| 6 | `change-class-list-and-search` | P06 | 已执行；加载/搜索；选项显示当前人数 |
| 7 | `change-class-list-failure-retry` | P06 | 已执行；失败提示/重试 |
| 8 | `change-validation-empty-and-overlong` | P07 | 已执行；空串/空白/21 字符前端校验；同号/已存在由后续场景和数据库拒绝 |
| 9 | `change-confirm-cancel` | P08 | 已执行；旧/新/当前人数；取消不请求；确认才请求 |
| 10 | `change-success-form-update-db-check` | P09 | 已执行；HTTP 200；结果/班级+学生列表刷新/表单/MySQL 核验；事件派发 |
| 11 | `change-double-click-and-request-guard` | P10 | 已执行；1 次 POST |
| 12 | `change-new-operation-does-not-reuse-result` | 额外（新操作不沿用旧结果） | 已执行 |
| 13 | `change-new-exists` | P11a、P07 | 已执行；真实接口 HTTP 409；无重复 toast |
| 14 | `change-same-id` | P11a、P07 | 已执行；真实接口 HTTP 400 |
| 15 | `change-old-class-missing` | P11a、P12 | 部分覆盖；真实接口 HTTP 404；页面提示 + 列表标为需刷新 |
| 16 | `change-old-class-missing-400-doc` | P11a、P12 | 本次补测；按官方 v1.0 注入 400“旧班号不存在”，页面同样标记需刷新 |
| 17 | `change-success-list-refresh-failure` | P09、P11b | 已执行；HTTP 200 成功结果保留、班级列表刷新失败单独提示 |
| 18 | `change-student-list-refresh-failure` | P09、P11b | 本次补测；学生列表刷新失败单独提示，成功结果保留，重试恢复 |
| 19 | `change-timeout-uncertain-no-auto-retry` | P11b | 已执行；route abort timedout，仅 1 次 POST |
| 20 | `loading-and-refresh-states` | P01、P04、P06 | 已执行；统计初始加载/概览隐藏、刷新禁用、班级列表加载禁用 |
| 21 | `narrow-viewport-usable` | P13、额外（窄窗口） | 部分覆盖；600x900 无横向溢出；非 C 布局 |

## 5. 为什么“已有测试通过，但完整矩阵尚未执行”

1. **28 项接口测试**覆盖 A01~A12/A15 的 B 接口路径，但没有执行 A13 反向路由对照、A14 专门 SQL 注入、A16 路由清单断言；也没有验证 C 的四个基础 CRUD、部门核验和 C 游标过程。
2. **21 个浏览器场景**验证的是 B 独立测试入口（自带测试布局/路由/测试 Axios 实例），不是 C 的公共布局、导航、路由与 `@/api/index`。P13、P14 因此不能算完成。
3. **仍有计划条目未完全覆盖**：P11a 的 404 后表单暂禁用、P12 的“成功后立即旧号提交”UI 路径、P13 的 C 公共布局/导航、P14 的完整系统联调；这些属于未集成的公共条件或页面细节，不是接口数据失败。
4. **本次已补测的小缺口**：P01/P04/P06 的加载态、P06 下拉项当前人数、P07 空字符串、P08 确认框当前人数，已通过新增断言/场景验证；此前映射中的相应“部分覆盖”已更新。
5. **部分计划预期已被最新要求更新**：A04~A12 的字段名计划用 `OldClassID`/`NewClassID`，实际 C API 文档用 `old_class_id`/`new_class_id`；P07 原写“同号/已存在不发送请求”，最新要求由数据库判断大小写/等价/冲突，因此页面会发送并以 400/409 返回。测试按最新要求执行。
6. **公共集成本身尚未发生**：C 公共前端全部为空；C 公共分支未合并 B 改动；公共 06 与 B 06 冲突；外键变更未获 A/C 批准；完整系统联调自然未执行。
7. **本轮按官方前端对接文档完成的适配**：所有 B 请求统一 `/api` 前缀、测试实例 baseURL 为空、代理/后端 8000；页面兼容公共 400 旧班号；成功改号刷新学生列表；`silentError` 避免与全局 toast 重复。详见 `B集成交接清单.md` §3.1 与 `browser_results.json`、`api_request_urls.txt`。

> 本轮实际补测了受视觉/交互改动影响的前端加载态与新增显示字段；未新增后端功能代码，也未重复跑全部数据库/接口测试。以上未覆盖项已明确标为部分覆盖/等待公共集成/本轮不适用，供 D 在公共集成后复核。
