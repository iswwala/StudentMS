"""班级模块业务逻辑（数据库访问层）。"""
from fastapi import HTTPException
from sqlalchemy import func, or_, select, text
from sqlalchemy.orm import Session

from app.models import Class, Department, Student
from app.schemas.class_info import ClassCreate, ClassUpdate


def list_classes(
    db: Session,
    page: int,
    page_size: int,
    keyword: str | None = None,
    dept_id: str | None = None,
) -> tuple[int, list[Class]]:
    stmt = select(Class)
    if keyword:
        like = f"%{keyword}%"
        stmt = stmt.where(or_(Class.class_id.like(like), Class.major_name.like(like)))
    if dept_id:
        stmt = stmt.where(Class.dept_id == dept_id)

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    items = db.scalars(
        stmt.order_by(Class.class_id).offset((page - 1) * page_size).limit(page_size)
    ).all()
    return total, list(items)


def get_class_or_404(db: Session, class_id: str) -> Class:
    clazz = db.get(Class, class_id)
    if clazz is None:
        raise HTTPException(status_code=404, detail="班级不存在")
    return clazz


def _count_students_in_class(db: Session, class_id: str) -> int:
    return db.scalar(select(func.count()).select_from(Student).where(Student.class_id == class_id)) or 0


def _ensure_class_unique(
    db: Session,
    dept_id: str,
    major_name: str,
    enrollment_year: int,
    exclude_class_id: str | None = None,
) -> None:
    """检查唯一约束 uk_class_dept_major_year：(DeptID, MajorName, EnrollmentYear) 不能重复。"""
    stmt = select(Class.class_id).where(
        Class.dept_id == dept_id,
        Class.major_name == major_name,
        Class.enrollment_year == enrollment_year,
    )
    if exclude_class_id is not None:
        stmt = stmt.where(Class.class_id != exclude_class_id)
    if db.scalars(stmt.limit(1)).first() is not None:
        raise HTTPException(status_code=400, detail="该系下相同专业和入学年份的班级已存在")


def create_class(db: Session, payload: ClassCreate) -> Class:
    if db.get(Class, payload.class_id) is not None:
        raise HTTPException(status_code=400, detail="班号已存在")
    if db.get(Department, payload.dept_id) is None:
        raise HTTPException(status_code=400, detail="所属系不存在")
    _ensure_class_unique(db, payload.dept_id, payload.major_name, payload.enrollment_year)

    clazz = Class(
        class_id=payload.class_id,
        major_name=payload.major_name,
        enrollment_year=payload.enrollment_year,
        dept_id=payload.dept_id,
        student_count=0,
    )
    db.add(clazz)
    db.commit()
    db.refresh(clazz)
    return clazz


def update_class(db: Session, class_id: str, payload: ClassUpdate) -> Class:
    clazz = get_class_or_404(db, class_id)
    if payload.dept_id != clazz.dept_id:
        if db.get(Department, payload.dept_id) is None:
            raise HTTPException(status_code=400, detail="所属系不存在")
        # 触发器只在 Student 表上维护人数：班里有学生时直接换系会让两个系的人数失真，因此禁止
        if _count_students_in_class(db, class_id) > 0:
            raise HTTPException(status_code=400, detail="该班级还有学生，不能修改所属系")
    _ensure_class_unique(
        db, payload.dept_id, payload.major_name, payload.enrollment_year, exclude_class_id=class_id
    )

    clazz.major_name = payload.major_name
    clazz.enrollment_year = payload.enrollment_year
    clazz.dept_id = payload.dept_id
    db.commit()
    db.refresh(clazz)
    return clazz


def delete_class(db: Session, class_id: str) -> None:
    clazz = get_class_or_404(db, class_id)
    if _count_students_in_class(db, class_id) > 0:
        raise HTTPException(status_code=400, detail="该班还有学生，不能删除")
    db.delete(clazz)
    db.commit()


def change_class_id(db: Session, old_class_id: str, new_class_id: str) -> dict:
    """调用存储过程 sp_ChangeClassID：修改班号并返回该班人数。

    旧班号不存在、新班号已存在等业务错误由存储过程 SIGNAL 抛出，
    由全局异常处理器把 MySQL 错误码 1644 转成 HTTP 400 并返回原始中文 message。
    """
    row = db.execute(
        text("CALL sp_ChangeClassID(:old_class_id, :new_class_id)"),
        {"old_class_id": old_class_id, "new_class_id": new_class_id},
    ).first()
    db.commit()
    return {"student_count": int(row[0]) if row is not None else 0}
