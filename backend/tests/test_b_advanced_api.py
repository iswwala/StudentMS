"""B 成员两个接口的接口测试（真实 FastAPI 路由/服务 + 真实 MySQL 测试库）。

接口：
  GET  /api/clubs/statistics
  POST /api/classes/change-id
"""
import logging

import pytest
from fastapi import HTTPException
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

from app.database import DATABASE_URL
from app.procedure_db import procedure_connection
from app.services import class_service

CHANGE_URL = "/api/classes/change-id"
STATS_URL = "/api/clubs/statistics"


def _state(conn):
    return conn.execute(
        text(
            "SELECT "
            "(SELECT COUNT(*) FROM Class WHERE ClassID='C01'), "
            "(SELECT COUNT(*) FROM Class WHERE ClassID='C02'), "
            "(SELECT COUNT(*) FROM Class WHERE ClassID='C04'), "
            "(SELECT COUNT(*) FROM Student WHERE ClassID='C01'), "
            "(SELECT StudentCount FROM Department WHERE DeptID='D01')"
        )
    ).one()


def _assert_error(response, status, message_contains=None):
    assert response.status_code == status
    body = response.json()
    assert body["code"] == status
    assert body["data"] is None
    if message_contains is not None:
        assert message_contains in body["message"]
    body_text = response.text
    assert "SELECT " not in body_text
    assert "password" not in body_text.lower()
    assert "127.0.0.1" not in body_text


# ---------------------------------------------------------------------------
# GET /api/clubs/statistics
# ---------------------------------------------------------------------------


def test_statistics_normal_and_empty_club(client):
    response = client.get(STATS_URL)
    assert response.status_code == 200
    body = response.json()
    assert body["code"] == 200 and body["message"] == "success"
    items = body["data"]
    assert [row["club_id"] for row in items] == ["K01", "K02", "K03"]
    assert [row["student_count"] for row in items] == [2, 1, 0]
    assert all(isinstance(row["student_count"], int) for row in items)
    assert all(set(row) == {"club_id", "club_name", "student_count"} for row in items)
    assert items[2]["club_name"]  # K03 空学会仍保留名称


def test_statistics_no_clubs(client, db_conn):
    db_conn.execute(text("DELETE FROM Student_Club"))
    db_conn.execute(text("DELETE FROM Club"))
    response = client.get(STATS_URL)
    assert response.status_code == 200
    assert response.json() == {"code": 200, "message": "success", "data": []}


def test_statistics_database_error(client, db_conn):
    # 只重命名测试库中的视图，制造真实数据库错误；结束时恢复。
    db_conn.execute(text("RENAME TABLE v_ClubStudentCount TO v_ClubStudentCount_bak"))
    try:
        response = client.get(STATS_URL)
        _assert_error(response, 500, "数据库操作失败")
        assert "v_ClubStudentCount" not in response.text
    finally:
        db_conn.execute(text("RENAME TABLE v_ClubStudentCount_bak TO v_ClubStudentCount"))
    assert client.get(STATS_URL).status_code == 200


def test_statistics_static_route_not_captured(client):
    # /statistics 若被 /{club_id} 抢占，会走 get_club_or_404 而返回 404。
    response = client.get(STATS_URL)
    assert response.status_code == 200
    assert isinstance(response.json()["data"], list)


# ---------------------------------------------------------------------------
# POST /api/classes/change-id：正常与业务错误
# ---------------------------------------------------------------------------


def test_change_nonempty_class(client, db_conn):
    response = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01R"})
    assert response.status_code == 200
    assert response.json() == {
        "code": 200,
        "message": "success",
        "data": {"student_count": 2},
    }
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01'")).scalar_one() == 0
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01R'")).scalar_one() == 1
    assert db_conn.execute(text("SELECT COUNT(*) FROM Student WHERE ClassID='C01R'")).scalar_one() == 2
    assert db_conn.execute(text("SELECT StudentCount FROM Department WHERE DeptID='D01'")).scalar_one() == 3
    assert db_conn.execute(text("SELECT StudentCount FROM v_ClubStudentCount WHERE ClubID='K01'")).scalar_one() == 2
    # 改号后继续查询其他接口，验证请求连接已归还/可继续使用。
    assert client.get(STATS_URL).status_code == 200


def test_change_empty_class(client, db_conn):
    response = client.post(CHANGE_URL, json={"old_class_id": "C04", "new_class_id": "C04R"})
    assert response.status_code == 200
    assert response.json()["data"] == {"student_count": 0}
    assert db_conn.execute(text("SELECT StudentCount FROM Class WHERE ClassID='C04R'")).scalar_one() == 0


