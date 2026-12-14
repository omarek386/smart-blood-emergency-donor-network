<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:21384A,50:396685,100:79ADAD&height=210&section=header&text=Smart%20Blood%20Emergency%20Donor%20Network&fontSize=30&fontColor=ffffff&fontAlignY=38&desc=RedSaver%20Network%20%E2%80%A2%20Flutter%20%2B%20Firebase%20Blood%20Donor%20%26%20Emergency%20Coordination%20App&descSize=14&descAlignY=60&animation=fadeIn" width="100%" alt="Smart Blood Emergency Donor Network Banner" />

<p>
  <img src="https://img.shields.io/badge/Flutter-3.x-396685?style=for-the-badge&logo=flutter&logoColor=white&labelColor=21384A" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%5E3.10.4-396685?style=for-the-badge&logo=dart&logoColor=white&labelColor=21384A" alt="Dart" />
  <img src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-79ADAD?style=for-the-badge&logo=firebase&logoColor=21384A&labelColor=21384A" alt="Firebase" />
  <img src="https://img.shields.io/badge/State-Provider-396685?style=for-the-badge&labelColor=21384A" alt="Provider" />
  <img src="https://img.shields.io/badge/Maps-OpenStreetMap%20%2F%20flutter__map-79ADAD?style=for-the-badge&logo=openstreetmap&logoColor=21384A&labelColor=21384A" alt="OpenStreetMap" />
</p>

<p>
  <a href="docs/security-audit.md"><img src="https://img.shields.io/badge/Docs-Security%20%26%20Privacy%20Audit-79ADAD?style=flat-square&labelColor=21384A" alt="Security Audit" /></a>
  <a href="docs/code-review.md"><img src="https://img.shields.io/badge/Docs-Code%20Review%20%26%20Roadmap-396685?style=flat-square&labelColor=21384A" alt="Code Review" /></a>
</p>

</div>

---

## Overview

**Smart Blood Emergency Donor Network** (`smart_blood_donor_app`, titled **RedSaver Network** in-app) is a cross-platform Flutter application for connecting blood donors, emergency blood requesters, and hospital blood banks. It implements a dual-mode data layer (`DatabaseService`) supporting both **Cloud Firestore + Firebase Auth** and an in-memory **Mock Sandbox Mode** (`MockDataService`), alongside a permission-free client-side coordinate resolver (`LocationHelper`) for Jordanian cities and hospitals.

---

## Audit & Review Documentation

A full static security/privacy audit and codebase review have been conducted on this repository:

| Document | Scope |
| :--- | :--- |
| **[Security & Privacy Audit (`docs/security-audit.md`)](docs/security-audit.md)** | Attack surface, auth & RBAC, sensitive health/PII/location data handling, permissions & platform configs, Firebase/network endpoints, dependency risks, and prioritized findings with remediation suggestions. |
| **[Code Review & Roadmap (`docs/code-review.md`)](docs/code-review.md)** | Architecture, `provider` state management, matching/location/notification logic as implemented, concrete defects, performance, accessibility, test gaps, static check results, and P0–P3 roadmap. |

---

## Implemented Features (Verified from Code)

| Module | Implemented Functionality | Source |
| :--- | :--- | :--- |
| **Authentication** | Email/password sign-in, registration (name, email, password, blood group, age 17–70, gender, contact number, city, donor opt-in), password reset dialog, and Demo DB Mode toggle. | [`lib/features/auth/`](lib/features/auth/) |
| **Dashboard** | User greeting, critical announcement banner, announcements modal sheet, donor availability toggle, conditional Admin Panel shortcut (`role == 'admin'`), Quick Actions grid, and active emergency requests feed (up to 5) with a **Help** acceptance action. | [`lib/features/dashboard/`](lib/features/dashboard/) |
| **Donor Search** | Search available donors by name or city, filter by exact blood group (`All`, `A+`, `A-`, `B+`, `B-`, `O+`, `O-`, `AB+`, `AB-`) and Haversine radius (5–100 km), sorted by distance, with Call (`tel:`) and SMS (`sms:`) actions via `url_launcher`. | [`lib/features/donors/`](lib/features/donors/) |
| **Emergency Requests** | Create emergency blood requests with blood group, units needed (1–10), hospital name/address, static dictionary coordinate lookup, and emergency notes. | [`lib/features/requests/`](lib/features/requests/) |
| **Hospital Directory & Map** | Searchable hospital & blood bank directory with verification badge, per-group blood stock units, bookmarks, direct dial button, and an OpenStreetMap interactive view (`flutter_map`) with selectable hospital pins. | [`lib/features/directory/`](lib/features/directory/) |
| **Donation History & Eligibility** | 90-day post-donation eligibility countdown indicator, 3 achievement badges (**Bronze Drop** 1+, **Silver Savior** 3+, **Ruby Hero** 5+), and past donation list. | [`lib/features/history/`](lib/features/history/) |
| **Admin Panel** | 4-tab workspace: **Stats & Charts** (`fl_chart` role distribution pie chart), **Users** list with account deletion, **Requests** moderation with deletion, and **Announcements** broadcaster (`normal`, `high`, `critical`). | [`lib/features/admin/`](lib/features/admin/) |
| **Settings** | Account profile card, Light/Dark theme switch (`ThemeProvider`), Mock Database switch (`DatabaseService`), Sign Out, Delete Account dialog, plus UI-level notification/privacy switches (see [Security Audit](docs/security-audit.md) for current enforcement status). | [`lib/features/settings/`](lib/features/settings/) |

---

