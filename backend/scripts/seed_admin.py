"""Create (or reset) the ComfyGo administrator account.

The main seed script skips when users already exist, which left this dev
database without an admin row. This script is idempotent: run it any time to
make sure the admin login works.

Admin login:  admin@comfygo.com / Admin@12345
"""
import os
import sys

from passlib.context import CryptContext

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.core.database import SessionLocal  # noqa: E402
from app.models.user import Admin  # noqa: E402

ADMIN_EMAIL = "admin@comfygo.com"
ADMIN_PASSWORD = "Admin@12345"
ADMIN_NAME = "System Administrator"

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def main() -> None:
    db = SessionLocal()
    try:
        admin = db.query(Admin).filter(Admin.email == ADMIN_EMAIL).first()
        if admin is None:
            admin = Admin(
                email=ADMIN_EMAIL,
                full_name=ADMIN_NAME,
                hashed_password=pwd_context.hash(ADMIN_PASSWORD),
            )
            db.add(admin)
            db.commit()
            print(f"[OK] admin created: {ADMIN_EMAIL}")
        else:
            admin.hashed_password = pwd_context.hash(ADMIN_PASSWORD)
            db.commit()
            print(f"[OK] admin credentials reset: {ADMIN_EMAIL}")
    finally:
        db.close()


if __name__ == "__main__":
    main()
