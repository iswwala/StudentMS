"""通用响应与分页数据结构。"""
from typing import Generic, TypeVar

from pydantic import BaseModel

T = TypeVar("T")


class ApiResponse(BaseModel, Generic[T]):
    """统一响应格式：{code, message, data}。"""

    code: int = 200
    message: str = "success"
    data: T | None = None


class PageData(BaseModel, Generic[T]):
    """分页列表数据结构：{total, items}。"""

    total: int
    items: list[T]
