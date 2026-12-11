"""Seed demo bookings and payments so every dashboard has live activity.

Idempotent: rows created here carry notes starting with ``[seed]`` and the
script exits early when it finds them. Uses the listings created by
``seed_listings.py`` (falls back to any hotel / guide in the database).
"""
import os
import sys
from datetime import datetime, timedelta

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.core.database import SessionLocal  # noqa: E402
from app.models.booking import Booking, BookingStatus, BookingType  # noqa: E402
from app.models.guide import Guide  # noqa: E402
from app.models.hotel import Hotel  # noqa: E402
from app.models.payment import Payment, PaymentMethod, PaymentStatus  # noqa: E402
from app.models.transport import Transport  # noqa: E402
from app.models.user import User, UserRole  # noqa: E402

MARKER = "[seed]"


def main() -> None:
    db = SessionLocal()
    try:
        if db.query(Booking).filter(Booking.notes.like(f"{MARKER}%")).count():
            print("[SKIP] demo activity already seeded")
            return

        tourists = (
            db.query(User)
            .filter(User.role == UserRole.tourist)
            .order_by(User.id)
            .limit(3)
            .all()
        )
        hotels = db.query(Hotel).order_by(Hotel.id).limit(2).all()
        guides = db.query(Guide).order_by(Guide.id).limit(2).all()
        transport = db.query(Transport).order_by(Transport.id).first()

        if not tourists or not hotels:
            print("[ERR] seed hotels and tourists first")
            return

        now = datetime.utcnow()
        t1 = tourists[0]
        t2 = tourists[1] if len(tourists) > 1 else t1
        t3 = tourists[2] if len(tourists) > 2 else t1

        created: list[Booking] = []

        def add_booking(
            tourist: User,
            booking_type: BookingType,
            item_id: int,
            item_name: str,
            check_in: datetime,
            check_out: datetime | None,
            guests: int,
            total: float,
            status: BookingStatus,
            note: str,
        ) -> Booking:
            booking = Booking(
                tourist_id=tourist.id,
                tourist_name=tourist.full_name,
                type=booking_type,
                item_id=item_id,
                item_name=item_name,
                check_in=check_in,
                check_out=check_out,
                guests=guests,
                total_price=total,
                discount_amount=0,
                status=status,
                notes=f"{MARKER} {note}",
            )
            db.add(booking)
            db.flush()
            created.append(booking)
            return booking

        hotel_a, hotel_b = hotels[0], hotels[-1]

        # Pending hotel booking + pending cash payment → manager approves both.
        pending_hotel = add_booking(
            t1,
            BookingType.hotel,
            hotel_a.id,
            hotel_a.name,
            now + timedelta(days=3),
            now + timedelta(days=5),
            2,
            hotel_a.price_per_night * 2,
            BookingStatus.pending,
            "pending hotel booking",
        )
        db.add(
            Payment(
                booking_id=pending_hotel.id,
                user_id=t1.id,
                amount=pending_hotel.total_price,
                method=PaymentMethod.cash,
                status=PaymentStatus.pending,
                notes=f"{MARKER} cash on arrival",
            )
        )

        # Confirmed hotel booking, already paid by card.
        confirmed_hotel = add_booking(
            t2,
            BookingType.hotel,
            hotel_b.id,
            hotel_b.name,
            now + timedelta(days=1),
            now + timedelta(days=3),
            1,
            hotel_b.price_per_night * 2,
            BookingStatus.confirmed,
            "confirmed hotel booking",
        )
        db.add(
            Payment(
                booking_id=confirmed_hotel.id,
                user_id=t2.id,
                amount=confirmed_hotel.total_price,
                method=PaymentMethod.card,
                status=PaymentStatus.completed,
                card_last_four="4242",
                transaction_id=f"seed-{confirmed_hotel.id}",
                notes=f"{MARKER} card payment",
            )
        )

        # Completed stay from last week.
        completed_hotel = add_booking(
            t3,
            BookingType.hotel,
            hotel_a.id,
            hotel_a.name,
            now - timedelta(days=10),
            now - timedelta(days=8),
            2,
            hotel_a.price_per_night * 2,
            BookingStatus.completed,
            "completed hotel booking",
        )
        db.add(
            Payment(
                booking_id=completed_hotel.id,
                user_id=t3.id,
                amount=completed_hotel.total_price,
                method=PaymentMethod.bkash,
                status=PaymentStatus.completed,
                wallet_number="01700000000",
                transaction_id=f"seed-{completed_hotel.id}",
                notes=f"{MARKER} bKash payment",
            )
        )

        if guides:
            guide_a = guides[0]
            guide_b = guides[-1]
            pending_guide = add_booking(
                t1,
                BookingType.guide,
                guide_a.id,
                guide_a.name,
                now + timedelta(days=2),
                now + timedelta(days=3),
                1,
                guide_a.daily_rate,
                BookingStatus.pending,
                "pending guide booking",
            )
            add_booking(
                t2,
                BookingType.guide,
                guide_b.id,
                guide_b.name,
                now + timedelta(days=5),
                now + timedelta(days=7),
                2,
                guide_b.daily_rate * 2,
                BookingStatus.confirmed,
                "confirmed guide booking",
            )
            db.add(
                Payment(
                    booking_id=pending_guide.id,
                    user_id=t1.id,
                    amount=pending_guide.total_price,
                    method=PaymentMethod.cash,
                    status=PaymentStatus.pending,
                    notes=f"{MARKER} cash tour payment",
                )
            )

        if transport:
            add_booking(
                t3,
                BookingType.transport,
                transport.id,
                transport.name,
                now + timedelta(days=4),
                None,
                2,
                transport.price * 2,
                BookingStatus.confirmed,
                "confirmed transport ticket",
            )

        db.commit()
        print(
            f"[OK] seeded {len(created)} bookings and "
            f"{db.query(Payment).filter(Payment.notes.like(f'{MARKER}%')).count()} payments"
        )
    finally:
        db.close()


if __name__ == "__main__":
    main()
