from datetime import datetime

from sqlalchemy import Boolean
from sqlalchemy import Column
from sqlalchemy import Date
from sqlalchemy import DateTime
from sqlalchemy import Float
from sqlalchemy import ForeignKey
from sqlalchemy import Integer
from sqlalchemy import String
from sqlalchemy import Text
from sqlalchemy import UniqueConstraint
from sqlalchemy.orm import relationship

from .database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String, unique=True, index=True, nullable=False)
    email = Column(String, unique=True, index=True, nullable=True)
    hashed_password = Column(String, nullable=False)
    growth_score = Column(Float, default=0.0, nullable=False)
    is_active = Column(Boolean, default=True, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)


class Transaction(Base):
    __tablename__ = "transactions"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, default=1)
    
    title = Column(String, nullable=False)
    amount = Column(Float, nullable=False)
    type = Column(String, nullable=False)  # income / expense
    category = Column(String, nullable=False)
    date = Column(DateTime, default=datetime.utcnow, nullable=False)

    user = relationship("User")


class Course(Base):
    __tablename__ = "courses"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, default=1)
    title = Column(String, nullable=False)
    description = Column(Text, nullable=False)
    progress = Column(Float, default=0.0, nullable=False)

    user = relationship("User")
    tasks = relationship(
        "Task",
        back_populates="course",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )


class Task(Base):
    __tablename__ = "tasks"

    id = Column(Integer, primary_key=True, index=True)
    course_id = Column(Integer, ForeignKey("courses.id", ondelete="CASCADE"))

    title = Column(String, nullable=False)
    is_completed = Column(Boolean, default=False, nullable=False)
    estimated_minutes = Column(Integer, default=0, nullable=False)

    course = relationship("Course", back_populates="tasks")


class DailyVitals(Base):
    __tablename__ = "daily_vitals"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, default=1)
    date = Column(Date, nullable=False, index=True)

    sleep_hours = Column(Float, default=0.0, nullable=False)
    water_glasses = Column(Integer, default=0, nullable=False)
    steps = Column(Integer, default=0, nullable=False)
    growth_bonus_awarded = Column(Boolean, default=False, nullable=False)

    user = relationship("User")

    __table_args__ = (UniqueConstraint("user_id", "date", name="uq_user_daily_vitals"),)


class JournalEntry(Base):
    __tablename__ = "journal_entries"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, default=1)
    
    date = Column(DateTime, nullable=False, index=True)
    content = Column(Text, nullable=False)
    mood = Column(String, nullable=False)
    tags = Column(Text, default="", nullable=False)  # comma-separated
    sentiment_score = Column(Float, default=0.0, nullable=False)

    user = relationship("User")


class Goal(Base):
    __tablename__ = "goals"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, default=1)
    
    title = Column(String, nullable=False)
    description = Column(Text, nullable=False)
    target_value = Column(Float, nullable=False)
    current_value = Column(Float, default=0.0, nullable=False)
    unit = Column(String, nullable=False)
    deadline = Column(DateTime, nullable=True)
    category = Column(String, nullable=False)  # health, finance, personal
    
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    is_completed = Column(Boolean, default=False, nullable=False)
    is_active = Column(Boolean, default=True, nullable=False)
class Circle(Base):
    __tablename__ = "circles"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, nullable=False)
    description = Column(Text, nullable=False)
    category = Column(String, nullable=False) # wellness, finance, health
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    messages = relationship("CircleMessage", back_populates="circle")

class CircleMessage(Base):
    __tablename__ = "circle_messages"

    id = Column(Integer, primary_key=True, index=True)
    circle_id = Column(Integer, ForeignKey("circles.id"), nullable=False)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    content = Column(Text, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)

    circle = relationship("Circle", back_populates="messages")
    user = relationship("User")
