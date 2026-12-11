"""Add hotels, guide profiles and transport services to the dev database.

Unlike ``seed.py`` (which only fills a completely empty database), this script
is safe to run against an already-used database: every row is looked up by its
natural key (hotel/transport name, guide email) and skipped when present.

Hotels are assigned to the existing hotel-manager account so the manager
dashboard and the "hotel you manage" sign-up dropdown have real listings.

Usage:
    backend/.venv/Scripts/python.exe scripts/seed_listings.py
"""
import os
import sys

from passlib.context import CryptContext

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.core.database import SessionLocal, Base, engine  # noqa: E402
from app.models import Hotel, Guide, Transport, User, UserRole  # noqa: E402

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def hash_password(password: str) -> str:
    return pwd_context.hash(password)


HOTELS = [
    {
        "name": "Hotel Sea Shell",
        "description": "Beachfront hotel with stunning sea views and direct beach access.",
        "location": "Cox's Bazar",
        "division": "Chittagong",
        "address": "Kalatali Road, Cox's Bazar",
        "price_per_night": 3500,
        "rating": 4.5,
        "review_count": 156,
        "amenities": ["WiFi", "Pool", "Restaurant", "Parking", "AC"],
        "total_rooms": 50,
        "available_rooms": 20,
        "images": [
            "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800&q=80",
            "https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?w=800&q=80",
        ],
        "phone": "+880 341 62000",
    },
    {
        "name": "Ruposhi Bangla",
        "description": "Luxury hotel in the heart of Dhaka with a rooftop restaurant.",
        "location": "Dhaka",
        "division": "Dhaka",
        "address": "Bangabandhu Avenue, Dhaka",
        "price_per_night": 5000,
        "rating": 4.3,
        "review_count": 289,
        "amenities": ["WiFi", "Gym", "Spa", "Restaurant", "Conference Hall"],
        "total_rooms": 100,
        "available_rooms": 35,
        "images": [
            "https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=800&q=80",
            "https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=800&q=80",
        ],
        "phone": "+880 2 5566 3000",
    },
    {
        "name": "Sylhet Grand Resort",
        "description": "Quiet resort beside the tea gardens, with hill and valley views.",
        "location": "Sylhet",
        "division": "Sylhet",
        "address": "Moulvibazar Road, Sylhet",
        "price_per_night": 4200,
        "rating": 4.6,
        "review_count": 98,
        "amenities": ["WiFi", "Garden", "Restaurant", "Parking"],
        "total_rooms": 60,
        "available_rooms": 24,
        "images": [
            "https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=800&q=80"
        ],
        "phone": "+880 821 71000",
    },
    {
        "name": "Sundarban Eco Lodge",
        "description": "Simple, eco-friendly lodge at the edge of the mangrove forest.",
        "location": "Khulna",
        "division": "Khulna",
        "address": "Mongla Road, Khulna",
        "price_per_night": 2800,
        "rating": 4.2,
        "review_count": 74,
        "amenities": ["Restaurant", "Boat Tours", "Parking"],
        "total_rooms": 30,
        "available_rooms": 12,
        "images": [
            "https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=800&q=80"
        ],
        "phone": "+880 41 73000",
    },
    {
        "name": "Bandarban Hill View",
        "description": "Hilltop guest house looking over the Sangu river valley.",
        "location": "Bandarban",
        "division": "Chittagong",
        "address": "Meghla Road, Bandarban",
        "price_per_night": 3200,
        "rating": 4.4,
        "review_count": 51,
        "amenities": ["WiFi", "Restaurant", "Parking", "Balcony"],
        "total_rooms": 40,
        "available_rooms": 18,
        "images": [
            "https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=800&q=80"
        ],
        "phone": "+880 361 62000",
    },
    {
        "name": "Padma Riverside Hotel",
        "description": "Comfortable riverside hotel near the Padma bridge approach.",
        "location": "Rajshahi",
        "division": "Rajshahi",
        "address": "Padma Bridge Road, Rajshahi",
        "price_per_night": 2600,
        "rating": 4.1,
        "review_count": 63,
        "amenities": ["WiFi", "Restaurant", "AC", "Parking"],
        "total_rooms": 35,
        "available_rooms": 15,
        "images": [
            "https://images.unsplash.com/photo-1590490360182-c33d57733427?w=800&q=80"
        ],
        "phone": "+880 721 77000",
    },
    {
        "name": "Hotel Ambassador",
        "description": "Business hotel beside Agrabad, close to the port and city centre.",
        "location": "Chattogram",
        "division": "Chittagong",
        "address": "Agrabad C/A, Chattogram",
        "price_per_night": 3800,
        "rating": 4.2,
        "review_count": 112,
        "amenities": ["WiFi", "Restaurant", "Gym", "Parking", "AC"],
        "total_rooms": 80,
        "available_rooms": 30,
        "images": [
            "https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?w=800&q=80"
        ],
        "phone": "+880 31 725000",
    },
    {
        "name": "Grand Sylhet Hotel",
        "description": "Modern hotel near Hazrat Shahjalal Mazar with airport transfers.",
        "location": "Sylhet",
        "division": "Sylhet",
        "address": "Zindabazar, Sylhet",
        "price_per_night": 4500,
        "rating": 4.5,
        "review_count": 87,
        "amenities": ["WiFi", "Pool", "Spa", "Restaurant", "Airport Pickup"],
        "total_rooms": 70,
        "available_rooms": 28,
        "images": [
            "https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?w=800&q=80"
        ],
        "phone": "+880 821 720000",
    },
    {
        "name": "Hotel Purbani",
        "description": "Riverside hotel in Barisal with views over the Kirtankhola.",
        "location": "Barisal",
        "division": "Barisal",
        "address": "Sadar Road, Barisal",
        "price_per_night": 2400,
        "rating": 4.0,
        "review_count": 66,
        "amenities": ["WiFi", "Restaurant", "AC", "Parking"],
        "total_rooms": 45,
        "available_rooms": 20,
        "images": [
            "https://images.unsplash.com/photo-1590490360182-c33d57733427?w=800&q=80"
        ],
        "phone": "+880 431 62000",
    },
    {
        "name": "Kuakata Beach Resort",
        "description": "Seafront cottages minutes from Kuakata beach and the sunrise point.",
        "location": "Kuakata",
        "division": "Barisal",
        "address": "Kuakata Beach Road, Patuakhali",
        "price_per_night": 3000,
        "rating": 4.3,
        "review_count": 58,
        "amenities": ["WiFi", "Sea View", "Restaurant", "Parking"],
        "total_rooms": 40,
        "available_rooms": 16,
        "images": [
            "https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800&q=80"
        ],
        "phone": "+880 441 62000",
    },
    {
        "name": "Hotel Rupshi",
        "description": "Comfortable mid-range hotel in the heart of Rangpur city.",
        "location": "Rangpur",
        "division": "Rangpur",
        "address": "Station Road, Rangpur",
        "price_per_night": 2200,
        "rating": 4.0,
        "review_count": 41,
        "amenities": ["WiFi", "Restaurant", "AC", "Parking"],
        "total_rooms": 35,
        "available_rooms": 14,
        "images": [
            "https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?w=800&q=80"
        ],
        "phone": "+880 521 62000",
    },
    {
        "name": "Hotel Zabeer",
        "description": "Riverside hotel on the Brahmaputra bank in Mymensingh.",
        "location": "Mymensingh",
        "division": "Mymensingh",
        "address": "Ganginarpar, Mymensingh",
        "price_per_night": 2500,
        "rating": 4.2,
        "review_count": 49,
        "amenities": ["WiFi", "River View", "Restaurant", "Parking", "AC"],
        "total_rooms": 40,
        "available_rooms": 18,
        "images": [
            "https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=800&q=80"
        ],
        "phone": "+880 91 62000",
    },
    {
        "name": "Srimangal Tea Resort",
        "description": "Bungalow resort inside a working tea estate near Lawachara.",
        "location": "Srimangal",
        "division": "Sylhet",
        "address": "Srimangal, Moulvibazar",
        "price_per_night": 3600,
        "rating": 4.7,
        "review_count": 93,
        "amenities": ["WiFi", "Garden", "Restaurant", "Tea Tasting", "Parking"],
        "total_rooms": 30,
        "available_rooms": 12,
        "images": [
            "https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?w=800&q=80"
        ],
        "phone": "+880 861 62000",
    },
    {
        "name": "Hotel Castle Salam",
        "description": "Spacious hotel with conference facilities near Khulna station.",
        "location": "Khulna",
        "division": "Khulna",
        "address": "Shibbari More, Khulna",
        "price_per_night": 2900,
        "rating": 4.1,
        "review_count": 77,
        "amenities": ["WiFi", "Restaurant", "Conference Hall", "Parking", "AC"],
        "total_rooms": 55,
        "available_rooms": 22,
        "images": [
            "https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=800&q=80"
        ],
        "phone": "+880 41 73000",
    },
]

