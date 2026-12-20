"""学会模块业务逻辑（数据库访问层）。"""
from fastapi import HTTPException
from sqlalchemy import delete, func, or_, select, text
from sqlalchemy.orm import Session

from app.models import Club, StudentClub
from app.schemas.club import ClubCreate, ClubUpdate


def list_clubs(
    db: Session,
    page: int,
    page_size: int,
    keyword: str | None = None,
) -> tuple[int, list[Club]]:
    stmt = select(Club)
    if keyword:
        like = f"%{keyword}%"
        stmt = stmt.where(or_(Club.club_id.like(like), Club.club_name.like(like)))

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    items = db.scalars(
        stmt.order_by(Club.club_id).offset((page - 1) * page_size).limit(page_size)
    ).all()
    return total, list(items)


def get_club_or_404(db: Session, club_id: str) -> Club:
    club = db.get(Club, club_id)
    if club is None:
        raise HTTPException(status_code=404, detail="学会不存在")
    return club


def create_club(db: Session, payload: ClubCreate) -> Club:
    if db.get(Club, payload.club_id) is not None:
        raise HTTPException(status_code=400, detail="学会编号已存在")
    club = Club(
        club_id=payload.club_id,
        club_name=payload.club_name,
        establish_year=payload.establish_year,
        location=payload.location,
    )
    db.add(club)
    db.commit()
    db.refresh(club)
    return club


def update_club(db: Session, club_id: str, payload: ClubUpdate) -> Club:
    club = get_club_or_404(db, club_id)
    club.club_name = payload.club_name
    club.establish_year = payload.establish_year
    club.location = payload.location
    db.commit()
    db.refresh(club)
    return club


def delete_club(db: Session, club_id: str) -> None:
    club = get_club_or_404(db, club_id)
    # Student_Club 对 Club 有外键约束且未设置级联删除：先删入会记录，再删学会
    db.execute(delete(StudentClub).where(StudentClub.club_id == club_id))
    db.delete(club)
    db.commit()


def get_club_statistics(db: Session) -> list[dict]:
    """读取视图 v_ClubStudentCount（LEFT JOIN 保证没有学生的学会也会显示，人数为 0）。"""
    rows = db.execute(
        text(
            "SELECT ClubID AS club_id, ClubName AS club_name, StudentCount AS student_count "
            "FROM v_ClubStudentCount ORDER BY ClubID"
        )
    ).mappings().all()
    return [dict(row) for row in rows]
