from fastapi import FastAPI
from fastapi import Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import sentry_sdk
from sentry_sdk.integrations.fastapi import FastApiIntegration

from .config import config, get_config
from .database import Base, engine
from .routers.analytics import router as analytics_router
from .routers.auth import router as auth_router
from .routers.career import router as career_router
from .routers.finance import router as finance_router
from .routers.health import router as health_router
from .routers.insights import router as insights_router
from .routers.journal import router as journal_router
from .routers.circles import router as circles_router
from .utils import AuthenticationException
from .utils import AuthorizationException
from .utils import ConflictException
from .utils import DatabaseException
from .utils import ExportException
from .utils import NotFoundException
from .utils import OrbitException
from .utils import RateLimitException
from .utils import ValidationException

# Initialize Sentry for error tracking in production
if config.USE_SENTRY and config.SENTRY_DSN:
    sentry_sdk.init(
        dsn=config.SENTRY_DSN,
        integrations=[FastApiIntegration()],
        traces_sample_rate=1.0,
        profiles_sample_rate=1.0,
        environment=config.ENVIRONMENT,
    )

# API Versioning
API_V1_PREFIX = "/api/v1"

app = FastAPI(
    title=config.APP_NAME,
    version=config.APP_VERSION,
    description="Orbit Wellness Platform - Backend API",
)

# Custom logging middleware
@app.middleware("http")
async def log_requests(request: Request, call_next):
    print(f"Incoming request: {request.method} {request.url}")
    print(f"Headers: {request.headers}")
    response = await call_next(request)
    print(f"Response status: {response.status_code}")
    return response

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)



@app.exception_handler(OrbitException)
async def orbit_exception_handler(request: Request, exc: OrbitException):
    """Handle custom Orbit exceptions."""
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "error": exc.error_code,
            "message": exc.message,
            "detail": exc.detail,
        },
    )


