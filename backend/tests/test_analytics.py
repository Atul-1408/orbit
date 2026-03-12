"""Tests for analytics endpoints."""

import pytest
from datetime import datetime
from fastapi import status

from backend.models import JournalEntry
from backend.models import Transaction
from backend.models import DailyVitals


class TestDashboardMetrics:
    """Test dashboard metrics endpoint."""

    def test_get_dashboard_metrics_success(self, authorized_client):
        """Test getting dashboard metrics."""
        response = authorized_client.get(
            "/api/v1/analytics/dashboard",
            params={"period": "week"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "total_journal_entries" in data
        assert "average_mood" in data
        assert "mood_trend_7d" in data
        assert "total_income" in data
        assert "total_expenses" in data
        assert "balance" in data
        assert "avg_sleep_hours" in data
        assert "avg_water_intake" in data
        assert "avg_steps" in data
        assert "wellness_score" in data
    
    def test_get_dashboard_metrics_monthly(self, authorized_client):
        """Test getting monthly dashboard metrics."""
        response = authorized_client.get(
            "/api/v1/analytics/dashboard",
            params={"period": "month"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert isinstance(data["mood_trend_7d"], list)
    
    def test_get_dashboard_metrics_unauthorized(self, client):
        """Test dashboard without authentication (public endpoint)."""
        # Note: Currently analytics endpoints don't require auth
        # This test documents current behavior
        response = client.get("/api/v1/analytics/dashboard")
        
        # Returns 200 with empty/default data
        assert response.status_code == status.HTTP_200_OK


class TestTrendAnalysis:
    """Test trend analysis endpoints."""

    def test_get_mood_trend(self, authorized_client, db_session):
        """Test getting mood trend analysis."""
        # Add some test journal entries
        for i in range(7):
            entry = JournalEntry(
                date=datetime.now().replace(hour=12, minute=0, second=0) - timedelta(days=i),
                content=f"Test entry {i}",
                mood="neutral",
                tags="test",
                sentiment_score=0.5 - (i * 0.1),
            )
            db_session.add(entry)
        db_session.commit()
        
        response = authorized_client.get(
            "/api/v1/analytics/trend/mood",
            params={"period": "week"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "metric" in data
        assert "period" in data
        assert "data_points" in data
        assert "trend_direction" in data
        assert "change_percentage" in data
        assert data["metric"] == "mood"
    
    def test_get_finance_trend(self, authorized_client, db_session):
        """Test getting finance trend analysis."""
        # Add some test transactions
        for i in range(5):
            txn = Transaction(
                title=f"Test transaction {i}",
                amount=100.0 + (i * 10),
                type="expense" if i % 2 == 0 else "income",
                category="test",
                date=datetime.now().replace(hour=12, minute=0, second=0) - timedelta(days=i),
            )
            db_session.add(txn)
        db_session.commit()
        
        response = authorized_client.get(
            "/api/v1/analytics/trend/finance",
            params={"period": "month"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["metric"] == "finance"
    
    def test_get_sleep_trend(self, authorized_client, db_session):
        """Test getting sleep trend analysis."""
        # Add some test vitals
        for i in range(7):
            vital = DailyVitals(
                user_id=1,
                date=(datetime.now().date() - timedelta(days=i)),
                sleep_hours=7.5 - (i * 0.2),
                water_glasses=8,
                steps=8000,
            )
            db_session.add(vital)
        db_session.commit()
        
        response = authorized_client.get(
            "/api/v1/analytics/trend/sleep",
            params={"period": "week"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["metric"] == "sleep"
    
    def test_get_trend_invalid_metric(self, authorized_client):
        """Test getting trend for invalid metric."""
        response = authorized_client.get(
            "/api/v1/analytics/trend/invalid_metric",
            params={"period": "week"},
        )
        
        assert response.status_code == status.HTTP_404_NOT_FOUND


class TestExportData:
    """Test data export functionality."""

    def test_export_journal_csv(self, authorized_client, db_session):
        """Test exporting journal data to CSV."""
        # Add test journal entry
        entry = JournalEntry(
            date=datetime.now(),
            content="Test journal entry for export",
            mood="happy",
            tags="test,export",
            sentiment_score=0.8,
        )
        db_session.add(entry)
        db_session.commit()
        
        start_date = datetime.now() - timedelta(days=30)
        end_date = datetime.now()
        
        response = authorized_client.post(
            "/api/v1/analytics/export",
            json={
                "format": "csv",
                "data_type": "journal",
                "start_date": start_date.isoformat(),
                "end_date": end_date.isoformat(),
            },
        )
        
        assert response.status_code == status.HTTP_200_OK
        assert response.headers["content-type"] == "text/csv; charset=utf-8"
        assert "Content-Disposition" in response.headers
    
    def test_export_finance_csv(self, authorized_client, db_session):
        """Test exporting finance data to CSV."""
        # Add test transaction
        txn = Transaction(
            title="Test Expense",
            amount=50.0,
            type="expense",
            category="food",
            date=datetime.now(),
        )
        db_session.add(txn)
        db_session.commit()
        
        start_date = datetime.now() - timedelta(days=30)
        end_date = datetime.now()
        
        response = authorized_client.post(
            "/api/v1/analytics/export",
            json={
                "format": "csv",
                "data_type": "finance",
                "start_date": start_date.isoformat(),
                "end_date": end_date.isoformat(),
            },
        )
        
        assert response.status_code == status.HTTP_200_OK
        assert response.headers["content-type"] == "text/csv; charset=utf-8"
    
    def test_export_all_data(self, authorized_client, db_session):
        """Test exporting all data types."""
        start_date = datetime.now() - timedelta(days=30)
        end_date = datetime.now()
        
        response = authorized_client.post(
            "/api/v1/analytics/export",
            json={
                "format": "csv",
                "data_type": "all",
                "start_date": start_date.isoformat(),
                "end_date": end_date.isoformat(),
            },
        )
        
        assert response.status_code == status.HTTP_200_OK
        assert response.headers["content-type"] == "text/csv; charset=utf-8"


class TestWellnessCorrelations:
    """Test wellness correlation analysis."""

    def test_get_correlations_success(self, authorized_client):
        """Test getting wellness correlations."""
        response = authorized_client.get(
            "/api/v1/analytics/summary/correlations",
            params={"period": "month"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert "period" in data
        assert "correlations" in data
        assert "recommendations" in data
    
    def test_get_correlations_weekly(self, authorized_client):
        """Test getting weekly correlations."""
        response = authorized_client.get(
            "/api/v1/analytics/summary/correlations",
            params={"period": "weekly"},
        )
        
        assert response.status_code == status.HTTP_200_OK
        data = response.json()
        assert data["period"] == "weekly"


# Import timedelta for the tests
from datetime import timedelta
