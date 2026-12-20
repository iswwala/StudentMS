"""FastAPI 应用入口。

启动方式（在 backend/ 目录、虚拟环境激活状态下）：
    uvicorn app.main:app --reload
接口文档：http://127.0.0.1:8000/docs
"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api import classes, clubs, departments, students
from app.exceptions import register_exception_handlers
from app.response import success

app = FastAPI(
    title="Student Management System API",
    description="数据库课程设计——学生管理系统后端（FastAPI + SQLAlchemy + MySQL）",
    version="1.0.0",
)

# 允许前端（Vite 开发服务器）跨域访问。
# 端口被占用时 Vite 会自动 +1，因此 5173 / 5174 都放行。
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "http://127.0.0.1:5173",
        "http://localhost:5174",
        "http://127.0.0.1:5174",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 统一异常处理：所有错误都返回 {code, message, data: null}
register_exception_handlers(app)

# 所有业务接口统一挂在 /api 前缀下
app.include_router(students.router, prefix="/api")
app.include_router(classes.router, prefix="/api")
app.include_router(departments.router, prefix="/api")
app.include_router(clubs.router, prefix="/api")


@app.get("/api/health", tags=["系统"], summary="健康检查")
def health():
    """前端启动时可用它确认后端是否已启动。"""
    return success({"status": "ok"})
