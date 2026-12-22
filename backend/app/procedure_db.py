"""B 接口专用：存储过程连接依赖（AUTOCOMMIT）。

sp_ChangeClassID 自行负责 START TRANSACTION / COMMIT / ROLLBACK。
后端不能在这个连接外再包事务，也不能在 CALL 后调用 commit()/rollback()。
连接从 C 的公共 engine 获取；使用 SQLAlchemy 的 AUTOCOMMIT execution option，
确保过程外的 SET / SELECT 也在同一连接、同一会话变量上完成。
"""
from collections.abc import Generator
from contextlib import contextmanager

from sqlalchemy.engine import Connection, Engine

from app.database import engine


@contextmanager
def procedure_connection(bind: Engine | None = None) -> Generator[Connection, None, None]:
    """获取 AUTOCOMMIT 连接；退出时关闭并归还连接池。

    SQLAlchemy 在连接归还连接池时会恢复引擎默认隔离级别；
    测试中可传入绑定到同一测试库的 engine 来强制验证连接复用。
    """
    target = bind or engine
    with target.connect().execution_options(isolation_level="AUTOCOMMIT") as conn:
        yield conn


def get_procedure_connection() -> Generator[Connection, None, None]:
    """FastAPI 依赖版本；由 FastAPI 负责在请求结束时关闭生成器。"""
    with procedure_connection() as conn:
        yield conn
