"""AI-powered wellness insights router."""

from datetime import datetime
from datetime import timedelta
from typing import Annotated
from typing import List

from fastapi import APIRouter
from fastapi import Depends
from fastapi import HTTPException
from fastapi import status
from sqlalchemy.orm import Session

from .. import schemas
from ..database import get_db
from ..models import Goal
from ..models import JournalEntry
from ..models import Transaction
from ..models import DailyVitals
from ..utils import analyze_sentiment
from ..utils import calculate_date_range
from ..utils import generate_summary_stats
from ..utils import get_trend_direction
from ..utils import NotFoundException
from ..utils import safe_divide
from ..routers.auth import get_current_user

router = APIRouter(prefix="/insights", tags=["insights"])


def _calculate_mood_trend(db: Session, current_user: schemas.UserResponse, days: int = 7) -> List[float]:
    """Calculate mood trend for the last N days."""
    cutoff_date = datetime.now() - timedelta(days=days)
    entries = (
        db.query(JournalEntry)
        .filter(JournalEntry.user_id == current_user.id, JournalEntry.date >= cutoff_date)
        .order_by(JournalEntry.date)
        .all()
    )
    
    if not entries:
        return []
    
    # Group by day and average
    daily_moods = {}
    for entry in entries:
        day_key = entry.date.date()
        if day_key not in daily_moods:
            daily_moods[day_key] = []
        daily_moods[day_key].append(entry.sentiment_score)
    
    # Calculate daily averages
    trend = []
    for day in sorted(daily_moods.keys()):
        avg = sum(daily_moods[day]) / len(daily_moods[day])
        trend.append(avg)
    
    return trend


def _generate_wellness_insights(
    journal_entries: List[JournalEntry],
    transactions: List[Transaction],
    vitals_data: dict,
) -> List[schemas.WellnessInsight]:
    """Generate AI-powered wellness insights from user data."""
    insights = []
    
    # Mood Insights
    if journal_entries:
        sentiments = [entry.sentiment_score for entry in journal_entries]
        stats = generate_summary_stats(sentiments)
        
        avg_mood = stats["average"]
        mood_trend = get_trend_direction(sentiments)
        
        if avg_mood > 0.3:
            insights.append(
                schemas.WellnessInsight(
                    category="mood",
                    title="Positive Emotional State",
                    description=f"Your average mood score is {avg_mood:.2f}, indicating a generally positive outlook.",
                    score=min(100, avg_mood * 100),
                    recommendations=[
                        "Keep practicing gratitude journaling",
                        "Continue your current self-care routine",
                    ],
                )
            )
        elif avg_mood < -0.3:
            insights.append(
                schemas.WellnessInsight(
                    category="mood",
                    title="Consider Mood Support",
                    description=f"Your recent mood scores suggest you might be going through a challenging time.",
                    score=max(0, (avg_mood + 1) * 50),
                    recommendations=[
                        "Consider talking to someone you trust",
                        "Try mindfulness or meditation exercises",
                        "Maintain regular sleep schedule",
                    ],
                )
            )
        
        # Mood trend insight
        insights.append(
            schemas.WellnessInsight(
                category="mood",
                title=f"Mood Trend: {mood_trend.title()}",
                description=f"Your mood appears to be {mood_trend} over recent days.",
                score=50 if mood_trend == "stable" else (75 if mood_trend == "increasing" else 25),
                recommendations=[
                    "Track activities that correlate with good moods",
                    "Identify and minimize mood triggers",
                ] if mood_trend == "stable" else [
                    "Keep doing what's working!",
                    "Document positive changes in your routine",
                ] if mood_trend == "increasing" else [
                    "Consider what might be affecting your mood negatively",
                    "Reach out for support if needed",
                ],
            )
        )
    
    # Financial Wellness
    if transactions:
        income = sum(t.amount for t in transactions if t.type == "income")
        expenses = sum(t.amount for t in transactions if t.type == "expense")
        
        if income > 0:
            savings_rate = safe_divide((income - expenses), income) * 100
            
            if savings_rate > 20:
                insights.append(
                    schemas.WellnessInsight(
                        category="finance",
                        title="Healthy Savings Rate",
                        description=f"You're saving {savings_rate:.1f}% of your income. Great job!",
                        score=min(100, savings_rate * 2),
                        recommendations=[
                            "Consider increasing retirement contributions",
                            "Build an emergency fund if you haven't already",
                        ],
                    )
                )
            elif savings_rate < 0:
                insights.append(
                    schemas.WellnessInsight(
                        category="finance",
                        title="Budget Review Recommended",
                        description=f"Your expenses exceed your income. Let's work on budgeting.",
                        score=max(0, 50 + savings_rate),
                        recommendations=[
                            "Track all expenses for awareness",
                            "Identify non-essential spending to reduce",
                            "Create a realistic monthly budget",
                        ],
                    )
                )
    
    # Health & Wellness
    if vitals_data.get("sleep_hours"):
        avg_sleep = vitals_data["sleep_hours"]
        if avg_sleep >= 7 and avg_sleep <= 9:
            insights.append(
                schemas.WellnessInsight(
                    category="health",
                    title="Optimal Sleep Pattern",
                    description=f"Your average sleep of {avg_sleep:.1f} hours is in the optimal range.",
                    score=100,
                    recommendations=["Maintain your current sleep schedule"],
                )
            )
        elif avg_sleep < 6:
            insights.append(
                schemas.WellnessInsight(
                    category="health",
                    title="Sleep Improvement Needed",
                    description=f"Your average sleep of {avg_sleep:.1f} hours is below recommended levels.",
                    score=max(0, avg_sleep * 10),
                    recommendations=[
                        "Establish a consistent bedtime routine",
                        "Limit screen time before bed",
                        "Avoid caffeine in the evening",
                    ],
                )
            )
    
    if vitals_data.get("steps"):
        avg_steps = vitals_data["steps"]
        if avg_steps >= 10000:
            insights.append(
                schemas.WellnessInsight(
                    category="health",
                    title="Excellent Activity Level",
                    description=f"Averaging {avg_steps:.0f} steps daily - you're very active!",
                    score=100,
                    recommendations=["Keep up the great activity level!"],
                )
            )
        elif avg_steps < 5000:
            insights.append(
                schemas.WellnessInsight(
                    category="health",
                    title="Increase Daily Movement",
                    description=f"Your average of {avg_steps:.0f} steps is below recommended levels.",
                    score=avg_steps / 100,
                    recommendations=[
                        "Take short walking breaks throughout the day",
                        "Aim for at least 30 minutes of walking daily",
                        "Use stairs instead of elevator when possible",
                    ],
                )
            )
    
    # Overall Wellness Score
    if insights:
        overall_score = sum(i.score for i in insights) / len(insights)
        insights.insert(
            0,
            schemas.WellnessInsight(
                category="overall",
                title="Overall Wellness Score",
                description=f"Your comprehensive wellness score based on mood, finances, and health metrics.",
                score=overall_score,
                recommendations=[
                    "Focus on consistency across all wellness areas",
                    "Set small, achievable goals in weaker areas",
                    "Celebrate progress in stronger areas",
                ],
            )
        )
    
    return insights


