import os

from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker, declarative_base

# Адрес БД берём из переменной окружения DATABASE_URL.
# Значение по умолчанию — локальный адрес, чтобы на твоей машине всё работало как раньше.
# В CI и на сервере значение подставится снаружи через -e DATABASE_URL=...
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql+psycopg://kubsu:kubsu@127.0.0.1:5432/kubsu",
)

# echo=True заваливает логи SQL-запросами. В проде это не нужно — по умолчанию выключено.
DB_ECHO = os.getenv("DB_ECHO", "false").lower() == "true"

engine = create_async_engine(DATABASE_URL, echo=DB_ECHO)
AsyncSessionLocal = sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)
Base = declarative_base()


async def init_db():
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)


async def get_db() -> AsyncSession:
    async with AsyncSessionLocal() as session:
        yield session
