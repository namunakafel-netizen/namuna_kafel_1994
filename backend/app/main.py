from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.gzip import GZipMiddleware
from fastapi.staticfiles import StaticFiles

from .config import settings
from .database import Base, engine, ensure_migrations
from .routers import (
    attendance,
    auth,
    backup,
    customers,
    deliveries,
    finance,
    maintenance,
    notifications,
    production,
    products,
    sales,
    stock,
    users,
    settings as settings_router,
)

uploads_dir = Path(__file__).resolve().parent.parent / "uploads"
uploads_dir.mkdir(parents=True, exist_ok=True)


@asynccontextmanager
async def lifespan(_: FastAPI):
    # Jadvallarni yaratish va yangi ustunlarni migratsiya qilish
    try:
        Base.metadata.create_all(engine)
    except Exception as e:
        print(f"create_all xabari: {e}")
    try:
        ensure_migrations()
    except Exception as e:
        print(f"Migratsiya xabari: {e}")

    # Faqat baza bo'sh bo'lsa boshlang'ich seed qilinadi (har safar qayta yuklab serverni qotirmaydi)
    try:
        from .models import User
        from .security import hash_password
        from .database import SessionLocal
        from sqlalchemy import select, func
        with engine.connect() as conn:
            user_count = conn.scalar(select(func.count(User.id)))
            if not user_count:
                from .seed import main as seed_db
                seed_db()

        # Master/admin parollari faqat muhitdagi xeshdan olinadi (kodda parol yo'q)
        from .account_secrets import sync_privileged_accounts
        sync_privileged_accounts()
    except Exception as e:
        print(f"Boshlang'ich seed xabari: {e}")
    yield


app = FastAPI(
    title="Namuna Kafel API",
    version="0.1.0",
    lifespan=lifespan,
    docs_url=None,
    redoc_url=None,
    openapi_url=None,
)
app.add_middleware(GZipMiddleware, minimum_size=500)
app.add_middleware(CORSMiddleware, allow_origins=settings.cors_origins,
                   allow_methods=["*"], allow_headers=["*"])


@app.middleware("http")
async def security_headers_middleware(request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "no-referrer"
    return response

app.mount("/uploads", StaticFiles(directory=str(uploads_dir)), name="uploads")

for r in (auth, users, products, stock, customers, sales, production, finance, notifications, attendance, deliveries, settings_router, backup, maintenance):
    app.include_router(r.router)


@app.get("/")
def root():
    return {
        "title": "Namuna Kafel API",
        "status": "online",
        "docs": "/docs",
        "ping": "/ping",
        "version": "2.1-optimized",
    }


@app.get("/health")
def health():
    # Ochiq endpoint faqat server uyg'oqligini qaytaradi (ichki RAM/disk/OS ma'lumotlari berilmaydi)
    return {"status": "ok"}


@app.get("/ping")
def ping():
    return {"status": "awake"}


@app.get("/setup-db")
def setup_db():
    try:
        from .models import User
        from sqlalchemy import select, func
        Base.metadata.create_all(engine)
        with engine.connect() as conn:
            user_count = conn.scalar(select(func.count(User.id)))
            if user_count and user_count > 0:
                return {
                    "status": "already_initialized",
                    "message": "Baza allaqachon sozlangan! Mavjud ma'lumotlar xavfsizligi uchun qayta seed qilinmadi.",
                }
        from .seed import main as seed_db
        seed_db()
        return {
            "status": "success",
            "message": "Baza va boshlang'ich foydalanuvchilar muvaffaqiyatli tayyorlandi!",
        }
    except Exception:
        return {
            "status": "error",
            "message": "Bazani sozlashda xatolik yuz berdi.",
        }

