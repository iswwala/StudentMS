"""系模块业务逻辑（数据库访问层）。"""
from fastapi import HTTPException
from sqlalchemy import func, or_, select, text
from sqlalchemy.orm import Session

from app.models import Class, Department
from app.schemas.department import DepartmentCreate, DepartmentUpdate


def list_departments(
    db: Session,
    page: int,
    page_size: int,
    keyword: str | None = None,
) -> tuple[int, list[Department]]:
    stmt = select(Department)
    if keyword:
        like = f"%{keyword}%"
        stmt = stmt.where(or_(Department.dept_id.like(like), Department.dept_name.like(like)))

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    items = db.scalars(
        stmt.order_by(Department.dept_id).offset((page - 1) * page_size).limit(page_size)
    ).all()
    return total, list(items)


def get_department_or_404(db: Session, dept_id: str) -> Department:
    department = db.get(Department, dept_id)
    if department is None:
        raise HTTPException(status_code=404, detail="系不存在")
    return department


def create_department(db: Session, payload: DepartmentCreate) -> Department:
    if db.get(Department, payload.dept_id) is not None:
        raise HTTPException(status_code=400, detail="系编号已存在")
    department = Department(
        dept_id=payload.dept_id,
        dept_name=payload.dept_name,
        office_location=payload.office_location,
        dorm_area=payload.dorm_area,
        student_count=0,
    )
    db.add(department)
    db.commit()
    db.refresh(department)
    return department


def update_department(db: Session, dept_id: str, payload: DepartmentUpdate) -> Department:
    department = get_department_or_404(db, dept_id)
    # student_count 不在 DepartmentUpdate 中，属于派生字段，不能被客户端修改
    department.dept_name = payload.dept_name
    department.office_location = payload.office_location
    department.dorm_area = payload.dorm_area
    db.commit()
    db.refresh(department)
    return department


def delete_department(db: Session, dept_id: str) -> None:
    department = get_department_or_404(db, dept_id)
    class_count = (
        db.scalar(select(func.count()).select_from(Class).where(Class.dept_id == dept_id)) or 0
    )
    if class_count > 0:
        raise HTTPException(status_code=400, detail="该系下还有班级，不能删除")
    db.delete(department)
    db.commit()


def check_department_count(db: Session) -> list[dict]:
    """调用游标存储过程 sp_CheckDepartmentCount：核验并自动修正系人数，返回被修正的系。"""
    result = db.execute(text("CALL sp_CheckDepartmentCount()"))
    rows = result.mappings().all()
    data = [
        {
            "dept_id": row["dept_id"],
            "dept_name": row["dept_name"],
            "original_count": row["original_count"],
            "actual_count": row["actual_count"],
        }
        for row in rows
    ]
    db.commit()  # 提交存储过程对 Department.StudentCount 的修正
    return data