GUIDES = [
    {
        "email": "guide1@email.com",
        "full_name": "Karim Ahmed",
        "phone": "+880 1412345678",
        "name": "Karim Ahmed",
        "bio": "Experienced trekking guide specializing in the Chittagong Hill Tracts.",
        "languages": ["Bengali", "English", "Hindi"],
        "specialization": "Trekking & Adventure",
        "experience": 8,
        "daily_rate": 2000,
        "rating": 4.8,
        "review_count": 67,
        "location": "Chittagong",
    },
    {
        "email": "guide2@email.com",
        "full_name": "Rahim Uddin",
        "phone": "+880 1312345678",
        "name": "Rahim Uddin",
        "bio": "Cultural tour specialist with deep knowledge of Bangladesh heritage.",
        "languages": ["Bengali", "English"],
        "specialization": "Cultural Tours",
        "experience": 5,
        "daily_rate": 1500,
        "rating": 4.6,
        "review_count": 45,
        "location": "Dhaka",
    },
    {
        "email": "guide3@email.com",
        "full_name": "Nusrat Jahan",
        "phone": "+880 1512345678",
        "name": "Nusrat Jahan",
        "bio": "City walks and heritage tours across Old Dhaka and Sonargaon.",
        "languages": ["Bengali", "English"],
        "specialization": "Heritage & City Walks",
        "experience": 4,
        "daily_rate": 1800,
        "rating": 4.7,
        "review_count": 38,
        "location": "Dhaka",
    },
    {
        "email": "guide4@email.com",
        "full_name": "Tanvir Hasan",
        "phone": "+880 1712345678",
        "name": "Tanvir Hasan",
        "bio": "Wildlife and nature guide for the Sundarbans and coastal belt.",
        "languages": ["Bengali", "English"],
        "specialization": "Wildlife & Nature",
        "experience": 6,
        "daily_rate": 2200,
        "rating": 4.5,
        "review_count": 21,
        "location": "Khulna",
    },
    {
        "email": "guide5@email.com",
        "full_name": "Imran Chowdhury",
        "phone": "+880 1611111111",
        "name": "Imran Chowdhury",
        "bio": "Tea garden and Lawachara forest tours around Srimangal and Sylhet.",
        "languages": ["Bengali", "English"],
        "specialization": "Tea Garden Tours",
        "experience": 5,
        "daily_rate": 1700,
        "rating": 4.7,
        "review_count": 29,
        "location": "Sylhet",
    },
    {
        "email": "guide6@email.com",
        "full_name": "Shanto Mia",
        "phone": "+880 1622222222",
        "name": "Shanto Mia",
        "bio": "Backwater boat trips and floating-market tours across Barisal.",
        "languages": ["Bengali", "English"],
        "specialization": "River & Backwater Tours",
        "experience": 6,
        "daily_rate": 1600,
        "rating": 4.4,
        "review_count": 18,
        "location": "Barisal",
    },
    {
        "email": "guide7@email.com",
        "full_name": "Mizanur Rahman",
        "phone": "+880 1633333333",
        "name": "Mizanur Rahman",
        "bio": "Temple, palace and heritage tours through the northern districts.",
        "languages": ["Bengali", "English", "Hindi"],
        "specialization": "Northern Heritage",
        "experience": 7,
        "daily_rate": 1500,
        "rating": 4.3,
        "review_count": 14,
        "location": "Rangpur",
    },
    {
        "email": "guide8@email.com",
        "full_name": "Rafiq Islam",
        "phone": "+880 1644444444",
        "name": "Rafiq Islam",
        "bio": "Haor cruises and Brahmaputra river life around Mymensingh.",
        "languages": ["Bengali", "English"],
        "specialization": "Haor & River Tours",
        "experience": 4,
        "daily_rate": 1900,
        "rating": 4.6,
        "review_count": 23,
        "location": "Mymensingh",
    },
    {
        "email": "guide9@email.com",
        "full_name": "Farhana Akter",
        "phone": "+880 1655555555",
        "name": "Farhana Akter",
        "bio": "Archaeology and museum tours across Rajshahi and Paharpur.",
        "languages": ["Bengali", "English"],
        "specialization": "Archaeology & Heritage",
        "experience": 5,
        "daily_rate": 2000,
        "rating": 4.8,
        "review_count": 31,
        "location": "Rajshahi",
    },
]

