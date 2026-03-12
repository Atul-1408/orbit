from backend.database import SessionLocal, engine, Base
from backend.models import User
from backend.utils.auth import get_password_hash

# Create tables
Base.metadata.create_all(bind=engine)

# Test creating a user
db = SessionLocal()
try:
    hashed = get_password_hash("test123")
    print(f"Password hashed successfully: {hashed[:20]}...")
    
    user = User(
        username="direct_test",
        email=None,
        hashed_password=hashed,
        growth_score=0.0,
        is_active=True
    )
    
    db.add(user)
    db.commit()
    db.refresh(user)
    
    print(f"✅ User created successfully! ID: {user.id}, Username: {user.username}")
except Exception as e:
    print(f"❌ Error: {e}")
    import traceback
    traceback.print_exc()
finally:
    db.close()
