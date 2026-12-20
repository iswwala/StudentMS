"""班级模块业务逻辑（数据库访问层）。"""
import logging

from fastapi import HTTPException
from sqlalchemy import func, or_, select, text
from sqlalchemy.engine import Connection
from sqlalchemy.exc import ResourceClosedError, SQLAlchemyError
from sqlalchemy.orm import Session

from app.models import Class, Department, Student
from app.schemas.class_info import ClassCreate, ClassUpdate

logger = logging.getLogger("studentms")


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


def _mysql_error(exc: SQLAlchemyError) -> tuple[int | None, str]:
    """从 SQLAlchemy 包装的 PyMySQL 异常中取 (errno, message)。"""
    orig = getattr(exc, "orig", None)
    args = getattr(orig, "args", None) or ()
    errno = args[0] if len(args) > 0 and isinstance(args[0], int) else None
    message = str(args[1]) if len(args) > 1 else (str(orig) if orig is not None else str(exc))
    return errno, message


def _consume_call_result(result) -> None:
    """消费并关闭 CALL 返回的结果集。

    本过程没有业务 SELECT 结果集，但驱动/存储过程可能产生空结果集；
    显式消费或关闭，避免后续 SELECT @b_student_count 时命令不同步。
    """
    try:
        if result.returns_rows:
            result.fetchall()
    except ResourceClosedError:
        pass
    finally:
        result.close()


def _procedure_http_error(exc: SQLAlchemyError) -> HTTPException:
    """把存储过程/数据库错误映射成明确的 HTTP 错误，不向调用方泄露 SQL。"""
    errno, raw = _mysql_error(exc)

    if errno == 1062:
        return HTTPException(status_code=409, detail="新班号已存在")
    if errno in (1213, 1205):
        # 只提示并发冲突，不自动重试，避免重复提交/重复改号。
        return HTTPException(status_code=409, detail="操作冲突，请刷新后重试")
    if errno == 1406:
        return HTTPException(status_code=400, detail="输入内容过长")
    if errno == 1318:
        # 常见于部署了旧版 2 参数过程，而本接口按 3 参数 OUT 过程调用。
        return HTTPException(status_code=500, detail="班号修改过程版本不匹配，请联系管理员")
    if errno == 1644:
        if "B_OLD_CLASS_NOT_FOUND" in raw:
            return HTTPException(status_code=404, detail="班级不存在")
        if "B_NEW_CLASS_EXISTS" in raw:
            return HTTPException(status_code=409, detail="新班号已存在")
        if "B_SAME_CLASS_ID" in raw:
            return HTTPException(status_code=400, detail="新旧班号不能相同")
        if "B_INVALID_CLASS_ID" in raw:
            return HTTPException(status_code=400, detail="班号不能为空且长度不能超过20")
        if (
            "B_UPDATE_NOT_APPLIED" in raw
            or "B_RENAME_VERIFY_FAILED" in raw
            or "B_RENAME_COUNT_MISMATCH" in raw
        ):
            return HTTPException(status_code=500, detail="班号修改未确认完成，请刷新核对")
        return HTTPException(status_code=500, detail="班号修改失败，请刷新核对")
    return HTTPException(status_code=500, detail="数据库操作失败，请稍后重试")


def change_class_id(conn: Connection, old_class_id: str, new_class_id: str) -> int:
    """调用 sp_ChangeClassID，返回改号后的实际学生人数。

    过程自己负责事务；本函数只使用调用方提供的 AUTOCOMMIT 连接：
    - CALL 前清空会话变量 @b_student_count；
    - 只有 CALL 成功后才在同一连接读取 OUT；
    - 不 commit/rollback，不自动重试。
    """
    try:
        clear_result = conn.execute(text("SET @b_student_count = NULL"))
        clear_result.close()

        call_result = conn.execute(
            text(
                "CALL sp_ChangeClassID("
                ":old_class_id, :new_class_id, @b_student_count)"
            ),
            {"old_class_id": old_class_id, "new_class_id": new_class_id},
        )
        _consume_call_result(call_result)

        count_result = conn.execute(text("SELECT @b_student_count"))
        count = count_result.scalar_one()
        count_result.close()
    except HTTPException:
        raise
    except SQLAlchemyError as exc:
        errno, _ = _mysql_error(exc)
        logger.warning("sp_ChangeClassID failed: errno=%s", errno)
        raise _procedure_http_error(exc) from exc

    if count is None:
        raise HTTPException(status_code=500, detail="班号修改未确认完成，请刷新核对")
    try:
        return int(count)
    except (TypeError, ValueError) as exc:
        raise HTTPException(status_code=500, detail="班号修改未确认完成，请刷新核对") from exc
