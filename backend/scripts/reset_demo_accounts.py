"""Remove every tourist / hotel-manager / guide account from the dev database.

Keeps the administrator account, hotels, transports, destinations and
packages so the app can be tested from a clean slate: create a tourist,
hotel-manager or guide account and exercise that role yourself.

Bookings, payments, favorites, reviews, subscriptions and guide listings that
belonged to those accounts are removed with them (otherwise they would point
at deleted users).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.core.database import SessionLocal  # noqa: E402
from app.models.user import User, UserRole  # noqa: E402


def main() -> None:
    db = SessionLocal()
    try:
        users = db.query(User).filter(User.role != UserRole.admin).all()
        ids = [user.id for user in users]
        if not ids:
            print("[SKIP] no tourist / manager / guide accounts to remove")
            return

        # Raw deletes keep this script resilient to model renames.
        from sqlalchemy import text

        id_list = ",".join(str(user_id) for user_id in ids)
        deleted = {}
        for table, column in [
            ("favorites", "user_id"),
            ("reviews", "user_id"),
            ("payments", "user_id"),
            ("bookings", "tourist_id"),
            ("user_packages", "user_id"),
            ("guides", "user_id"),
        ]:
            result = db.execute(
                text(f"DELETE FROM {table} WHERE {column} IN ({id_list})")
            )
            deleted[table] = result.rowcount

        db.query(User).filter(User.id.in_(ids)).delete(synchronize_session=False)
        db.commit()

        print(f"[OK] removed {len(ids)} accounts")
        for table, count in deleted.items():
            print(f"     {table}: {count} rows")

        remaining = db.query(User).count()
        print(f"[OK] {remaining} admin account(s) remain")
    finally:
        db.close()


if __name__ == "__main__":
    main()
