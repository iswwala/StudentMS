"""系（Department）相关的请求与响应数据结构。"""
from pydantic import BaseModel, ConfigDict, Field


class DepartmentBase(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    dept_name: str = Field(..., min_length=1, max_length=100, description="系名称")
    office_location: str | None = Field(None, max_length=200, description="系办公室地点，可为空")
    dorm_area: str = Field(..., min_length=1, max_length=100, description="系内学生默认宿舍区")


class DepartmentCreate(DepartmentBase):
    """新增系：还需要系编号。"""

    dept_id: str = Field(..., min_length=1, max_length=20, description="系编号")


class DepartmentUpdate(DepartmentBase):
    """修改系：系编号为主键不可修改；student_count 由数据库维护，不接收客户端传值。"""


class DepartmentOut(DepartmentBase):
    model_config = ConfigDict(from_attributes=True)

    dept_id: str = Field(..., description="系编号")
    student_count: int = Field(..., description="系内学生总人数（由触发器自动维护）")


class DepartmentCheckItem(BaseModel):
    """系人数核验存储过程返回的一条差异记录。"""

    dept_id: str = Field(..., description="系号")
    dept_name: str = Field(..., description="系名")
    original_count: int = Field(..., description="修正前人数")
    actual_count: int = Field(..., description="实际学生人数")
