"""统一响应格式 {code, message, data} 的辅助函数。"""
from typing import Any


def success(data: Any = None, message: str = "success") -> dict:
    """成功响应体。"""
    return {"code": 200, "message": message, "data": data}


def error_payload(code: int, message: str) -> dict:
    """失败响应体（在全局异常处理器中使用）。"""
    return {"code": code, "message": message, "data": None}