def test_change_old_missing(client, db_conn):
    response = client.post(CHANGE_URL, json={"old_class_id": "CNOPE", "new_class_id": "C99"})
    _assert_error(response, 404, "班级不存在")
    assert _state(db_conn)[0] == 1


def test_change_new_conflict(client, db_conn):
    response = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C02"})
    _assert_error(response, 409, "新班号已存在")
    state = _state(db_conn)
    assert state[0] == 1 and state[1] == 1 and state[3] == 2


def test_change_same_and_case_equivalent(client, db_conn):
    for new_id in ("C01", "c01"):
        response = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": new_id})
        _assert_error(response, 400, "新旧班号不能相同")
    assert _state(db_conn)[0] == 1


def test_change_duplicate_requests(client, db_conn):
    first = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01R"})
    assert first.status_code == 200
    second = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01R"})
    _assert_error(second, 404, "班级不存在")
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01R'")).scalar_one() == 1
    assert db_conn.execute(text("SELECT COUNT(*) FROM Student WHERE ClassID='C01R'")).scalar_one() == 2


def test_change_case_and_leading_trailing_spaces(client, db_conn):
    # 请求层 strip，数据库过程再 TRIM；C01 与 c01 在 utf8mb4_0900_ai_ci 下相同。
    response = client.post(
        CHANGE_URL,
        json={"old_class_id": " c01 ", "new_class_id": " C01R "},
    )
    assert response.status_code == 200
    assert response.json()["data"] == {"student_count": 2}
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01R'")).scalar_one() == 1


def test_consecutive_different_requests(client, db_conn):
    first = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01R"})
    second = client.post(CHANGE_URL, json={"old_class_id": "C01R", "new_class_id": "C01S"})
    assert first.status_code == 200 and second.status_code == 200
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01S'")).scalar_one() == 1
    assert db_conn.execute(text("SELECT COUNT(*) FROM Student WHERE ClassID='C01S'")).scalar_one() == 2


# ---------------------------------------------------------------------------
# 参数校验：缺字段、错误类型、NULL、空白、超长
# ---------------------------------------------------------------------------


@pytest.mark.parametrize(
    "payload",
    [
        {},
        {"new_class_id": "C99"},
        {"old_class_id": "C01"},
        {"old_class_id": None, "new_class_id": "C99"},
        {"old_class_id": ["C01"], "new_class_id": "C99"},
        {"old_class_id": "   ", "new_class_id": "C99"},
        {"old_class_id": "C01", "new_class_id": "X" * 21},
        {"old_class_id": "C01", "new_class_id": "X" * 65},
    ],
)
def test_change_validation_errors(client, db_conn, payload):
    response = client.post(CHANGE_URL, json=payload)
    _assert_error(response, 400)
    assert response.json()["message"].startswith("参数错误")
    assert _state(db_conn)[0] == 1


def test_change_missing_body(client):
    response = client.post(CHANGE_URL)
    _assert_error(response, 400)


# ---------------------------------------------------------------------------
# 过程失败、回滚、错误映射、OUT 旧值
# ---------------------------------------------------------------------------


def test_procedure_failure_rolls_back_and_does_not_leak(client, db_conn):
    db_conn.execute(
        text(
            "CREATE TRIGGER trg_Test_ApiFail AFTER UPDATE ON Class "
            "FOR EACH ROW SIGNAL SQLSTATE '45000' "
            "SET MESSAGE_TEXT = 'B_TEST_RENAME_FAIL; SELECT password FROM secret'"
        )
    )
    response = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01X"})
    _assert_error(response, 500, "班号修改失败")
    assert "SELECT" not in response.json()["message"]
    assert "secret" not in response.text
    state = _state(db_conn)
    assert state[0] == 1 and state[3] == 2
    assert db_conn.execute(text("SELECT COUNT(*) FROM Class WHERE ClassID='C01X'")).scalar_one() == 0


