# ComfyGo — Travel Booking App

ComfyGo is a full-stack travel booking platform for Bangladesh tourism with four roles:

| Role | Who they are | Where they land after sign-in |
|---|---|---|
| **Tourist** | Traveller browsing and booking trips | Tourist app shell (Home / Destinations / My Bookings / Saved / Profile) |
| **Hotel Manager** | Manages one existing hotel | Hotel Manager dashboard only |
| **Guide** | Licensed tour guide with a public guide profile | Guide dashboard only |
| **Admin** | Platform administrator (separate table/account) | Admin panel only |

The mobile app is built with **Flutter + Riverpod + GoRouter**. The backend is
**FastAPI + SQLAlchemy 2.0** serving a REST API under `/api/v1`, with JWT
authentication. Local development uses SQLite (`backend/comfygo.db`); production
requires PostgreSQL.

---

## Table of Contents

- [Tech Stack](#tech-stack)
- [Features](#features)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [Data Model / Database Tables](#data-model--database-tables)
- [Prerequisites](#prerequisites)
- [Backend Setup (PC)](#backend-setup-pc)
  - [1. Create the Python environment](#1-create-the-python-environment)
  - [2. Configure environment variables](#2-configure-environment-variables)
  - [3. Set up the database](#3-set-up-the-database)
  - [4. Seed data](#4-seed-data)
  - [5. Run the backend](#5-run-the-backend)
- [Frontend Setup (PC)](#frontend-setup-pc)
- [Running on a Mobile Phone](#running-on-a-mobile-phone)
  - [Option A — USB phone (adb reverse, recommended for dev)](#option-a--usb-phone-adb-reverse-recommended-for-dev)
  - [Option B — Wi-Fi phone (same network as PC)](#option-b--wi-fi-phone-same-network-as-pc)
  - [Option C — Install a standalone APK](#option-c--install-a-standalone-apk)
  - [Android emulator](#android-emulator)
- [One-Click Launchers](#one-click-launchers)
- [How the Code Works (Workflow / Code Process)](#how-the-code-works-workflow--code-process)
  - [App launch flow](#app-launch-flow)
  - [Request lifecycle: tap → API → database → response](#request-lifecycle-tap--api--database--response)
  - [Role routing rules](#role-routing-rules)
  - [Booking → payment → approval workflow](#booking--payment--approval-workflow)
  - [Auth & security flow](#auth--security-flow)
- [API Reference](#api-reference)
- [Packages & Payments](#packages--payments)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)
- [Production Notes](#production-notes)

---

## Tech Stack

### Frontend (`lib/`, Flutter)

| Concern | Package / choice |
|---|---|
| Language / SDK | Dart, Flutter (`sdk: ^3.13.3`) |
| State management | `flutter_riverpod` ^2.6.1 |
| Routing | `go_router` ^14.8.1 (shell route + role-based redirects) |
| Networking | `dio` ^5.7.0, `connectivity_plus` (offline detection) |
| Token storage | `flutter_secure_storage` (access + refresh JWT in keystore/keychain) |
| Local storage | `shared_preferences` |
| Images | `cached_network_image`, bundled assets under `assets/images/` |
| UI extras | `shimmer`, `percent_indicator`, `badges`, `flutter_rating_bar`, `flutter_staggered_animations`, `pdf` + `share_plus` (invoice PDF), `intl`, `flutter_svg` |
| Fonts | PlusJakartaSans, PlayfairDisplay, DMSans, HindSiliguri (bundled in `assets/fonts/`) |

### Backend (`backend/`, FastAPI)

| Concern | Package / choice |
|---|---|
| Framework | `fastapi` 0.115.0, `uvicorn[standard]` 0.30.6 |
| ORM / DB | `sqlalchemy` 2.0.35; SQLite for dev, PostgreSQL (`psycopg[binary]` 3.2.3) for production |
| Migrations | `alembic` 1.13.3 (`backend/migrations/versions/0001`–`0004`) |
| Auth | `python-jose[cryptography]` (JWT HS256), `passlib[bcrypt]` + `bcrypt` 4.2.0 (password hashing) |
| Validation / config | `pydantic[email]` 2.9.2, `pydantic-settings`, `python-dotenv`, `python-multipart` |
| Testing | `pytest` (isolated temporary SQLite database) |

Python **3.11+** is required (see [Prerequisites](#prerequisites)).

---

## Features

### Tourist

- Sign up / sign in with a **show/hide password** toggle; forgot-password flow with a 10-minute reset code (`/auth/forgot-password` → `/auth/verify-code` → `/auth/reset-password`).
- Browse destinations, hotels, transports (routes between divisions/districts), guides and tourist spots; search and filters; favourites/saved items; reviews & ratings.
- Create bookings for hotels / guides / transport, view booking detail and invoice (PDF generated in-app and shareable), cancel own bookings.
- Pay for a booking (simulated card / cash / mobile methods — see [Packages & Payments](#packages--payments)); payment history.
- Subscription packages (Basic / Pro / Premium / Ultimate) with booking limits and discounts.
- Profile with **statistical dashboard** (booking/payment/spending charts), edit profile settings, help & support, contact form, About / Privacy / Terms pages.
- Offline banner + automatic backend-health retry; offline response caching in the API client.

### Hotel Manager

Sign-up includes a **dropdown of existing hotels** — the manager account is bound to
one hotel (`users.hotel_id`). The manager **only** sees their own dashboard (never the
tourist shell):

- Manage **room availability** for their hotel (modify rooms/availability).
- Approve / decline bookings for their hotel (`GET /bookings/managed`, status update).
- Approve / confirm payments for their hotel's bookings (`GET /payments/managed`).
- Revenue/occupancy statistics with charts.
- Profile settings (`/profile/edit` is allowed for staff roles).

### Guide

Sign-up includes **Division → District dropdowns** (Bangladesh locations data). Registration
automatically creates a public `Guide` profile linked to the account. The guide **only**
sees their own dashboard:

- Approve / decline guide bookings assigned to them.
- Approve / confirm payments for their bookings.
- Toggle **availability** (`guides.is_available`) and edit the public guide profile/settings.
- Booking/payment statistics with charts.

### Admin (separate account, separate table)

- Opened from the **“Admin sign in”** link on the login screen (tapping the ComfyGo logo
  five times on the login screen also routes there).
- Dashboard tracking platform-wide movement: total users by role, hotels, transports,
  guides, bookings, pending bookings/payments, revenue (`GET /admin/stats`).
- Manage users, bookings, payments (including voiding a payment), listings
  (approve / delete pending listings) and user packages.

> **Admin credentials (local dev database):** `admin@comfygo.com` / `Admin@12345`
> (System Administrator, created by `backend/scripts/seed_admin.py`).
> There is only ever **one** admin row — the script is idempotent and resets that
> account’s password. For your own deployment, set `ADMIN_EMAIL` / `ADMIN_PASSWORD`
> in `backend/.env` and re-run the script; never commit a real admin password.

### Design / UX

- Sign-in and sign-up pages use the full-page photo background
  `assets/images/background image.jfif` with a tourist-style linear gradient covering
  the **entire page** (no solid dark block); form fields are frosted glass over the photo.
- Home screen photo mosaic, Ken Burns animated backgrounds, shimmer loading, staggered
  animations, light/dark themes, responsive layout for phone/tablet/web widths.

---

## Project Structure

```text
comfygo/                                ← repo root (Flutter app)
├── pubspec.yaml                        ← Flutter deps, assets, fonts
├── README.md                           ← this file
├── run.bat / run.ps1 / run.sh          ← one-click: backend + Flutter (repo root)
├── start.bat                           ← one-click: kills old :8000, adb reverse, backend + Flutter
├── assets/
│   ├── images/                         ← bundled photos (incl. "background image.jfif",
│   │                                     Bandarban/, Coxs Bazar/, Srimangal/, Sundarban/,
│   │                                     divisions/, spots/)
│   ├── fonts/  illustrations/  icons/
├── lib/                                ← Flutter source
│   ├── main.dart                       ← entry point: backend host probe, health polling, app shell
│   ├── core/
│   │   ├── constants/api_constants.dart← base URL resolution (emulator/localhost/dart-define)
│   │   ├── router/app_router.dart      ← all GoRouter routes + role redirect guards
│   │   ├── services/network_service.dart ← host-alias probe, /health check
│   │   ├── theme/                      ← colors, tokens, light/dark themes
│   │   ├── widgets/                    ← CgBackground, glass cards, charts, navigation shell…
│   │   └── responsive/  utils/
│   ├── models/                         ← JSON models (user, hotel, guide, booking, payment…)
│   ├── services/                       ← ApiClient (Dio) + per-resource services, auth, invoice PDF
│   ├── state/                          ← Riverpod providers (auth, navigation, saved, services…)
│   ├── data/                           ← bundled static data (Bangladesh divisions/districts, spots)
│   └── features/
│       ├── auth/                       ← welcome, login, sign-up, forgot-password + auth widgets
│       ├── onboarding/                 ← splash, intro slides
│       ├── home/  destinations/  spots/ hotels/  transports/  guides/
│       ├── bookings/  payments/  packages/  saved/
│       ├── dashboards/                 ← hotel-manager & guide dashboards + guide settings
│       ├── admin/                      ← admin login + admin panel
│       └── profile/                    ← profile + stats, edit profile, help, contact, static pages
├── test/                               ← Flutter widget/golden/integration tests
├── android/ ios/ web/ windows/ linux/ macos/   ← platform runners
│
└── backend/                            ← FastAPI backend
    ├── requirements.txt  requirements-dev.txt
    ├── .env.example                    ← copy to .env (real .env is never committed)
    ├── start_backend.bat               ← backend-only launcher (+ adb reverse)
    ├── alembic.ini  migrations/versions/0001–0004
    ├── comfygo.db                      ← local SQLite dev database (do not commit)
    ├── app/
    │   ├── main.py                     ← FastAPI app, CORS, router mounting, /health
    │   ├── core/                       ← config.py (settings), database.py, rate_limit.py
    │   ├── models/                     ← SQLAlchemy tables (user, hotel, guide, booking…)
    │   ├── schemas/                    ← Pydantic request/response schemas
    │   ├── services/                   ← auth_service (JWT/bcrypt), reset_service
    │   ├── api/deps.py                 ← get_db, current-user / role dependencies
    │   └── api/v1/                     ← one router per resource (auth, hotels, bookings…)
    ├── scripts/                        ← seed.py, seed_admin.py, seed_listings.py,
    │                                     seed_more.py, seed_demo_activity.py,
    │                                     reset_demo_accounts.py, smoke_test.py
    └── tests/                          ← pytest suites (auth, bookings, payments, admin…)
```

---

## Architecture

```text
┌─────────────────────────────── Flutter app (phone / emulator / web) ───────────────────────────────┐
│  main.dart ──► resolveBackendBaseUrl() ──► health poll /health (offline banner + auto-retry)          │
│  GoRouter (app_router.dart) ──► redirect guard reads authProvider ──► role landing page               │
│  Screens (features/*) ──► Riverpod providers (state/) ──► Services (services/*_service.dart)          │
│  ApiClient (Dio): [Connectivity] → [OfflineCache] → [HostFallback] → [Retry] → [Auth: Bearer JWT]    │
│                   → [Log]        tokens in flutter_secure_storage; auto-refresh on 401                 │
└──────────────────────────────────────────────┬───────────────────────────────────────────────────────┘
                                               │  HTTP JSON, Authorization: Bearer <access_token>
                                               ▼
┌──────────────────────────────── FastAPI backend (backend/app) ─────────────────────────────────────┐
│  main.py: CORS ──► routers mounted under /api/v1 ──► api/deps.py (DB session, get_current_user,       │
│  role guards) ──► services (JWT HS256, bcrypt, password-reset codes) ──► SQLAlchemy models            │
│  config.py: Settings from backend/.env (DATABASE_URL, SECRET_KEY, APP_ENV, CORS, rate limits…)       │
└──────────────────────────────────────────────┬───────────────────────────────────────────────────────┘
                                               ▼
                        SQLite comfygo.db (dev)  │  PostgreSQL (production, via Alembic)
```

**Layering rules**

- **Frontend:** screens never call Dio directly — they go through a service
  (`lib/services/*`), which uses the single shared `ApiClient`. Global state lives in
  Riverpod providers (`lib/state/`); the router’s redirect reads `authProvider`
  without watching it (no rebuild loops).
- **Backend:** `api/v1/*` routers handle HTTP + Pydantic schemas, `services/*` hold
  auth logic, `models/*` are the SQLAlchemy tables, `core/config.py` is the single
  settings object, `api/deps.py` provides the DB session and auth dependencies.
  Staff endpoints (`/bookings/managed`, `/payments/managed`, `/hotels/mine`,
  `/guides/me`) are scoped server-side to the manager’s hotel / the guide’s own
  profile — a manager physically cannot approve another hotel’s booking.

---

## Data Model / Database Tables

| Table | Purpose | Key fields / notes |
|---|---|---|
| `users` | Tourist, guide, hotel-manager accounts | `role` enum (`tourist`/`guide`/`hotel_manager`/`admin`), bcrypt `hashed_password`, guide fields (bio, languages, specialization, experience, daily_rate), `hotel_id` for managers |
| `admins` | Administrator accounts (separate from `users`) | `email`, bcrypt `hashed_password`; exactly one row in dev |
| `destinations`, `activities` | Destinations and their activities/itineraries | division/district, images, rating |
| `hotels` | Hotel listings | location (division/district), price, rooms/availability, rating, owner |
| `guides` | Public guide profiles (auto-created at guide sign-up) | linked user, specialization, languages, rate, `is_available` |
| `transports` | Transport services & inter-district/division routes | from/to division+district, vehicle, fare |
| `bookings` | Bookings of hotels/guides/transport | `type`, `status` (pending/confirmed/declined/cancelled…), discount, notes |
| `payments` | Payment records per booking | method (`card` simulated, `cash`, mobile wallets), status, wallet number |
| `packages`, `user_packages` | Subscription tiers and user subscriptions | tier limits/discounts, status, expiry |
| `favorites` | Saved items per user | item type + id |
| `reviews` | Ratings/reviews on listings | user, target, rating, comment |
| `password_resets` | Forgot-password codes | code hash, expiry (10 min TTL) |
| `contact_messages` | Help/contact form submissions | admin inbox, resolved flag |

Migrations: `0001_initial_schema` → `0002_wallet_favorites_reviews` →
`0003_destination_activities` → `0004_booking_discount` (Alembic in `backend/migrations/`).

---

## Prerequisites

Install on the **PC** before anything else:

- **Flutter SDK** (stable, with Dart) — `flutter doctor` clean; Android Studio or the
  Android SDK + platform-tools (`adb`) for phone/emulator runs.
- **Python 3.11+** (3.10 works for the launchers, 3.11+ recommended).
- **PostgreSQL 14+** — *only* if you run the production config (below). Local dev uses
  the bundled SQLite file, no install needed.
- A USB cable **or** the same Wi-Fi network for a physical phone (see
  [Running on a Mobile Phone](#running-on-a-mobile-phone)).

---

## Backend Setup (PC)

> All backend commands run **from the `backend/` folder** unless stated otherwise.

### 1. Create the Python environment

Windows (PowerShell):

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

macOS/Linux:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

> The repo’s committed launcher scripts (`run.bat`, `start_backend.bat`, …) expect a
> venv named **`venv\`** if you use them; the manual commands above use **`.venv\`**.
> Create whichever name you actually use and call its python explicitly
> (e.g. `.\.venv\Scripts\python.exe -m uvicorn …`) to avoid confusion.

### 2. Configure environment variables

```powershell
Copy-Item .env.example .env        # macOS/Linux: cp .env.example .env
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Open `backend/.env` and set:

| Variable | Meaning | Dev example |
|---|---|---|
| `DATABASE_URL` | SQLAlchemy URL | `sqlite:///./comfygo.db` (dev) or `postgresql+psycopg://USER:PASSWORD@localhost:5432/comfygo` |
| `SECRET_KEY` | JWT signing secret, **≥ 32 chars** (required) | paste the generated value above |
| `APP_ENV` | `development` or `production` | `development` — production mode *rejects* SQLite and short secrets |
| `BACKEND_CORS_ORIGINS` | Allowed CORS origins (JSON list) | `["http://localhost:8000","http://localhost:3000"]` |
| `ADMIN_EMAIL` / `ADMIN_PASSWORD` | Used by `seed_admin.py` / smoke tests | your chosen admin login |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Access-token lifetime (default 30) | — |
| `REFRESH_TOKEN_EXPIRE_DAYS` | Refresh-token lifetime (default 7) | — |
| `RATE_LIMIT_ENABLED`, `AUTH_RATE_LIMIT`, `RESET_RATE_LIMIT`, `RATE_LIMIT_WINDOW_SECONDS` | Per-IP sliding-window rate limits on auth endpoints (defaults 60 / 10 per 60 s) | — |
| `RESET_CODE_TTL_MINUTES` | Password-reset code lifetime (default 10) | — |

Keep `.env` private — it is git-ignored and must never be committed.

### 3. Set up the database

**Option A — SQLite (local dev, what this repo uses).** Nothing to install. Point
`DATABASE_URL=sqlite:///./comfygo.db` in `.env`; tables are created by the seed
scripts (`Base.metadata.create_all`) and/or Alembic:

```powershell
alembic upgrade head
```

**Option B — PostgreSQL (production config).**

```sql
CREATE DATABASE comfygo;
CREATE USER comfygo_user WITH PASSWORD 'change-me';
GRANT ALL PRIVILEGES ON DATABASE comfygo TO comfygo_user;
```

```powershell
# .env → DATABASE_URL=postgresql+psycopg://comfygo_user:change-me@localhost:5432/comfygo
alembic upgrade head
```

Verify the connection with `GET /health` after starting (next steps).

### 4. Seed data

Run whichever seeds you need (all are idempotent — safe to re-run):

| Script | What it does |
|---|---|
| `python scripts/seed.py` | Full sample dataset (users, destinations, hotels, guides, transports, packages…). Skips when users already exist. Sample tourist: `ahmed@email.com` / `password123` — **change before any shared deployment**. |
| `python scripts/seed_admin.py` | Creates/resets the single admin (`admin@comfygo.com` / `Admin@12345` in dev). |
| `python scripts/seed_listings.py` | Adds hotels, guide profiles and transport routes to an already-used database (natural-key lookups, skips existing). |
| `python scripts/seed_more.py` | Extra guides/transports/hotels for the SQLite dev DB. |
| `python scripts/seed_demo_activity.py` | Demo bookings/payments (marked `[seed]`) so dashboards show live activity. |
| `python scripts/reset_demo_accounts.py` | Deletes all tourist/manager/guide accounts (and their bookings/payments) for clean-slate testing; keeps admin + listings. |
| `python scripts/smoke_test.py` | Live smoke test against a running server (needs `ADMIN_EMAIL`/`ADMIN_PASSWORD` in `.env`). |

### 5. Run the backend

```powershell
# from backend/, venv active — binds 0.0.0.0 so a phone on the LAN can reach it:
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Or double-click **`backend/start_backend.bat`** (activates `.venv`, sets up
`adb reverse`, then starts uvicorn on `0.0.0.0:8000`).

Check it is alive:

- `http://localhost:8000/health` → `{"status":"healthy"}`
- `http://localhost:8000/` → API banner JSON
- Interactive docs (Swagger): `http://localhost:8000/docs`
- OpenAPI JSON: `http://localhost:8000/api/v1/openapi.json`

> **Do not start a second copy** while one is already listening on port 8000 — if the
> health check already answers, the backend is running; find/stop the old process
> (Windows: `netstat -ano | findstr :8000`, then `taskkill //PID <pid> //F` in Git Bash)
> before restarting with new code.

---

## Frontend Setup (PC)

From the **repository root**:

```bash
flutter pub get
flutter analyze        # static analysis — should be clean
flutter run            # picks a connected device/emulator automatically
```

Copy/asset notes: fonts and images are declared in `pubspec.yaml` under `flutter:`
(`assets/images/…` with spaces in folder names is intentional — keep them exact).

---

## Running on a Mobile Phone

The backend must be running on the PC first ([above](#5-run-the-backend)). How the
phone reaches `0.0.0.0:8000` depends on the connection:

| Target | Base URL the app uses | Setup needed |
|---|---|---|
| Android **emulator** | `http://10.0.2.2:8000` (auto) | backend running; nothing else |
| **USB** phone | `http://localhost:8000` via `adb reverse` (auto-probed, falls back) | `adb reverse tcp:8000 tcp:8000` |
| **Wi-Fi** phone | `http://<PC-LAN-IP>:8000` (explicit) | same Wi-Fi + firewall allow; pass `--dart-define` |
| Desktop / web / iOS simulator | `http://localhost:8000` (auto) | backend running |

### Option A — USB phone (adb reverse, recommended for dev)

```powershell
# PC terminal 1 — backend (from backend/, venv active):
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# PC terminal 2 — forward the phone's localhost:8000 to the PC + run the app:
adb reverse tcp:8000 tcp:8000
flutter run
```

`backend/start_backend.bat` and `start.bat` (repo root) already run the
`adb reverse` step for you. The app additionally probes `10.0.2.2` ↔ `localhost`
on Android at startup and keeps whichever host answers, so a missing reverse is
often self-healing — but set it up anyway.

### Option B — Wi-Fi phone (same network as PC)

1. On the PC find its LAN IP: Windows `ipconfig` → IPv4 Address
   (e.g. `192.168.0.103`); macOS/Linux `ipconfig getifaddr en0` / `hostname -I`.
2. Allow inbound Python/uvicorn through the firewall on port **8000** (private network).
3. Run the app with that address baked in (no `adb reverse` needed):

```bash
flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LAN_IP:8000
# e.g. flutter run --dart-define=API_BASE_URL=http://192.168.0.103:8000
```

> The PC’s LAN IP changes when you move networks/DHCP renews — if the phone suddenly
> can’t connect, re-check the IP and re-run with the new `--dart-define`, or switch
> to USB + `adb reverse` (immune to IP changes).

### Option C — Install a standalone APK

```bash
flutter build apk --debug --dart-define=API_BASE_URL=http://YOUR_PC_LAN_IP:8000
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Release builds **require HTTPS**: the app throws at startup if a non-debug build
points at a plain `http://` URL — deploy the backend behind TLS first
(see [Production Notes](#production-notes)).

### Android emulator

```bash
flutter emulators            # list, then:
flutter emulators --launch <id>
flutter run                  # auto-uses http://10.0.2.2:8000
```

---

## One-Click Launchers

| Script | What it does |
|---|---|
| `run.bat` / `run.ps1` / `run.sh` (root) | Creates `venv` if missing, installs deps, starts backend in a new window (`--reload`, `0.0.0.0:8000`), waits, then `flutter run`. Ctrl+C / closing the window stops both. |
| `start.bat` (root) | Same, plus kills any process already listening on `:8000`, waits for `/health`, sets up `adb reverse`, then `flutter run`. |
| `backend/start_backend.bat` | Backend only: activates `backend\.venv`, sets up `adb reverse`, starts uvicorn on `0.0.0.0:8000`. |

These scripts are conveniences — everything they do is spelled out in
[Backend Setup](#backend-setup-pc) and [Running on a Mobile Phone](#running-on-a-mobile-phone).

---

## How the Code Works (Workflow / Code Process)

### App launch flow

```text
main()  (lib/main.dart)
  ├─ resolveBackendBaseUrl()        ← probe Android host aliases (10.0.2.2 vs localhost)
  ├─ runApp(ProviderScope(ComfyGoApp))
  └─ ComfyGoApp: start /health polling (2 s delay, then every 10 s while down)
        └─ offline banner appears if backend is unreachable; “Backend reconnected!” when it returns

GoRouter initialLocation = /splash
  splash ──► first run? /intro slides ──► /welcome ──► /login | /signup | /forgot-password
                already signed in? ────────────────► role landing page (see below)
```

### Request lifecycle: tap → API → database → response

```text
1. User taps (e.g. “Sign in” / “Book”)
2. Screen (features/…) calls a Riverpod provider (state/) or a service directly
3. Service (services/*_service.dart) builds the request via ApiClient
4. ApiClient interceptors (lib/services/api_client.dart):
     Connectivity → OfflineCache → HostFallback → Retry → Auth (injects Bearer JWT,
     refreshes the token on 401) → Log
5. HTTP hits FastAPI DATA at ApiConstants.baseUrl + /api/v1/<resource>
   (baseUrl resolved in lib/core/constants/api_constants.dart: dart-define override
    wins; else Android emulator 10.0.2.2 / localhost; desktop/web localhost)
6. Backend: CORS → router (app/api/v1/<resource>.py) → deps.py
   (get_db session, get_current_user / require_role) → Pydantic schema validation
   → service/model query → commit
7. JSON response → service maps it to a model (lib/models/*_model.dart) → provider/state
   updates → screen rebuilds. Errors surface as ApiException with friendly text.
```

Tokens are stored only in `flutter_secure_storage` (`jwt_token`, `refresh_token`);
the refresh token is exchanged at `POST /auth/refresh` when the access token expires
(30 min) instead of forcing a re-login.

### Role routing rules

Enforced in the GoRouter `redirect` callback (`lib/core/router/app_router.dart`) —
compare **enum values**, not strings (the Dart enum name is `hotelManager`, the API
sends `hotel_manager`):

| Signed-in role | Allowed | Redirected to |
|---|---|---|
| Guest | `/splash`, `/intro`, `/welcome`, `/login`, `/signup`, `/forgot-password`, `/admin-login` | `/login` from anywhere else |
| Tourist (`tourist`) | tourist shell (`/`, `/destinations`, `/bookings`, `/saved`, `/profile`) + all detail/booking/payment routes | `/` from login/signup; `/` if opening a staff dashboard |
| Hotel Manager (`hotel_manager`) | `/hotel-dashboard(+settings)`, `/profile/edit` | everything else → `/hotel-dashboard` |
| Guide (`guide`) | `/guide-dashboard(+settings)`, `/profile/edit` | everything else → `/guide-dashboard` |
| Admin (`admin`) | `/admin`, `/admin-login` | everything else → `/admin` (never the tourist shell) |

### Booking → payment → approval workflow

```text
Tourist ──POST /bookings──► booking (status: pending) ──► pays ──POST /payments──► payment (pending)
   ▲                                                                                     │
   │            hotel manager (own hotel) / guide (own profile) reviews                ▼
   └──────────  PUT /bookings/{id}/status  +  PUT /payments/{id}/confirm  ◄── staff dashboard
                    (scoped: /bookings/managed, /payments/managed list ONLY their items)
Admin can additionally void a payment (PUT /admin/payments/{id}/void) and approve/delete listings.
Tourist can cancel own booking (PUT /bookings/{id}/cancel). Cash payments stay pending
until the collector/staff confirms; see Packages & Payments.
```

### Auth & security flow

- **Passwords:** bcrypt hashes only (`passlib`); never stored or logged in plain text.
- **Sign-up by role:** tourist = plain account; hotel manager = picks an existing hotel
  from the dropdown (`hotel_id`); guide = Division/District dropdowns + auto-created
  `Guide` row with `is_available` toggle.
- **JWT:** HS256 (`SECRET_KEY`, ≥ 32 chars); access 30 min + refresh 7 days
  (configurable). Admins authenticate against the separate `admins` table via
  `POST /admin/login` and receive the same token shape with `role: admin`.
- **Forgot password:** request code → verify code → reset (codes expire in 10 min,
  stored hashed in `password_resets`).
- **Rate limiting:** per-IP sliding window on auth/reset endpoints
  (`backend/app/core/rate_limit.py`); token-gated endpoints return 401 without a
  valid Bearer token (verified by tests).
- **Production guard:** with `APP_ENV=production` the backend refuses to boot with a
  short `SECRET_KEY` or an SQLite `DATABASE_URL`.

---

## API Reference

Base: `<host>:8000/api/v1` · Docs: `GET /docs` (Swagger UI) · Health: `GET /health`.
Auth header on protected routes: `Authorization: Bearer <access_token>`.

| Area | Endpoints |
|---|---|
| Auth (`/auth`) | `POST /login`, `POST /register` (accepts `role`, `hotel_id`, guide `division`/`district`), `POST /forgot-password`, `POST /verify-code`, `POST /reset-password`, `POST /refresh`, `GET/PUT /profile` |
| Destinations | `GET /destinations`, `GET /destinations/featured`, `GET /destinations/{id}` |
| Hotels | `GET /hotels`, `GET /hotels/mine` (manager’s), `GET /hotels/{id}`, `POST /hotels`, `PUT /hotels/{id}`, `DELETE /hotels/{id}` |
| Transports | `GET /transports` (division/district routes), `GET /transports/{id}`, `POST /transports`, `PUT /transports/{id}` |
| Guides | `GET /guides`, `GET /guides/me` (own profile), `GET /guides/{id}`, `POST /guides`, `PUT /guides/{id}` |
| Bookings | `GET /bookings` (mine), `GET /bookings/managed` (staff-scoped), `GET /bookings/{id}`, `POST /bookings`, `PUT /bookings/{id}/cancel`, `PUT /bookings/{id}/status` |
| Payments | `GET /payments` (mine), `GET /payments/managed` (staff-scoped), `GET /payments/{id}`, `POST /payments`, `PUT /payments/{id}/confirm`, `PUT /payments/{id}/refund` |
| Packages | `GET /packages`, `GET /packages/{id}`, user-package routes under `/user-packages` |
| Admin (`/admin`) | `POST /login`, `GET /stats`, `GET /users`, `GET /bookings`, `GET /payments`, `GET /listings`, `PUT /listings/{id}/approve`, `DELETE /listings/{id}`, `PUT /payments/{id}/void`, `GET /user-packages` |
| Favorites | `GET/POST /favorites`, `DELETE /favorites/{item_type}/{item_id}` |
| Reviews | `GET/POST /reviews` |
| Contact | `POST /contact`, `GET /contact/inbox`, `PUT /contact/{id}/resolve` |

---

## Packages & Payments

- **Tiers (proposed monthly):** Basic ৳0 (3 bookings) · Pro ৳499 (10 bookings, 5%
  discount, priority listing) · Premium ৳999 (unlimited, 10% discount, featured
  listing) · Ultimate ৳1,999 (unlimited, 20% discount, VIP support, exclusive
  packages). Subscriptions are available to non-admin users; listing benefits apply
  to guide and hotel-manager listings.
- **Card payments are simulated** for sandbox development — no card is charged and
  no payment processor is contacted. Cash stays `pending` until an admin/staff
  confirms collection. Integrate a real provider (e.g. SSLCommerz/bKash/Stripe)
  before accepting production payments.

---

## Testing

**Backend** (isolated temporary SQLite DB — your dev data is untouched):

```powershell
cd backend
python -m pytest -q            # suites: health, auth, bookings, payments, admin, listings, packages, public data…
python scripts/smoke_test.py   # optional live check against a running server
```

**Flutter:**

```bash
flutter analyze                       # static analysis
flutter test                          # widget + golden suites (auth pages, home, responsive…)
flutter test test/golden_auth_reference_test.dart   # auth-page goldens only
```

Goldens live in `test/goldens/`; after an intentional UI change, regenerate with
`flutter test --update-goldens <file>` and **visually inspect the diff images**
before accepting them. Failed runs drop candidate images in `test/failures/`.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| Phone shows offline banner / all requests fail | Backend not running or wrong host. Check `http://<host>:8000/health`. USB: re-run `adb reverse tcp:8000 tcp:8000`. Wi-Fi: confirm PC LAN IP + firewall port 8000, rebuild/run with the new `--dart-define=API_BASE_URL=…`. The app auto-retries `/health` every 10 s and clears the banner when the backend returns. |
| `Address already in use` / port 8000 busy | An old uvicorn is still running. Windows: `netstat -ano \| findstr :8000` then stop that PID. Don’t stack instances. |
| Backend crashes on startup — `SECRET_KEY` / `DATABASE_URL` errors | `backend/.env` missing or invalid. Copy `.env.example`, set a ≥ 32-char `SECRET_KEY` and a valid `DATABASE_URL`; restart from `backend/` so the `.env` file is found. |
| `ModuleNotFoundError` in backend | Wrong venv. Activate the venv you installed into (`.venv` vs `venv`) or call its python directly: `.\.venv\Scripts\python.exe -m uvicorn …`. |
| Login returns 401 for every account | Dev DB was reset/re-seeded. Re-run `scripts/seed_admin.py` (admin) / `scripts/seed.py` (sample users), or delete the account’s stored tokens by signing up again. |
| Manager/guide lands on tourist home | They registered as `tourist`, or the role didn’t save. Re-register choosing the correct role chip (hotel dropdown / division+district for guides); router redirect keys off the enum value. |
| “Release builds require an HTTPS API_BASE_URL” | Non-debug build pointed at `http://`. Use `--debug` for LAN dev, or deploy behind HTTPS (below). |
| Golden tests failing after UI tweak | Expected if the design changed. Run `--update-goldens`, open `test/goldens/*.png`, confirm the change is the one you intended, then re-run. |
| bcrypt `__about__` AttributeError warning in backend log | Known passlib/bcrypt version noise in dev logs; hashing still works. Pin/upgrade passlib+bcrypt pairs if it ever becomes an error. |

---

## Production Notes

1. **PostgreSQL + Alembic:** set a `postgresql+psycopg://…` `DATABASE_URL`, run
   `alembic upgrade head`, seed admin/listings, set `APP_ENV=production` (enforced:
   no SQLite, `SECRET_KEY` ≥ 32 chars).
2. **HTTPS everywhere:** put uvicorn behind a TLS reverse proxy (nginx/Caddy/Traefik)
   or a hosted platform; build the app with
   `flutter build apk --release --dart-define=API_BASE_URL=https://YOUR_DOMAIN`.
3. **Secrets:** real `SECRET_KEY`, `ADMIN_PASSWORD` and DB credentials live only in
   the server’s `.env` / secret manager — never in git. Rotate the dev admin
   password and sample accounts (`ahmed@email.com` etc.) before any shared deploy.
4. **Payments:** replace the simulated card flow with a real provider and webhooks
   before charging anyone.
5. **Media licensing:** seeded listing/destination photos come from Unsplash —
   review each source URL and its current license terms before release.
