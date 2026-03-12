"""Pytest configuration and fixtures for Orbit backend tests."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from backend.database import Base
from backend.database import get_db
from backend.main import app
from backend.models import User
from backend.utils.auth import get_password_hash


# Use in-memory SQLite for testing
SQLALCHEMY_TEST_DATABASE_URL = "sqlite:///:memory:"


@pytest.fixture(scope="function")
def db_session():
    """Create a fresh database session for each test."""
    engine = create_engine(
        SQLALCHEMY_TEST_DATABASE_URL,
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    
    # Create all tables
    Base.metadata.create_all(bind=engine)
    
    # Create a session
    TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    session = TestingSessionLocal()
    
    try:
        yield session
    finally:
        session.close()
    
    # Drop all tables
    Base.metadata.drop_all(bind=engine)


@pytest.fixture(scope="function")
def client(db_session):
    """Create a test client with database dependency override."""
    from backend import database
    
    # Store originals
    orig_engine = database.engine
    orig_session = database.SessionLocal
    
    def override_get_db():
        try:
            yield db_session
        finally:
            pass
    
    # Override the dependency and globals
    app.dependency_overrides[get_db] = override_get_db
    database.engine = db_session.get_bind()
    database.SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=database.engine)
    
    try:
        with TestClient(app) as test_client:
            yield test_client
    finally:
        # Clean up overrides and restore globals
        app.dependency_overrides.clear()
        database.engine = orig_engine
        database.SessionLocal = orig_session


@pytest.fixture
def test_user(db_session):
    """Create a test user in the database."""
    user = User(
        username="testuser",
        email="test@example.com",
        hashed_password=get_password_hash("Test123!@#"),
        growth_score=0.0,
        is_active=True,
    )
    db_session.add(user)
    db_session.commit()
    db_session.refresh(user)
    return user


@pytest.fixture
def auth_token(client, test_user):
    """Get an authentication token for the test user."""
    response = client.post(
        "/api/v1/auth/login",
        data={"username": "testuser", "password": "Test123!@#"},
    )
    return response.json()["access_token"]


@pytest.fixture
def authorized_client(client, auth_token):
    """Create an authorized test client with authentication headers."""
    client.headers = {
        **client.headers,
        "Authorization": f"Bearer {auth_token}",
    }
    return client
