# 🚀 Orbit Backend - Setup Guide

## Prerequisites

- Python 3.9 or higher
- pip (Python package manager)
- Virtual environment tool (venv or virtualenv)

## Quick Start

### 1. Clone and Setup

```bash
cd orbit/backend

# Create virtual environment
python -m venv venv

# Activate virtual environment
# Windows:
venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate
```

### 2. Install Dependencies

```bash
pip install -r requirements.txt
```

### 3. Environment Configuration

**IMPORTANT:** Never commit `.env` files to version control!

```bash
# Copy the example environment file
copy .env.example .env  # Windows
cp .env.example .env    # macOS/Linux
```

Edit `.env` and configure:

```bash
# Required Settings
SECRET_KEY=generate-with-python -c "import secrets; print(secrets.token_urlsafe(32))"
DATABASE_URL=sqlite+aiosqlite:///./orbit.db
ENVIRONMENT=development

# Optional Settings
USE_REDIS=false
USE_EMAIL=false
USE_FCM=false
USE_SENTRY=false
```

### 4. Initialize Database

```bash
# Run database initialization
python init_db.py
```

### 5. Run the Server

```bash
# Development mode
uvicorn backend.main:app --reload --host 127.0.0.1 --port 8000

# Production mode
uvicorn backend.main:app --host 0.0.0.0 --port 8000 --workers 4
```

Access the API documentation at:
- Swagger UI: http://localhost:8000/api/docs
- ReDoc: http://localhost:8000/api/redoc

---

## Environment Variables Reference

### Application Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `APP_NAME` | Orbit | Application name |
| `APP_VERSION` | 1.0.0 | API version |
| `ENVIRONMENT` | development | Environment (development/staging/production) |

### Security Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `SECRET_KEY` | **REQUIRED** | JWT signing key (generate randomly) |
| `ALGORITHM` | HS256 | JWT algorithm |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | 30 | Access token lifetime |
| `REFRESH_TOKEN_EXPIRE_DAYS` | 30 | Refresh token lifetime |

### Database Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `DATABASE_URL` | sqlite+aiosqlite:///./orbit.db | Database connection string |

**Examples:**
- SQLite: `sqlite+aiosqlite:///./orbit.db`
- PostgreSQL: `postgresql+asyncpg://user:password@localhost:5432/orbit`

### CORS Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `CORS_ORIGINS` | `["http://localhost:3000"]` | Allowed origins |

### Redis (Optional)

| Variable | Default | Description |
|----------|---------|-------------|
| `REDIS_URL` | redis://localhost:6379 | Redis connection URL |
| `USE_REDIS` | false | Enable Redis caching |

### Email (Optional)

| Variable | Default | Description |
|----------|---------|-------------|
| `SMTP_HOST` | - | SMTP server host |
| `SMTP_PORT` | 587 | SMTP server port |
| `SMTP_USER` | - | SMTP username |
| `SMTP_PASSWORD` | - | SMTP password |
| `SMTP_FROM` | - | From email address |
| `USE_EMAIL` | false | Enable email features |

### Firebase Cloud Messaging (Optional)

| Variable | Default | Description |
|----------|---------|-------------|
| `FIREBASE_PROJECT_ID` | - | Firebase project ID |
| `FIREBASE_CREDENTIALS_PATH` | ./firebase-credentials.json | Credentials file path |
| `USE_FCM` | false | Enable push notifications |

### Monitoring (Optional)

| Variable | Default | Description |
|----------|---------|-------------|
| `SENTRY_DSN` | - | Sentry DSN for error tracking |
| `USE_SENTRY` | false | Enable Sentry integration |

---

## API Versioning

The API uses URL versioning with the prefix `/api/v1/`.

**Example Endpoints:**
- `POST /api/v1/auth/register`
- `POST /api/v1/auth/login`
- `GET /api/v1/journal/entries`
- `POST /api/v1/health/today`

All new endpoints should follow this versioning pattern.

---

## Running Tests

```bash
# Run all tests
pytest

# Run with coverage
pytest --cov=backend --cov-report=html

# Run specific test file
pytest tests/test_auth.py

# Run with verbose output
pytest -v
```

---

## Production Deployment

### Using Docker (Recommended)

```bash
# Build Docker image
docker build -t orbit-backend .

# Run container
docker run -d -p 8000:8000 \
  -e SECRET_KEY=your-secret-key \
  -e DATABASE_URL=your-db-url \
  -e ENVIRONMENT=production \
  orbit-backend
```

### Using Gunicorn

```bash
gunicorn backend.main:app \
  --workers 4 \
  --worker-class uvicorn.workers.UvicornWorker \
  --bind 0.0.0.0:8000
```

---

## Troubleshooting

### Issue: SECRET_KEY not set error

**Solution:** Generate a random secret key:
```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```
Add it to your `.env` file:
```
SECRET_KEY=generated-key-here
```

### Issue: Database connection errors

**Solution:** Check your `DATABASE_URL` format:
- SQLite: Use forward slashes in path
- PostgreSQL: Ensure credentials are correct

### Issue: CORS errors

**Solution:** Update `CORS_ORIGINS` in `.env`:
```
CORS_ORIGINS=["http://localhost:3000","http://your-frontend.com"]
```

### Issue: Module not found

**Solution:** Ensure you're running from the project root and virtual environment is activated:
```bash
cd orbit
python -m venv venv
venv\Scripts\activate  # Windows
pip install -r backend/requirements.txt
```

---

## Additional Resources

- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [SQLAlchemy Documentation](https://docs.sqlalchemy.org/)
- [Pydantic Documentation](https://docs.pydantic.dev/)
- [Python-dotenv Documentation](https://saurabh-kumar.com/python-dotenv/)

---

**Need Help?** Check the main README.md or open an issue on GitHub.
