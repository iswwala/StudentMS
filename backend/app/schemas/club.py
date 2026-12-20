"""学会（Club）相关的请求与响应数据结构。"""
from pydantic import BaseModel, ConfigDict, Field


class ClubBase(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    club_name: str = Field(..., min_length=1, max_length=100, description="学会名称")
    establish_year: int | None = Field(None, description="成立年份，可为空")
    location: str | None = Field(None, max_length=200, description="学会地点，可为空")


class ClubCreate(ClubBase):
    """新增学会：还需要学会编号。"""

    club_id: str = Field(..., min_length=1, max_length=20, description="学会编号")


class ClubUpdate(ClubBase):
    """修改学会：学会编号为主键不可修改。"""


class ClubOut(ClubBase):
    model_config = ConfigDict(from_attributes=True)

    club_id: str = Field(..., description="学会编号")


class ClubStatistic(BaseModel):
    """学会人数统计（来自视图 v_ClubStudentCount 的一行）。"""

    club_id: str = Field(..., description="学会编号")
    club_name: str = Field(..., description="学会名称")
    student_count: int = Field(..., description="学会学生人数（没有学生的学会为 0）")
