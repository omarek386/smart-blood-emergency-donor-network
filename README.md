<div align="center">

<img src="docs/assets/banner.svg" alt="Smart Blood Emergency Donor Network — RedSaver Network" width="100%" />

<br /><br />

[![Flutter](https://img.shields.io/badge/Flutter-Material_3-396685?style=for-the-badge&logo=flutter&logoColor=79ADAD&labelColor=21384A)](https://flutter.dev)
[![Dart SDK](https://img.shields.io/badge/Dart-%5E3.10.4-396685?style=for-the-badge&logo=dart&logoColor=79ADAD&labelColor=21384A)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth_%26_Firestore-396685?style=for-the-badge&logo=firebase&logoColor=79ADAD&labelColor=21384A)](https://firebase.google.com)
[![State Management](https://img.shields.io/badge/Provider-MultiProvider-396685?style=for-the-badge&logo=flutter&logoColor=79ADAD&labelColor=21384A)](https://pub.dev/packages/provider)
[![Maps](https://img.shields.io/badge/OpenStreetMap-flutter__map-396685?style=for-the-badge&logo=openstreetmap&logoColor=79ADAD&labelColor=21384A)](https://pub.dev/packages/flutter_map)
[![Platforms](https://img.shields.io/badge/Targets-Android_%7C_iOS_%7C_Web_%7C_Desktop-21384A?style=for-the-badge&labelColor=396685&color=21384A)](#getting-started--setup)

<br />

[Overview](#overview--problem) •
[Features](#implemented-features) •
[Tech Stack](#tech-stack) •
[Architecture](#architecture) •
[How It Works](#how-it-works) •
[Getting Started](#getting-started--setup) •
[Project Structure](#project-structure) •
[Architecture Deep Dive](docs/ARCHITECTURE.md)

</div>

---

## Overview & Problem

During acute medical emergencies—such as urgent surgeries or regular transfusions for conditions like thalassemia—locating an available, blood-type-compatible donor or verifying nearby hospital blood inventory often relies on fragmented phone trees and manual outreach. At the same time, mobile blood-donor applications frequently struggle with friction from runtime hardware GPS permissions and difficult offline testing setups when cloud credentials are unavailable.

**Smart Blood Emergency Donor Network** (`smart_blood_donor_app`, branded in-app as **RedSaver Network**) is a Flutter application that coordinates blood donors, requesters, hospitals, and administrators in a unified interface. It pairs:

- **A Dual-Mode Database Engine (`DatabaseService`)** that runs out of the box against an in-memory **Mock Sandbox** (`MockDataService`) with seeded Jordanian demo data, and switches cleanly to live **Firebase Authentication** and **Cloud Firestore**.
- **Permission-Free Coordinate Matching (`LocationHelper`)** that resolves city and hospital queries client-side to coordinates and computes radial distances via the Haversine formula—without requesting OS GPS permissions.

---

## Implemented Features

All features listed below are implemented in `lib/`.

### 1. Authentication & Dual-Mode Session Management
- **Sign In, Registration & Password Reset** (`LoginScreen`, `RegisterScreen`, `AuthProvider`): Email/password authentication backed by `firebase_auth` in Live Mode, or email lookup against seeded/registered in-memory accounts in Demo DB Mode.
- **Medical & Donor Onboarding**: Registration collects blood group (`A+`, `A-`, `B+`, `B-`, `O+`, `O-`, `AB+`, `AB-`), age (validated `17–70`), gender, contact number, city with one-tap coordinate resolution, and an **Active Donor** registration toggle (`donor` vs `user` role).
- **Mode Switch on Login**: Toggle between **Demo DB Mode** and **Live Firebase Integration** directly from the login screen or Settings.

### 2. Unified Dashboard & Network Announcements
- **Donor Availability Switch**: Toggle live availability (`isAvailable`), updating the user's donor visibility status (`role` ↔ `'donor'` / `'user'`).
- **Critical Alert Banner & Announcements Sheet**: Displays a high-visibility banner for `critical` announcements and a notification bell badge opening a bottom sheet of `normal`, `high`, and `critical` network announcements.
- **Urgent Blood Requests Feed**: Lists up to 5 currently `active` emergency blood requests with blood group, hospital name, units required, elapsed hours, emergency notes, and a one-tap **Help** acceptance button (blocking self-acceptance).
- **Quick Actions & Admin Entry**: One-tap navigation to *Find Donors*, *Request Blood*, *Hospitals Map*, *My History*, an *Emergency Request* FAB, and a role-gated link to the **Admin Control Panel** for `role == 'admin'` accounts.

### 3. Radial Donor Search & Direct Outreach
- **Multi-Criteria Filtering** (`DonorSearchScreen`): Streams active donors (`isAvailable == true`, excluding the current user) and filters by text query (donor name or city), blood group choice chips (`All` + 8 ABO/Rh groups), and a **5 km – 100 km** radial distance slider (default `25 km`).
- **Closest-First Haversine Ranking**: Computes distance from the signed-in user's coordinates via `LocationHelper.calculateDistance` and sorts donors nearest-first.
- **Direct Call & SMS**: Launches the native phone dialer (`tel:`) or a pre-filled emergency SMS (`sms:`) via `url_launcher`.

### 4. Emergency Blood Request Hub
- **Broadcast Emergency Requests** (`CreateRequestScreen`): Submit required blood group, units needed (`1–10`), hospital name, hospital address/city, resolved coordinates (`LocationHelper.getCoordinates`), and emergency notes.
- **Request Lifecycle Management** (`RequestsProvider`): Creates `active` requests, supports donor acceptance (`active` → `accepted` with `acceptedByUid` / `acceptedByName` via the Dashboard **Help** button), admin deletion (`deleteRequest`), and exposes provider methods for `completed` and `cancelled` transitions.

### 5. Hospitals & Blood Banks Directory + Interactive Map
- **Directory List Tab** (`DirectoryScreen`): Search hospitals by name or address, inspect verification badges (`isVerified`), bookmark favorite hospitals (`savedHospitals`), dial hospital phone numbers directly, and expand each card to view per-blood-group unit stock counts (`bloodStock`).
- **Interactive OpenStreetMap Tab**: Renders OpenStreetMap tiles via `flutter_map` + `latlong2`, showing the user's resolved position and tappable hospital pins that open a glassmorphic detail sheet with contact, bookmark, and blood stock levels.

### 6. Donation History, 90-Day Eligibility Countdown & Badges
- **90-Day Cooldown Tracker** (`DonationHistoryScreen`): Circular progress indicator driven by `UserModel.isEligible` and `UserModel.daysUntilEligible` (90-day recovery window from `lastDonationDate`, respecting `medicalEligible`).
- **Achievement Badges**: Unlocks three donor tiers based on recorded donation count — **Bronze Drop** (1+ donation), **Silver Savior** (3+ donations), and **Ruby Hero** (5+ donations).
- **Donation Log**: Streams `DonationModel` records showing hospital name, recipient name, units donated, and donation date.

### 7. Admin Control Panel
- **4-Tab Administrative Console** (`AdminPanelScreen`):
  - **Stats & Charts**: Summary cards (Total Accounts, Active Donors, Regular Users, Verified Hospitals) and an `fl_chart` donut/pie chart showing user role distribution.
  - **Users**: Lists all accounts with role, blood group, and city, with account deletion (`deleteUser`).
  - **Requests**: Displays all blood requests and their current status with moderation deletion (`deleteRequest`).
  - **Announcements**: Publishes `normal`, `high`, or `critical` alerts to the network stream.

### 8. Settings & Theme Controls
- **Light & Dark Theme** (`SettingsScreen`, `ThemeProvider`): Material 3 Light/Dark mode persisted via `SharedPreferences`.
- **Database Sandbox Switch**: Toggle **Use Mock Database** at runtime (`use_mock_db`).
- **Account Management**: Profile summary card, Sign Out, and Delete Account confirmation dialog. *(Note: the notification and privacy switches in `SettingsScreen` currently maintain local widget state only.)*

---

## Tech Stack

Verified directly from [`pubspec.yaml`](pubspec.yaml):

| Category | Technology / Package | Version | Role in Codebase |
| :--- | :--- | :--- | :--- |
| **Framework** | Flutter (Material 3) | SDK `^3.10.4` | Cross-platform UI (`android`, `ios`, `web`, `linux`, `macos`, `windows`) |
| **State Management** | `provider` | `^6.0.5` | `MultiProvider` tree with 6 `ChangeNotifier` providers |
| **Backend (Live Mode)** | `firebase_core`, `firebase_auth`, `cloud_firestore` | `^4.11.0` / `^6.5.4` / `^6.6.0` | Email/password authentication and real-time Firestore collections |
| **Mapping & Geo** | `flutter_map`, `latlong2` | `^8.3.1` / `^0.10.1` | OpenStreetMap tile rendering, markers, and coordinate models |
| **Charts** | `fl_chart` | `^1.2.0` | User role distribution pie chart in `AdminPanelScreen` |
| **Local Persistence** | `shared_preferences` | `^2.2.0` | Persists `is_dark_mode`, `use_mock_db`, and Mock Mode `saved_uid` |
| **Device Intents & Formatting** | `url_launcher`, `intl`, `cupertino_icons` | `^6.1.11` / `^0.20.3` / `^1.0.8` | Native `tel:` / `sms:` launching, date formatting, icons |
| **Linting** | `flutter_lints` | `^6.0.0` | Static analysis rules configured in `analysis_options.yaml` |

> **Note:** `firebase_messaging` (`^16.4.1`) and `uuid` (`^4.5.3`) are declared in `pubspec.yaml` but are not yet imported in `lib/`.

---

## Architecture

The codebase separates shared core infrastructure (`lib/core/`) from feature-scoped presentation modules (`lib/features/`). All persistence flows through the `DatabaseService` singleton, which routes reads, writes, and streams to either **Cloud Firestore** or the in-memory **MockDataService**.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#21384A', 'primaryTextColor': '#F0F6FC', 'primaryBorderColor': '#79ADAD', 'lineColor': '#79ADAD', 'secondaryColor': '#396685', 'tertiaryColor': '#172836', 'clusterBkg': '#172836', 'clusterBorder': '#396685'}}}%%
flowchart LR
    subgraph App["Flutter UI (lib/features/)"]
        Screens["8 Feature Modules\n(auth, dashboard, donors, requests,\ndirectory, history, admin, settings)"]
    end

    subgraph State["MultiProvider State"]
        Providers["AuthProvider • RequestsProvider\nDirectoryProvider • AnnouncementsProvider\nThemeProvider"]
    end

    subgraph Core["Core Layer (lib/core/)"]
        DB["DatabaseService\n(Dual-Mode Singleton)"]
        Geo["LocationHelper\n(City/Hospital Map + Haversine)"]
    end

    subgraph Data["Data Backends"]
        Mock["MockDataService\n(In-Memory + Broadcast Streams)"]
        Firebase["Firebase Auth +\nCloud Firestore"]
    end

    Screens <--> Providers
    Screens --> Geo
    Providers <--> DB
    DB -->|"useMock = true"| Mock
    DB -->|"useMock = false"| Firebase
```

For the full provider graph, Firestore collection schemas, computed eligibility rules, and implementation scope boundaries, see **[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)**.

---

## How It Works

### Donor Discovery & Emergency Request Flow

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#21384A', 'primaryTextColor': '#F0F6FC', 'primaryBorderColor': '#79ADAD', 'lineColor': '#79ADAD', 'actorBkg': '#21384A', 'actorBorder': '#79ADAD', 'actorTextColor': '#F0F6FC', 'signalColor': '#79ADAD', 'signalTextColor': '#F0F6FC'}}}%%
sequenceDiagram
    actor User as Requester / Patient
    participant App as RedSaver Flutter App
    participant Geo as LocationHelper
    participant DB as DatabaseService
    actor Donor as Compatible Donor

    User->>App: Create emergency request (blood group, units, hospital)
    App->>Geo: Resolve hospital/city query to [lat, lng]
    Geo-->>App: Coordinates (Jordan lookup or Amman fallback)
    App->>DB: Store request (status: "active")
    DB-->>Donor: Stream updates Dashboard Urgent Requests feed

    alt Donor Responds from Dashboard
        Donor->>App: Tap "Help" on active request
        App->>DB: Update request (status: "accepted", acceptedBy*)
    else Requester Searches Nearby Donors
        User->>App: Filter by blood group + radius (5–100 km)
        App->>Geo: Haversine distance & closest-first sort
        User->>Donor: Direct Call (tel:) or pre-filled SMS (sms:)
    end
```

### Coordinate Resolution (No GPS Permissions)
When registering a city or posting a hospital emergency request, `LocationHelper.getCoordinates()` matches the query against a static dictionary of **12 Jordanian cities** (*Amman, Zarqa, Irbid, Aqaba, Salt, Madaba, Jerash, Karak, Mafraq, Tafilah, Ma'an, Ajloun*) and **3 hospitals** (*Jordan University Hospital, Al-Khalidi Medical Center, Zarqa Specialty Hospital*), defaulting to Amman (`31.9539, 35.9106`) when no match is found.

### Seeded Demo Accounts (Mock DB Mode)
When **Demo DB Mode** is enabled (default), `MockDataService` pre-loads four accounts. In Mock Mode, `AuthProvider.signIn()` matches by email (any password of 6+ characters passes form validation):

| Email | Role | Blood Group | City | Eligibility State (Seeded) |
| :--- | :--- | :--- | :--- | :--- |
| `ahmad@example.com` | `donor` | `A+` | Amman | Donated 45 days ago (in 90-day cooldown) |
| `sarah@example.com` | `donor` | `O-` | Zarqa | Donated 120 days ago (eligible) |
| `omar@example.com` | `user` | `B+` | Amman | No prior donation recorded |
| `admin@teyzix.com` | `admin` | `AB+` | Amman | Admin access enabled on Dashboard |

---

## Getting Started & Setup

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) with **Dart SDK `^3.10.4`** (per `pubspec.yaml`)
- Optional for Live Firebase Mode (and required to generate `lib/firebase_options.dart` on a fresh clone): [Firebase CLI](https://firebase.google.com/docs/cli) and [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/omarek386/smart-blood-emergency-donor-network.git
   cd smart-blood-emergency-donor-network
   ```

2. **Install Flutter dependencies**
   ```bash
   flutter pub get
   ```

3. **Generate `lib/firebase_options.dart`**
   > **Important:** `lib/main.dart` imports `firebase_options.dart`, which is intentionally listed in `.gitignore` and excluded from version control. Before compiling—even if you plan to use offline Demo DB Mode—run FlutterFire configuration to generate `lib/firebase_options.dart`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

4. **Run the application**
   ```bash
   flutter run
   ```

5. **Run static analysis**
   ```bash
   flutter analyze
   ```

### Switching Between Demo Sandbox & Live Firebase
- **Demo Mock Database Mode (Default):** Enabled via `use_mock_db = true`. Sign in with any of the [seeded demo accounts](#seeded-demo-accounts-mock-db-mode) or register a new in-memory account.
- **Live Firebase Mode:** After configuring Firebase Authentication (Email/Password provider) and Cloud Firestore (`users`, `requests`, `hospitals`, `donations`, `announcements` collections), toggle **Demo DB Mode** off on the Login Screen or toggle **Use Mock Database** off in **Settings → Developer Sandbox Tools**.

---

## Project Structure

```text
smart-blood-emergency-donor-network/
├── docs/
│   ├── ARCHITECTURE.md                  # Technical architecture, schemas & data flows
│   └── assets/
│       └── banner.svg                   # Dark-mode optimized hero banner
├── lib/
│   ├── main.dart                        # Entry point, Firebase init, MultiProvider, AuthWrapper
│   ├── core/
│   │   ├── models/                      # UserModel, BloodRequestModel, HospitalModel, DonationModel, AnnouncementModel
│   │   ├── services/
│   │   │   └── database_service.dart    # Dual-mode singleton (Cloud Firestore / MockDataService)
│   │   ├── theme/
│   │   │   ├── app_theme.dart           # Material 3 Light & Dark themes
│   │   │   └── theme_provider.dart      # Persisted dark mode ChangeNotifier
│   │   ├── utils/
│   │   │   ├── location_helper.dart     # Haversine math & static city/hospital coordinate lookup
│   │   │   └── mock_data_service.dart   # Pre-seeded in-memory sandbox data
│   │   └── widgets/
│   │       ├── custom_button.dart       # Gradient CTA button widget
│   │       └── glassmorphic_container.dart # Blurred glassmorphic card container
│   └── features/
│       ├── admin/presentation/screens/          # AdminPanelScreen (Stats, Users, Requests, Announcements)
│       ├── auth/presentation/                   # AuthProvider, LoginScreen, RegisterScreen
│       ├── dashboard/presentation/              # AnnouncementsProvider, DashboardScreen
│       ├── directory/presentation/              # DirectoryProvider, DirectoryScreen (List + Map)
│       ├── donors/presentation/screens/         # DonorSearchScreen (Radial filter + Call/SMS)
│       ├── history/presentation/screens/        # DonationHistoryScreen (Cooldown + Badges + Log)
│       ├── requests/presentation/               # RequestsProvider, CreateRequestScreen
│       └── settings/presentation/screens/       # SettingsScreen (Theme, Sandbox toggle, Account)
├── test/
│   └── widget_test.dart                 # Default Flutter widget smoke test template
├── android/  ios/  web/  linux/  macos/  windows/  # Multi-platform Flutter runner scaffolds
├── analysis_options.yaml                # flutter_lints configuration
├── firebase.json                        # FlutterFire platform configuration map
└── pubspec.yaml                         # Dependencies & SDK constraints
```