@pytest.mark.parametrize(
    ("errno", "sqlstate", "signal_message"),
    [(1213, "40001", "B_TEST_DEADLOCK"), (1205, "41000", "B_TEST_LOCK_WAIT")],
)
def test_deadlock_maps_to_conflict_without_auto_retry(
    client, db_conn, caplog, errno, sqlstate, signal_message
):
    caplog.set_level(logging.WARNING, logger="studentms")
    db_conn.execute(
        text(
            "CREATE TRIGGER trg_Test_ApiDeadlock AFTER UPDATE ON Class "
            f"FOR EACH ROW SIGNAL SQLSTATE '{sqlstate}' SET MYSQL_ERRNO = {errno}, "
            f"MESSAGE_TEXT = '{signal_message}'"
        )
    )
    response = client.post(CHANGE_URL, json={"old_class_id": "C01", "new_class_id": "C01R"})
    _assert_error(response, 409, "操作冲突，请刷新后重试")
    assert signal_message not in response.text
    assert _state(db_conn)[0] == 1
    # 只记录一次失败；若实现自动重试，这里会出现多次。
    assert sum(f"errno={errno}" in record.getMessage() for record in caplog.records) == 1


def test_failed_call_does_not_use_old_out_value():
    with procedure_connection() as conn:
        conn.execute(text("SET @b_student_count = 999"))
        with pytest.raises(HTTPException) as excinfo:
            class_service.change_class_id(conn, "CNOPE", "C99")
        assert excinfo.value.status_code == 404
        assert conn.execute(text("SELECT @b_student_count")).scalar_one() is None
        assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 1
        # 失败后同一连接仍可继续查询。
        assert conn.execute(text("SELECT 1")).scalar_one() == 1


def test_direct_service_overlong_values_map_explicitly():
    with procedure_connection() as conn:
        with pytest.raises(HTTPException) as excinfo:
            class_service.change_class_id(conn, "C01", "X" * 21)
        assert excinfo.value.status_code == 400
        assert "长度不能超过20" in excinfo.value.detail

        with pytest.raises(HTTPException) as excinfo:
            class_service.change_class_id(conn, "C01", "X" * 65)
        assert excinfo.value.status_code == 400
        assert "输入内容过长" in excinfo.value.detail
        assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 1


# ---------------------------------------------------------------------------
# CALL 后继续查询、连续调用、结果集关闭、连接归还
# ---------------------------------------------------------------------------


def test_same_connection_continues_after_call():
    with procedure_connection() as conn:
        assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 1
        assert class_service.change_class_id(conn, "C01", "C01R") == 2
        assert conn.execute(text("SELECT COUNT(*) FROM Student WHERE ClassID='C01R'")).scalar_one() == 2
        assert class_service.change_class_id(conn, "C01R", "C01S") == 2
        assert conn.execute(text("SELECT COUNT(*) FROM Student WHERE ClassID='C01S'")).scalar_one() == 2
        assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 1


def test_pool_reuse_resets_transaction_and_isolation():
    # 强制 pool_size=1，保证能验证“同一条物理连接被复用”后的状态恢复；
    # 连接 URL、隔离级别和 procedure_connection 的行为与公共 engine 相同。
    test_engine = create_engine(
        DATABASE_URL,
        pool_pre_ping=True,
        pool_recycle=3600,
        pool_size=1,
        max_overflow=0,
    )
    TestSession = sessionmaker(bind=test_engine, autocommit=False, autoflush=False)
    try:
        with procedure_connection(test_engine) as conn:
            procedure_conn_id = conn.execute(text("SELECT CONNECTION_ID()")).scalar_one()
            assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 1
            assert conn.execute(text("SELECT @@transaction_isolation")).scalar_one() == "REPEATABLE-READ"

        # 同一测试库 engine 的连接池应复用刚才归还的连接；默认隔离级别/事务模式必须恢复。
        with test_engine.connect() as conn:
            normal_conn_id = conn.execute(text("SELECT CONNECTION_ID()")).scalar_one()
            assert normal_conn_id == procedure_conn_id
            assert conn.execute(text("SELECT @@autocommit")).scalar_one() == 0
            assert conn.execute(text("SELECT @@transaction_isolation")).scalar_one() == "REPEATABLE-READ"

        # 普通 Session 的显式事务仍可回滚，证明连接没有被遗留为 AUTOCOMMIT。
        with TestSession() as session:
            before = session.execute(
                text("SELECT StudentCount FROM Department WHERE DeptID='D01'")
            ).scalar_one()
            session.execute(
                text("UPDATE Department SET StudentCount = StudentCount + 10 WHERE DeptID='D01'")
            )
            session.rollback()
        with test_engine.connect() as conn:
            after = conn.execute(
                text("SELECT StudentCount FROM Department WHERE DeptID='D01'")
            ).scalar_one()
            assert after == before
    finally:
        test_engine.dispose()
