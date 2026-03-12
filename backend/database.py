import os
from sqlalchemy import create_engine
from sqlalchemy.orm import declarative_base
from sqlalchemy.orm import sessionmaker

# Get the directory of the current file (orbit/backend/database.py)
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
# The database should be in the orbit/ directory (one level up from backend/)
DB_DIR = os.path.dirname(BASE_DIR)
DB_PATH = os.path.join(DB_DIR, "orbit.db")

SQLALCHEMY_DATABASE_URL = f"sqlite:///{DB_PATH}"

engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    connect_args={"check_same_thread": False},
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
