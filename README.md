# MyDay — Plan Your Day. Build Your Future.

> **Course:** Mobile Application Development (MAD) — Year 3 Final Project  
> **Institution:** National University of Management (NUM)  
> **Student:** Meng Theth (`mengtheth`)

A comprehensive, production-grade personal productivity and habit-tracking ecosystem comprising a **Laravel 13 REST API backend**, a **React 19 web single-page application**, and a **Flutter 3.47 cross-platform mobile application**, backed by **PostgreSQL 18** and **Docker Compose**.

---

## 🏗️ Architecture Overview

```
Fina_Project/
├── backend/                       # Laravel 13 + PHP 8.4 REST API (Port 8080)
│   ├── app/Http/Controllers/Api/  # Auth, Task, Category, Goal, Habit, Dashboard
│   ├── app/Models/                # Eloquent models (Sanctum tokens, relationships)
│   ├── database/migrations/       # Automated DB schema (Users, Tasks, Habits, Goals)
│   ├── database/seeders/          # Default seeder (Demo user, categories, sample habits)
│   ├── routes/api.php             # Versioned REST endpoints (/api/v1/...)
│   ├── tests/Feature/             # PHPUnit integration test suite
│   ├── Dockerfile                 # Alpine PHP 8.4 container configuration
│   └── phpunit.xml                # Automated test runner config
│
├── frontend/                      # React 19 + Tailwind CSS Web Client (Port 5173 / 3000)
│   ├── src/pages/                 # Today, Tasks, Habits, Goals, Analytics
│   ├── src/services/              # Axios/Fetch API services with JWT Bearer auth
│   └── Dockerfile                 # Multi-stage production Nginx container
│
├── mobile/                        # Flutter 3.47 + Dart 3.13 Mobile App
│   ├── lib/core/network/          # Centralized ApiClient with auth header interceptor
│   ├── lib/models/                # Task, Habit, Goal, Category, User models
│   ├── lib/services/              # Rest API services
│   ├── lib/screens/               # Native screens for mobile navigation
│   └── test/                      # Flutter widget & unit test suite
│
├── docker-compose.yml             # Orchestration for PostgreSQL 17, Laravel, React
└── README.md                      # Project documentation
```

---

## ⚡ Quick Start

### 1. Database (PostgreSQL)
Ensure PostgreSQL is running locally on port `5432` with database `myday`:
```powershell
# Default credentials:
# Host: 127.0.0.1:5432 | DB: myday | User: postgres | Pass: 1234
```

### 2. Backend (Laravel 13 API)
```powershell
cd backend

# 1. Install Composer dependencies
composer install

# 2. Run migrations and database seeder
php artisan migrate --seed

# 3. Run automated PHPUnit test suite
php artisan test

# 4. Start API server on port 8080
php artisan serve --host=127.0.0.1 --port=8080
```
- **API Base URL:** `http://127.0.0.1:8080/api/v1`
- **Health Check:** `http://127.0.0.1:8080/api/v1/health`
- **Default Login:** `mengtheth` / `password123`

### 3. Frontend (React 19 + Vite)
```powershell
cd frontend
npm install
npm run dev
```
Open `http://localhost:5173` in your browser.

### 4. Mobile Client (Flutter)
```powershell
cd mobile
flutter pub get
flutter test
flutter run
```

### 5. Unified Docker Orchestration
To start all services with one command:
```powershell
docker compose up --build
```

---

## 🧪 Verification & Test Results

| Component | Test Command | Result |
| :--- | :--- | :--- |
| **Laravel Backend** | `php artisan test` | **4/4 passed** (44 assertions) |
| **REST API Live Suite** | PowerShell REST probe | **10/10 endpoints verified 200 OK** |
| **Flutter Mobile** | `flutter test` | **2/2 passed** |
| **React Web Frontend** | `npm run build` | **0 errors** (built in 1.02s) |

---

## 🔐 Demo Credentials
- **Username:** `mengtheth`
- **Password:** `password123`
- **Email:** `mengtheth@example.com`
- **Full Name:** Meng Theth
