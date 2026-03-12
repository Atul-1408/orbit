from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import List
from ..database import get_db
from ..models import Course, Task
from ..routers.auth import get_current_user
from .. import schemas

router = APIRouter(prefix="/career", tags=["career"])

@router.get("/courses", response_model=List[schemas.CourseResponse])
def list_courses(
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """List all courses for the current user."""
    return db.query(Course).filter(Course.user_id == current_user.id).all()

@router.post("/courses", response_model=schemas.CourseResponse)
def create_course(
    course: schemas.CourseCreate,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Create a new course."""
    db_course = Course(**course.dict(), user_id=current_user.id)
    db.add(db_course)
    db.commit()
    db.refresh(db_course)
    return db_course

@router.post("/tasks", response_model=schemas.CourseResponse)
def add_task(
    task: schemas.TaskCreate,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Add a task to a course."""
    # Verify course belongs to user
    course = db.query(Course).filter(
        Course.id == task.course_id, 
        Course.user_id == current_user.id
    ).first()
    
    if not course:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Course not found")

    db_task = Task(**task.dict())
    db.add(db_task)
    db.commit()
    db.refresh(course)
    return course

@router.patch("/tasks/{task_id}", response_model=schemas.TaskResponse)
def update_task(
    task_id: int,
    task_update: schemas.TaskUpdate,
    db: Session = Depends(get_db),
    current_user: schemas.UserResponse = Depends(get_current_user)
):
    """Update a task (e.g. toggle completion)."""
    db_task = db.query(Task).join(Course).filter(
        Task.id == task_id,
        Course.user_id == current_user.id
    ).first()

    if not db_task:
        from fastapi import HTTPException
        raise HTTPException(status_code=404, detail="Task not found")

    update_data = task_update.dict(exclude_unset=True)
    for key, value in update_data.items():
        setattr(db_task, key, value)

    db.commit()
    
    # Recalculate course progress
    course = db_task.course
    total_tasks = len(course.tasks)
    if total_tasks > 0:
        completed_tasks = sum(1 for t in course.tasks if t.is_completed)
        course.progress = completed_tasks / total_tasks
        db.commit()

    db.refresh(db_task)
    return db_task
