# Environment Configuration Setup Guide

## Overview

Orbit now uses environment variables for secure configuration management. This keeps sensitive data (passwords, API keys, secret keys) out of your codebase.

## Quick Start

### 1. Create Your .env File

```bash
cd orbit/backend
cp .env.example .env
```

### 2. Generate Secret Key

**IMPORTANT:** Generate a secure secret key for production:

```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

Copy the output and add it to your `.env` file:

```env
SECRET_KEY=your-generated-key-here
```

### 3. Configure Database

**Development (SQLite):**
```env
DATABASE_URL=sqlite:///./orbit.db
```

**Production (PostgreSQL):**
```env
DATABASE_URL=postgresql://user:password@localhost:5432/orbit
```

### 4. Email Configuration (Optional)

For password reset emails and notifications:

```env
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=your-email@gmail.com
SMTP_PASSWORD=your-app-password
EMAIL_FROM=noreply@orbit-app.com
```

**Gmail App Password Setup:**
1. Go to Google Account Settings
2. Security → 2-Step Verification
3. App passwords → Generate new password
4. Use this password in SMTP_PASSWORD

### 5. Firebase Cloud Messaging (Optional)

For push notifications:

```env
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-xxxxx@your-project.iam.gserviceaccount.com
```

### 6. Sentry Error Tracking (Optional)

For production error monitoring:

```env
SENTRY_DSN=https://xxxxx@oxxxxx.ingest.sentry.io/xxxxx
USE_SENTRY=True
```

## Environment-Specific Configuration

### Development (.env)

```env
DEBUG=True
ENVIRONMENT=development
LOG_LEVEL=DEBUG
DATABASE_URL=sqlite:///./orbit.db
USE_REDIS=False
```

### Production (.env.production)

```env
DEBUG=False
ENVIRONMENT=production
LOG_LEVEL=INFO
DATABASE_URL=postgresql://...
USE_REDIS=True
SECRET_KEY=<strong-random-key>
```

## Using Settings in Code

### In FastAPI Routes

```python
from backend.config import settings

@router.get("/example")
def example_endpoint():
    if settings.DEBUG:
        # Debug logic
    return {"app_name": settings.APP_NAME}
```

### With Dependency Injection

```python
from backend.config import get_settings, Settings

@router.get("/secure")
def secure_endpoint(settings: Settings = Depends(get_settings)):
    if not settings.USE_SENTRY:
        # Fallback logic
```

## Validation

The settings system validates critical configuration on startup:

```python
from backend.config import settings

# This will raise ValueError if SECRET_KEY is missing in production
settings.validate()
```

## Security Best Practices

✅ **DO:**
- Add `.env` to `.gitignore` (already done)
- Use different secrets for dev/staging/prod
- Rotate secrets regularly
- Use strong database passwords
- Enable Sentry in production

❌ **DON'T:**
- Commit `.env` files to version control
- Use default SECRET_KEY in production
- Share environment variable values
- Hardcode sensitive values in code

## Troubleshooting

### Error: SECRET_KEY must be set

**Solution:** Generate a secret key and add it to `.env`

```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

### Error: DATABASE_URL must be set

**Solution:** Add DATABASE_URL to `.env`

```env
DATABASE_URL=sqlite:///./orbit.db
```

### App won't start

Check logs for specific errors:

```bash
# Run with debug logging
export LOG_LEVEL=DEBUG
uvicorn main:app --reload
```

## Deployment

### Docker Deployment

When deploying with Docker, pass environment variables:

```bash
docker run -d \
  --name orbit \
  -e SECRET_KEY=your-key \
  -e DATABASE_URL=postgresql://... \
  orbit-backend:latest
```

### Docker Compose

```yaml
services:
  backend:
    image: orbit-backend:latest
    env_file:
      - .env.production
    # or
    environment:
      - SECRET_KEY=${SECRET_KEY}
      - DATABASE_URL=${DATABASE_URL}
```

### Cloud Platforms

**Heroku:**
```bash
heroku config:set SECRET_KEY=your-key
heroku config:set DATABASE_URL=postgresql://...
```

**AWS ECS:**
Use AWS Secrets Manager or Parameter Store

**Google Cloud Run:**
Use Secret Manager

## Monitoring

Check which environment you're running in:

```bash
# API endpoint
curl http://localhost:8000/api/v1/health

# Response includes environment info
{
  "status": "healthy",
  "environment": "development",
  "database": "connected"
}
```

## Migration from Hardcoded Values

### Before:
```python
# ❌ Don't do this
DATABASE_URL = "sqlite:///./orbit.db"
SECRET_KEY = "hardcoded-secret"
```

### After:
```python
# ✅ Do this
from backend.config import settings

DATABASE_URL = settings.DATABASE_URL
SECRET_KEY = settings.SECRET_KEY
```

## Next Steps

After configuring environment variables:

1. ✅ Test the application locally
2. ✅ Set up CI/CD pipeline
3. ✅ Configure production environment
4. ✅ Enable error tracking (Sentry)
5. ✅ Set up monitoring

---

**Last Updated:** March 6, 2026  
**Version:** 1.0.0
