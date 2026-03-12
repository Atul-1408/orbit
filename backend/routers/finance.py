from __future__ import annotations

from datetime import datetime
from pathlib import Path

from fastapi import APIRouter
from fastapi import Depends
from fastapi import HTTPException
from fastapi import status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from .. import models
from ..database import get_db
from ..routers.auth import get_current_user
from ..schemas import TransactionCreate
from ..schemas import TransactionResponse

router = APIRouter(prefix="/finance", tags=["finance"])


@router.post("/transactions", response_model=TransactionResponse)
def create_transaction(
    payload: TransactionCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    # Create transaction for authenticated user
    txn = models.Transaction(
        user_id=current_user.id,
        title=payload.title,
        amount=payload.amount,
        type=payload.type,
        category=payload.category,
        date=payload.date or datetime.utcnow(),
    )

    db.add(txn)
    db.commit()
    db.refresh(txn)

    # Update user growth score for savings
    is_savings_deposit = (
        (payload.category or "").strip().lower() == "savings"
        and (payload.type or "").strip().lower() == "income"
    )
    if is_savings_deposit:
        current_user.growth_score = float(min(1.0, (current_user.growth_score or 0.0) + 0.05))
        db.add(current_user)
        db.commit()

    return TransactionResponse(
        id=txn.id,
        title=txn.title,
        amount=txn.amount,
        type=txn.type,
        category=txn.category,
        date=txn.date,
    )


@router.get("/transactions", response_model=list[TransactionResponse])
def list_transactions(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    txns = (
        db.query(models.Transaction)
        .filter(models.Transaction.user_id == current_user.id)
        .order_by(models.Transaction.date.desc())
        .all()
    )

    return [
        TransactionResponse(
            id=t.id,
            title=t.title,
            amount=t.amount,
            type=t.type,
            category=t.category,
            date=t.date,
        )
        for t in txns
    ]


@router.get("/stats")
@router.get("/summary")
def finance_stats(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    txns = db.query(models.Transaction).filter(models.Transaction.user_id == current_user.id).all()
    total_income = float(sum(t.amount for t in txns if t.type == "income"))
    total_expense = float(sum(t.amount for t in txns if t.type == "expense"))
    balance = float(total_income - total_expense)
    savings = float(total_income - total_expense) if total_income > total_expense else 0.0

    return {
        "total_income": total_income,
        "total_expense": total_expense,
        "balance": balance,
        "income": total_income,
        "expenses": total_expense,
        "savings": savings,
    }


@router.get("/export")
def export_transactions(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    try:
        import pandas as pd
    except Exception as e:  # pragma: no cover
        raise HTTPException(
            status_code=500,
            detail="pandas is not installed. Run: pip install pandas openpyxl",
        ) from e

    # Filter by user_id
    txns = (
        db.query(models.Transaction)
        .filter(models.Transaction.user_id == current_user.id)
        .order_by(models.Transaction.date.desc())
        .all()
    )
    rows = [
        {
            "id": t.id,
            "title": t.title,
            "amount": t.amount,
            "type": t.type,
            "category": t.category,
            "date": t.date.isoformat(),
        }
        for t in txns
    ]

    df = pd.DataFrame(rows)
    export_dir = Path("./exports")
    export_dir.mkdir(parents=True, exist_ok=True)
    out_path = export_dir / "transactions.xlsx"
    df.to_excel(out_path, index=False)

    return FileResponse(
        path=str(out_path),
        filename="transactions.xlsx",
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    )
