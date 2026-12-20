# 测试验证用外键迁移（仅隔离测试库）

本目录的迁移**不是公共表结构设计**，只允许在 `studentms_b_test_20261220` 中执行；不修改 `database/er/StudentMS.sql`、`02_create_tables.sql`、main/develop 或任何业务库。

## 迁移对象

- 表：`Student`
- 列：`ClassID`
- 引用：`Class(ClassID)`
- 原外键名：`student_ibfk_1`
- 迁移前：`UPDATE_RULE=NO ACTION`、`DELETE_RULE=NO ACTION`（InnoDB 默认等价于 RESTRICT）
- 迁移后：`UPDATE_RULE=CASCADE`、`DELETE_RULE=RESTRICT`
- 新外键名：`fk_student_class_test`

## 执行与恢复

```text
mysql <other options> studentms_b_test_20261220 < database/tests/migrations/01_test_only_enable_student_class_cascade.sql
```

回滚：

```text
mysql <other options> studentms_b_test_20261220 < database/tests/migrations/01_test_only_enable_student_class_cascade_rollback.sql
```

迁移脚本内含数据库护栏和迁移前状态护栏；如果当前数据库不是约定测试库，或外键状态不是预期，脚本会 SIGNAL 并停止执行。迁移不会关闭 `FOREIGN_KEY_CHECKS`，不会删除或重建唯一约束，也不会修改 MajorName/EnrollmentYear 等属性来绕过约束。

## 公共表结构处理

- 本次只验证“若把 `Student.ClassID` 外键更新策略调整为 `ON UPDATE CASCADE`，班号修改过程是否可以工作”。
- 是否把该调整写入公共建表脚本，仍需 A/C 确认；在确认前，**公共表结构保持不变**。
- 若小组批准，正式变更应由 A 在公共建表脚本中完成并同步文档；本迁移脚本不能代替正式 DDL。
