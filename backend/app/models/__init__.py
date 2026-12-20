"""ORM 模型：与数据库五张基本表一一对应。

说明：
- 本文件只负责把数据表“映射”为 Python 类，不负责建表；
- 建表由 database/02_create_tables.sql 完成，字段名、类型、外键必须与该脚本保持一致，
  不能只改模型不改数据库脚本；
- Python 属性用小写下划线，mapped_column 第一个参数给出数据库中的真实列名（PascalCase）。
"""
from sqlalchemy import ForeignKey, Integer, String, text
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


class Department(Base):
    """系信息表。student_count 由触发器 / 存储过程维护，不在业务代码里直接加减。"""

    __tablename__ = "Department"

    dept_id: Mapped[str] = mapped_column("DeptID", String(20), primary_key=True)
    dept_name: Mapped[str] = mapped_column("DeptName", String(100), nullable=False)
    office_location: Mapped[str | None] = mapped_column("OfficeLocation", String(200), nullable=True)
    student_count: Mapped[int] = mapped_column(
        "StudentCount", Integer, nullable=False, default=0, server_default=text("0")
    )
    dorm_area: Mapped[str] = mapped_column("DormArea", String(100), nullable=False)


class Class(Base):
    """班级信息表。student_count 由触发器维护。"""

    __tablename__ = "Class"

    class_id: Mapped[str] = mapped_column("ClassID", String(20), primary_key=True)
    major_name: Mapped[str] = mapped_column("MajorName", String(100), nullable=False)
    enrollment_year: Mapped[int] = mapped_column("EnrollmentYear", Integer, nullable=False)
    dept_id: Mapped[str] = mapped_column(
        "DeptID", String(20), ForeignKey("Department.DeptID"), nullable=False
    )
    student_count: Mapped[int] = mapped_column(
        "StudentCount", Integer, nullable=False, default=0, server_default=text("0")
    )


class Student(Base):
    """学生信息表。"""

    __tablename__ = "Student"

    student_id: Mapped[str] = mapped_column("StudentID", String(20), primary_key=True)
    student_name: Mapped[str] = mapped_column("StudentName", String(50), nullable=False)
    age: Mapped[int | None] = mapped_column("Age", Integer, nullable=True)
    class_id: Mapped[str] = mapped_column(
        "ClassID", String(20), ForeignKey("Class.ClassID"), nullable=False
    )
    dorm_area_override: Mapped[str | None] = mapped_column(
        "DormAreaOverride", String(100), nullable=True
    )


class Club(Base):
    """学会信息表。"""

    __tablename__ = "Club"

    club_id: Mapped[str] = mapped_column("ClubID", String(20), primary_key=True)
    club_name: Mapped[str] = mapped_column("ClubName", String(100), nullable=False)
    establish_year: Mapped[int | None] = mapped_column("EstablishYear", Integer, nullable=True)
    location: Mapped[str | None] = mapped_column("Location", String(200), nullable=True)


class StudentClub(Base):
    """学生-学会关联表（多对多联系，含入会年份 JoinYear）。"""

    __tablename__ = "Student_Club"

    student_id: Mapped[str] = mapped_column(
        "StudentID", String(20), ForeignKey("Student.StudentID"), primary_key=True
    )
    club_id: Mapped[str] = mapped_column(
        "ClubID", String(20), ForeignKey("Club.ClubID"), primary_key=True
    )
    join_year: Mapped[int] = mapped_column("JoinYear", Integer, nullable=False)
