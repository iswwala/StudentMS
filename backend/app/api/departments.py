"""系管理接口（/api/departments）。"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.database import get_db
from app.response import success
from app.schemas.common import ApiResponse, PageData
from app.schemas.department import (
    DepartmentCheckItem,
    DepartmentCreate,
    DepartmentOut,
    DepartmentUpdate,
)
from app.services import department_service

router = APIRouter(prefix="/departments", tags=["系管理"])


@router.get("", response_model=ApiResponse[PageData[DepartmentOut]], summary="查询系列表")
def list_departments(
    page: int = Query(1, ge=1, description="页码"),
    page_size: int = Query(10, ge=1, le=1000, description="每页条数（下拉框传 1000 取全部）"),
    keyword: str | None = Query(None, description="按系号或系名模糊查询"),
    db: Session = Depends(get_db),
):
    total, items = department_service.list_departments(db, page, page_size, keyword)
    return success({"total": total, "items": items})


# 固定路径 /check-count 必须定义在 /{dept_id} 之前
@router.post(
    "/check-count",
    response_model=ApiResponse[list[DepartmentCheckItem]],
    summary="系人数核验（调用游标存储过程 sp_CheckDepartmentCount）",
)
def check_department_count(db: Session = Depends(get_db)):
    return success(department_service.check_department_count(db))


@router.get("/{dept_id}", response_model=ApiResponse[DepartmentOut], summary="查询系详情")
def get_department(dept_id: str, db: Session = Depends(get_db)):
    return success(department_service.get_department_or_404(db, dept_id))


@router.post("", response_model=ApiResponse[DepartmentOut], summary="新增系")
def create_department(payload: DepartmentCreate, db: Session = Depends(get_db)):
    return success(department_service.create_department(db, payload))


@router.put("/{dept_id}", response_model=ApiResponse[DepartmentOut], summary="修改系")
def update_department(dept_id: str, payload: DepartmentUpdate, db: Session = Depends(get_db)):
    return success(department_service.update_department(db, dept_id, payload))


@router.delete("/{dept_id}", response_model=ApiResponse, summary="删除系")
def delete_department(dept_id: str, db: Session = Depends(get_db)):
    department_service.delete_department(db, dept_id)
    return success()
