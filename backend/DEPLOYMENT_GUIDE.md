# 🚀 Orbit Backend - Deployment Guide

## Overview

This guide covers deploying the Orbit Backend API to production using Docker and cloud platforms.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Local Development](#local-development)
3. [Docker Deployment](#docker-deployment)
4. [Cloud Deployment](#cloud-deployment)
5. [Production Checklist](#production-checklist)
6. [Monitoring & Maintenance](#monitoring--maintenance)

---

## Prerequisites

- Docker 20.10+
- Docker Compose 2.0+
- Cloud provider account (AWS, GCP, Azure, or DigitalOcean)
- Domain name (for production)
- SSL certificate (Let's Encrypt recommended)

---

## Local Development

### Quick Start with Docker

```bash
cd orbit/backend

# Start all services (API, PostgreSQL, Redis, pgAdmin)
docker-compose --profile dev up -d

# View logs
docker-compose logs -f api

# Stop all services
docker-compose down
```

Access points:
- API: http://localhost:8000
- API Docs: http://localhost:8000/api/docs
- pgAdmin: http://localhost:5050 (admin@orbit.com / admin)

### Without Docker

```bash
# Install dependencies
pip install -r requirements.txt

# Setup environment
cp .env.example .env
# Edit .env with your settings

# Initialize database
python init_db.py

# Run server
uvicorn backend.main:app --reload
```

---

## Docker Deployment

### Production Setup

1. **Create production .env file:**

```bash
# Generate secret key
python -c "import secrets; print(secrets.token_urlsafe(32))"

# Create .env.production
cat > .env.production << EOF
ENVIRONMENT=production
SECRET_KEY=your-generated-secret-key-here
DATABASE_URL=postgresql+asyncpg://user:password@db:5432/orbit
REDIS_URL=redis://redis:6379
USE_REDIS=true
EOF
```

2. **Deploy with Docker Compose:**

```bash
# Build and start services
docker-compose --env-file .env.production up -d

# Check status
docker-compose ps

# View logs
docker-compose logs -f api
```

3. **Initialize database:**

```bash
docker-compose exec api python backend/init_db.py
```

### Multi-Stage Build Benefits

Our Dockerfile uses multi-stage builds for:
- ✅ Smaller image size (~150MB vs ~900MB)
- ✅ Better security (non-root user)
- ✅ Faster deployments
- ✅ Health checks included

---

## Cloud Deployment

### Option 1: AWS ECS (Recommended)

#### Architecture:
- ECS Fargate (Container orchestration)
- RDS PostgreSQL (Managed database)
- ElastiCache Redis (Optional caching)
- Application Load Balancer
- Certificate Manager (SSL)

#### Steps:

1. **Build and push to ECR:**

```bash
aws ecr create-repository --repository-name orbit-backend
docker build -t orbit-backend .
docker tag orbit-backend:latest <account-id>.dkr.ecr.region.amazonaws.com/orbit-backend:latest
docker push <account-id>.dkr.ecr.region.amazonaws.com/orbit-backend:latest
```

2. **Create ECS Task Definition**
3. **Setup ECS Service with ALB**
4. **Configure RDS and update DATABASE_URL**

### Option 2: Google Cloud Run (Simplest)

```bash
# Build for Cloud Run
docker build -t gcr.io/PROJECT_ID/orbit-backend .
docker push gcr.io/PROJECT_ID/orbit-backend

# Deploy
gcloud run deploy orbit-backend \
  --image gcr.io/PROJECT_ID/orbit-backend \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --set-env-vars SECRET_KEY=xxx,DATABASE_URL=xxx
```

### Option 3: DigitalOcean App Platform

1. Connect GitHub repository
2. Configure build command: `docker build -f backend/Dockerfile .`
3. Add managed database (PostgreSQL)
4. Set environment variables
5. Deploy automatically on push

### Option 4: Heroku (Easiest)

```bash
# Install Heroku CLI
heroku login
heroku create orbit-api

# Add PostgreSQL
heroku addons:create heroku-postgresql:mini

# Set environment variables
heroku config:set SECRET_KEY=xxx

# Deploy
git push heroku main
```

---

## Production Checklist

### Security
- [ ] SECRET_KEY is randomly generated and unique
- [ ] HTTPS/SSL is configured
- [ ] Database credentials are strong
- [ ] CORS origins are restricted to frontend domain
- [ ] Debug mode is disabled
- [ ] Non-root user in Docker container
- [ ] Firewall rules configured
- [ ] Rate limiting enabled

### Database
- [ ] Using PostgreSQL (not SQLite)
- [ ] Automated backups configured
- [ ] Connection pooling enabled
- [ ] Database indexes created
- [ ] Migration strategy planned

### Monitoring
- [ ] Sentry integration for error tracking
- [ ] Health check endpoint monitored
- [ ] Log aggregation setup (ELK, CloudWatch)
- [ ] Uptime monitoring (UptimeRobot, Pingdom)
- [ ] Alert notifications configured

### Performance
- [ ] Redis caching enabled
- [ ] Database query optimization
- [ ] CDN for static assets
- [ ] Gzip compression enabled
- [ ] Connection pooling configured

### Backup & Recovery
- [ ] Daily automated backups
- [ ] Backup restoration tested
- [ ] Disaster recovery plan documented
- [ ] Point-in-time recovery enabled

---

## Monitoring & Maintenance

### Health Checks

**Endpoint:** `GET /api/docs`

Monitor this endpoint to ensure the API is healthy.

### Key Metrics to Track

1. **Response Time:** Should be <200ms average
2. **Error Rate:** Should be <1%
3. **Request Rate:** Monitor traffic patterns
4. **Database Connections:** Ensure not hitting limits
5. **Memory Usage:** Container memory consumption
6. **CPU Usage:** Container CPU utilization

### Logging

Logs are written to stdout/stderr and captured by Docker.

**View logs:**
```bash
docker-compose logs -f api
```

**In production:**
- AWS: CloudWatch Logs Insights
- GCP: Cloud Logging
- Azure: Application Insights

### Error Tracking with Sentry

```bash
# In .env.production
USE_SENTRY=true
SENTRY_DSN=https://your-sentry-dsn@sentry.io/project-id
```

Sentry will automatically capture:
- Unhandled exceptions
- Performance issues
- Database errors
- Authentication failures

---

## Scaling Strategies

### Horizontal Scaling

Run multiple API instances behind a load balancer:

```bash
# Docker Swarm
docker service scale orbit_api=3

# Kubernetes
kubectl scale deployment orbit-api --replicas=3
```

### Vertical Scaling

Increase container resources:
- More CPU cores
- More RAM
- Faster database instance

### Database Scaling

1. **Read Replicas:** For read-heavy workloads
2. **Connection Pooling:** Use PgBouncer
3. **Query Optimization:** Add indexes, optimize queries
4. **Partitioning:** For large tables

---

## Troubleshooting

### Issue: Container won't start

**Check logs:**
```bash
docker-compose logs api
```

**Common causes:**
- Missing environment variables
- Database connection failure
- Port already in use

### Issue: High memory usage

**Solutions:**
- Reduce worker count
- Optimize database queries
- Enable Redis caching
- Increase container memory limit

### Issue: Slow response times

**Solutions:**
- Enable Redis caching
- Add database indexes
- Use connection pooling
- Scale horizontally

---

## Cost Optimization

### Estimated Monthly Costs (Production)

**Small Scale (<1000 users):**
- Cloud Run/ECS Fargate: $10-30/month
- Managed PostgreSQL: $10-25/month
- Redis (optional): $5-15/month
- **Total: ~$25-70/month**

**Medium Scale (<10,000 users):**
- Compute: $50-150/month
- Database: $50-100/month
- Redis: $20-40/month
- **Total: ~$120-290/month**

### Cost-Saving Tips

1. Use spot instances for non-critical workloads
2. Schedule non-production environments to shut down nights/weekends
3. Use managed services wisely (sometimes self-hosting is cheaper)
4. Monitor and right-size resources regularly
5. Use committed use discounts (1-3 year commitments)

---

## Next Steps

1. Choose deployment platform
2. Setup CI/CD pipeline (see `.github/workflows/`)
3. Configure monitoring and alerts
4. Plan backup strategy
5. Document runbook for common issues
6. Train team on deployment process

---

**Need Help?** Refer to:
- [Docker Documentation](https://docs.docker.com/)
- [FastAPI Deployment Guide](https://fastapi.tiangolo.com/deployment/)
- Platform-specific guides (AWS, GCP, Azure)

---

*Last Updated: March 6, 2026*
