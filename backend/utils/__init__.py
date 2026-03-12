"""Utility modules for the Orbit backend."""

from .ai_engine import analyze_sentiment
from .auth import create_access_token
from .auth import create_refresh_token
from .auth import decode_token
from .auth import get_password_hash
from .auth import verify_password
from .exceptions import (
    AuthenticationException,
    AuthorizationException,
    ConflictException,
    DatabaseException,
    ExportException,
    NotFoundException,
    OrbitException,
    RateLimitException,
    ValidationException,
)
from .helpers import (
    calculate_date_range,
    calculate_percentage_change,
    chunk_list,
    flatten_nested_dict,
    format_currency,
    generate_summary_stats,
    get_trend_direction,
    merge_dicts,
    round_to_decimal,
    safe_divide,
)
from .validators import (
    check_password_strength,
    sanitize_string,
    validate_amount,
    validate_date_range,
    validate_email,
    validate_mood,
    validate_password_strength,
    validate_username,
)

__all__ = [
    # Auth
    "create_access_token",
    "create_refresh_token",
    "decode_token",
    "get_password_hash",
    "verify_password",
    # AI
    "analyze_sentiment",
    # Exceptions
    "OrbitException",
    "AuthenticationException",
    "AuthorizationException",
    "NotFoundException",
    "ValidationException",
    "ConflictException",
    "RateLimitException",
    "DatabaseException",
    "ExportException",
    # Helpers
    "calculate_date_range",
    "calculate_percentage_change",
    "chunk_list",
    "flatten_nested_dict",
    "format_currency",
    "generate_summary_stats",
    "get_trend_direction",
    "merge_dicts",
    "round_to_decimal",
    "safe_divide",
    # Validators
    "check_password_strength",
    "sanitize_string",
    "validate_amount",
    "validate_date_range",
    "validate_email",
    "validate_mood",
    "validate_password_strength",
    "validate_username",
]