## Architecture & Mechanics

### Dual-Mode Data Engine (`DatabaseService`)
- **Mock Sandbox Mode (Default):** Uses `MockDataService` in runtime memory with seeded Jordanian users, hospitals, requests, donations, and announcements. Persists the mode toggle in `SharedPreferences` (`use_mock_db`).
- **Live Firebase Mode:** Connects directly from the client to Firebase Authentication and Cloud Firestore collections (`users`, `requests`, `hospitals`, `donations`, `announcements`).

### Permission-Free Location Helper (`LocationHelper`)
- Requests **no** OS hardware location permissions (`geolocator` is not used; no Android/iOS location permissions are declared).
- Resolves city and hospital text queries via a static lookup table covering 12 Jordanian cities and 3 medical centers (defaulting to Amman `31.9539, 35.9106`), and computes distances via the Haversine formula.

---

## Tech Stack

| Category | Packages (`pubspec.yaml`) |
| :--- | :--- |
| **Framework & Language** | Flutter, Dart (`^3.10.4`) |
| **Backend & Auth** | `firebase_core`, `firebase_auth`, `cloud_firestore` *(note: `firebase_messaging` is declared in `pubspec.yaml` but not yet wired in `lib/`)* |
| **State Management** | `provider` (`MultiProvider` + `ChangeNotifier`) |
| **Local Persistence** | `shared_preferences` |
| **Maps & Coordinates** | `flutter_map`, `latlong2` (OpenStreetMap raster tiles) |
| **UI, Charts & Utilities** | `fl_chart`, `intl`, `url_launcher` *(note: `uuid` and `cupertino_icons` are declared in `pubspec.yaml` but currently unused in `lib/`)* |

---

## Project Structure

```text
├── android/                  # Android runner, manifests, Gradle build, google-services.json
├── docs/
│   ├── security-audit.md     # Security & privacy audit report
│   └── code-review.md        # Architecture, code quality, performance, a11y & roadmap
├── ios/                      # iOS runner & Info.plist
├── lib/
│   ├── core/
│   │   ├── models/           # UserModel, BloodRequestModel, HospitalModel, DonationModel, AnnouncementModel
│   │   ├── services/         # DatabaseService (dual-mode Firestore / MockDataService)
│   │   ├── theme/            # AppTheme (light/dark Material 3), ThemeProvider
│   │   ├── utils/            # LocationHelper (Haversine + Jordan coords), MockDataService
│   │   └── widgets/          # CustomButton, GlassmorphicContainer
│   ├── features/
│   │   ├── admin/            # AdminPanelScreen (stats, users, requests, announcements)
│   │   ├── auth/             # AuthProvider, LoginScreen, RegisterScreen
│   │   ├── dashboard/        # DashboardScreen, AnnouncementsProvider
│   │   ├── directory/        # DirectoryScreen (list + OSM map), DirectoryProvider
│   │   ├── donors/           # DonorSearchScreen (filters, distance sort, call/SMS)
│   │   ├── history/          # DonationHistoryScreen (eligibility, badges, history)
│   │   ├── requests/         # CreateRequestScreen, RequestsProvider
│   │   └── settings/         # SettingsScreen (profile, theme, mock mode, account controls)
│   └── main.dart             # App bootstrap, MultiProvider, AuthWrapper
├── macos/                    # macOS runner & entitlements
├── test/                     # Widget test entry (currently default template; see code-review.md)
├── web/                      # Web entry (index.html, manifest.json)
├── firebase.json             # FlutterFire platform configuration mapping
└── pubspec.yaml              # Package dependencies & SDK constraints
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.10.4`)
- [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/) (required to generate `lib/firebase_options.dart`)

### Setup & Run
1. Clone the repository:
   ```bash
   git clone https://github.com/omarek386/smart-blood-emergency-donor-network.git
   cd smart-blood-emergency-donor-network
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Generate Firebase platform options (`lib/firebase_options.dart` is `.gitignore`d and imported directly by `lib/main.dart`):
   ```bash
   flutterfire configure
   ```
4. Run static analysis or launch the app:
   ```bash
   flutter analyze
   flutter run
   ```

> **Note:** Before deploying with real user data, review the P0 blockers in **[`docs/security-audit.md`](docs/security-audit.md)** (Firestore security rules, authentication/RBAC hardening, privacy toggle enforcement, and Android release signing).

---

## Author

<div align="center">

**Omar Khalifa**

<p>
  <a href="https://github.com/omarek386"><img src="https://img.shields.io/badge/GitHub-omarek386-396685?style=for-the-badge&logo=github&logoColor=white&labelColor=21384A" alt="GitHub" /></a>
  <a href="https://omarkhalifa.me"><img src="https://img.shields.io/badge/Website-omarkhalifa.me-79ADAD?style=for-the-badge&logo=googlechrome&logoColor=21384A&labelColor=21384A" alt="Website" /></a>
  <a href="https://linkedin.omarkhalifa.me"><img src="https://img.shields.io/badge/LinkedIn-Omar%20Khalifa-396685?style=for-the-badge&logo=linkedin&logoColor=white&labelColor=21384A" alt="LinkedIn" /></a>
  <a href="mailto:omar@omarkhalifa.me"><img src="https://img.shields.io/badge/Email-omar%40omarkhalifa.me-79ADAD?style=for-the-badge&logo=gmail&logoColor=21384A&labelColor=21384A" alt="Email" /></a>
</p>

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:79ADAD,50:396685,100:21384A&height=100&section=footer" width="100%" alt="Footer Banner" />

</div>
