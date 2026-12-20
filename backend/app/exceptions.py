"""全局异常处理：把 HTTP 异常、参数校验错误、数据库错误统一转换为 {code, message, data} 格式。"""
import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import DataError, IntegrityError, OperationalError, SQLAlchemyError
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.response import error_payload

logger = logging.getLogger("studentms")


def _mysql_err(exc: Exception) -> tuple[int | None, str]:
    """取出 pymysql 异常里的 (errno, message)。"""
    orig = getattr(exc, "orig", None)
    args = getattr(orig, "args", None) or ()
    errno = args[0] if len(args) > 0 and isinstance(args[0], int) else None
    message = str(args[1]) if len(args) > 1 else (str(orig) if orig is not None else str(exc))
    return errno, message


def _db_error_message(errno: int | None, raw: str) -> tuple[int, str] | None:
    """把 MySQL 错误码翻译成 (HTTP 状态码, 中文提示)；不是已知业务错误时返回 None。"""
    if errno == 1062:  # 唯一键 / 主键冲突
        if "uk_class_dept_major_year" in raw:
            return 400, "该系下相同专业和入学年份的班级已存在"
        if "PRIMARY" in raw:
            return 400, "记录已存在（主键重复）"
        return 400, "数据重复，违反唯一性约束"
    if errno == 1451:  # 删除被其他表引用的记录
        return 400, "该记录被其他数据引用，无法删除"
    if errno == 1452:  # 外键引用的记录不存在
        return 400, "引用的关联数据不存在"
    if errno == 1048:  # 非空字段为 NULL
        return 400, "必填字段不能为空"
    if errno == 3819:  # CHECK 约束
        if "chk_student_age" in raw:
            return 400, "年龄必须在 0 到 150 之间"
        if "student_count" in raw.lower():
            return 400, "学生人数不能为负数"
        return 400, "数据不满足完整性约束"
    if errno == 1406:  # Data too long
        return 400, "输入内容过长（超出字段长度限制）"
    if errno == 1264:  # 数值超出范围
        return 400, "数值超出允许范围"
    if errno == 1644:  # 存储过程 SIGNAL SQLSTATE '45000' 抛出的业务错误
        return 400, raw
    return None


_VALIDATION_TRANSLATIONS = {
    "Field required": "不能为空",
    "Input should be a valid integer": "必须是整数",
    "Input should be a valid string": "必须是字符串",
    "Input should be a valid list": "必须是列表",
    "Input should be a valid dictionary": "必须是对象",
}


def _translate_validation_msg(msg: str) -> str:
    if msg in _VALIDATION_TRANSLATIONS:
        return _VALIDATION_TRANSLATIONS[msg]
    if msg.startswith("String should have at least"):
        return "长度不足"
    if msg.startswith("String should have at most"):
        return "长度超出限制"
    if "greater than or equal to" in msg:
        return "数值小于允许的最小值"
    if "less than or equal to" in msg:
        return "数值大于允许的最大值"
    return msg


def register_exception_handlers(app: FastAPI) -> None:
    """注册全局异常处理器（在 main.py 中调用一次）。"""

    @app.exception_handler(StarletteHTTPException)
    async def http_exception_handler(request: Request, exc: StarletteHTTPException):
        detail = exc.detail if isinstance(exc.detail, str) else str(exc.detail)
        return JSONResponse(status_code=exc.status_code, content=error_payload(exc.status_code, detail))

    @app.exception_handler(RequestValidationError)
    async def validation_exception_handler(request: Request, exc: RequestValidationError):
        errors = exc.errors()
        message = "参数错误"
        if errors:
            first = errors[0]
            loc = ".".join(str(p) for p in first.get("loc", ()) if p not in ("body", "query", "path"))
            msg = _translate_validation_msg(str(first.get("msg", "参数不合法")))
            message = f"参数错误：{loc} {msg}" if loc else f"参数错误：{msg}"
        return JSONResponse(status_code=400, content=error_payload(400, message))

    @app.exception_handler(IntegrityError)
    async def integrity_error_handler(request: Request, exc: IntegrityError):
        errno, raw = _mysql_err(exc)
        mapped = _db_error_message(errno, raw)
        if mapped is None:
            logger.warning("IntegrityError: %s", exc)
            mapped = (400, "数据不满足完整性约束")
        status, message = mapped
        return JSONResponse(status_code=status, content=error_payload(status, message))

    @app.exception_handler(OperationalError)
    async def operational_error_handler(request: Request, exc: OperationalError):
        errno, raw = _mysql_err(exc)
        mapped = _db_error_message(errno, raw)
        if mapped is not None:
            status, message = mapped
            return JSONResponse(status_code=status, content=error_payload(status, message))
        logger.exception("OperationalError: %s", exc)
        return JSONResponse(status_code=500, content=error_payload(500, "数据库操作失败，请稍后重试"))

    @app.exception_handler(DataError)
    async def data_error_handler(request: Request, exc: DataError):
        errno, raw = _mysql_err(exc)
        mapped = _db_error_message(errno, raw)
        if mapped is not None:
            status, message = mapped
            return JSONResponse(status_code=status, content=error_payload(status, message))
        logger.warning("DataError: %s", exc)
        return JSONResponse(status_code=400, content=error_payload(400, "数据格式不正确"))

    @app.exception_handler(SQLAlchemyError)
    async def sqlalchemy_error_handler(request: Request, exc: SQLAlchemyError):
        logger.exception("SQLAlchemyError: %s", exc)
        return JSONResponse(status_code=500, content=error_payload(500, "数据库操作失败，请稍后重试"))