@app.on_event("startup")
def on_startup() -> None:
    from . import models  # noqa: F401
    from .database import SessionLocal
    from datetime import datetime, timedelta

    # Create database tables
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        # ── Circles seed ────────────────────────────────────────────────
        if db.query(models.Circle).count() == 0:
            default_circles = [
                models.Circle(name="Wellness Warriors", description="A safe space to share your mental wellness journey, coping strategies, and daily wins.", category="wellness"),
                models.Circle(name="Finance Focus", description="Discuss budgeting tips, savings goals, and financial milestones with others on the same path.", category="finance"),
                models.Circle(name="Health Huddle", description="Share fitness routines, nutrition advice, sleep tips, and celebrate healthy habits.", category="health"),
                models.Circle(name="Career Climbers", description="Navigate career growth, skill development, job search strategies, and professional wins.", category="career"),
                models.Circle(name="Mindfulness Matters", description="Explore meditation, gratitude, journaling prompts, and mindful living practices.", category="mindfulness"),
            ]
            db.add_all(default_circles)
            db.commit()

        # Only seed demo data for existing users (user_id = 3 = Atul)
        demo_user = db.query(models.User).filter(models.User.id == 3).first()
        if not demo_user:
            db.close()
            return

        # ── Journal seed ─────────────────────────────────────────────────
        if db.query(models.JournalEntry).filter(models.JournalEntry.user_id == 3).count() == 0:
            now = datetime.utcnow()
            journal_entries = [
                models.JournalEntry(
                    user_id=3, date=now - timedelta(days=0, hours=2),
                    content="Today was surprisingly productive. Finished the Orbit app features I've been working on, had a solid workout, and even cooked dinner instead of ordering out. Sometimes I forget how much better I feel when I stick to my routine.",
                    mood="great", tags="productivity,wellness,win", sentiment_score=0.82,
                ),
                models.JournalEntry(
                    user_id=3, date=now - timedelta(days=1, hours=3),
                    content="Struggled to focus today. My mind kept jumping between tasks and I got frustrated. I know it's just one of those days but it still gets to me. Tomorrow I'll start with the hardest task first before checking messages.",
                    mood="neutral", tags="focus,reflection,growth", sentiment_score=0.12,
                ),
                models.JournalEntry(
                    user_id=3, date=now - timedelta(days=2, hours=1),
                    content="Had a great call with an old friend. We haven't spoken in months and it felt like no time had passed at all. Reminded me to invest more in the relationships that matter — not just work.",
                    mood="good", tags="gratitude,connection,people", sentiment_score=0.68,
                ),
                models.JournalEntry(
                    user_id=3, date=now - timedelta(days=4, hours=5),
                    content="Skipped the gym for the third time this week. I keep telling myself I'll go tomorrow. I need to stop treating rest as guilt and start building actual accountability. Setting an alarm for 6 AM, no excuses.",
                    mood="bad", tags="health,discipline,accountability", sentiment_score=-0.25,
                ),
                models.JournalEntry(
                    user_id=3, date=now - timedelta(days=6, hours=4),
                    content="Meditated for 15 minutes this morning — the longest I've done in months. The goal isn't to silence thoughts, it's to notice them without reacting. One breath at a time. Might be my new Sunday ritual.",
                    mood="great", tags="mindfulness,meditation,morning", sentiment_score=0.74,
                ),
            ]
            db.add_all(journal_entries)
            db.commit()

        # ── Finance seed ─────────────────────────────────────────────────
        if db.query(models.Transaction).filter(models.Transaction.user_id == 3).count() == 0:
            now = datetime.utcnow()
            transactions = [
                models.Transaction(user_id=3, title="March Salary", amount=45000.0, type="income", category="salary", date=now - timedelta(days=7)),
                models.Transaction(user_id=3, title="Freelance Project", amount=8500.0, type="income", category="freelance", date=now - timedelta(days=5)),
                models.Transaction(user_id=3, title="Savings Deposit", amount=5000.0, type="income", category="savings", date=now - timedelta(days=4)),
                models.Transaction(user_id=3, title="Rent — March", amount=12000.0, type="expense", category="housing", date=now - timedelta(days=7)),
                models.Transaction(user_id=3, title="Groceries", amount=2340.0, type="expense", category="food", date=now - timedelta(days=3)),
                models.Transaction(user_id=3, title="Swiggy / Zomato", amount=840.0, type="expense", category="food", date=now - timedelta(days=2)),
                models.Transaction(user_id=3, title="Gym Membership", amount=999.0, type="expense", category="health", date=now - timedelta(days=6)),
                models.Transaction(user_id=3, title="Online Courses", amount=1499.0, type="expense", category="education", date=now - timedelta(days=1)),
            ]
            db.add_all(transactions)
            db.commit()

        # ── Health vitals seed ───────────────────────────────────────────
        from datetime import date as date_type
        existing_vitals = db.query(models.DailyVitals).filter(models.DailyVitals.user_id == 3).count()
        if existing_vitals == 0:
            today = date_type.today()
            vitals = [
                models.DailyVitals(user_id=3, date=today - timedelta(days=0), sleep_hours=7.5, water_glasses=8, steps=8200, growth_bonus_awarded=True),
                models.DailyVitals(user_id=3, date=today - timedelta(days=1), sleep_hours=6.0, water_glasses=5, steps=4500, growth_bonus_awarded=False),
                models.DailyVitals(user_id=3, date=today - timedelta(days=2), sleep_hours=8.0, water_glasses=9, steps=11000, growth_bonus_awarded=True),
                models.DailyVitals(user_id=3, date=today - timedelta(days=3), sleep_hours=5.5, water_glasses=4, steps=3200, growth_bonus_awarded=False),
                models.DailyVitals(user_id=3, date=today - timedelta(days=4), sleep_hours=7.0, water_glasses=7, steps=7600, growth_bonus_awarded=True),
            ]
            db.add_all(vitals)
            db.commit()

        # ── Career seed ──────────────────────────────────────────────────
        if db.query(models.Course).count() == 0:
            course = models.Course(
                user_id=1,
                title="Flutter & Dart Mastery",
                description="A comprehensive path to building production-quality Flutter apps — from state management to animations and backend integration.",
                progress=0.55,
            )
            db.add(course)
            db.commit()
            db.refresh(course)
            tasks = [
                models.Task(course_id=course.id, title="Dart fundamentals & null safety", is_completed=True, estimated_minutes=90),
                models.Task(course_id=course.id, title="Flutter widgets & layouts", is_completed=True, estimated_minutes=120),
                models.Task(course_id=course.id, title="State management with Riverpod", is_completed=True, estimated_minutes=150),
                models.Task(course_id=course.id, title="Animations & UI polish", is_completed=False, estimated_minutes=120),
                models.Task(course_id=course.id, title="REST API integration & auth", is_completed=False, estimated_minutes=180),
            ]
            db.add_all(tasks)
            db.commit()

        # ── Circle messages seed ─────────────────────────────────────────
        first_circle = db.query(models.Circle).first()
        if first_circle and db.query(models.CircleMessage).filter(models.CircleMessage.circle_id == first_circle.id).count() == 0:
            messages = [
                models.CircleMessage(circle_id=first_circle.id, user_id=3, content="Started journaling daily and it has genuinely changed how I process stress. Just 10 minutes a night makes a difference.", created_at=datetime.utcnow() - timedelta(hours=5)),
                models.CircleMessage(circle_id=first_circle.id, user_id=3, content="Does anyone else find it hard to celebrate small wins? I keep waiting for the 'big moment' instead of appreciating progress.", created_at=datetime.utcnow() - timedelta(hours=2)),
                models.CircleMessage(circle_id=first_circle.id, user_id=3, content="Reminder: a 30% win is still a win 💪 You're doing better than you think.", created_at=datetime.utcnow() - timedelta(minutes=45)),
            ]
            db.add_all(messages)
            db.commit()

    finally:
        db.close()



@app.get("/health")
def health_check():
    return {"status": "Orbit Backend is running"}

@app.get("/")
def read_root():
    return {"message": "Welcome to Orbit Backend API"}


app.include_router(auth_router, prefix="/api/v1")
app.include_router(journal_router, prefix="/api/v1")
app.include_router(finance_router, prefix="/api/v1")
app.include_router(health_router, prefix="/api/v1")
app.include_router(insights_router, prefix="/api/v1")
app.include_router(analytics_router, prefix="/api/v1")
app.include_router(career_router, prefix="/api/v1")
app.include_router(circles_router, prefix="/api/v1")