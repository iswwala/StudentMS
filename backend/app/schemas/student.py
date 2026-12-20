"""学生（Student）相关的请求与响应数据结构。"""
from pydantic import BaseModel, ConfigDict, Field


class StudentBase(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    student_name: str = Field(..., min_length=1, max_length=50, description="学生姓名")
    age: int | None = Field(None, ge=0, le=150, description="年龄，可为空")
    class_id: str = Field(..., min_length=1, max_length=20, description="所属班级编号")
    dorm_area_override: str | None = Field(
        None, max_length=100, description="特殊学生宿舍区；为空时继承所属系的默认宿舍区"
    )


class StudentCreate(StudentBase):
    """新增学生：除了可修改字段外还需要学号。"""

    student_id: str = Field(..., min_length=1, max_length=20, description="学号")


class StudentUpdate(StudentBase):
    """修改学生：学号为主键不可修改，只传可修改字段。"""


class StudentOut(StudentBase):
    """学生详情 / 列表项。student_count 之类的派生字段不在学生实体上。"""

    model_config = ConfigDict(from_attributes=True)

    student_id: str = Field(..., description="学号")
