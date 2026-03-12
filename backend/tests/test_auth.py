"""Tests for authentication endpoints."""

import pytest
from fastapi import status


class TestUserRegistration:
    """Test user registration functionality."""

    def test_register_user_success(self, client):
        """Test successful user registration."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "newuser",
                "email": "newuser@example.com",
                "password": "SecurePass123!",
                "is_active": True,
            },
        )
        
        assert response.status_code == status.HTTP_201_CREATED
        data = response.json()
        assert data["username"] == "newuser"
        assert data["email"] == "newuser@example.com"
        assert "id" in data
        assert "growth_score" in data
    
    def test_register_user_duplicate_username(self, client, test_user):
        """Test registration fails with duplicate username."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "testuser",
                "email": "different@example.com",
                "password": "SecurePass123!",
            },
        )
        
        assert response.status_code == status.HTTP_409_CONFLICT
    
    def test_register_user_duplicate_email(self, client, test_user):
        """Test registration fails with duplicate email."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "differentuser",
                "email": "test@example.com",
                "password": "SecurePass123!",
            },
        )
        
        assert response.status_code == status.HTTP_409_CONFLICT
    
    def test_register_user_weak_password(self, client):
        """Test registration fails with weak password."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "weakpass",
                "email": "weak@example.com",
                "password": "weak",
            },
        )
        
        assert response.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY
        assert "Password too weak" in response.json()["detail"]
    
    def test_register_user_invalid_username(self, client):
        """Test registration fails with invalid username format."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "ab",  # Too short
                "email": "test@example.com",
                "password": "SecurePass123!",
            },
        )
        
        assert response.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY
    
    def test_register_user_invalid_email(self, client):
        """Test registration fails with invalid email format."""
        response = client.post(
            "/api/v1/auth/register",
            json={
                "username": "validuser",
                "email": "invalid-email",
                "password": "SecurePass123!",
            },
        )
        
        assert response.status_code == status.HTTP_422_UNPROCESSABLE_ENTITY


class TestUserLogin:
    """Test user login functionality."""

    def test_login_success(self, client, test_user):
        """Test successful login."""
        response = client.post(
            "/api/v1/auth/login",
            data={"username": "testuser", "password": "Test123!@#"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "access_token" in data
        assert "refresh_token" in data
        assert data["token_type"] == "bearer"
    
    def test_login_wrong_username(self, client):
        """Test login with non-existent username."""
        response = client.post(
            "/api/v1/auth/login",
            data={"username": "nonexistent", "password": "Test123!@#"},
        )
        
        assert response.status_code == status.HTTP_401_UNAUTHORIZED
    
    def test_login_wrong_password(self, client, test_user):
        """Test login with wrong password."""
        response = client.post(
            "/api/v1/auth/login",
            data={"username": "testuser", "password": "WrongPassword123!"},
        )
        
        assert response.status_code == status.HTTP_401_UNAUTHORIZED
    
    def test_login_inactive_user(self, client, db_session):
        """Test login with inactive user account."""
        from backend.models import User
        from backend.utils.auth import get_password_hash
        
        user = User(
            username="inactiveuser",
            email="inactive@example.com",
            hashed_password=get_password_hash("Test123!@#"),
            is_active=False,
        )
        db_session.add(user)
        db_session.commit()
        
        response = client.post(
            "/api/v1/auth/login",
            data={"username": "inactiveuser", "password": "Test123!@#"},
        )
        
        assert response.status_code == status.HTTP_400_BAD_REQUEST


class TestTokenRefresh:
    """Test token refresh functionality."""

    def test_refresh_token_success(self, client, test_user):
        """Test successful token refresh."""
        # First login to get tokens
        login_response = client.post(
            "/api/v1/auth/login",
            data={"username": "testuser", "password": "Test123!@#"},
        )
        tokens = login_response.json()
        refresh_token = tokens["refresh_token"]
        
        # Refresh the token - send as form data
        refresh_response = client.post(
            "/api/v1/auth/refresh",
            data={"refresh_token": refresh_token},
        )
        
        assert refresh_response.status_code == status.HTTP_200_OK
        data = refresh_response.json()
        assert "access_token" in data
        assert data["token_type"] == "bearer"
    
    def test_refresh_token_invalid(self, client):
        """Test refresh with invalid token."""
        response = client.post(
            "/api/v1/auth/refresh",
            data={"refresh_token": "invalid_token"},
        )
        
        assert response.status_code == status.HTTP_401_UNAUTHORIZED
    
    def test_refresh_token_expired(self, client):
        """Test refresh with expired token."""
        # Use an obviously fake token format
        response = client.post(
            "/api/v1/auth/refresh",
            data={"refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.expired"},
        )
        
        assert response.status_code in [status.HTTP_401_UNAUTHORIZED, status.HTTP_422_UNPROCESSABLE_ENTITY]


class TestGetCurrentUser:
    """Test get current user endpoint."""

    def test_get_current_user_success(self, authorized_client):
        """Test getting current authenticated user."""
        response = authorized_client.get("/api/v1/auth/me")
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["username"] == "testuser"
        assert data["email"] == "test@example.com"
        assert "id" in data
    
    def test_get_current_user_unauthorized(self, client):
        """Test getting current user without authentication."""
        response = client.get("/api/v1/auth/me")
        
        assert response.status_code == status.HTTP_401_UNAUTHORIZED
