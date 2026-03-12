import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_all
from orbit.backend.main import app
from orbit.backend.database import Base, engine, get_db

client = TestClient(app)

def test_finance_transactions_get():
    # Attempt to call the new endpoint
    # Note: This might require auth depending on how strict the test environment is
    # For a quick check, we'll see if it at least doesn't 404
    response = client.get("/api/v1/finance/transactions")
    # If it's 401, it means the route exists but needs auth (which is better than 404)
    assert response.status_code != 404

def test_finance_transactions_post():
    response = client.post("/api/v1/finance/transactions", json={
        "title": "Test Transaction",
        "amount": 100.0,
        "type": "expense",
        "category": "Food"
    })
    assert response.status_code != 404
