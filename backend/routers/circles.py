from datetime import datetime
from typing import List

from fastapi import APIRouter
from fastapi import Depends
from sqlalchemy.orm import Session

from .. import models
from .. import schemas
from ..database import get_db
from ..routers.auth import get_current_user

router = APIRouter(prefix="/circles", tags=["circles"])

@router.get("/", response_model=List[schemas.CircleResponse])
def get_circles(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """List all available circles."""
    return db.query(models.Circle).all()

@router.get("/{circle_id}/messages", response_model=List[schemas.CircleMessageResponse])
def get_circle_messages(
    circle_id: int, 
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Get recent messages in a circle."""
    return db.query(models.CircleMessage).filter(
        models.CircleMessage.circle_id == circle_id
    ).order_by(models.CircleMessage.created_at.desc()).limit(50).all()

@router.post("/{circle_id}/messages", response_model=schemas.CircleMessageResponse)
def post_message(
    circle_id: int,
    payload: schemas.CircleMessageCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Post an anonymous message to a circle."""
    db_message = models.CircleMessage(
        circle_id=circle_id,
        user_id=current_user.id,
        content=payload.content
    )
    db.add(db_message)
    db.commit()
    db.refresh(db_message)
    return db_message
