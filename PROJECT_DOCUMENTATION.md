# Project Documentation: MyDay — Plan Your Day. Build Your Future.

```
========================================================================================
ACADEMIC FINAL PROJECT REPORT & TECHNICAL SPECIFICATION
COURSE:        Mobile Application Development (MAD) — Year 3
INSTITUTION:   National University of Management (NUM)
FACULTY:       Faculty of Digital Economy / Computer Science & Information Technology
CANDIDATE:     Meng Theth (Username: `mengtheth`)
ACADEMIC YEAR: 2026
SYSTEM STATUS: Production-Ready / Fully Tested & Containerized
========================================================================================
```

---

## Table of Contents
1. [Executive Summary & Problem Statement](#1-executive-summary--problem-statement)
2. [High-Level System Architecture](#2-high-level-system-architecture)
3. [Technology Stack](#3-technology-stack)
4. [Database Design & Data Dictionary](#4-database-design--data-dictionary)
5. [RESTful API Specifications & Endpoints](#5-restful-api-specifications--endpoints)
6. [Mobile Application (Flutter) Architecture](#6-mobile-application-flutter-architecture)
7. [Web Application (React 19) Architecture](#7-web-application-react-19-architecture)
8. [DevOps, Containerization & Orchestration](#8-devops-containerization--orchestration)
9. [Testing, Quality Assurance & Verification](#9-testing-quality-assurance--verification)
10. [Installation & Deployment Guide](#10-installation--deployment-guide)
11. [Future Enhancements & Roadmap](#11-future-enhancements--roadmap)

---

## 1. Executive Summary & Problem Statement

### 1.1 Problem Statement
Modern professionals and students frequently juggle multiple fragmented applications: one app for todo lists, another for recurring habit tracking, and another for long-term goal management. This fragmentation causes cognitive overload, poor habit retention, and a lack of clear alignment between daily micro-tasks and long-term strategic objectives.

### 1.2 The MyDay Solution
**MyDay** is a unified, cross-platform productivity ecosystem designed to bridge the gap between daily execution and high-level aspirations. It integrates:
- **Task Management**: Prioritized daily and future tasks with deadlines and categories.
- **Habit Tracking**: Daily streak tracking, habit completion logging, and habit health metrics.
- **Goal Alignment**: Direct linkage between daily tasks and overarching life/career goals, featuring automatic progress calculation.
- **Unified Productivity Dashboard**: Real-time aggregation of task completion rates, daily habit compliance, and progress indicators.

---

## 2. High-Level System Architecture

MyDay is built using a modern **Three-Tier Multi-Client Architecture**, decoupling business logic, data persistence, and user interfaces.

```mermaid
flowchart TD
    subgraph Clients["Client Tier"]
        FlutterApp["Flutter 3.47 Mobile App\n(Android / iOS / Desktop)"]
        ReactApp["React 19 + Tailwind Web App\n(Vite SPA / Port 3000 & 5173)"]
    end

    subgraph Gateway["Reverse Proxy / Web Server"]
        Nginx["Nginx Reverse Proxy"]
    end

    subgraph Application["Application Tier (Port 8080)"]
        LaravelAPI["Laravel 13 REST API (PHP 8.4)\nControllers • Sanctum Auth • Eloquent ORM"]
    end

    subgraph DataTier["Data Persistence Tier (Port 5432/5433)"]
        Postgres["PostgreSQL 17/18 Relational Database\nUsers • Categories • Goals • Tasks • Habits"]
    end

    FlutterApp -->|"HTTPS / REST (Bearer Token)"| LaravelAPI
    ReactApp -->|"HTTP / REST (Bearer Token)"| Nginx
    Nginx -->|"Proxy Pass"| LaravelAPI
    LaravelAPI -->|"PDO PgSQL"| Postgres
```

### Key Architectural Strengths:
1. **Single Source of Truth**: All mobile and web operations communicate through the identical versioned REST API (`/api/v1/*`).
2. **Stateless Authentication**: Powered by Laravel Sanctum Bearer tokens, providing secure session management across web and native mobile clients.
3. **Reactive Goal Calculation**: Whenever a task is marked `COMPLETED` or `TODO`, the parent Goal automatically recalculates its `progressPercentage` dynamically.

---

## 3. Technology Stack

| Layer | Technology | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Mobile Client** | **Flutter / Dart** | Flutter 3.47 / Dart 3.13 | Cross-platform native mobile application (Android & iOS). |
| **Web Client** | **React / Vite** | React 19 / Vite 6.0 | Responsive web dashboard and administrative interface. |
| **Styling** | **Tailwind CSS** | v3.4 | Utility-first responsive design across all screen form factors. |
| **Backend Framework** | **Laravel** | v13 (PHP 8.4) | High-performance RESTful API, validation, and business logic. |
| **Authentication** | **Laravel Sanctum** | v4.0 | Token-based API authentication for web and mobile clients. |
| **Database** | **PostgreSQL** | v17 / v18 Alpine | Relational database with foreign key cascades and indexed queries. |
| **Containerization** | **Docker & Docker Compose**| v2.30+ | Multi-container orchestration (PostgreSQL, PHP-FPM/CLI, Nginx). |

---

## 4. Database Design & Data Dictionary

### 4.1 Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS ||--o{ CATEGORIES : owns
    USERS ||--o{ GOALS : creates
    USERS ||--o{ TASKS : assigns
    USERS ||--o{ HABITS : tracks

    CATEGORIES ||--o{ TASKS : categorizes
    CATEGORIES ||--o{ HABITS : categorizes

    GOALS ||--o{ TASKS : contains
    HABITS ||--o{ HABIT_COMPLETIONS : logs

    USERS {
        bigint id PK
        string username UK
        string email UK
        string password
        string full_name
        string timezone
        string role
        timestamp created_at
    }

    CATEGORIES {
        bigint id PK
        string name UK
        string color
        bigint user_id FK
        timestamp created_at
    }

    GOALS {
        bigint id PK
        string title
        text description
        string category
        date start_date
        date target_date
        string status
        string target_metric
        bigint user_id FK
        timestamp created_at
    }

    TASKS {
        bigint id PK
        string title
        text description
        string status
        string priority
        string category
        date due_date
        string due_time
        int estimated_minutes
        string goal_title
        timestamp completed_at
        bigint category_id FK
        bigint goal_id FK
        bigint user_id FK
        timestamp created_at
    }

    HABITS {
        bigint id PK
        string name
        text description
        string category
        bigint category_id FK
        string frequency
        string target
        boolean is_active
        bigint user_id FK
        timestamp created_at
    }

    HABIT_COMPLETIONS {
        bigint id PK
        bigint habit_id FK
        date completion_date
        text note
        timestamp created_at
    }
```

### 4.2 Data Dictionary

#### 1. `users` Table
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | PRIMARY KEY, AUTO_INCREMENT | Unique user identifier |
| `username` | VARCHAR(255) | UNIQUE, NOT NULL | Account login handle |
| `email` | VARCHAR(255) | UNIQUE, NOT NULL | Email address |
| `password` | VARCHAR(255) | NOT NULL | Bcrypt hashed password |
| `full_name` | VARCHAR(255) | NULLABLE | Display name (e.g., Meng Theth) |
| `timezone` | VARCHAR(50) | DEFAULT 'Asia/Phnom_Penh' | Local user timezone |
| `role` | VARCHAR(30) | DEFAULT 'ROLE_USER' | User authorization role |

#### 2. `tasks` Table
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | PRIMARY KEY, AUTO_INCREMENT | Task identifier |
| `title` | VARCHAR(255) | NOT NULL | Task summary |
| `description` | TEXT | NULLABLE | Detailed description |
| `status` | VARCHAR(30) | DEFAULT 'TODO' | `TODO`, `IN_PROGRESS`, `COMPLETED` |
| `priority` | VARCHAR(20) | DEFAULT 'MEDIUM' | `LOW`, `MEDIUM`, `HIGH` |
| `category` | VARCHAR(50) | DEFAULT 'General' | Category name tag |
| `due_date` | DATE | NULLABLE, INDEXED | Due date for task completion |
| `due_time` | VARCHAR(20) | NULLABLE | Scheduled time |
| `estimated_minutes`| INT | NULLABLE | Expected duration |
| `goal_id` | BIGINT | FOREIGN KEY (`goals.id`), ON DELETE SET NULL | Associated strategic goal |
| `completed_at`| TIMESTAMP | NULLABLE | Timestamp of completion |

#### 3. `goals` Table
| Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `id` | BIGINT | PRIMARY KEY, AUTO_INCREMENT | Goal identifier |
| `title` | VARCHAR(255) | NOT NULL | Strategic goal title |
| `description` | TEXT | NULLABLE | Long-term objective description |
| `start_date` | DATE | DEFAULT CURRENT_DATE | Kick-off date |
| `target_date`| DATE | NOT NULL | Target completion date |
| `status` | VARCHAR(50) | DEFAULT 'IN_PROGRESS' | `NOT_STARTED`, `IN_PROGRESS`, `COMPLETED` |

#### 4. `habits` & `habit_completions` Tables
- `habits`: Stores recurring daily routines with tracking metadata (`frequency`, `target`, `is_active`).
- `habit_completions`: Unique constraint on `(habit_id, completion_date)` preventing double submissions per day while enabling streak auditing.

---

## 5. RESTful API Specifications & Endpoints

All endpoints use standard JSON payloads and are prefixed with `/api/v1`. Protected routes require the `Authorization: Bearer <sanctum_token>` header.

### 5.1 Endpoint Matrix

| Method | Endpoint | Auth | Description |
| :--- | :--- | :---: | :--- |
| `GET` | `/health` | No | System health check (`status: UP`). |
| `POST` | `/auth/register` | No | Register a new user account. |
| `POST` | `/auth/login` | No | Authenticate user & return Sanctum Bearer token. |
| `GET` | `/auth/me` | Yes | Retrieve authenticated user profile. |
| `GET` | `/tasks` | Optional | Retrieve all tasks (supports filtering). |
| `POST` | `/tasks` | Optional | Create a new task (links to `goal_id` if present). |
| `PUT` | `/tasks/{id}` | Optional | Update task title, description, priority, due date. |
| `PATCH`| `/tasks/{id}/status` | Optional | Update task status (`TODO` / `COMPLETED`). |
| `DELETE`| `/tasks/{id}` | Optional | Permanently delete a task. |
| `GET` | `/categories` | Optional | List all available category tags with color schemes. |
| `POST` | `/categories` | Optional | Create a customized category tag. |
| `GET` | `/goals` | Optional | List goals with calculated progress percentages. |
| `POST` | `/goals` | Optional | Create a high-level strategic milestone. |
| `GET` | `/habits` | Optional | List active habits with streak counts. |
| `POST` | `/habits/{id}/completions` | Optional | Check-in habit for today (increments streak). |
| `DELETE`| `/habits/{id}/completions/{date}`| Optional | Undo habit completion for the given date. |
| `GET` | `/dashboard/summary` | Optional | Retrieve KPI metrics (completion %, overdue, streaks). |

### 5.2 Sample Request & Response Payloads

#### Authentication Login (`POST /api/v1/auth/login`)
```json
// Request Body
{
  "username": "mengtheth",
  "password": "password123"
}

// Response (200 OK)
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "1|sanctum_token_string_here...",
    "tokenType": "Bearer",
    "user": {
      "id": 1,
      "username": "mengtheth",
      "email": "mengtheth@example.com",
      "fullName": "Meng Theth"
    }
  }
}
```

#### Dashboard Summary (`GET /api/v1/dashboard/summary`)
```json
// Response (200 OK)
{
  "success": true,
  "data": {
    "totalTasks": 8,
    "completedTasks": 5,
    "pendingTasks": 3,
    "overdueTasks": 0,
    "completionPercentage": 62.5,
    "activeHabitsCount": 4,
    "habitsCompletedTodayCount": 3
  }
}
```

---

## 6. Mobile Application (Flutter) Architecture

The mobile client is built on **Flutter 3.47** using clean structural layering.

```
mobile/lib/
├── core/
│   ├── constants/api_constants.dart    # Central API URL definitions
│   ├── network/api_client.dart         # HTTP Client with automatic Bearer token injection
│   └── theme/app_theme.dart            # Material Design 3 color palette & typography
├── models/
│   ├── dashboard_stats_model.dart      # Strongly-typed Dashboard KPI model
│   ├── goal_model.dart                 # Goal & progress tracking model
│   ├── habit_model.dart                # Habit with streak & today status
│   ├── task_model.dart                 # Task entity model with JSON serialization
│   └── user_model.dart                 # User profile model
├── screens/
│   ├── login_screen.dart               # User authentication UI
│   ├── main_shell.dart                 # BottomNavigationBar wrapper
│   ├── dashboard_screen.dart           # Daily overview & KPI cards
│   ├── tasks_screen.dart               # Task list with status toggle & filtering
│   ├── habits_screen.dart              # Habit streak counter & one-tap check-in
│   └── goals_screen.dart               # Strategic goal progress bars
└── services/
    ├── auth_service.dart               # Login/Logout token management
    ├── task_service.dart               # Task CRUD operations
    ├── habit_service.dart              # Habit check-in / check-out API calls
    └── goal_service.dart               # Goal monitoring
```

### Key Mobile Capabilities:
- **Zero-Latency Feel**: Optimistic UI toggling when marking tasks or habits as completed.
- **Fail-Safe Fallbacks**: Robust error handling displaying meaningful Snackbars upon network interruption.
- **Cross-Platform Adaptability**: Identical visual fidelity on Android physical devices, emulators, and desktop builds.

---

## 7. Web Application (React 19) Architecture

The web application is constructed as a modern Single Page Application (SPA) utilizing **React 19**, **Vite**, and **Tailwind CSS**.

### Key Highlights:
1. **Interactive Dashboard**: Real-time progress bars, completion velocity gauges, and quick-add modals for frictionless task entry.
2. **Category Color Coding**: Tasks and habits inherit distinctive visual badge accents based on their categories (e.g., Work, Study, Health).
3. **Modular Component Hierarchy**:
   - `Shell.jsx`: Responsive layout container with persistent sidebar navigation.
   - `TodayDashboard.jsx`: Focus area summarizing today's schedule and priority tasks.
   - `TaskModal.jsx`: Modal for creating and editing tasks with date pickers and priority selectors.
   - `HabitList.jsx`: Interactive daily tracker with streak flames and completion states.

---

## 8. DevOps, Containerization & Orchestration

MyDay includes an enterprise-grade `docker-compose.yml` configuration orchestrating three distinct services in an isolated bridge network:

```yaml
services:
  postgres:
    image: postgres:17-alpine
    container_name: myday-postgres
    ports:
      - "5433:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres -d myday"]

  backend:
    build: ./backend
    container_name: myday-backend
    depends_on:
      postgres:
        condition: service_healthy
    ports:
      - "8080:8080"

  frontend:
    build: ./frontend
    container_name: myday-frontend
    depends_on:
      - backend
    ports:
      - "3000:80"
```

### Benefits:
- **Port Collision Prevention**: Host port `5433` maps to internal `5432` to avoid interfering with any existing local PostgreSQL instances.
- **Health Checks & Startup Sequencing**: Backend waits for PostgreSQL's `pg_isready` before accepting connections.
- **Production-Ready Nginx Image**: Web assets are compiled via multi-stage Node build and served through optimized Nginx.

---

## 9. Testing, Quality Assurance & Verification

The project underwent comprehensive automated testing across backend, frontend, and mobile components.

### 9.1 Verification Summary Matrix

| Component | Test Suite | Scope | Result |
| :--- | :--- | :--- | :---: |
| **Laravel Backend** | `php artisan test` | Auth, Task/Goal/Habit lifecycle, Progress updates | **4/4 PASSED** (44 assertions) |
| **REST API Contract** | End-to-end HTTP Probes | 10 Core REST endpoints tested against live server | **10/10 VERIFIED (200 OK)** |
| **Flutter Mobile** | `flutter test` | Widget rendering, Navigation shell, Model parsing | **2/2 PASSED** |
| **React Web Frontend**| `npm run build` | TypeScript/JSX compilation & bundle verification | **0 ERRORS** (Built in 1.02s) |

---

## 10. Installation & Deployment Guide

### 10.1 Prerequisites
- PHP 8.2 or 8.4 with Composer
- Node.js 18+ and npm
- Flutter SDK 3.24+
- PostgreSQL 16+ OR Docker Desktop

### 10.2 Option A: Single-Command Docker Deployment (Recommended)
```powershell
# Navigate to the project root
cd E:\NUM\Years3\MAD\Fina_Project

# Start all containers in background
docker compose up --build -d
```
- **Web App**: `http://localhost:3000`
- **REST API**: `http://localhost:8080/api/v1`

### 10.3 Option B: Local Manual Development Setup

#### 1. Backend (Laravel API)
```powershell
cd backend
composer install
copy .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8080
```

#### 2. Frontend (React Web)
```powershell
cd frontend
npm install
npm run dev
# Running on http://localhost:5173
```

#### 3. Mobile Client (Flutter)
```powershell
cd mobile
flutter pub get
flutter test
flutter run
```

### 10.4 Default Demo Credentials
- **Username:** `mengtheth`
- **Password:** `password123`
- **Full Name:** Meng Theth
- **Email:** `mengtheth@example.com`

---

## 11. Future Enhancements & Roadmap

1. **Push Notifications**: Cloud messaging for scheduled reminders and habit check-in nudges.
2. **Offline-First Synchronization**: Local caching using Hive / Isar database with background sync upon reconnecting.
3. **Pomodoro Focus Timer**: Integrated focus sessions directly linked to tasks.
4. **AI Smart Scheduling**: Gemini AI assistant to recommend daily task sequencing based on historical completion velocity.

---

```
Document compiled for National University of Management (NUM) — Year 3 MAD Final Project Submission.
Author: Meng Theth
Last Revised: October 2026
```