@router.get("/wellness-report", response_model=schemas.WellnessReport)
def get_wellness_report(
    period: str = "weekly",
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Generate comprehensive wellness report for the specified period."""
    start_date, end_date = calculate_date_range(period)
    
    # Get all relevant data
    journal_entries = (
        db.query(JournalEntry)
        .filter(JournalEntry.user_id == current_user.id, JournalEntry.date >= start_date, JournalEntry.date <= end_date)
        .all()
    )
    
    transactions = (
        db.query(Transaction)
        .filter(Transaction.user_id == current_user.id, Transaction.date >= start_date, Transaction.date <= end_date)
        .all()
    )
    
    vitals = (
        db.query(DailyVitals)
        .filter(DailyVitals.user_id == current_user.id, DailyVitals.date >= start_date.date(), DailyVitals.date <= end_date.date())
        .all()
    )
    
    # Aggregate vitals
    vitals_data = {}
    if vitals:
        vitals_data["sleep_hours"] = sum(v.sleep_hours for v in vitals) / len(vitals)
        vitals_data["steps"] = sum(v.steps for v in vitals) / len(vitals)
        vitals_data["water_glasses"] = sum(v.water_glasses for v in vitals) / len(vitals)
    
    # Generate insights
    insights = _generate_wellness_insights(
        journal_entries=journal_entries,
        transactions=transactions,
        vitals_data=vitals_data,
    )
    
    # Calculate mood trend
    mood_trend = _calculate_mood_trend(db, current_user, days=7 if period == "weekly" else 30)
    
    # Calculate overall score
    overall_score = sum(i.score for i in insights) / len(insights) if insights else 0.0
    
    return schemas.WellnessReport(
        period=period,
        start_date=start_date,
        end_date=end_date,
        overall_score=round(overall_score, 2),
        insights=insights,
        mood_trend=mood_trend,
    )


@router.post("/analyze-text", response_model=schemas.SentimentAnalysis)
def analyze_text_sentiment(text: str):
    """Analyze sentiment of arbitrary text."""
    polarity = analyze_sentiment(text)
    
    # Determine label and confidence
    abs_polarity = abs(polarity)
    if polarity > 0.1:
        label = "positive"
    elif polarity < -0.1:
        label = "negative"
    else:
        label = "neutral"
    
    confidence = min(1.0, abs_polarity + 0.5)
    
    return schemas.SentimentAnalysis(
        polarity=polarity,
        subjectivity=0.5,  # TextBlob can provide this, simplified for now
        label=label,
        confidence=round(confidence, 2),
    )


@router.get("/goals", response_model=List[schemas.GoalResponse])
def get_goals(
    active_only: bool = False,
    category: str = None,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Get all goals for the user."""
    query = db.query(Goal).filter(Goal.user_id == current_user.id)
    
    if active_only:
        query = query.filter(Goal.is_active == True)
    
    if category:
        query = query.filter(Goal.category == category)
    
    goals = query.all()
    
    result = []
    for goal in goals:
        progress_pct = safe_divide(goal.current_value, goal.target_value) * 100
        
        goal_response = schemas.GoalResponse(
            id=goal.id,
            title=goal.title,
            description=goal.description,
            target_value=goal.target_value,
            current_value=goal.current_value,
            unit=goal.unit,
            deadline=goal.deadline,
            category=goal.category,
            created_at=goal.created_at,
            progress_percentage=round(progress_pct, 2),
            is_completed=goal.is_completed,
            is_active=goal.is_active,
        )
        result.append(goal_response)
    
    return result


@router.post("/goals", response_model=schemas.GoalResponse, status_code=status.HTTP_201_CREATED)
def create_goal(
    goal_data: schemas.GoalCreate,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Create a new goal."""
    db_goal = Goal(
        user_id=current_user.id,
        **goal_data.model_dump(),
    )
    
    db.add(db_goal)
    db.commit()
    db.refresh(db_goal)
    
    return schemas.GoalResponse(
        id=db_goal.id,
        title=db_goal.title,
        description=db_goal.description,
        target_value=db_goal.target_value,
        current_value=db_goal.current_value,
        unit=db_goal.unit,
        deadline=db_goal.deadline,
        category=db_goal.category,
        created_at=db_goal.created_at,
        progress_percentage=0.0,
        is_completed=db_goal.is_completed,
        is_active=db_goal.is_active,
    )


@router.get("/goals/{goal_id}", response_model=schemas.GoalResponse)
def get_goal(
    goal_id: int, 
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Get a specific goal by ID."""
    goal = db.query(Goal).filter(Goal.id == goal_id, Goal.user_id == current_user.id).first()
    
    if not goal:
        raise NotFoundException(resource="Goal", resource_id=goal_id)
    
    progress_pct = safe_divide(goal.current_value, goal.target_value) * 100
    
    return schemas.GoalResponse(
        id=goal.id,
        title=goal.title,
        description=goal.description,
        target_value=goal.target_value,
        current_value=goal.current_value,
        unit=goal.unit,
        deadline=goal.deadline,
        category=goal.category,
        created_at=goal.created_at,
        progress_percentage=round(progress_pct, 2),
        is_completed=goal.is_completed,
        is_active=goal.is_active,
    )


@router.patch("/goals/{goal_id}", response_model=schemas.GoalResponse)
def update_goal(
    goal_id: int,
    goal_update: schemas.GoalUpdate,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Update goal progress or status."""
    goal = db.query(Goal).filter(Goal.id == goal_id, Goal.user_id == current_user.id).first()
    
    if not goal:
        raise NotFoundException(resource="Goal", resource_id=goal_id)
    
    update_data = goal_update.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(goal, field, value)
    
    db.commit()
    db.refresh(goal)
    
    progress_pct = safe_divide(goal.current_value, goal.target_value) * 100
    
    return schemas.GoalResponse(
        id=goal.id,
        title=goal.title,
        description=goal.description,
        target_value=goal.target_value,
        current_value=goal.current_value,
        unit=goal.unit,
        deadline=goal.deadline,
        category=goal.category,
        created_at=goal.created_at,
        progress_percentage=round(progress_pct, 2),
        is_completed=goal.is_completed,
        is_active=goal.is_active,
    )


@router.delete("/goals/{goal_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_goal(
    goal_id: int, 
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Delete a goal."""
    goal = db.query(Goal).filter(Goal.id == goal_id, Goal.user_id == current_user.id).first()
    
    if not goal:
        raise NotFoundException(resource="Goal", resource_id=goal_id)
    
    db.delete(goal)
    db.commit()
    
    return None
