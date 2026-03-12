"""Debug script to test registration step by step"""

from backend.database import SessionLocal, engine, Base
from backend.models import User
from backend.utils.auth import get_password_hash
from sqlalchemy.exc import SQLAlchemyError

# Create all tables
print("Creating database tables...")
try:
    Base.metadata.create_all(bind=engine)
    print("✅ Tables created successfully!")
except Exception as e:
    print(f"❌ Error creating tables: {e}")
    import traceback
    traceback.print_exc()
    exit(1)

# Test user creation
print("\nTesting user creation...")
db = SessionLocal()
try:
    # Check if user exists
    existing_user = db.query(User).filter(User.username == "testuser").first()
    if existing_user:
        print(f"⚠️  User 'testuser' already exists (ID: {existing_user.id})")
    else:
        print("✓ No existing user found")
    
    # Hash password
    print("\nHashing password...")
    hashed = get_password_hash("test123")
    print(f"✅ Password hashed: {hashed[:30]}...")
    
    # Create user
    print("\nCreating user object...")
    user = User(
        username="testuser",
        email=None,
        hashed_password=hashed,
        growth_score=0.0,
        is_active=True
    )
    print(f"✅ User object created")
    
    print("\nAdding to database...")
    db.add(user)
    
    print("\nCommitting transaction...")
    db.commit()
    db.refresh(user)
    
    print(f"✅ SUCCESS! User created with ID: {user.id}")
    print(f"   Username: {user.username}")
    print(f"   Growth Score: {user.growth_score}")
    
except SQLAlchemyError as e:
    print(f"❌ Database error: {e}")
    import traceback
    traceback.print_exc()
except Exception as e:
    print(f"❌ Unexpected error: {e}")
    import traceback
    traceback.print_exc()
finally:
    db.close()
    print("\nDatabase connection closed.")
