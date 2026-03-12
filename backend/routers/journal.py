from datetime import datetime
from datetime import timedelta

from fastapi import APIRouter
from fastapi import Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..schemas import JournalEntryCreate
from ..schemas import JournalEntryRead
from ..utils.ai_engine import analyze_sentiment
from ..routers.auth import get_current_user
from .. import models
from ..models import User

router = APIRouter(prefix="/journal", tags=["journal"])


@router.post("/", response_model=JournalEntryRead)
def create_journal_entry(
    payload: JournalEntryCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    sentiment_score = analyze_sentiment(payload.content)
    entry = models.JournalEntry(
        user_id=current_user.id,
        date=datetime.utcnow(),
        content=payload.content,
        mood=payload.mood,
        tags=",".join(payload.tags),
        sentiment_score=sentiment_score,
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)

    return JournalEntryRead(
        id=entry.id,
        date=entry.date,
        content=entry.content,
        mood=entry.mood,
        tags=[t for t in (entry.tags or "").split(",") if t],
        sentiment_score=entry.sentiment_score,
    )


@router.get("/", response_model=list[JournalEntryRead])
@router.get("/entries", response_model=list[JournalEntryRead])
def list_journal_entries(
    limit: int = 100,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = (
        db.query(models.JournalEntry)
        .filter(models.JournalEntry.user_id == current_user.id)
        .order_by(models.JournalEntry.date.desc())
    )
    
    if limit:
        query = query.limit(limit)
        
    entries = query.all()

    return [
        JournalEntryRead(
            id=e.id,
            date=e.date,
            content=e.content,
            mood=e.mood,
            tags=[t for t in (e.tags or "").split(",") if t],
            sentiment_score=e.sentiment_score,
        )
        for e in entries
    ]


@router.get("/weekly-insight")
def weekly_insight(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    since = datetime.utcnow() - timedelta(days=7)
    entries = (
        db.query(models.JournalEntry)
        .filter(
            models.JournalEntry.user_id == current_user.id,
            models.JournalEntry.date >= since
        )
        .order_by(models.JournalEntry.date.desc())
        .all()
    )

    if not entries:
        return {
            "average_sentiment": 0.0,
            "message": "No entries this week yet. Write one small reflection today.",
        }

    avg = sum(e.sentiment_score for e in entries) / len(entries)

    if avg > 0.3:
        message = "You're having a positive week!"
    elif avg < -0.1:
        message = "It's been a tough week. Take some rest."
    else:
        message = "A balanced week."

    return {"average_sentiment": avg, "message": message}
