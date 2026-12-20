"""学生模块业务逻辑（数据库访问层）。"""
from fastapi import HTTPException
from sqlalchemy import delete, func, or_, select
from sqlalchemy.orm import Session

from app.models import Class, Student, StudentClub
from app.schemas.student import StudentCreate, StudentUpdate


def list_students(
    db: Session,
    page: int,
    page_size: int,
    keyword: str | None = None,
    class_id: str | None = None,
) -> tuple[int, list[Student]]:
    """分页查询学生列表，可按学号 / 姓名模糊搜索、按班级筛选。"""
    stmt = select(Student)
    if keyword:
        like = f"%{keyword}%"
        stmt = stmt.where(or_(Student.student_id.like(like), Student.student_name.like(like)))
    if class_id:
        stmt = stmt.where(Student.class_id == class_id)

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    items = db.scalars(
        stmt.order_by(Student.student_id).offset((page - 1) * page_size).limit(page_size)
    ).all()
    return total, list(items)


def get_student_or_404(db: Session, student_id: str) -> Student:
    student = db.get(Student, student_id)
    if student is None:
        raise HTTPException(status_code=404, detail="学生不存在")
    return student


def create_student(db: Session, payload: StudentCreate) -> Student:
    if db.get(Student, payload.student_id) is not None:
        raise HTTPException(status_code=400, detail="学号已存在")
    if db.get(Class, payload.class_id) is None:
        raise HTTPException(status_code=400, detail="所属班级不存在")

    student = Student(
        student_id=payload.student_id,
        student_name=payload.student_name,
        age=payload.age,
        class_id=payload.class_id,
        dorm_area_override=payload.dorm_area_override,
    )
    db.add(student)
    db.commit()  # 提交后 MySQL 触发器 trg_Student_Insert 自动维护班级、系的人数
    db.refresh(student)
    return student


def update_student(db: Session, student_id: str, payload: StudentUpdate) -> Student:
    student = get_student_or_404(db, student_id)
    if payload.class_id != student.class_id and db.get(Class, payload.class_id) is None:
        raise HTTPException(status_code=400, detail="所属班级不存在")

    student.student_name = payload.student_name
    student.age = payload.age
    student.class_id = payload.class_id  # 修改班级即“转班”，由触发器 trg_Student_Update 调整人数
    student.dorm_area_override = payload.dorm_area_override
    db.commit()
    db.refresh(student)
    return student


def delete_student(db: Session, student_id: str) -> None:
    student = get_student_or_404(db, student_id)
    # Student_Club 对 Student 有外键约束且未设置级联删除：先删入会记录，再删学生
    db.execute(delete(StudentClub).where(StudentClub.student_id == student_id))
    db.delete(student)
    db.commit()  # 触发器 trg_Student_Delete 自动扣减班级、系的人数
