# CampusEV System Architecture & Folder Structure

## Monorepo Structure
The project follows a monorepo structure to share code and assets between applications.

```
campusev/
├── packages/
│   └── shared_models/          # Dart package for shared data models
│       ├── lib/
│       │   ├── src/
│       │   │   └── models/     # User, Ride, Report, CampusStop models
│       │   └── shared_models.dart
│       └── pubspec.yaml
├── apps/
│   ├── student/                # Flutter Student App
│   │   ├── lib/
│   │   │   ├── core/           # Constants, Utils, Theme
│   │   │   ├── data/           # Repositories, API sources
│   │   │   ├── domain/         # Business logic
│   │   │   └── presentation/   # Screens, Widgets, Providers
│   │   └── pubspec.yaml
│   └── driver/                 # Flutter Driver App
│       ├── lib/
│       │   ├── core/
│       │   ├── data/
│       │   ├── domain/
│       │   └── presentation/
│       └── pubspec.yaml
├── backend/
│   ├── functions/              # Firebase Cloud Functions (TypeScript)
│   │   ├── src/
│   │   │   ├── models/         # TS Interfaces matching Firestore
│   │   │   └── index.ts        # Cloud Functions entry point
│   │   ├── package.json
│   │   └── tsconfig.json
│   └── admin/                  # React Web Admin Panel
│       ├── src/
│       │   ├── components/
│       │   ├── context/
│       │   └── pages/
│       └── package.json
├── firebase.json               # Firebase configuration
└── README.md
```
