"""Tests for finance endpoints."""

from fastapi import status


def test_list_transactions_requires_auth(client):
    response = client.get("/api/v1/finance/transactions")

    assert response.status_code == status.HTTP_401_UNAUTHORIZED


def test_create_transaction_success(authorized_client):
    response = authorized_client.post(
        "/api/v1/finance/transactions",
        json={
            "title": "Test Transaction",
            "amount": 100.0,
            "type": "expense",
            "category": "food",
        },
    )

    assert response.status_code == status.HTTP_200_OK
    data = response.json()
    assert data["title"] == "Test Transaction"
    assert data["amount"] == 100.0
    assert data["type"] == "expense"
    assert data["category"] == "food"


def test_list_transactions_returns_created_transaction(authorized_client):
    authorized_client.post(
        "/api/v1/finance/transactions",
        json={
            "title": "Salary",
            "amount": 5000.0,
            "type": "income",
            "category": "salary",
        },
    )

    response = authorized_client.get("/api/v1/finance/transactions")

    assert response.status_code == status.HTTP_200_OK
    data = response.json()
    assert len(data) == 1
    assert data[0]["title"] == "Salary"


def test_finance_summary_returns_expected_totals(authorized_client):
    authorized_client.post(
        "/api/v1/finance/transactions",
        json={
            "title": "Salary",
            "amount": 5000.0,
            "type": "income",
            "category": "salary",
        },
    )
    authorized_client.post(
        "/api/v1/finance/transactions",
        json={
            "title": "Rent",
            "amount": 1500.0,
            "type": "expense",
            "category": "housing",
        },
    )

    response = authorized_client.get("/api/v1/finance/summary")

    assert response.status_code == status.HTTP_200_OK
    data = response.json()
    assert data["total_income"] == 5000.0
    assert data["total_expense"] == 1500.0
    assert data["balance"] == 3500.0
