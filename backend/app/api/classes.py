"""班级管理接口（/api/classes）。"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.engine import Connection
from sqlalchemy.orm import Session

from app.database import get_db
from app.procedure_db import get_procedure_connection
from app.response import success
from app.schemas.class_info import (
    ChangeClassRequest,
    ChangeClassResult,
    ClassCreate,
    ClassOut,
    ClassUpdate,
)
from app.schemas.common import ApiResponse, PageData
from app.services import class_service

router = APIRouter(prefix="/classes", tags=["班级管理"])


@router.get("", response_model=ApiResponse[PageData[ClassOut]], summary="查询班级列表")
def list_classes(
    page: int = Query(1, ge=1, description="页码"),
    page_size: int = Query(10, ge=1, le=1000, description="每页条数（下拉框传 1000 取全部）"),
    keyword: str | None = Query(None, description="按班号或专业名称模糊查询"),
    dept_id: str | None = Query(None, description="按所属系编号筛选"),
    db: Session = Depends(get_db),
):
    total, items = class_service.list_classes(db, page, page_size, keyword, dept_id)
    return success({"total": total, "items": items})


# 固定路径 /change-id 必须定义在 /{class_id} 之前
@router.post(
    "/change-id",
    response_model=ApiResponse[ChangeClassResult],
    summary="修改班号（调用存储过程 sp_ChangeClassID）",
)
def change_class_id(
    payload: ChangeClassRequest,
    conn: Connection = Depends(get_procedure_connection),
):
    return success(
        {"student_count": class_service.change_class_id(conn, payload.old_class_id, payload.new_class_id)}
    )


@router.get("/{class_id}", response_model=ApiResponse[ClassOut], summary="查询班级详情")
def get_class(class_id: str, db: Session = Depends(get_db)):
    return success(class_service.get_class_or_404(db, class_id))


@router.post("", response_model=ApiResponse[ClassOut], summary="新增班级")
def create_class(payload: ClassCreate, db: Session = Depends(get_db)):
    return success(class_service.create_class(db, payload))


@router.put("/{class_id}", response_model=ApiResponse[ClassOut], summary="修改班级")
def update_class(class_id: str, payload: ClassUpdate, db: Session = Depends(get_db)):
    return success(class_service.update_class(db, class_id, payload))


@router.delete("/{class_id}", response_model=ApiResponse, summary="删除班级")
def delete_class(class_id: str, db: Session = Depends(get_db)):
    class_service.delete_class(db, class_id)
    return success()
