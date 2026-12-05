# Deployment Architecture

## Target Production Topology (AWS / Docker / Nginx)
- **Nginx** terminates TLS (HTTPS in production via ACM/ALB or Certbot) and routes `/api/*` + `/health` to FastAPI (`backend:8000`) and `/` to the React static bundle (`dashboard:80`).
- **FastAPI** runs with Gunicorn/Uvicorn workers connected to **Amazon RDS (PostgreSQL 16)** and **Redis**.
- **Media Storage** (`backend/uploads` or private S3 bucket with pre-signed short-lived access behind API authorization).
- **CI/CD (`.github/workflows/ci.yml`)**: Automated backend pytest, dashboard TypeScript/Vitest/Vite build, Flutter analyze & test, and Docker image builds using GitHub Secrets/environment variables (no secrets in git).

## Local Docker Compose
```bash
cp .env.example .env
docker compose up --build
```
Access:
- Unified Nginx Gateway: `http://localhost:8080`
- FastAPI OpenAPI Docs: `http://localhost:8000/docs`
- Dashboard Direct: `http://localhost:3000`
