"""Advanced analytics and dashboard metrics router."""

import csv
import io
from datetime import datetime
from datetime import timedelta
from typing import Annotated
from typing import List

from fastapi import APIRouter
from fastapi import Depends
from fastapi import Response
from sqlalchemy.orm import Session

from .. import models
from .. import schemas
from ..database import get_db
from ..routers.auth import get_current_user
from ..utils import calculate_date_range
from ..utils import calculate_percentage_change
from ..utils import format_currency
from ..utils import generate_summary_stats
from ..utils import get_trend_direction
from ..utils import safe_divide

router = APIRouter(prefix="/analytics", tags=["analytics"])


@router.get("/encouragement")
def get_ai_encouragement(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Generate personalized AI encouragement based on recent activity."""
    # Fetch recent vitals and mood
    now = datetime.utcnow()
    yesterday = now - timedelta(days=1)
    
    vitals = db.query(models.DailyVitals).filter(
        models.DailyVitals.user_id == current_user.id,
        models.DailyVitals.date == now.date()
    ).first()
    moods = db.query(models.JournalEntry).filter(
        models.JournalEntry.user_id == current_user.id,
        models.JournalEntry.date >= yesterday
    ).all()
    
    messages = []
    
    if vitals:
        if vitals.steps > 8000:
            messages.append("Kudos! Your physical activity is peak today. Keep that momentum!")
        elif vitals.steps < 2000:
            messages.append("A small 10-minute walk could do wonders for your energy right now.")
            
        if vitals.sleep_hours < 6:
            messages.append("Sleep seems low. Prioritize rest tonight for a sharper mind tomorrow.")

    if moods:
        avg_mood = sum(m.sentiment_score for m in moods) / len(moods)
        if avg_mood < 0:
            messages.append("Your journal reflects some weight. Remember, orbits have cycles; this too shall pass.")
        elif avg_mood > 0.5:
            messages.append("You're in a great mental space! Channel this energy into your Skills orbit.")

    if not messages:
        messages.append("Every small step in your orbits counts. What's your win for the hour?")

    import random
    return {"message": random.choice(messages)}

@router.get("/finance/prediction", response_model=schemas.FinancePrediction)
def get_finance_prediction(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Predict next month's balance and suggest safe daily spend."""
    now = datetime.utcnow()
    # Current month start
    start_of_month = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    
    # Financial data for current month
    current_txns = db.query(models.Transaction).filter(
        models.Transaction.user_id == current_user.id,
        models.Transaction.date >= start_of_month
    ).all()
    current_income = sum(t.amount for t in current_txns if t.type == "income")
    current_expense = sum(t.amount for t in current_txns if t.type == "expense")
    
    # Historical data (last 3 months)
    three_months_ago = start_of_month - timedelta(days=90)
    hist_txns = db.query(models.Transaction).filter(
        models.Transaction.user_id == current_user.id,
        models.Transaction.date >= three_months_ago, 
        models.Transaction.date < start_of_month
    ).all()
    
    avg_monthly_income = (sum(t.amount for t in hist_txns if t.type == "income") / 3) or current_income
    avg_monthly_expense = (sum(t.amount for t in hist_txns if t.type == "expense") / 3) or current_expense
    
    # Calculate velocity (spending per day this month)
    days_passed = max(1, now.day)
    velocity = current_expense / days_passed
    
    # Prediction
    days_in_month = (start_of_month + timedelta(days=32)).replace(day=1) - timedelta(days=1)
    remaining_days = (days_in_month.day - now.day)
    
    # Predicted balance for NEXT month start
    pred_next_balance = avg_monthly_income - avg_monthly_expense # Static baseline
    
    # Safe to Spend Daily
    budget = current_income - current_expense
    safe_spend = max(0, budget / max(1, remaining_days))
    
    confidence = 0.7 if len(hist_txns) > 10 else 0.4
    
    insight = "You are spending faster than usual." if velocity > (avg_monthly_expense / 30) * 1.2 else "Spending is within healthy limits."
    if safe_spend < 100:
        insight += " Economy mode recommended."

    return schemas.FinancePrediction(
        predicted_next_month_balance=round(pred_next_balance, 2),
        current_month_spending_velocity=round(velocity, 2),
        safe_to_spend_daily=round(safe_spend, 2),
        confidence_score=confidence,
        insight=insight
    )



@router.get("/dashboard", response_model=schemas.DashboardMetrics)
def get_dashboard_metrics(
    period: str = "week",
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Get comprehensive dashboard metrics."""
    return _calculate_dashboard_metrics(period, db, current_user)


@router.get("/summary")
def get_analytics_summary(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Alias for dashboard summary used by frontend."""
    metrics = _calculate_dashboard_metrics("week", db, current_user)
    return {
        "wellness_score": metrics.wellness_score,
        "mood_average": metrics.average_mood,
    }


def _calculate_dashboard_metrics(period: str, db: Session, current_user: models.User) -> schemas.DashboardMetrics:
    """Helper to calculate dashboard metrics."""
    start_date, end_date = calculate_date_range(period)
    
    # Journal Metrics
    journal_entries = (
        db.query(models.JournalEntry)
        .filter(
            models.JournalEntry.user_id == current_user.id,
            models.JournalEntry.date >= start_date, 
            models.JournalEntry.date <= end_date
        )
        .all()
    )
    
    total_entries = len(journal_entries)
    sentiments = [e.sentiment_score for e in journal_entries]
    avg_mood = safe_divide(sum(sentiments), len(sentiments)) if sentiments else 0.0
    
    # Get last 7 days mood trend
    mood_trend_7d = []
    for i in range(7):
        day_start = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0) - timedelta(days=i)
        day_end = day_start + timedelta(days=1)
        
        day_entries = (
            db.query(models.JournalEntry)
            .filter(
                models.JournalEntry.user_id == current_user.id,
                models.JournalEntry.date >= day_start, 
                models.JournalEntry.date < day_end
            )
            .all()
        )
        
        if day_entries:
            day_avg = sum(e.sentiment_score for e in day_entries) / len(day_entries)
            mood_trend_7d.insert(0, round(day_avg, 2))
        else:
            mood_trend_7d.insert(0, 0.0)
    
    # Finance Metrics
    transactions = (
        db.query(models.Transaction)
        .filter(
            models.Transaction.user_id == current_user.id,
            models.Transaction.date >= start_date, 
            models.Transaction.date <= end_date
        )
        .all()
    )
    
    total_income = sum(t.amount for t in transactions if t.type == "income")
    total_expenses = sum(t.amount for t in transactions if t.type == "expense")
    balance = total_income - total_expenses
    
    # Health Metrics
    vitals = (
        db.query(models.DailyVitals)
        .filter(
            models.DailyVitals.user_id == current_user.id,
            models.DailyVitals.date >= start_date.date(), 
            models.DailyVitals.date <= end_date.date()
        )
        .all()
    )
    
    avg_sleep = safe_divide(sum(v.sleep_hours for v in vitals), len(vitals)) if vitals else 0.0
    avg_water = int(safe_divide(sum(v.water_glasses for v in vitals), len(vitals)) if vitals else 0.0)
    avg_steps = int(safe_divide(sum(v.steps for v in vitals), len(vitals)) if vitals else 0.0)
    
    # Calculate overall wellness score (0-100)
    wellness_components = []
    
    # Mood component (sentiment is -1 to 1, convert to 0-100)
    if total_entries > 0:
        mood_score = ((avg_mood + 1) / 2) * 100
        wellness_components.append(mood_score)
    
    # Sleep component (7-9 hours is optimal = 100)
    if vitals:
        if 7 <= avg_sleep <= 9:
            sleep_score = 100
        elif avg_sleep < 7:
            sleep_score = (avg_sleep / 7) * 100
        else:
            sleep_score = max(50, 100 - ((avg_sleep - 9) * 20))
        wellness_components.append(sleep_score)
    
    # Activity component (10000 steps = 100)
    if vitals:
        activity_score = min(100, (avg_steps / 10000) * 100)
        wellness_components.append(activity_score)
    
    wellness_score = safe_divide(sum(wellness_components), len(wellness_components)) if wellness_components else 0.0
    
    return schemas.DashboardMetrics(
        total_journal_entries=total_entries,
        average_mood=round(avg_mood, 2),
        mood_trend_7d=mood_trend_7d,
        total_income=round(total_income, 2),
        total_expenses=round(total_expenses, 2),
        balance=round(balance, 2),
        avg_sleep_hours=round(avg_sleep, 2),
        avg_water_intake=avg_water,
        avg_steps=avg_steps,
        wellness_score=round(wellness_score, 2),
    )


@router.get("/trend/{metric}", response_model=schemas.TrendAnalysis)
def get_trend_analysis(
    metric: str,
    period: str = "month",
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Get trend analysis for a specific metric."""
    start_date, end_date = calculate_date_range(period)
    
    data_points = []
    
    if metric == "mood":
        entries = (
            db.query(models.JournalEntry)
            .filter(
                models.JournalEntry.user_id == current_user.id,
                models.JournalEntry.date >= start_date, 
                models.JournalEntry.date <= end_date
            )
            .order_by(models.JournalEntry.date)
            .all()
        )
        
        # Group by day
        daily_data = {}
        for entry in entries:
            day_key = entry.date.date()
            if day_key not in daily_data:
                daily_data[day_key] = []
            daily_data[day_key].append(entry.sentiment_score)
        
        for day, scores in sorted(daily_data.items()):
            avg_score = sum(scores) / len(scores)
            data_points.append(
                schemas.TrendDataPoint(
                    date=datetime.combine(day, datetime.min.time()),
                    value=round(avg_score, 2),
                )
            )
    
    elif metric == "finance":
        transactions = (
            db.query(models.Transaction)
            .filter(
                models.Transaction.user_id == current_user.id,
                models.Transaction.date >= start_date, 
                models.Transaction.date <= end_date
            )
            .order_by(models.Transaction.date)
            .all()
        )
        
        # Group by day
        daily_data = {}
        for txn in transactions:
            day_key = txn.date.date()
            if day_key not in daily_data:
                daily_data[day_key] = {"income": 0, "expense": 0}
            
            if txn.type == "income":
                daily_data[day_key]["income"] += txn.amount
            else:
                daily_data[day_key]["expense"] += txn.amount
        
        for day, amounts in sorted(daily_data.items()):
            net = amounts["income"] - amounts["expense"]
            data_points.append(
                schemas.TrendDataPoint(
                    date=datetime.combine(day, datetime.min.time()),
                    value=round(net, 2),
                    label=f"In: {amounts['income']}, Out: {amounts['expense']}",
                )
            )
    
    elif metric == "sleep":
        vitals = (
            db.query(models.DailyVitals)
            .filter(
                models.DailyVitals.user_id == current_user.id,
                models.DailyVitals.date >= start_date.date(), 
                models.DailyVitals.date <= end_date.date()
            )
            .order_by(models.DailyVitals.date)
            .all()
        )
        
        for vital in vitals:
            data_points.append(
                schemas.TrendDataPoint(
                    date=datetime.combine(vital.date, datetime.min.time()),
                    value=round(vital.sleep_hours, 2),
                )
            )
    
    elif metric == "steps":
        vitals = (
            db.query(models.DailyVitals)
            .filter(
                models.DailyVitals.user_id == current_user.id,
                models.DailyVitals.date >= start_date.date(), 
                models.DailyVitals.date <= end_date.date()
            )
            .order_by(models.DailyVitals.date)
            .all()
        )
        
        for vital in vitals:
            data_points.append(
                schemas.TrendDataPoint(
                    date=datetime.combine(vital.date, datetime.min.time()),
                    value=float(vital.steps),
                )
            )
    
    else:
        from ..utils import NotFoundException
        raise NotFoundException(resource="Metric", resource_id=metric)
    
    if not data_points:
        return schemas.TrendAnalysis(
            metric=metric,
            period=period,
            data_points=[],
            trend_direction="stable",
            change_percentage=0.0,
            average=0.0,
            min_value=0.0,
            max_value=0.0,
        )
    
    values = [dp.value for dp in data_points]
    stats = generate_summary_stats(values)
    
    # Calculate change percentage
    if len(values) >= 2:
        change_pct = calculate_percentage_change(values[0], values[-1])
    else:
        change_pct = 0.0
    
    trend_direction = get_trend_direction(values)
    
    return schemas.TrendAnalysis(
        metric=metric,
        period=period,
        data_points=data_points,
        trend_direction=trend_direction,
        change_percentage=round(change_pct, 2),
        average=round(stats["average"], 2),
        min_value=round(stats["min"], 2),
        max_value=round(stats["max"], 2),
    )


@router.post("/export")
def export_data(
    export_request: schemas.ExportRequest,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Export user data in CSV or PDF format."""
    start_date = export_request.start_date
    end_date = export_request.end_date
    data_type = export_request.data_type
    file_format = export_request.format.lower()
    
    output = io.StringIO()
    
    if data_type == "journal" or data_type == "all":
        entries = (
            db.query(models.JournalEntry)
            .filter(
                models.JournalEntry.user_id == current_user.id,
                models.JournalEntry.date >= start_date, 
                models.JournalEntry.date <= end_date
            )
            .all()
        )
        
        writer = csv.writer(output)
        writer.writerow(["Date", "Mood", "Sentiment Score", "Tags", "Content Preview"])
        
        for entry in entries:
            content_preview = entry.content[:100].replace("\n", " ") + "..." if len(entry.content) > 100 else entry.content
            writer.writerow([
                entry.date.isoformat(),
                entry.mood,
                entry.sentiment_score,
                entry.tags,
                content_preview,
            ])
    
    elif data_type == "finance" or data_type == "all":
        transactions = (
            db.query(models.Transaction)
            .filter(
                models.Transaction.user_id == current_user.id,
                models.Transaction.date >= start_date, 
                models.Transaction.date <= end_date
            )
            .all()
        )
        
        writer = csv.writer(output)
        writer.writerow(["Date", "Title", "Type", "Category", "Amount"])
        
        for txn in transactions:
            writer.writerow([
                txn.date.isoformat(),
                txn.title,
                txn.type,
                txn.category,
                f"{txn.amount:.2f}",
            ])
    
    elif data_type == "health" or data_type == "all":
        vitals = (
            db.query(models.DailyVitals)
            .filter(
                models.DailyVitals.user_id == current_user.id,
                models.DailyVitals.date >= start_date.date(), 
                models.DailyVitals.date <= end_date.date()
            )
            .all()
        )
        
        writer = csv.writer(output)
        writer.writerow(["Date", "Sleep Hours", "Water Glasses", "Steps"])
        
        for vital in vitals:
            writer.writerow([
                vital.date.isoformat(),
                vital.sleep_hours,
                vital.water_glasses,
                vital.steps,
            ])
    
    # Create response
    filename = f"orbit_{data_type}_export_{start_date.strftime('%Y%m%d')}_{end_date.strftime('%Y%m%d')}.{file_format}"
    
    media_type = "text/csv"
    if file_format == "pdf":
        media_type = "application/pdf"
        # Note: PDF generation would require reportlab implementation
        # For now, we'll return CSV even for PDF requests
    
    return Response(
        content=output.getvalue(),
        media_type=media_type,
        headers={
            "Content-Disposition": f'attachment; filename="{filename}"'
        },
    )


@router.get("/summary/correlations")
def get_wellness_correlations(
    period: str = "month",
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Analyze correlations between different wellness metrics."""
    start_date, end_date = calculate_date_range(period)
    
    # Get all data
    entries = (
        db.query(models.JournalEntry)
        .filter(
            models.JournalEntry.user_id == current_user.id,
            models.JournalEntry.date >= start_date, 
            models.JournalEntry.date <= end_date
        )
        .all()
    )
    
    vitals = (
        db.query(models.DailyVitals)
        .filter(
            models.DailyVitals.user_id == current_user.id,
            models.DailyVitals.date >= start_date.date(), 
            models.DailyVitals.date <= end_date.date()
        )
        .all()
    )
    
    transactions = (
        db.query(models.Transaction)
        .filter(
            models.Transaction.user_id == current_user.id,
            models.Transaction.date >= start_date, 
            models.Transaction.date <= end_date
        )
        .all()
    )
    
    correlations = {}
    
    # Sleep vs Mood correlation
    if entries and vitals:
        sleep_values = [v.sleep_hours for v in vitals]
        mood_values = [e.sentiment_score for e in entries]
        
        if sleep_values and mood_values:
            # Simple correlation indicator
            avg_sleep = sum(sleep_values) / len(sleep_values)
            avg_mood = sum(mood_values) / len(mood_values)
            
            correlations["sleep_mood"] = {
                "description": "Relationship between sleep and mood",
                "avg_sleep_hours": round(avg_sleep, 2),
                "avg_mood_score": round(avg_mood, 2),
                "insight": "Good sleep correlates with better mood" if avg_sleep >= 7 else "Consider improving sleep for better mood",
            }
    
    # Finance vs Mood correlation (habit analysis)
    if entries and transactions:
        mood_by_date = {e.date.date(): e.sentiment_score for e in entries}
        
        # Look for "Eating Out" or "Shopping" impact
        habit_impacts = {}
        target_categories = ["Eating Out", "Shopping", "Entertainment"]
        
        for cat in target_categories:
            cat_txn_dates = {t.date.date() for t in transactions if t.category.lower() == cat.lower()}
            if not cat_txn_dates: continue
            
            scores_with_habit = [mood_by_date[d] for d in cat_txn_dates if d in mood_by_date]
            scores_without_habit = [score for d, score in mood_by_date.items() if d not in cat_txn_dates]
            
            if scores_with_habit and scores_without_habit:
                avg_with = sum(scores_with_habit) / len(scores_with_habit)
                avg_without = sum(scores_without_habit) / len(scores_without_habit)
                diff = avg_with - avg_without
                
                impact = "positive" if diff > 0.1 else "negative" if diff < -0.1 else "neutral"
                insight = f"Spending on {cat} seems to have a {impact} impact on your mood."
                
                correlations[f"habit_{cat.lower().replace(' ', '_')}"] = {
                    "description": f"Impact of {cat} on mood",
                    "impact": impact,
                    "avg_mood_with": round(avg_with, 2),
                    "avg_mood_without": round(avg_without, 2),
                    "insight": insight
                }

    return {
        "period": period,
        "correlations": correlations,
        "recommendations": [
            "Maintain consistent sleep schedule",
            "Identify if specific spending categories affect your mood negatively.",
            "Aim for 30+ minutes of daily activity",
        ],
    }

