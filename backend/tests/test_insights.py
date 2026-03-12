"""Tests for insights and goals endpoints."""

import pytest
from datetime import datetime
from datetime import timedelta
from fastapi import status

from backend.models import Goal


class TestWellnessReport:
    """Test wellness report generation."""

    def test_get_wellness_report_weekly(self, authorized_client):
        """Test getting weekly wellness report."""
        response = authorized_client.get(
            "/api/v1/insights/wellness-report",
            params={"period": "weekly"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "period" in data
        assert "overall_score" in data
        assert "insights" in data
        assert "mood_trend" in data
        assert data["period"] == "weekly"
    
    def test_get_wellness_report_monthly(self, authorized_client):
        """Test getting monthly wellness report."""
        response = authorized_client.get(
            "/api/v1/insights/wellness-report",
            params={"period": "monthly"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["period"] == "monthly"
    
    def test_get_wellness_report_unauthorized(self, client):
        """Test wellness report without authentication (public endpoint)."""
        # Note: Currently insights endpoints don't require auth
        # This test documents current behavior
        response = client.get("/api/v1/insights/wellness-report")
        
        # Returns 200 with default data
        assert response.status_code == status.HTTP_200_OK


class TestSentimentAnalysis:
    """Test text sentiment analysis."""

    def test_analyze_positive_text(self, authorized_client):
        """Test analyzing positive text."""
        response = authorized_client.post(
            "/api/v1/insights/analyze-text",
            params={"text": "I feel wonderful and happy today!"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "polarity" in data
        assert "label" in data
        assert "confidence" in data
    
    def test_analyze_negative_text(self, authorized_client):
        """Test analyzing negative text."""
        response = authorized_client.post(
            "/api/v1/insights/analyze-text",
            params={"text": "I feel terrible and sad today."},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "polarity" in data
        assert "label" in data
    
    def test_analyze_neutral_text(self, authorized_client):
        """Test analyzing neutral text."""
        response = authorized_client.post(
            "/api/v1/insights/analyze-text",
            params={"text": "The weather is okay."},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "polarity" in data


class TestGoals:
    """Test goal management functionality."""

    def test_create_goal_success(self, authorized_client):
        """Test creating a new goal."""
        goal_data = {
            "title": "Exercise Regularly",
            "description": "Work out 3 times per week",
            "target_value": 12.0,  # 12 weeks
            "unit": "weeks",
            "category": "health",
            "deadline": (datetime.now() + timedelta(days=90)).isoformat(),
        }
        
        response = authorized_client.post(
            "/api/v1/insights/goals",
            json=goal_data,
        )
        
        assert response.status_code == status.HTTP_201_CREATED
        data = response.json()
        assert data["title"] == "Exercise Regularly"
        assert data["category"] == "health"
        assert "id" in data
        assert "progress_percentage" in data
    
    def test_get_goals_all(self, authorized_client, db_session):
        """Test getting all goals."""
        # Create a test goal
        goal = Goal(
            user_id=1,
            title="Save Money",
            description="Save $5000",
            target_value=5000.0,
            current_value=1000.0,
            unit="dollars",
            category="finance",
        )
        db_session.add(goal)
        db_session.commit()
        
        response = authorized_client.get("/api/v1/insights/goals")
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert isinstance(data, list)
        assert len(data) > 0
    
    def test_get_goals_active_only(self, authorized_client, db_session):
        """Test getting only active goals."""
        # Create test goals
        active_goal = Goal(
            user_id=1,
            title="Active Goal",
            description="Currently working on this",
            target_value=100.0,
            current_value=0.0,
            unit="units",
            category="personal",
            is_active=True,
        )
        inactive_goal = Goal(
            user_id=1,
            title="Inactive Goal",
            description="Completed or paused",
            target_value=100.0,
            current_value=0.0,
            unit="units",
            category="personal",
            is_active=False,
        )
        db_session.add(active_goal)
        db_session.add(inactive_goal)
        db_session.commit()
        
        response = authorized_client.get(
            "/api/v1/insights/goals",
            params={"active_only": True},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert all(goal["is_active"] for goal in data)
    
    def test_get_goal_by_id(self, authorized_client, db_session):
        """Test getting a specific goal by ID."""
        goal = Goal(
            user_id=1,
            title="Read Books",
            description="Read 20 books this year",
            target_value=20.0,
            current_value=5.0,
            unit="books",
            category="personal",
        )
        db_session.add(goal)
        db_session.commit()
        
        response = authorized_client.get(f"/api/v1/insights/goals/{goal.id}")
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["id"] == goal.id
        assert data["title"] == "Read Books"
    
    def test_get_goal_not_found(self, authorized_client):
        """Test getting non-existent goal."""
        response = authorized_client.get("/api/v1/insights/goals/99999")
        
        assert response.status_code == status.HTTP_404_NOT_FOUND
    
    def test_update_goal_progress(self, authorized_client, db_session):
        """Test updating goal progress."""
        goal = Goal(
            user_id=1,
            title="Running Goal",
            description="Run 100 miles",
            target_value=100.0,
            current_value=25.0,
            unit="miles",
            category="health",
        )
        db_session.add(goal)
        db_session.commit()
        
        response = authorized_client.patch(
            f"/api/v1/insights/goals/{goal.id}",
            json={"current_value": 50.0},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["current_value"] == 50.0
        assert data["progress_percentage"] == 50.0
    
    def test_delete_goal(self, authorized_client, db_session):
        """Test deleting a goal."""
        goal = Goal(
            user_id=1,
            title="Temporary Goal",
            description="Will be deleted",
            target_value=100.0,
            current_value=0.0,
            unit="units",
            category="personal",
        )
        db_session.add(goal)
        db_session.commit()
        goal_id = goal.id
        
        response = authorized_client.delete(f"/api/v1/insights/goals/{goal_id}")
        
        assert response.status_code == status.HTTP_204_NO_CONTENT
        
        # Verify deletion
        deleted_goal = db_session.query(Goal).filter(Goal.id == goal_id).first()
        assert deleted_goal is None
    
    def test_delete_goal_not_found(self, authorized_client):
        """Test deleting non-existent goal."""
        response = authorized_client.delete("/api/v1/insights/goals/99999")
        
        assert response.status_code == status.HTTP_404_NOT_FOUND
