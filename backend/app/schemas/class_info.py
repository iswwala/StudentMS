"""班级（数据库表名 Class）相关的请求与响应数据结构。"""
from pydantic import BaseModel, ConfigDict, Field


class ClassBase(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    major_name: str = Field(..., min_length=1, max_length=100, description="专业名称")
    enrollment_year: int = Field(..., description="入学年份，例如 2024")
    dept_id: str = Field(..., min_length=1, max_length=20, description="所属系编号")


class ClassCreate(ClassBase):
    """新增班级：还需要班号。"""

    class_id: str = Field(..., min_length=1, max_length=20, description="班级编号")


class ClassUpdate(ClassBase):
    """修改班级：班号为主键不可修改；student_count 由数据库维护，不接收客户端传值。"""


class ClassOut(ClassBase):
    model_config = ConfigDict(from_attributes=True)

    class_id: str = Field(..., description="班级编号")
    student_count: int = Field(..., description="班级学生人数（由触发器自动维护）")


class ChangeClassRequest(BaseModel):
    """班号修改请求体。"""

    model_config = ConfigDict(str_strip_whitespace=True)

    old_class_id: str = Field(..., min_length=1, max_length=20, description="旧班号")
    new_class_id: str = Field(..., min_length=1, max_length=20, description="新班号")


class ChangeClassResult(BaseModel):
    """班号修改返回结果。"""

    student_count: int = Field(..., description="修改后该班学生人数")
