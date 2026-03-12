"""Custom exception classes for the Orbit backend."""

from typing import Any
from typing import Optional


class OrbitException(Exception):
    """Base exception for Orbit application."""

    def __init__(
        self,
        message: str = "An error occurred",
        status_code: int = 500,
        detail: Optional[str] = None,
        error_code: Optional[str] = None,
    ):
        self.message = message
        self.status_code = status_code
        self.detail = detail or message
        self.error_code = error_code or f"ORBIT_{status_code}"
        super().__init__(self.message)


class AuthenticationException(OrbitException):
    """Exception raised for authentication errors."""

    def __init__(
        self,
        message: str = "Authentication failed",
        detail: Optional[str] = None,
        error_code: str = "AUTH_001",
    ):
        super().__init__(
            message=message,
            status_code=401,
            detail=detail,
            error_code=error_code,
        )


class AuthorizationException(OrbitException):
    """Exception raised for authorization errors."""

    def __init__(
        self,
        message: str = "Not authorized",
        detail: Optional[str] = None,
        error_code: str = "AUTH_002",
    ):
        super().__init__(
            message=message,
            status_code=403,
            detail=detail,
            error_code=error_code,
        )


class NotFoundException(OrbitException):
    """Exception raised when a resource is not found."""

    def __init__(
        self,
        resource: str = "Resource",
        resource_id: Optional[Any] = None,
        detail: Optional[str] = None,
    ):
        message = f"{resource} not found"
        if resource_id:
            message += f": {resource_id}"
        
        super().__init__(
            message=message,
            status_code=404,
            detail=detail or message,
            error_code="NOT_FOUND_001",
        )


class ValidationException(OrbitException):
    """Exception raised for validation errors."""

    def __init__(
        self,
        message: str = "Validation error",
        field: Optional[str] = None,
        detail: Optional[str] = None,
    ):
        error_detail = message
        if field:
            error_detail = f"{field}: {message}"
        
        super().__init__(
            message=message,
            status_code=422,
            detail=detail or error_detail,
            error_code="VALIDATION_001",
        )


class ConflictException(OrbitException):
    """Exception raised when there's a conflict (e.g., duplicate resource)."""

    def __init__(
        self,
        message: str = "Resource conflict",
        detail: Optional[str] = None,
        error_code: str = "CONFLICT_001",
    ):
        super().__init__(
            message=message,
            status_code=409,
            detail=detail,
            error_code=error_code,
        )


class RateLimitException(OrbitException):
    """Exception raised when rate limit is exceeded."""

    def __init__(
        self,
        message: str = "Rate limit exceeded",
        detail: Optional[str] = None,
        error_code: str = "RATE_LIMIT_001",
    ):
        super().__init__(
            message=message,
            status_code=429,
            detail=detail,
            error_code=error_code,
        )


class DatabaseException(OrbitException):
    """Exception raised for database errors."""

    def __init__(
        self,
        message: str = "Database error",
        detail: Optional[str] = None,
        error_code: str = "DB_001",
    ):
        super().__init__(
            message=message,
            status_code=500,
            detail=detail,
            error_code=error_code,
        )


class ExportException(OrbitException):
    """Exception raised for export generation errors."""

    def __init__(
        self,
        message: str = "Export generation failed",
        detail: Optional[str] = None,
        error_code: str = "EXPORT_001",
    ):
        super().__init__(
            message=message,
            status_code=500,
            detail=detail,
            error_code=error_code,
        )
