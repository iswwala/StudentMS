# 测试基线来源（只读副本）

- 来源仓库：`https://github.com/iswwala/StudentMS.git`
- 来源提交（main）：`56eb86096ec6e28bc04a510f198d55eb96b82d53`
- 来源路径：`database/er/StudentMS.sql`
- 复制时间：2026-12-20（UTC+8）
- 文件大小：2,395 字节
- SHA-256：`f53fe70f65f17ac407251c2e073a5b28893a78f029383316574941a76f8fdaa9`
- 文件：`StudentMS.main-56eb860.sql`（与来源文件逐字节相同）

用途与限制：

1. 这是**测试用只读基线副本**，不是公共建表脚本的修改版；不修改 main/develop 的公共表结构。
2. 当前 B 的功能分支从 develop（`efa4f2e`）创建，develop 尚未同步 main 的 `database/er/StudentMS.sql`，因此本副本用于隔离测试。
3. 等 A 交付 `database/02_create_tables.sql` 并把设计资料同步到 develop 后，测试应改为使用公共建表脚本；届时删除本副本，测试逻辑保持不变。
4. 不得在本文件上临时修改字段、外键或约束来让测试通过；需要变更表结构时，按分工由 A 修改公共脚本并把决定记录在案。
