"""Boshlang'ich ma'lumotlar:  python -m app.seed
Faqat admin akkaunti yaratiladi; Namuna Kafel bazasi bo'sh boshlanadi
(mahsulotlarni ilovadan kiritasiz)."""
from sqlalchemy import select

from . import models as m
from . import roles
from .config import settings
from .database import Base, SessionLocal, engine, ensure_migrations
from .security import hash_password


def main() -> None:
    Base.metadata.create_all(engine)
    ensure_migrations()
    with SessionLocal() as db:
        admin = db.scalar(select(m.User).where(m.User.username == settings.admin_username))
        if not admin:
            db.add(m.User(username=settings.admin_username, full_name="Xo'jayin",
                          role=roles.ADMIN, password_hash=hash_password(settings.admin_password)))
            print(f"Admin yaratildi: {settings.admin_username}")
        else:
            admin.password_hash = hash_password(settings.admin_password)
            print(f"Admin paroli yangilandi: {settings.admin_username}")
        # Master hisobi bu yerda yaratilmaydi: account_secrets.sync_privileged_accounts()
        # uni faqat MASTER_PASSWORD_HASH berilganda yaratadi (kodda parol saqlanmaydi).
        db.commit()
    print("Seed tayyor.")


if __name__ == "__main__":
    main()
