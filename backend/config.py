"""
Configuration management using environment variables.
Loads from .env file and provides type-safe access to configuration values.
"""

import os
from pathlib import Path
from typing import List, Optional

from dotenv import load_dotenv


class Config:
    """Application configuration loaded from environment variables."""

    def __init__(self):
        # Load .env file
        env_path = Path(__file__).parent / ".env"
        load_dotenv(env_path)

        # Application Settings
        self.APP_NAME = os.getenv("APP_NAME", "Orbit")
        self.APP_VERSION = os.getenv("APP_VERSION", "1.0.0")
        self.ENVIRONMENT = os.getenv("ENVIRONMENT", "development")

        # Backend API Configuration
        self.API_HOST = os.getenv("API_HOST", "127.0.0.1")
        self.API_PORT = int(os.getenv("API_PORT", "8000"))
        self.API_URL = os.getenv("API_URL", "http://localhost:8000")
        
        # Parse CORS origins
        cors_origins_str = os.getenv("CORS_ORIGINS", '["http://localhost:3000"]')
        self.CORS_ORIGINS = self._parse_list(cors_origins_str)
        
        # For development, allow all origins so Flutter web (random port) can connect
        if os.getenv("ENVIRONMENT", "development") == "development":
            self.CORS_ORIGINS = ["*"]


        # Database Configuration
        self.DATABASE_URL = os.getenv(
            "DATABASE_URL", "sqlite:///./orbit.db"
        )

        # Security Settings
        self.SECRET_KEY = os.getenv("SECRET_KEY")
        if not self.SECRET_KEY and self.ENVIRONMENT == "production":
            raise ValueError(
                "SECRET_KEY must be set in production environment!"
            )
        self.ALGORITHM = os.getenv("ALGORITHM", "HS256")
        self.ACCESS_TOKEN_EXPIRE_MINUTES = int(
            os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "30")
        )
        self.REFRESH_TOKEN_EXPIRE_DAYS = int(
            os.getenv("REFRESH_TOKEN_EXPIRE_DAYS", "30")
        )

        # Redis Configuration
        self.REDIS_URL = os.getenv("REDIS_URL", "redis://localhost:6379")
        self.USE_REDIS = os.getenv("USE_REDIS", "false").lower() == "true"

        # Email Configuration
        self.SMTP_HOST = os.getenv("SMTP_HOST", "")
        self.SMTP_PORT = os.getenv("SMTP_PORT", "587")
        self.SMTP_USER = os.getenv("SMTP_USER", "")
        self.SMTP_PASSWORD = os.getenv("SMTP_PASSWORD", "")
        self.SMTP_FROM = os.getenv("SMTP_FROM", "")
        self.USE_EMAIL = os.getenv("USE_EMAIL", "false").lower() == "true"

        # Firebase Configuration
        self.FIREBASE_PROJECT_ID = os.getenv("FIREBASE_PROJECT_ID", "")
        self.FIREBASE_CREDENTIALS_PATH = os.getenv(
            "FIREBASE_CREDENTIALS_PATH", "./firebase-credentials.json"
        )
        self.USE_FCM = os.getenv("USE_FCM", "false").lower() == "true"

        # Monitoring
        self.SENTRY_DSN = os.getenv("SENTRY_DSN", "")
        self.USE_SENTRY = os.getenv("USE_SENTRY", "false").lower() == "true"

        # Frontend Configuration
        self.FLUTTER_APP_PACKAGE = os.getenv(
            "FLUTTER_APP_PACKAGE", "com.orbit.wellness"
        )
        self.FLUTTER_APP_ID = os.getenv("FLUTTER_APP_ID", "io.orbit.app")

    @staticmethod
    def _parse_list(value: str) -> List[str]:
        """Parse a comma-separated or JSON-like list string."""
        if not value:
            return []
        
        # Remove brackets and quotes if present
        value = value.strip().strip("[]")
        if not value:
            return []
        
        # Split by comma and clean up
        items = [item.strip().strip('"\'') for item in value.split(",")]
        return [item for item in items if item]


# Global config instance
config = Config()


def get_config() -> Config:
    """Get the global configuration instance."""
    return config
