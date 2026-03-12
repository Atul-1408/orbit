from datetime import date
from datetime import datetime
from typing import List
from typing import Optional

from pydantic import BaseModel
from pydantic import EmailStr


class JournalEntryBase(BaseModel):
    content: str
    mood: str
    tags: List[str] = []


class JournalEntryCreate(JournalEntryBase):
    pass


class JournalEntryRead(JournalEntryBase):
    id: int
    date: datetime
    sentiment_score: float

    class Config:
        from_attributes = True


# Authentication Schemas
class UserBase(BaseModel):
    username: str
    email: Optional[str] = None
    is_active: bool = True


class UserCreate(UserBase):
    password: str


class UserUpdate(UserBase):
    password: Optional[str] = None


class UserResponse(UserBase):
    id: int
    growth_score: float
    created_at: datetime

    class Config:
        from_attributes = True


class Token(BaseModel):
    access_token: str
    token_type: str
    refresh_token: Optional[str] = None


class TokenData(BaseModel):
    username: Optional[str] = None
    user_id: Optional[int] = None


class HealthCheck(BaseModel):
    status: str


class TransactionCreate(BaseModel):
    title: str
    amount: float
    type: str
    category: str
    date: Optional[datetime] = None


class TransactionResponse(TransactionCreate):
    id: int
    date: datetime

    class Config:
        from_attributes = True


class DailyVitalsUpdate(BaseModel):
    sleep_hours: Optional[float] = None
    water_glasses: Optional[int] = None
    steps: Optional[int] = None


class DailyVitalsResponse(BaseModel):
    id: int
    date: date
    sleep_hours: float
    water_glasses: int
    steps: int
    growth_bonus: bool = False

    class Config:
        from_attributes = True


# AI Insights & Analytics Schemas
class SentimentAnalysis(BaseModel):
    """Sentiment analysis result."""
    polarity: float
    subjectivity: float
    label: str  # positive, negative, neutral
    confidence: float


class WellnessInsight(BaseModel):
    """Single wellness insight."""
    category: str  # mood, finance, health, overall
    title: str
    description: str
    score: float
    impact: Optional[str] = None  # positive, negative, neutral
    recommendations: List[str] = []

class FinancePrediction(BaseModel):
    """Predictive finance metrics."""
    predicted_next_month_balance: float
    current_month_spending_velocity: float
    safe_to_spend_daily: float
    confidence_score: float
    insight: str


class WellnessReport(BaseModel):
    """Comprehensive wellness report."""
    period: str  # weekly, monthly
    start_date: datetime
    end_date: datetime
    overall_score: float
    insights: List[WellnessInsight]
    mood_trend: List[float]
    financial_summary: Optional[dict] = None
    health_summary: Optional[dict] = None


class GoalBase(BaseModel):
    """Base goal schema."""
    title: str
    description: str
    target_value: float
    current_value: float = 0.0
    unit: str
    deadline: Optional[datetime] = None
    category: str  # health, finance, personal


class GoalCreate(GoalBase):
    """Schema for creating a goal."""
    pass


class GoalResponse(GoalBase):
    """Goal response schema."""
    id: int
    created_at: datetime
    progress_percentage: float
    is_completed: bool = False
    is_active: bool = True

    class Config:
        from_attributes = True


class GoalUpdate(BaseModel):
    """Schema for updating goal progress."""
    current_value: Optional[float] = None
    is_completed: Optional[bool] = None
    is_active: Optional[bool] = None


class DashboardMetrics(BaseModel):
    """Dashboard metrics response."""
    total_journal_entries: int
    average_mood: float
    mood_trend_7d: List[float]
    total_income: float
    total_expenses: float
    balance: float
    avg_sleep_hours: float
    avg_water_intake: int
    avg_steps: int
    wellness_score: float


class TrendDataPoint(BaseModel):
    """Single data point for trend analysis."""
    date: datetime
    value: float
    label: Optional[str] = None


class TrendAnalysis(BaseModel):
    """Trend analysis response."""
    metric: str
    period: str
    data_points: List[TrendDataPoint]
    trend_direction: str  # increasing, decreasing, stable
    change_percentage: float
    average: float
    min_value: float
    max_value: float


class ExportRequest(BaseModel):
    """Export data request."""
    format: str  # pdf, csv
    data_type: str  # journal, finance, health, all
    start_date: datetime
    end_date: datetime


class NotificationBase(BaseModel):
    """Base notification schema."""
    title: str
    message: str
    type: str  # reminder, alert, achievement
    priority: str = "medium"  # low, medium, high


class NotificationCreate(NotificationBase):
    """Schema for creating notification."""
    scheduled_time: Optional[datetime] = None


class NotificationResponse(NotificationBase):
    """Notification response schema."""
    id: int
    is_read: bool = False
    created_at: datetime
    scheduled_time: Optional[datetime] = None

    class Config:
        from_attributes = True

class CircleMessageCreate(BaseModel):
    content: str

class CircleResponse(BaseModel):
    id: int
    name: str
    description: str
    category: str
    created_at: datetime

    class Config:
        from_attributes = True

class CircleMessageCreate(BaseModel):
    content: str

class CircleMessageResponse(BaseModel):
    id: int
    circle_id: int
    user_id: int
    content: str
    created_at: datetime

    class Config:
        from_attributes = True

class Achievement(BaseModel):
    """Achievement/badge schema."""
    id: int
    title: str
    description: str
    icon: str
    earned_at: datetime
    category: str

# Career / Skill Management Schemas
class TaskBase(BaseModel):
    title: str
    estimated_minutes: int = 0
    is_completed: bool = False

class TaskCreate(TaskBase):
    course_id: int

class TaskUpdate(BaseModel):
    title: Optional[str] = None
    estimated_minutes: Optional[int] = None
    is_completed: Optional[bool] = None

class TaskResponse(TaskBase):
    id: int
    course_id: int

    class Config:
        from_attributes = True

class CourseBase(BaseModel):
    title: str
    description: str

class CourseCreate(CourseBase):
    pass

class CourseResponse(CourseBase):
    id: int
    user_id: int
    progress: float
    tasks: List[TaskResponse] = []

    class Config:
        from_attributes = True
