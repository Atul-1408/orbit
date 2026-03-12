import pytest
from backend.models import Course, Task

def test_create_course(authorized_client):
    """Test creating a new course."""
    response = authorized_client.post(
        "/api/v1/career/courses",
        json={"title": "Test Course", "description": "Test Description"}
    )
    assert response.status_code == 200
    data = response.json()
    assert data["title"] == "Test Course"
    assert "id" in data

def test_get_courses(authorized_client):
    """Test retrieving courses."""
    # Create one first
    authorized_client.post(
        "/api/v1/career/courses",
        json={"title": "Test Course", "description": "Test Description"}
    )
    
    response = authorized_client.get("/api/v1/career/courses")
    assert response.status_code == 200
    data = response.json()
    assert len(data) >= 1
    assert data[0]["title"] == "Test Course"

def test_add_task(authorized_client):
    """Test adding a task to a course."""
    # Create course
    course_resp = authorized_client.post(
        "/api/v1/career/courses",
        json={"title": "Task Course", "description": "Desc"}
    )
    course_id = course_resp.json()["id"]
    
    # Add task
    response = authorized_client.post(
        "/api/v1/career/tasks",
        json={
            "course_id": course_id,
            "title": "Sub Task",
            "estimated_minutes": 30
        }
    )
    assert response.status_code == 200
    data = response.json()
    assert data["title"] == "Task Course"
    assert len(data["tasks"]) == 1
    assert data["tasks"][0]["title"] == "Sub Task"

def test_toggle_task(authorized_client):
    """Test toggling task completion status."""
    # Create course and task
    course_resp = authorized_client.post(
        "/api/v1/career/courses",
        json={"title": "Toggle Course", "description": "Desc"}
    )
    course_id = course_resp.json()["id"]
    
    task_resp = authorized_client.post(
        "/api/v1/career/tasks",
        json={
            "course_id": course_id,
            "title": "Toggle Task"
        }
    )
    task_id = task_resp.json()["tasks"][0]["id"]
    
    # Toggle (Patch)
    response = authorized_client.patch(
        f"/api/v1/career/tasks/{task_id}",
        json={"is_completed": True}
    )
    assert response.status_code == 200
    assert response.json()["is_completed"] is True
