from datetime import date
from typing import Optional

from fastapi import APIRouter
from fastapi import Depends
from fastapi import HTTPException
from sqlalchemy.orm import Session

from .. import models
from .. import schemas
from ..database import get_db
from ..routers.auth import get_current_user
from ..models import User

router = APIRouter(prefix="/health", tags=["health"])


@router.get("/today", response_model=schemas.DailyVitalsResponse)
def get_today_vitals(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    today = date.today()

    vitals = db.query(models.DailyVitals).filter(
        models.DailyVitals.user_id == current_user.id,
        models.DailyVitals.date == today
    ).first()

    if not vitals:
        vitals = models.DailyVitals(
            user_id=current_user.id,
            date=today,
            sleep_hours=0.0,
            water_glasses=0,
            steps=0
        )
        db.add(vitals)
        db.commit()
        db.refresh(vitals)

    return vitals


@router.patch("/today", response_model=schemas.DailyVitalsResponse)
def update_today_vitals(
    update: schemas.DailyVitalsUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    today = date.today()

    vitals = db.query(models.DailyVitals).filter(
        models.DailyVitals.user_id == current_user.id,
        models.DailyVitals.date == today
    ).first()

    if not vitals:
        vitals = models.DailyVitals(
            user_id=current_user.id,
            date=today,
            sleep_hours=0.0,
            water_glasses=0,
            steps=0
        )
        db.add(vitals)
        # We don't commit yet, wait for updates

    if update.sleep_hours is not None:
        vitals.sleep_hours = update.sleep_hours
    if update.water_glasses is not None:
        vitals.water_glasses = update.water_glasses
    if update.steps is not None:
        vitals.steps = update.steps

    growth_bonus = False
    if (vitals.sleep_hours > 7.0 and 
        vitals.water_glasses >= 8 and 
        vitals.steps > 8000 and
        not vitals.growth_bonus_awarded):
        
        # Update current user's growth score
        current_user.growth_score += 0.02
        vitals.growth_bonus_awarded = True
        growth_bonus = True
        db.add(current_user)

    db.commit()
    db.refresh(vitals)
    
    # Manually construct response to include the bonus flag which isn't in DB
    return schemas.DailyVitalsResponse(
        id=vitals.id,
        date=vitals.date,
        sleep_hours=vitals.sleep_hours,
        water_glasses=vitals.water_glasses,
        steps=vitals.steps,
        growth_bonus=growth_bonus
    )
