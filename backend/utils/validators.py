"""Validation utilities for the Orbit backend."""

import re
from datetime import datetime
from typing import Optional

from .exceptions import ValidationException


def validate_password_strength(password: str) -> bool:
    """
    Validate password meets security requirements.
    
    Requirements:
    - At least 8 characters
    - At least one uppercase letter
    - At least one lowercase letter
    - At least one digit
    - At least one special character
    """
    if len(password) < 8:
        return False
    
    if not re.search(r"[A-Z]", password):
        return False
    
    if not re.search(r"[a-z]", password):
        return False
    
    if not re.search(r"\d", password):
        return False
    
    if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", password):
        return False
    
    return True


def validate_email(email: str) -> bool:
    """Validate email format."""
    pattern = r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"
    return re.match(pattern, email) is not None


def validate_username(username: str) -> bool:
    """
    Validate username format.
    
    Requirements:
    - 3-30 characters
    - Only alphanumeric and underscores
    - Must start with a letter
    """
    if len(username) < 3 or len(username) > 30:
        return False
    
    if not re.match(r"^[a-zA-Z][a-zA-Z0-9_]*$", username):
        return False
    
    return True


def check_password_strength(password: str) -> dict:
    """
    Check password strength and return detailed feedback.
    
    Returns dict with:
    - is_valid: bool
    - score: int (0-5)
    - feedback: list of suggestions
    """
    feedback = []
    score = 0
    
    # Length checks
    if len(password) >= 8:
        score += 1
    else:
        feedback.append("Password should be at least 8 characters")
    
    if len(password) >= 12:
        score += 1
    
    # Character type checks
    if re.search(r"[A-Z]", password):
        score += 1
    else:
        feedback.append("Add uppercase letters")
    
    if re.search(r"[a-z]", password):
        score += 1
    else:
        feedback.append("Add lowercase letters")
    
    if re.search(r"\d", password):
        score += 1
    else:
        feedback.append("Add numbers")
    
    if re.search(r"[!@#$%^&*(),.?\":{}|<>]", password):
        score += 1
    else:
        feedback.append("Add special characters")
    
    return {
        "is_valid": score >= 4,
        "score": score,
        "feedback": feedback,
    }


def validate_date_range(
    start_date: datetime, end_date: datetime, max_days: Optional[int] = None
) -> None:
    """
    Validate date range is logical.
    
    Raises ValidationException if:
    - start_date is after end_date
    - Range exceeds max_days (if provided)
    """
    if start_date > end_date:
        raise ValidationException(
            message="Start date must be before end date",
            field="date_range",
        )
    
    if max_days:
        delta = (end_date - start_date).days
        if delta > max_days:
            raise ValidationException(
                message=f"Date range cannot exceed {max_days} days",
                field="date_range",
            )


def validate_amount(amount: float, min_value: float = 0.0, max_value: Optional[float] = None) -> None:
    """Validate monetary amount."""
    if amount < min_value:
        raise ValidationException(
            message=f"Amount must be at least {min_value}",
            field="amount",
        )
    
    if max_value and amount > max_value:
        raise ValidationException(
            message=f"Amount cannot exceed {max_value}",
            field="amount",
        )


def validate_mood(mood: str) -> None:
    """Validate mood value."""
    valid_moods = [
        "happy", "sad", "anxious", "calm", "angry", 
        "excited", "tired", "energetic", "neutral", "stressed"
    ]
    if mood.lower() not in valid_moods:
        raise ValidationException(
            message=f"Mood must be one of: {', '.join(valid_moods)}",
            field="mood",
        )


def sanitize_string(text: str, max_length: int = 1000) -> str:
    """
    Sanitize string input.
    
    - Removes leading/trailing whitespace
    - Limits length
    - Removes potentially dangerous characters
    """
    if not text:
        return ""
    
    # Strip whitespace
    cleaned = text.strip()
    
    # Limit length
    if len(cleaned) > max_length:
        cleaned = cleaned[:max_length]
    
    # Remove null bytes
    cleaned = cleaned.replace("\x00", "")
    
    return cleaned
