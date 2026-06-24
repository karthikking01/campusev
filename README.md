# 🔋 CampusEV: Smart Campus Electric Vehicle Shuttle & Ride-Sharing System

CampusEV is a modern, monorepo-based platform designed to optimize electric shuttle and ride-sharing systems within university campuses. By integrating real-time GPS tracking, a dynamic trust-based ride prioritization algorithm, and seat-capacity pooling rules, CampusEV guarantees fair access to campus mobility resources, prioritizing medical needs and transit efficiency.

---

## 🗺️ Project Monorepo Architecture

The repository is organized to enable shared code compilation, unified deployment workflows, and shared data models across different platforms.

```
campusev/
├── apps/
│   ├── student/                # Flutter App for Students (Mobile & Web)
│   └── driver/                 # Flutter App for EV Shuttle Drivers (Mobile & Web)
├── backend/
│   ├── admin/                  # React.js Web Admin Management Panel
│   └── functions/              # Firebase Cloud Functions (TypeScript)
├── packages/
│   └── shared_models/          # Shared Dart Models, Utilities, & UI Widgets
└── config/                     # Configuration scripts & files
```

### 📂 Quick Navigator to Source Files

Here is the directory breakdown with direct links to key project files:

*   **Global Configuration**:
    *   [setup.sh](file:///home/karthik-kanithi/Documents/campusev/setup.sh) — Automates configuration files generation (injects Firebase client configs).
    *   [deploy_prep.sh](file:///home/karthik-kanithi/Documents/campusev/deploy_prep.sh) — Builds and stages all sub-apps into a single static build folder.
    *   [firebase.json](file:///home/karthik-kanithi/Documents/campusev/firebase.json) — Defines Hosting routes and function deploy boundaries.
    *   [.env.example](file:///home/karthik-kanithi/Documents/campusev/.env.example) — Template for secrets and credentials.
*   **Documentation Guides**:
    *   [PREREQUISITES.md](file:///home/karthik-kanithi/Documents/campusev/PREREQUISITES.md) — Exhaustive system installation commands for Windows and Linux.
    *   [FIREBASE_SETUP.md](file:///home/karthik-kanithi/Documents/campusev/FIREBASE_SETUP.md) — Guide for initializing Firebase projects and sharing keys.
    *   [folder_structure.md](file:///home/karthik-kanithi/Documents/campusev/folder_structure.md) — Structural map of the codebase directories.
*   **Shared Models Package**:
    *   [data_models.dart](file:///home/karthik-kanithi/Documents/campusev/packages/shared_models/lib/src/models/data_models.dart) — Shared Dart schema definition for Users, Rides, Passengers, and Reports.
    *   [live_tracking_widgets.dart](file:///home/karthik-kanithi/Documents/campusev/packages/shared_models/lib/src/live_tracking_widgets.dart) — Core map layout and vehicle simulation widgets.
*   **Student App**:
    *   [main.dart (Student)](file:///home/karthik-kanithi/Documents/campusev/apps/student/lib/main.dart) — App initialization and router routes.
    *   [booking_screen.dart](file:///home/karthik-kanithi/Documents/campusev/apps/student/lib/presentation/screens/booking_screen.dart) — Ride requesting UI, stop selector, and priority claim menu.
*   **Driver App**:
    *   [ride_queue_screen.dart](file:///home/karthik-kanithi/Documents/campusev/apps/driver/lib/presentation/screens/ride_queue_screen.dart) — Ranked request queue, request accept/reject panel.
    *   [ride_tracking_screen.dart](file:///home/karthik-kanithi/Documents/campusev/apps/driver/lib/presentation/screens/ride_tracking_screen.dart) — Live Map with request demand heatmaps.
*   **Firebase Backend Functions**:
    *   [index.ts (Cloud Functions)](file:///home/karthik-kanithi/Documents/campusev/backend/functions/src/index.ts) — Algorithms for priority score calculation, misuse penalties, and ride pooling.
    *   [models (Typescript)](file:///home/karthik-kanithi/Documents/campusev/backend/functions/src/models/index.ts) — TypeScript typing definitions matching Firestore data structures.
*   **Admin Console**:
    *   [AdminDashboard.js](file:///home/karthik-kanithi/Documents/campusev/backend/admin/src/AdminDashboard.js) — Management dashboard for controlling user trust scores, reviewing reports, and editing stops.

---

## 🛠️ Tech Stack & Monorepo Infrastructure

| Component | Platform / Tech | Main Purpose | Configuration / Entry Point |
| :--- | :--- | :--- | :--- |
| **Student App** | Flutter (Dart) | Request rides, select priorities, track vehicle ETA | [main.dart](file:///home/karthik-kanithi/Documents/campusev/apps/student/lib/main.dart) |
| **Driver App** | Flutter (Dart) | View queued requests, accept rides, report misuse | [main.dart](file:///home/karthik-kanithi/Documents/campusev/apps/driver/lib/main.dart) |
| **Admin Panel** | React.js (JavaScript) | View dashboard metrics, manage trust scores, override penalties | [AdminDashboard.js](file:///home/karthik-kanithi/Documents/campusev/backend/admin/src/AdminDashboard.js) |
| **Backend Functions**| Firebase Functions (TS) | Trust logic calculations, automatic penalty triggers | [index.ts](file:///home/karthik-kanithi/Documents/campusev/backend/functions/src/index.ts) |
| **Shared Models** | Dart Local Package | Reusable widgets, shared definitions, routing components | [shared_models.dart](file:///home/karthik-kanithi/Documents/campusev/packages/shared_models/lib/shared_models.dart) |
| **Database** | Cloud Firestore | Real-time tracking data synchronization and transaction state | [firestore.rules](file:///home/karthik-kanithi/Documents/campusev/firestore.rules) |

---

## 🔄 System Interaction Workflow

The following diagram illustrates how users, drivers, and the administrator interact via Firestore and Cloud Functions.

```mermaid
sequenceDiagram
    autonumber
    actor Student
    actor Driver
    participant CF as Firebase Cloud Functions
    participant FS as Cloud Firestore
    actor Admin

    Student->>FS: Request Ride (Medical/Luggage/Standard)
    FS->>CF: Trigger calculateRidePriority
    Note over CF: Priority Score = Base Modifier + (TrustScore / 100) * Multiplier
    CF-->>FS: Write calculated Priority Score
    FS-->>Driver: Display requests in Ride Queue (Sorted by Score desc)
    Driver->>FS: Accept Ride (Status: "active")
    
    rect rgb(240, 240, 255)
        note over Student, Driver: Ride in Progress (Live Tracking updates GPS coordinates)
    end

    alt Misuse Detected (e.g., student claimed medical priority but is fine)
        Driver->>FS: Report Misuse (Submit Report ID)
        FS->>CF: Trigger handlePriorityMisuse
        Note over CF: Verify report & deduct 20 points from Student's TrustScore
        CF-->>FS: Update user TrustScore in 'users' collection
    end

    Admin->>FS: Check active logs & user profiles
    opt Request Review / Undo Penalty
        Admin->>FS: Override & restore Student's TrustScore (Set to 100)
    end
```

---

## 🧠 Core Algorithmic Systems

### 1. Dynamic Ride Priority Score
To prevent system abuse while respecting critical transit demands, rides are sorted dynamically using a combination of Request Type Weight and Student Trust Score.

$$PriorityScore = BaseScore + \left(\frac{TrustScore}{100}\right) \times PriorityMultiplier$$

*   **Base Modifier Weights**:
    *   **Medical**: High base modifier, automatically routing requests to Emergency Shuttles / Ambulances.
    *   **Luggage / Heavy Items**: Adds `+20` weight points to account for slower foot travel and heavy boarding load.
    *   **Standard**: `0` base weight points (ranked strictly on waiting time and trust history).
*   **Trust Multiplier**: Scaled by the user's running `trustScore` (initial value: `100`). High-trust users receive full priority multipliers, while low-trust users see their score priority severely diminished.
*   **Low Trust Lockout**: If a student's `trustScore` drops below `60`, the Cloud Function rejects any attempt to file a **Medical** priority claim.

### 2. Geofenced Penalty & Misuse Flow
*   **Driver Report System**: When a driver arrives at a pickup stop and notices a student has falsely claimed a priority type (e.g., claiming Medical priority with no health condition, or claiming Luggage priority without carrying bags), the driver can press **Report Misuse**.
*   **Deduction Action**: The report submission triggers the Firestore Cloud Function `handlePriorityMisuse`, which processes a database transaction to subtract `20` points from the student's `trustScore`.
*   **Admin Override**: The React Web Admin Console displays all reports and allows an administrator to review student appeals, manually click "Restore Score," and reset the trust level to `100`.

### 3. Smart Ride Pooling Engine
To maximize passenger throughput and reduce vehicle run counts, CampusEV features a pooling algorithm inside [poolRides](file:///home/karthik-kanithi/Documents/campusev/backend/functions/src/index.ts#L80-L94):
*   **Directional Grouping**: Request vectors are checked against an active vehicle route; requests falling within a **30-degree cone** of the shuttle's current vector are queued for dynamic pooling.
*   **Capacity Constraint Weighting**:
    *   A single vehicle supports up to `6` virtual passenger seats.
    *   A Standard passenger consumes `1` seat.
    *   A passenger claiming Luggage priority consumes `1.5` seats to account for cabin baggage storage space.

---

## ⚡ Setup & Installation

### Step 1: System Prerequisites
Before initializing the workspace, ensure you have the appropriate SDKs installed for your operating system. For comprehensive guidance, please read the [PREREQUISITES.md](file:///home/karthik-kanithi/Documents/campusev/PREREQUISITES.md) file.
*   **All Platforms**: Node.js (v18+), Flutter SDK (Channel stable v3.x+), Git, and Firebase CLI.
*   **Linux (Ubuntu)**: Java JDK 21, Android Command Line tools (`sdkmanager`), and C++ build toolchains (`clang`, `cmake`, `ninja-build`).
*   **Windows**: Android Studio (with API platforms 33, 34, 36) and Git Bash.

### Step 2: Configure Environment Variables
1.  Copy the environment variables template:
    ```bash
    cp .env.example .env
    ```
2.  Open the newly created `.env` file and insert your Firebase client credentials and Google Maps API Key:
    ```env
    FIREBASE_WEB_API_KEY=AIzaSy...
    FIREBASE_WEB_APP_ID=1:...
    FIREBASE_PROJECT_ID=campusev-dev
    FIREBASE_MESSAGING_SENDER_ID=8491...
    FIREBASE_ANDROID_API_KEY=AIzaSy...
    FIREBASE_ANDROID_APP_ID=1:...
    FIREBASE_IOS_API_KEY=AIzaSy...
    FIREBASE_IOS_APP_ID=1:...
    GOOGLE_MAPS_API_KEY=AIzaSy...
    ```

### Step 3: Run the Workspace Initializer
Run the setup script at the root directory:
```bash
./setup.sh
```
This utility reads your `.env` variables and automatically generates:
*   `firebase_options.dart` inside [apps/student/lib/](file:///home/karthik-kanithi/Documents/campusev/apps/student/lib) and [apps/driver/lib/](file:///home/karthik-kanithi/Documents/campusev/apps/driver/lib)
*   `google-services.json` inside the Android source directories for both applications
*   Injects the `GOOGLE_MAPS_API_KEY` into both Android manifests.

---

## 💻 Running the Applications Locally

Ensure you have your Firebase CLI authenticated:
```bash
firebase login
```

### 1. Running the Flutter Apps
For Android/iOS Emulators or Chrome Web testing:

*   **Student Application**:
    ```bash
    cd apps/student
    flutter pub get
    flutter run -d chrome  # or -d android
    ```
*   **Driver Application**:
    ```bash
    cd apps/driver
    flutter pub get
    flutter run -d chrome  # or -d android
    ```

### 2. Running the Admin Management Console
```bash
cd backend/admin
npm install
npm run start
```
The React development server launches at `http://localhost:3000`.

### 3. Local Cloud Emulator Suit (Backend)
To emulate Firestore and Cloud Functions locally:
```bash
cd backend/functions
npm install
npm run build
cd ..
firebase emulators:start
```

---

## 🚀 Unified Web Deployment

CampusEV uses a unified Firebase Hosting plan configured in [firebase.json](file:///home/karthik-kanithi/Documents/campusev/firebase.json) to host the React Admin Console and both Flutter Web Applications under a single domain.

### Deployment Compilation Flow
We provide an automated helper script, [deploy_prep.sh](file:///home/karthik-kanithi/Documents/campusev/deploy_prep.sh), to build and construct the staging directories:
```bash
./deploy_prep.sh
```

This script:
1.  Cleans the target output directory `public_deploy/`.
2.  Compiles the React Admin App, placing assets in `/public_deploy/` (root path).
3.  Builds the Flutter Student Web App with base path `--base-href "/student/"` and copies files to `/public_deploy/student/`.
4.  Builds the Flutter Driver Web App with base path `--base-href "/driver/"` and copies files to `/public_deploy/driver/`.

### Hosting Routing Layout
Once staging is ready, host endpoints are mapped as follows:
*   `https://<your-project>.web.app/` ── Routing target for **React Web Admin Panel**
*   `https://<your-project>.web.app/student/` ── Routing target for **Flutter Student App**
*   `https://<your-project>.web.app/driver/` ── Routing target for **Flutter Driver App**

Deploy everything to live Firebase hosting using:
```bash
firebase deploy
```

---

## 📈 Future System Roadmap

*   **Battery-Aware Smart Routing**: Dynamically match ride passenger lists with vehicle battery levels, routing shuttles to terminal recharge stations before charge levels drop below 15%.
*   **Predictive Demand Heatmapping**: Log pick-up location metrics at various hour cycles to generate heatmaps in the Driver application, pre-positioning drivers near high-demand stops before class changes.
*   **Automated Carbon Footprint Metrics**: Calculate fuel offsets for campus pooling rides compared to private transport, displaying a student carbon savings scoreboard in the Student dashboard.
*   **Scheduled Booking Intervals**: Enable students to schedule shuttle pickup windows up to 24 hours in advance to support exam schedules and physical therapy sessions.
