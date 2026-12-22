"""B 接口测试环境：强制使用独立测试库，复用 C 的公共 engine / app。"""
import os
import sys
from pathlib import Path

import pytest
from dotenv import load_dotenv

REPO_ROOT = Path(__file__).resolve().parents[2]
ENV_FILE = REPO_ROOT / ".env"
EXPECTED_DB = "studentms_b_test_20261220"

if not ENV_FILE.exists():
    raise RuntimeError("缺少仓库根目录 .env（测试库连接配置，Git 忽略）")

# 必须在导入 app.database 之前把测试库配置放进环境变量。
load_dotenv(ENV_FILE, override=True)

if os.getenv("DB_NAME") != EXPECTED_DB:
    raise RuntimeError(f"拒绝在非独立测试库运行：DB_NAME={os.getenv('DB_NAME')!r}")
if os.getenv("DB_USER") != "b_test":
    raise RuntimeError(f"拒绝使用非专用测试账号运行：DB_USER={os.getenv('DB_USER')!r}")

sys.path.insert(0, str(REPO_ROOT / "backend"))

from fastapi.testclient import TestClient  # noqa: E402
from sqlalchemy import text  # noqa: E402

from app.database import engine  # noqa: E402
from app.main import app  # noqa: E402

TEST_TRIGGERS = ("trg_Test_ApiFail", "trg_Test_ApiDeadlock")


def autocommit_connection():
    return engine.connect().execution_options(isolation_level="AUTOCOMMIT")


@pytest.fixture(scope="session", autouse=True)
def db_guard():
    """确认测试库、账号、触发器、过程、视图和外键迁移状态。"""
    with engine.connect() as conn:
        assert conn.execute(text("SELECT DATABASE()")).scalar_one() == EXPECTED_DB
        current_user = conn.execute(text("SELECT CURRENT_USER()")).scalar_one()
        assert current_user.startswith("b_test@"), current_user

        rules = conn.execute(
            text(
                "SELECT UPDATE_RULE, DELETE_RULE "
                "FROM information_schema.REFERENTIAL_CONSTRAINTS "
                "WHERE CONSTRAINT_SCHEMA=DATABASE() AND TABLE_NAME='Student' "
                "AND REFERENCED_TABLE_NAME='Class'"
            )
        ).one()
        assert tuple(rules) == ("CASCADE", "RESTRICT")

        triggers = conn.execute(
            text(
                "SELECT COUNT(*) FROM information_schema.TRIGGERS "
                "WHERE TRIGGER_SCHEMA=DATABASE() AND TRIGGER_NAME IN "
                "('trg_Student_Insert','trg_Student_Delete','trg_Student_Update')"
            )
        ).scalar_one()
        assert triggers == 3

        procedures = conn.execute(
            text(
                "SELECT COUNT(*) FROM information_schema.ROUTINES "
                "WHERE ROUTINE_SCHEMA=DATABASE() AND ROUTINE_NAME='sp_ChangeClassID' "
                "AND ROUTINE_TYPE='PROCEDURE'"
            )
        ).scalar_one()
        assert procedures == 1

        views = conn.execute(
            text(
                "SELECT COUNT(*) FROM information_schema.TABLES "
                "WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='v_ClubStudentCount'"
            )
        ).scalar_one()
        assert views == 1
    yield


@pytest.fixture(autouse=True)
def reset_db():
    """每个接口测试前重置测试库；测试后清理临时触发器和测试数据。"""
    with autocommit_connection() as conn:
        conn.execute(text("CALL sp_b_test_reset_fixture()"))
    yield
    with autocommit_connection() as conn:
        for trigger in TEST_TRIGGERS:
            conn.execute(text(f"DROP TRIGGER IF EXISTS {trigger}"))
        conn.execute(text("CALL sp_b_test_reset_fixture()"))


@pytest.fixture
def db_conn():
    with autocommit_connection() as conn:
        yield conn


@pytest.fixture
def client():
    with TestClient(app) as test_client:
        yield test_client
