"""PostgreSQL engine, request-scoped sessions and safe SQL helpers."""

from collections.abc import Generator, Mapping
from typing import Any

from fastapi import Request
from sqlalchemy import URL, Engine, create_engine, text
from sqlalchemy.engine import Result, make_url
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.sql.elements import TextClause

from app.core.config import Settings


# Chuẩn hóa URL database để luôn dùng driver psycopg 3.
def build_database_url(config: Settings) -> URL:
    """Return a SQLAlchemy URL using the psycopg 3 driver."""
    url = make_url(config.database_url.get_secret_value())
    if url.drivername == "postgresql":
        url = url.set(drivername="postgresql+psycopg")
    return url


# Tạo SQLAlchemy Engine với cấu hình pool lấy từ Settings.
def build_engine(config: Settings) -> Engine:
    """Create the shared SQLAlchemy engine without connecting eagerly."""
    return create_engine(
        build_database_url(config),
        pool_pre_ping=True,
        pool_size=config.database_pool_size,
        max_overflow=config.database_max_overflow,
    )


# Tạo factory dùng chung để mở một Session độc lập cho mỗi request.
def build_session_factory(database_engine: Engine) -> sessionmaker[Session]:
    """Create a reusable factory that opens an independent Session per request."""
    return sessionmaker(
        bind=database_engine,
        autoflush=False,
        expire_on_commit=False,
        class_=Session,
    )


# Mở một Session từ factory và luôn đóng khi dependency kết thúc.
def get_db_from_factory(
    session_factory: sessionmaker[Session],
) -> Generator[Session]:
    """Yield one Session and always close it without owning transactions."""
    db = session_factory()
    try:
        yield db
    finally:
        db.close()


# Cung cấp Session gắn với ứng dụng FastAPI hiện tại.
def get_db(request: Request) -> Generator[Session]:
    """FastAPI dependency that obtains the request application's Session factory."""
    session_factory: sessionmaker[Session] = request.app.state.session_factory
    yield from get_db_from_factory(session_factory)


# Thực thi câu SQL có tham số bind và để caller quản lý transaction.
def execute_query(
    db: Session,
    query: str | TextClause,
    params: Mapping[str, Any] | None = None,
) -> Result[Any]:
    """Execute SQL using named bind parameters; transaction ownership stays with caller."""
    statement = text(query) if isinstance(query, str) else query
    return db.execute(statement, dict(params or {}))


# Trả về hàng đầu tiên dưới dạng dictionary hoặc None nếu không có kết quả.
def query_one(
    db: Session,
    query: str | TextClause,
    params: Mapping[str, Any] | None = None,
) -> dict[str, Any] | None:
    """Return the first row as a dictionary, or None when no row matches."""
    row = execute_query(db, query, params).mappings().first()
    return dict(row) if row is not None else None


# Trả về toàn bộ hàng phù hợp dưới dạng danh sách dictionary.
def query_many(
    db: Session,
    query: str | TextClause,
    params: Mapping[str, Any] | None = None,
) -> list[dict[str, Any]]:
    """Return all matching rows as dictionaries."""
    return [dict(row) for row in execute_query(db, query, params).mappings().all()]
