# Deploying Aswani Backend on Railway (Web Dashboard, No CLI)

This guide deploys the FastAPI backend (`backend/`) to Railway using only the Railway web dashboard, while keeping full compatibility with your local `start_server.bat` ngrok tunnel.

## 1. Create the Railway Service from GitHub

1. Sign in to [railway.app](https://railway.app) with your GitHub account.
2. Click **New Project** → **Deploy from GitHub repo**.
3. Select the **`aswani-main`** repository.
4. Before or right after the first deploy, open **Settings** on the service:
   - **Source** → **Root Directory**: set to `backend`
   - **Branch**: set to `sprint_3` (or `main` once merged)
   - Railway automatically detects `backend/railway.toml` and `backend/Dockerfile`, runs `alembic upgrade head`, and starts `uvicorn main:app --host 0.0.0.0 --port ${PORT:-8000} --proxy-headers --forwarded-allow-ips='*'`.

## 2. Configure Environment Variables

In your Railway service → **Variables** tab → **Raw Editor**, paste the values from your local `backend/.env` (with production settings):

```ini
APP_ENV=production
APP_DEBUG=false
APP_SECRET_KEY=<your-32+-char-random-secret>

JWT_SECRET_KEY=<your-32+-char-jwt-secret>
JWT_ALGORITHM=HS256
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=15
JWT_REFRESH_TOKEN_EXPIRE_DAYS=30

# Use your Supabase Session Pooler URL (recommended so Railway and local ngrok share the exact same database),
# OR add a Railway Postgres plugin and reference ${{Postgres.DATABASE_URL}}.
DATABASE_URL=postgresql+psycopg2://postgres.<PROJECTREF>:<PASSWORD>@aws-0-eu-central-1.pooler.supabase.com:5432/postgres

SUPABASE_URL=https://<PROJECTREF>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
SUPABASE_STORAGE_BUCKET=images

RESET_CODE_SECRET=<your-reset-hmac-secret>
GEMINI_API_KEY=<your-gemini-api-key>
FIREBASE_PROJECT_ID=aswani-6c695
GOOGLE_PLACES_API_KEY=

SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=<your-email>
SMTP_PASSWORD=<your-app-password>
EMAIL_FROM=noreply@aswani.app
CORS_ORIGINS=*
```

> [!TIP]
> Keeping `DATABASE_URL` pointed at the **same Supabase PostgreSQL database** as your local `backend/.env` means users, sessions, places, and chat history stay identical whether your phone hits Railway or your local `start_server.bat` ngrok tunnel.

## 3. Generate a Public Domain & Verify Health

1. Open Railway service → **Settings** → **Networking** → **Generate Domain**.
2. Copy the generated URL (e.g., `https://aswani-production.up.railway.app`).
3. Open `https://<your-railway-domain>/api/health` in your browser and confirm it returns `{"status":"ok",...}`.

## 4. Connect Mobile & GitHub Actions to Both Railway and Ngrok

The mobile app (`FailoverInterceptor`) supports both a primary `BASE_URL` and a `FALLBACK_BASE_URL`:
- If **Railway** is primary and goes down/unreachable, the app automatically fails over to your local **ngrok** tunnel (`https://criteria-kindness-unfasten.ngrok-free.dev/api`) when `start_server.bat` is running.
- If **ngrok** is primary (e.g., local testing) and `start_server.bat` is closed, the app automatically fails over to **Railway**.

### GitHub Actions (`ios-build.yml`)

In GitHub → **Repository Settings** → **Secrets and variables** → **Actions** → **Variables**, add:
- `API_BASE_URL` = `https://<your-railway-domain>/api`
- `FALLBACK_API_BASE_URL` = `https://criteria-kindness-unfasten.ngrok-free.dev/api`

Every push or manual run of **iOS Cloud Build** will bake both URLs into the IPA automatically.

### Local Android Build / Firebase Distribution

```powershell
cd mobile
.\distribute.ps1 -BaseUrl "https://<your-railway-domain>/api" -FallbackBaseUrl "https://criteria-kindness-unfasten.ngrok-free.dev/api"
```

Or run locally on your phone with:

```sh
flutter run --dart-define=USE_MOCKS=false --dart-define=BASE_URL=https://<your-railway-domain>/api --dart-define=FALLBACK_BASE_URL=https://criteria-kindness-unfasten.ngrok-free.dev/api
```