TRANSPORTS = [
    {
        "name": "Shyamoli Paribahan",
        "type": "bus",
        "description": "Air-conditioned overnight coach from Dhaka to Cox's Bazar.",
        "from_location": "Dhaka",
        "to_location": "Cox's Bazar",
        "departure_time": "09:30 PM",
        "arrival_time": "07:00 AM",
        "price": 1300,
        "total_seats": 40,
        "amenities": ["AC", "Reading Light", "Water"],
        "operator_name": "Shyamoli",
    },
    {
        "name": "Sundarban Express",
        "type": "train",
        "description": "Intercity train between Khulna and Dhaka.",
        "from_location": "Khulna",
        "to_location": "Dhaka",
        "departure_time": "10:00 PM",
        "arrival_time": "05:30 AM",
        "price": 700,
        "total_seats": 150,
        "amenities": ["AC Chair", "Food Service"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Biman Bangladesh",
        "type": "flight",
        "description": "Direct domestic flight from Dhaka to Sylhet.",
        "from_location": "Dhaka",
        "to_location": "Sylhet",
        "departure_time": "11:15 AM",
        "arrival_time": "12:05 PM",
        "price": 3800,
        "total_seats": 64,
        "amenities": ["Cabin Baggage", "Snacks"],
        "operator_name": "Biman",
    },
    {
        "name": "S. Alam Paribahan",
        "type": "bus",
        "description": "Day coach service from Dhaka to Chattogram.",
        "from_location": "Dhaka",
        "to_location": "Chattogram",
        "departure_time": "07:00 AM",
        "arrival_time": "01:30 PM",
        "price": 950,
        "total_seats": 42,
        "amenities": ["AC", "WiFi"],
        "operator_name": "S. Alam",
    },
    # ── Trains across divisions ─────────────────────────────────────────
    {
        "name": "Padma Express",
        "type": "train",
        "description": "Night train from Dhaka to Rajshahi over the Padma bridge.",
        "from_location": "Dhaka",
        "to_location": "Rajshahi",
        "departure_time": "10:30 PM",
        "arrival_time": "05:00 AM",
        "price": 750,
        "total_seats": 120,
        "amenities": ["AC Chair", "Snacks"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Rangpur Express",
        "type": "train",
        "description": "Overnight intercity train from Dhaka to Rangpur.",
        "from_location": "Dhaka",
        "to_location": "Rangpur",
        "departure_time": "09:00 PM",
        "arrival_time": "06:30 AM",
        "price": 700,
        "total_seats": 140,
        "amenities": ["AC Chair", "Food Service"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Jamalpur Express",
        "type": "train",
        "description": "Morning train from Dhaka to Mymensingh and Jamalpur.",
        "from_location": "Dhaka",
        "to_location": "Mymensingh",
        "departure_time": "07:15 AM",
        "arrival_time": "10:45 AM",
        "price": 300,
        "total_seats": 120,
        "amenities": ["AC Chair"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Mymensingh Mail",
        "type": "train",
        "description": "Afternoon return train from Mymensingh to Dhaka.",
        "from_location": "Mymensingh",
        "to_location": "Dhaka",
        "departure_time": "04:00 PM",
        "arrival_time": "07:30 PM",
        "price": 300,
        "total_seats": 150,
        "amenities": ["AC Chair"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Kapotaksha Express",
        "type": "train",
        "description": "Day train linking Khulna with Rajshahi via Kushtia.",
        "from_location": "Khulna",
        "to_location": "Rajshahi",
        "departure_time": "06:30 AM",
        "arrival_time": "12:00 PM",
        "price": 600,
        "total_seats": 130,
        "amenities": ["AC Chair", "Snacks"],
        "operator_name": "Bangladesh Railway",
    },
    {
        "name": "Dinajpur Express",
        "type": "train",
        "description": "Short hop between Rangpur and Dinajpur.",
        "from_location": "Rangpur",
        "to_location": "Dinajpur",
        "departure_time": "08:00 AM",
        "arrival_time": "10:00 AM",
        "price": 150,
        "total_seats": 150,
        "amenities": ["Second Class"],
        "operator_name": "Bangladesh Railway",
    },
    # ── District and division buses ─────────────────────────────────────
    {
        "name": "Ena Transport",
        "type": "bus",
        "description": "Frequent bus service between Chattogram and Cox's Bazar.",
        "from_location": "Chattogram",
        "to_location": "Cox's Bazar",
        "departure_time": "08:00 AM",
        "arrival_time": "12:00 PM",
        "price": 500,
        "total_seats": 40,
        "amenities": ["AC", "WiFi"],
        "operator_name": "Ena Transport",
    },
    {
        "name": "Pahartali Express",
        "type": "bus",
        "description": "Return coach from Cox's Bazar to Chattogram.",
        "from_location": "Cox's Bazar",
        "to_location": "Chattogram",
        "departure_time": "09:00 AM",
        "arrival_time": "01:30 PM",
        "price": 520,
        "total_seats": 40,
        "amenities": ["AC", "Water"],
        "operator_name": "Pahartali",
    },
    {
        "name": "Sylhet Metro",
        "type": "bus",
        "description": "Local coach connecting Sylhet with Moulvibazar and Srimangal.",
        "from_location": "Sylhet",
        "to_location": "Moulvibazar",
        "departure_time": "10:00 AM",
        "arrival_time": "12:30 PM",
        "price": 250,
        "total_seats": 36,
        "amenities": ["Fan", "Water"],
        "operator_name": "Sylhet Metro",
    },
    {
        "name": "Kuakata Express",
        "type": "bus",
        "description": "Bus from Barisal city to Kuakata beach.",
        "from_location": "Barisal",
        "to_location": "Patuakhali",
        "departure_time": "07:30 AM",
        "arrival_time": "10:00 AM",
        "price": 300,
        "total_seats": 40,
        "amenities": ["Fan", "Luggage Space"],
        "operator_name": "Kuakata Express",
    },
    {
        "name": "Sundarban Local",
        "type": "bus",
        "description": "Local service from Khulna to Satkhira via the coastal belt.",
        "from_location": "Khulna",
        "to_location": "Satkhira",
        "departure_time": "08:30 AM",
        "arrival_time": "11:30 AM",
        "price": 280,
        "total_seats": 42,
        "amenities": ["Fan"],
        "operator_name": "Sundarban Paribahan",
    },
    {
        "name": "Bogura Express",
        "type": "bus",
        "description": "River-crossing bus from Rajshahi to Bogura.",
        "from_location": "Rajshahi",
        "to_location": "Bogura",
        "departure_time": "09:00 AM",
        "arrival_time": "12:00 PM",
        "price": 320,
        "total_seats": 40,
        "amenities": ["AC", "WiFi"],
        "operator_name": "Bogura Express",
    },
    {
        "name": "Kishoreganj Express",
        "type": "bus",
        "description": "Morning bus from Dhaka to Kishoreganj.",
        "from_location": "Dhaka",
        "to_location": "Kishoreganj",
        "departure_time": "07:00 AM",
        "arrival_time": "10:00 AM",
        "price": 350,
        "total_seats": 40,
        "amenities": ["AC", "Water"],
        "operator_name": "Kishoreganj Express",
    },
    {
        "name": "Bandarban Express",
        "type": "bus",
        "description": "Hill road coach from Chattogram to Bandarban.",
        "from_location": "Chattogram",
        "to_location": "Bandarban",
        "departure_time": "08:00 AM",
        "arrival_time": "11:30 AM",
        "price": 400,
        "total_seats": 40,
        "amenities": ["Fan", "Luggage Space"],
        "operator_name": "Bandarban Paribahan",
    },
    {
        "name": "Buriganga Express",
        "type": "bus",
        "description": "Direct coach from Dhaka to Barisal via Padma bridge.",
        "from_location": "Dhaka",
        "to_location": "Barisal",
        "departure_time": "08:30 AM",
        "arrival_time": "02:00 PM",
        "price": 1000,
        "total_seats": 40,
        "amenities": ["AC", "WiFi", "Water"],
        "operator_name": "Buriganga Paribahan",
    },
    {
        "name": "Titumir Express",
        "type": "bus",
        "description": "Dhaka to Bhola coach with a ferry crossing.",
        "from_location": "Dhaka",
        "to_location": "Bhola",
        "departure_time": "07:00 AM",
        "arrival_time": "03:00 PM",
        "price": 900,
        "total_seats": 42,
        "amenities": ["AC", "Ferry Crossing"],
        "operator_name": "Titumir Paribahan",
    },
    # ── Domestic flights and cars ───────────────────────────────────────
    {
        "name": "US-Bangla Dhaka-Barisal",
        "type": "flight",
        "description": "Daily flight from Dhaka to Barisal.",
        "from_location": "Dhaka",
        "to_location": "Barisal",
        "departure_time": "10:45 AM",
        "arrival_time": "11:30 AM",
        "price": 3200,
        "total_seats": 48,
        "amenities": ["Cabin Baggage", "Snacks"],
        "operator_name": "US-Bangla Airlines",
    },
    {
        "name": "Biman Dhaka-Rajshahi",
        "type": "flight",
        "description": "Afternoon flight from Dhaka to Rajshahi.",
        "from_location": "Dhaka",
        "to_location": "Rajshahi",
        "departure_time": "12:30 PM",
        "arrival_time": "01:20 PM",
        "price": 3400,
        "total_seats": 64,
        "amenities": ["Cabin Baggage", "Snacks"],
        "operator_name": "Biman",
    },
    {
        "name": "Rangamati Hill Car",
        "type": "car",
        "description": "Private car transfer from Chattogram to Rangamati.",
        "from_location": "Chattogram",
        "to_location": "Rangamati",
        "departure_time": "09:00 AM",
        "arrival_time": "12:30 PM",
        "price": 1800,
        "total_seats": 4,
        "amenities": ["AC", "Driver", "Luggage"],
        "operator_name": "Hill Car Rental",
    },
]


def seed_listings() -> None:
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        manager = (
            db.query(User)
            .filter(User.role == UserRole.hotel_manager)
            .order_by(User.id)
            .first()
        )
        if manager is None:
            manager = User(
                email="manager@comfygo.test",
                full_name="ComfyGo Manager",
                phone="+880 1600000000",
                role=UserRole.hotel_manager,
                hashed_password=hash_password("password123"),
            )
            db.add(manager)
            db.flush()
            print("[OK] created a hotel-manager account (manager@comfygo.test)")

        added_hotels = 0
        for data in HOTELS:
            if db.query(Hotel).filter(Hotel.name == data["name"]).first():
                continue
            db.add(
                Hotel(
                    **data,
                    manager_id=manager.id,
                    email=manager.email,
                    is_approved=True,
                )
            )
            added_hotels += 1
        db.flush()

        added_guides = 0
        for data in GUIDES:
            user = db.query(User).filter(User.email == data["email"]).first()
            if user is None:
                user = User(
                    email=data["email"],
                    full_name=data["full_name"],
                    phone=data["phone"],
                    role=UserRole.guide,
                    hashed_password=hash_password("password123"),
                    bio=data["bio"],
                    languages=data["languages"],
                    specialization=data["specialization"],
                    experience=data["experience"],
                    daily_rate=data["daily_rate"],
                )
                db.add(user)
                db.flush()

            if db.query(Guide).filter(Guide.user_id == user.id).first():
                continue
            db.add(
                Guide(
                    user_id=user.id,
                    name=data["name"],
                    bio=data["bio"],
                    languages=data["languages"],
                    specialization=data["specialization"],
                    experience=data["experience"],
                    daily_rate=data["daily_rate"],
                    rating=data["rating"],
                    review_count=data["review_count"],
                    phone=data["phone"],
                    email=data["email"],
                    location=data["location"],
                    is_approved=True,
                )
            )
            added_guides += 1
        db.flush()

        added_transports = 0
        for data in TRANSPORTS:
            if db.query(Transport).filter(Transport.name == data["name"]).first():
                continue
            db.add(
                Transport(
                    **data,
                    available_seats=data["total_seats"],
                    is_approved=True,
                )
            )
            added_transports += 1

        db.commit()

        print(
            f"[OK] added {added_hotels} hotels, {added_guides} guide profiles, "
            f"{added_transports} transports"
        )
        print(
            f"[OK] totals: {db.query(Hotel).count()} hotels, "
            f"{db.query(Guide).count()} guides, "
            f"{db.query(Transport).count()} transports, "
            f"hotels assigned to {manager.email}"
        )
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    seed_listings()
