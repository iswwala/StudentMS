"""学生管理接口（/api/students）。"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.database import get_db
from app.response import success
from app.schemas.common import ApiResponse, PageData
from app.schemas.student import StudentCreate, StudentOut, StudentUpdate
from app.services import student_service

router = APIRouter(prefix="/students", tags=["学生管理"])


@router.get("", response_model=ApiResponse[PageData[StudentOut]], summary="查询学生列表")
def list_students(
    page: int = Query(1, ge=1, description="页码"),
    page_size: int = Query(10, ge=1, le=1000, description="每页条数（下拉框传 1000 取全部）"),
    keyword: str | None = Query(None, description="按学号或姓名模糊查询"),
    class_id: str | None = Query(None, description="按班级编号筛选"),
    db: Session = Depends(get_db),
):
    total, items = student_service.list_students(db, page, page_size, keyword, class_id)
    return success({"total": total, "items": items})


@router.get("/{student_id}", response_model=ApiResponse[StudentOut], summary="查询学生详情")
def get_student(student_id: str, db: Session = Depends(get_db)):
    return success(student_service.get_student_or_404(db, student_id))


@router.post("", response_model=ApiResponse[StudentOut], summary="新增学生")
def create_student(payload: StudentCreate, db: Session = Depends(get_db)):
    return success(student_service.create_student(db, payload))


@router.put("/{student_id}", response_model=ApiResponse[StudentOut], summary="修改学生（修改班级即转班）")
def update_student(student_id: str, payload: StudentUpdate, db: Session = Depends(get_db)):
    return success(student_service.update_student(db, student_id, payload))


@router.delete("/{student_id}", response_model=ApiResponse, summary="删除学生")
def delete_student(student_id: str, db: Session = Depends(get_db)):
    student_service.delete_student(db, student_id)
    return success()
