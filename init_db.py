"""Initialize the Orbit database with all tables"""
from backend.database import Base, engine
from backend.models import User, Transaction, Course, Task, DailyVitals, JournalEntry

# Create all tables
Base.metadata.create_all(bind=engine)
print("✅ Database initialized successfully!")
print("Tables created: users, transactions, courses, tasks, daily_vitals, journal_entries")
