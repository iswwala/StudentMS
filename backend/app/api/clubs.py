"""学会管理接口（/api/clubs）。"""
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.database import get_db
from app.response import success
from app.schemas.club import ClubCreate, ClubOut, ClubStatistic, ClubUpdate
from app.schemas.common import ApiResponse, PageData
from app.services import club_service

router = APIRouter(prefix="/clubs", tags=["学会管理"])


@router.get("", response_model=ApiResponse[PageData[ClubOut]], summary="查询学会列表")
def list_clubs(
    page: int = Query(1, ge=1, description="页码"),
    page_size: int = Query(10, ge=1, le=1000, description="每页条数（下拉框传 1000 取全部）"),
    keyword: str | None = Query(None, description="按学会号或学会名模糊查询"),
    db: Session = Depends(get_db),
):
    total, items = club_service.list_clubs(db, page, page_size, keyword)
    return success({"total": total, "items": items})


# 固定路径 /statistics 必须定义在 /{club_id} 之前，否则 statistics 会被当成 club_id
@router.get(
    "/statistics",
    response_model=ApiResponse[list[ClubStatistic]],
    summary="学会人数统计（读取视图 v_ClubStudentCount）",
)
def get_club_statistics(db: Session = Depends(get_db)):
    return success(club_service.get_club_statistics(db))


@router.get("/{club_id}", response_model=ApiResponse[ClubOut], summary="查询学会详情")
def get_club(club_id: str, db: Session = Depends(get_db)):
    return success(club_service.get_club_or_404(db, club_id))


@router.post("", response_model=ApiResponse[ClubOut], summary="新增学会")
def create_club(payload: ClubCreate, db: Session = Depends(get_db)):
    return success(club_service.create_club(db, payload))


@router.put("/{club_id}", response_model=ApiResponse[ClubOut], summary="修改学会")
def update_club(club_id: str, payload: ClubUpdate, db: Session = Depends(get_db)):
    return success(club_service.update_club(db, club_id, payload))


@router.delete("/{club_id}", response_model=ApiResponse, summary="删除学会")
def delete_club(club_id: str, db: Session = Depends(get_db)):
    club_service.delete_club(db, club_id)
    return success()
