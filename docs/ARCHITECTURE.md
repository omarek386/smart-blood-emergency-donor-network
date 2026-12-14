# Architecture — Smart Blood Emergency Donor Network

This document describes the architecture, data models, state management, dual-mode persistence layer, coordinate resolution engine, and primary runtime flows of `smart_blood_donor_app` (**RedSaver Network**), based directly on the current implementation in `lib/`.

---

## Table of Contents

- [1. High-Level Architecture](#1-high-level-architecture)
- [2. Layer & Module Organization](#2-layer--module-organization)
- [3. State Management & Provider Graph](#3-state-management--provider-graph)
- [4. Dual-Mode Database Engine](#4-dual-mode-database-engine)
- [5. Domain Models & Firestore Collections](#5-domain-models--firestore-collections)
- [6. Permission-Free Coordinate Resolution & Distance Math](#6-permission-free-coordinate-resolution--distance-math)
- [7. End-to-End Runtime Flows](#7-end-to-end-runtime-flows)
- [8. Implementation Notes & Current Scope Boundaries](#8-implementation-notes--current-scope-boundaries)

---

## 1. High-Level Architecture

The application follows a **feature-first presentation layout** backed by a shared `lib/core/` layer containing domain models, a singleton dual-mode data service (`DatabaseService`), theme/styling definitions, reusable UI widgets, and client-side geospatial utilities (`LocationHelper`).

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#21384A', 'primaryTextColor': '#F0F6FC', 'primaryBorderColor': '#79ADAD', 'lineColor': '#79ADAD', 'secondaryColor': '#396685', 'tertiaryColor': '#172836', 'clusterBkg': '#172836', 'clusterBorder': '#396685'}}}%%
flowchart TB
    subgraph UI["Presentation Layer (lib/features/*/presentation/screens)"]
        AuthUI["LoginScreen / RegisterScreen"]
        DashUI["DashboardScreen"]
        DonorUI["DonorSearchScreen"]
        ReqUI["CreateRequestScreen"]
        DirUI["DirectoryScreen (List + OpenStreetMap)"]
        HistUI["DonationHistoryScreen"]
        AdminUI["AdminPanelScreen (4 Tabs)"]
        SetUI["SettingsScreen"]
    end

    subgraph State["State Management (MultiProvider in lib/main.dart)"]
        AuthP["AuthProvider"]
        ReqP["RequestsProvider"]
        DirP["DirectoryProvider"]
        AnnP["AnnouncementsProvider"]
        ThemeP["ThemeProvider"]
    end

    subgraph Core["Core Services & Utilities (lib/core/)"]
        DB["DatabaseService (Singleton ChangeNotifier)"]
        Loc["LocationHelper (Static Map + Haversine)"]
        Prefs["SharedPreferences (theme, mode, mock uid)"]
    end

    subgraph Backends["Dual-Mode Data Backends"]
        FB["Firebase Auth + Cloud Firestore"]
        Mock["MockDataService (In-Memory Singleton + Broadcast Streams)"]
    end

    AuthUI --> AuthP
    DashUI --> AuthP & ReqP & AnnP
    DonorUI --> AuthP & DB & Loc
    ReqUI --> AuthP & ReqP & Loc
    DirUI --> AuthP & DirP
    HistUI --> AuthP & DB
    AdminUI --> ReqP & AnnP & DB
    SetUI --> AuthP & ThemeP & DB

    AuthP --> DB & Prefs & FB
    ReqP --> DB
    DirP --> DB
    AnnP --> DB
    ThemeP --> Prefs

    DB -->|useMock == false| FB
    DB -->|useMock == true| Mock
    DB --> Prefs
```

---

## 2. Layer & Module Organization

### `lib/core/` — Shared Foundation

| Directory | Files | Responsibility |
| :--- | :--- | :--- |
| `models/` | `user_model.dart`, `blood_request_model.dart`, `hospital_model.dart`, `donation_model.dart`, `announcement_model.dart` | Immutable domain entities with `toMap()` / `fromMap()` Firestore serialization and domain getters (`UserModel.isEligible`, `upcomingEligibilityDate`, `daysUntilEligible`). |
| `services/` | `database_service.dart` | Singleton `ChangeNotifier` abstracting all CRUD operations and reactive streams over Cloud Firestore and `MockDataService`. |
| `utils/` | `location_helper.dart`, `mock_data_service.dart` | Client-side Haversine distance computation, static city/hospital coordinate lookup, and seeded in-memory sandbox datasets. |
| `theme/` | `app_theme.dart`, `theme_provider.dart` | Material 3 Light and Dark themes (`AppTheme`) and persisted dark-mode toggle (`ThemeProvider`). |
| `widgets/` | `custom_button.dart`, `glassmorphic_container.dart` | Shared gradient primary CTA button and blurred glassmorphic card container (`BackdropFilter`). |

### `lib/features/` — Feature Modules

| Module | Screens | Providers | Primary Purpose |
| :--- | :--- | :--- | :--- |
| `auth` | `LoginScreen`, `RegisterScreen` | `AuthProvider` | Sign in, registration, password reset, availability toggle, saved hospitals toggle, sign out. |
| `dashboard` | `DashboardScreen` | `AnnouncementsProvider` | Home hub, critical alerts banner, announcements bottom sheet, quick actions, active requests feed with `Help` action. |
| `donors` | `DonorSearchScreen` | *(consumes `DatabaseService` stream + `AuthProvider`)* | Radial distance search (`5–100 km`), blood group & query filters, closest-first sorting, `tel:` / `sms:` outreach. |
| `requests` | `CreateRequestScreen` | `RequestsProvider` | Emergency blood request creation, stream of requests, status transitions (`active` → `accepted` / `completed` / `cancelled`). |
| `directory` | `DirectoryScreen` | `DirectoryProvider` | Searchable hospital/blood bank list with blood inventory chips and interactive `FlutterMap` OpenStreetMap view. |
| `history` | `DonationHistoryScreen` | *(consumes `DatabaseService.getDonationHistory` + `AuthProvider`)* | 90-day eligibility circular countdown, 3 achievement badge tiers, and chronological donation list. |
| `admin` | `AdminPanelScreen` | *(consumes `RequestsProvider`, `AnnouncementsProvider`, `DatabaseService`)* | 4-tab admin console: Stats & `fl_chart` role pie chart, Users management, Requests moderation, and Announcements broadcast. |
| `settings` | `SettingsScreen` | *(consumes `AuthProvider`, `ThemeProvider`, `DatabaseService`)* | Profile card, dark mode toggle, local notification/privacy toggles, Mock DB toggle, Sign Out, and Delete Account dialog. |

---

## 3. State Management & Provider Graph

`lib/main.dart` initializes Firebase inside a `try/catch` block (allowing execution to continue into offline Mock Mode if initialization fails) and wraps `MyApp` with a `MultiProvider` registering six `ChangeNotifier` instances:

1. **`ThemeProvider`** — Reads/writes `is_dark_mode` (`bool`, default `false`) in `SharedPreferences` and drives `MaterialApp.themeMode` (`ThemeMode.dark` or `ThemeMode.light`).
2. **`DatabaseService`** — Singleton (`DatabaseService._instance`) reading/writing `use_mock_db` (`bool`, default `true`) in `SharedPreferences`.
3. **`AuthProvider`** — Manages `AuthStatus` (`uninitialized`, `authenticated`, `authenticating`, `unauthenticated`) and the active `UserModel?`. Drives `AuthWrapper` in `lib/main.dart`, routing to `DashboardScreen` when authenticated or `LoginScreen` otherwise.
4. **`RequestsProvider`** — Subscribes to `DatabaseService.getRequestsStream()` on construction; exposes `requests` and `activeRequests` (`status == 'active'`).
5. **`DirectoryProvider`** — Subscribes to `DatabaseService.getHospitalsStream()` on construction; exposes `hospitals` and hospital add/stock-update helpers.
6. **`AnnouncementsProvider`** — Subscribes to `DatabaseService.getAnnouncementsStream()` on construction; exposes `announcements` and `postAnnouncement()`.

### Direct Stream & Future Consumers

Two screens also query `DatabaseService` directly rather than through a dedicated feature provider:
- **`DonorSearchScreen`**: uses `StreamBuilder<List<UserModel>>` over `DatabaseService.getDonorsStream()` and applies client-side filtering and sorting inside the builder.
- **`DonationHistoryScreen`**: uses `StreamBuilder<List<DonationModel>>` over `DatabaseService.getDonationHistory(user.uid)` for both achievement badge unlock counts and the previous donations list.
- **`AdminPanelScreen`**: uses `FutureBuilder<List<UserModel>>` over `DatabaseService.getAllUsers()` in the Stats and Users tabs.

### Persisted Local Keys (`SharedPreferences`)

| Key | Type | Default | Owner |
| :--- | :--- | :--- | :--- |
| `use_mock_db` | `bool` | `true` | `DatabaseService` / `AuthProvider` |
| `is_dark_mode` | `bool` | `false` | `ThemeProvider` |
| `saved_uid` | `String?` | `null` | `AuthProvider` (Mock Mode session restore) |

---

## 4. Dual-Mode Database Engine

`DatabaseService` (`lib/core/services/database_service.dart`) encapsulates both backends behind a single API surface:

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#21384A', 'primaryTextColor': '#F0F6FC', 'primaryBorderColor': '#79ADAD', 'lineColor': '#79ADAD', 'secondaryColor': '#396685', 'tertiaryColor': '#172836'}}}%%
flowchart LR
    Call["Provider / Widget Call"] --> Check{"DatabaseService.useMock?"}
    Check -->|"true (Default)"| Mem["MockDataService Lists"]
    Mem --> Refresh["_refreshMockStreams()"]
    Refresh --> BC["Broadcast StreamControllers"]
    BC --> UI["Reactive UI Updates"]

    Check -->|"false (Live)"| FS["FirebaseFirestore.instance"]
    FS --> Snap["Collection .snapshots()"]
    Snap --> UI
```

### Mock Sandbox Mode (`useMock == true`)
- Backed by the `MockDataService` singleton (`lib/core/utils/mock_data_service.dart`), initialized once in memory with:
  - **4 users**: `user_1` (Ahmad Rafiq, `A+`, donor, Amman), `user_2` (Sarah Dawoud, `O-`, donor, Zarqa), `user_3` (Omar Khateeb, `B+`, regular user, Amman), `admin_1` (Teyzix Administrator, `AB+`, admin, Amman)
  - **3 hospitals**: Jordan University Hospital (verified), Al-Khalidi Medical Center (verified), Zarqa Specialty Hospital (unverified) — each with blood stock counts per blood group
  - **2 blood requests**: 1 `active` (`O-`, 3 units, Al-Khalidi Medical Center), 1 `completed` (`A+`, 2 units, Jordan University Hospital)
  - **2 donations**: 1 each for `user_1` (45 days ago) and `user_2` (120 days ago)
  - **2 announcements**: 1 `critical` (`O-` shortage), 1 `normal` (World Blood Donor Day campaign)
- Four broadcast `StreamController`s (`_donorsController`, `_requestsController`, `_hospitalsController`, `_announcementsController`) emit updated snapshots whenever `_loadMode()`, `setUseMock()`, or any write operation calls `_refreshMockStreams()`.
- Mutations persist only for the lifetime of the running process (resetting on full app restart).

### Live Firebase Mode (`useMock == false`)
- Uses `FirebaseAuth.instance` for email/password authentication (`signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `sendPasswordResetEmail`, `signOut`, and `authStateChanges()`).
- Uses `FirebaseFirestore.instance` across five root collections: `users`, `requests`, `hospitals`, `donations`, and `announcements`.
- On `authStateChanges()`, if an authenticated Firebase user has no matching `users/{uid}` document, `AuthProvider` automatically provisions a default `UserModel` (`role: 'user'`, `bloodGroup: 'O+'`, `city: 'Amman'`) in Firestore.

---

## 5. Domain Models & Firestore Collections

All timestamp fields serialize to/from Firestore `Timestamp` via `Timestamp.fromDate(...)` and `(map[...] as Timestamp).toDate()`.

### `users` → `UserModel` (`lib/core/models/user_model.dart`)
| Field | Type | Notes |
| :--- | :--- | :--- |
| `uid` | `String` | Document ID (`FirebaseAuth` UID or `user_<timestamp>` in Mock Mode) |
| `name`, `email`, `contactNumber` | `String` | Identity and direct contact metadata |
| `bloodGroup` | `String` | One of `A+`, `A-`, `B+`, `B-`, `O+`, `O-`, `AB+`, `AB-` |
| `age`, `gender` | `int`, `String` | Registration validates age `17–70`; gender `Male` / `Female` / `Other` |
| `city`, `latitude`, `longitude` | `String`, `double`, `double` | City name and resolved coordinates from `LocationHelper` |
| `lastDonationDate` | `DateTime?` | Nullable `Timestamp`; drives 90-day eligibility math |
| `isAvailable`, `medicalEligible` | `bool`, `bool` | Active availability toggle and medical eligibility flag |
| `role` | `String` | `'user'`, `'donor'`, or `'admin'` |
| `savedHospitals` | `List<String>` | List of bookmarked `HospitalModel.id` values |

**Computed getters on `UserModel`:**
- `upcomingEligibilityDate`: `lastDonationDate + 90 days` (or `DateTime.now()` if never donated).
- `isEligible`: `false` if `!medicalEligible`; `true` if `lastDonationDate == null` or `DateTime.now().isAfter(upcomingEligibilityDate)`.
- `daysUntilEligible`: `0` when eligible, otherwise `upcomingEligibilityDate.difference(DateTime.now()).inDays`.

### `requests` → `BloodRequestModel` (`lib/core/models/blood_request_model.dart`)
| Field | Type | Notes |
| :--- | :--- | :--- |
| `id` | `String` | Document ID (`req_<timestamp>`) |
| `requesterUid`, `requesterName` | `String` | Creator identity |
| `bloodGroup`, `unitsRequired` | `String`, `int` | Units validated `1–10` in `CreateRequestScreen` |
| `hospitalName`, `hospitalAddress` | `String` | Destination medical facility |
| `latitude`, `longitude` | `double` | Resolved hospital coordinates |
| `notes` | `String` | Emergency description / clinical urgency note |
| `createdAt` | `DateTime` | Firestore `Timestamp` (ordered descending in `getRequestsStream`) |
| `status` | `String` | `'active'`, `'accepted'`, `'completed'`, `'cancelled'` |
| `acceptedByUid`, `acceptedByName` | `String?` | Populated when a donor taps **Help** |

### `hospitals` → `HospitalModel` (`lib/core/models/hospital_model.dart`)
- Fields: `id`, `name`, `address`, `latitude`, `longitude`, `contactNumber`, `isVerified` (`bool`), `bloodStock` (`Map<String, int>`, e.g. `{'A+': 12, 'O-': 8}`).

### `donations` → `DonationModel` (`lib/core/models/donation_model.dart`)
- Fields: `id`, `donorUid`, `recipientName`, `hospitalName`, `date` (`Timestamp`), `units` (`int`), `status` (`'completed'`).
- Queried in Firestore via `.where('donorUid', isEqualTo: uid).orderBy('date', descending: true)`.
- Calling `DatabaseService.addDonation()` writes the donation record and updates `users/{donorUid}.lastDonationDate`.

### `announcements` → `AnnouncementModel` (`lib/core/models/announcement_model.dart`)
- Fields: `id` (`ann_<timestamp>`), `title`, `content`, `createdAt` (`Timestamp`), `urgency` (`'normal'`, `'high'`, `'critical'`).

---

## 6. Permission-Free Coordinate Resolution & Distance Math

`LocationHelper` (`lib/core/utils/location_helper.dart`) eliminates runtime OS location permission prompts (`geolocator` is not in `pubspec.yaml` and `AndroidManifest.xml` requests no GPS permissions):

1. **Static Coordinate Lookup (`LocationHelper.getCoordinates(query)`)**:
   - Normalizes input (`toLowerCase().trim()`) and checks substring containment against a static lookup map covering:
     - **12 Jordanian cities**: Amman, Zarqa, Irbid, Aqaba, Salt, Madaba, Jerash, Karak, Mafraq, Tafilah, Ma'an (`ma'an` / `maan`), Ajloun.
     - **3 hospital entries**: Jordan University Hospital, Al-Khalidi Medical Center (`al-khalidi medical center` / `khalidi`), Zarqa Specialty Hospital.
   - Falls back to Amman (`31.9539, 35.9106`) when no key matches.
2. **Haversine Great-Circle Distance (`LocationHelper.calculateDistance`)**:
   - Uses Earth mean radius `R = 6371 km` to compute the surface distance between two `(lat, lon)` pairs in kilometers.
   - Used in `DonorSearchScreen` to filter donors within the user's selected radius (`5 km` to `100 km`, default `25 km`) and sort matches closest-first.

---

## 7. End-to-End Runtime Flows

### Emergency Request Creation & Donor Acceptance

```mermaid
%%{init: {'theme': 'base', 'themeVariables': {'primaryColor': '#21384A', 'primaryTextColor': '#F0F6FC', 'primaryBorderColor': '#79ADAD', 'lineColor': '#79ADAD', 'actorBkg': '#21384A', 'actorBorder': '#79ADAD', 'actorTextColor': '#F0F6FC', 'signalColor': '#79ADAD', 'signalTextColor': '#F0F6FC', 'noteBkgColor': '#396685', 'noteTextColor': '#F0F6FC'}}}%%
sequenceDiagram
    actor Requester
    participant CreateUI as CreateRequestScreen
    participant Loc as LocationHelper
    participant ReqP as RequestsProvider
    participant DB as DatabaseService
    participant DashUI as DashboardScreen
    actor Donor

    Requester->>CreateUI: Enter blood group, units, hospital, notes
    Requester->>CreateUI: Tap "Resolve Hospital GPS"
    CreateUI->>Loc: getCoordinates(hospitalName || address)
    Loc-->>CreateUI: [lat, lng] (or Amman fallback)
    Requester->>CreateUI: Tap "Broadcast Request"
    CreateUI->>ReqP: createRequest(status: "active")
    ReqP->>DB: createRequest(BloodRequestModel)
    DB-->>ReqP: Stream emits updated request list
    ReqP-->>DashUI: activeRequests updated (top 5 shown)

    Donor->>DashUI: Tap "Help" on active request
    DashUI->>DashUI: Check req.requesterUid != user.uid
    DashUI->>ReqP: acceptRequest(req.id, donor.uid, donor.name)
    ReqP->>DB: updateRequest(status: "accepted", acceptedBy*)
    DB-->>ReqP: Stream emits updated request list
    ReqP-->>DashUI: Request removed from active feed
```

### Radial Donor Search Pipeline (`DonorSearchScreen`)

1. Subscribes to `DatabaseService.getDonorsStream()` (in Firestore mode, filters `role == 'donor'`; in Mock Mode, emits all mock users).
2. Applies five client-side predicates on every stream event or filter change:
   - Exclude signed-in user (`donor.uid != currentUser.uid`)
   - Require `donor.isAvailable == true`
   - Match selected blood group chip (unless `'All'`)
   - Match optional text query against `donor.name` or `donor.city`
   - Require `LocationHelper.calculateDistance(userLat, userLng, donor.latitude, donor.longitude) <= _searchDistance`
3. Sorts surviving donors ascending by distance.
4. Renders direct **Call** (`tel:<phone>`) and **SMS** (`sms:<phone>?body=...`) actions via `url_launcher`.

---

## 8. Implementation Notes & Current Scope Boundaries

To keep documentation strictly aligned with the codebase, note the following boundaries in the current implementation:

- **Firebase bootstrap file (`lib/firebase_options.dart`)**: Imported by `lib/main.dart` and excluded via `.gitignore`. A fresh checkout requires generating this file via `flutterfire configure` (or supplying a local `DefaultFirebaseOptions`) before compiling.
- **Unwired declared packages**: `firebase_messaging` and `uuid` are listed in `pubspec.yaml`, but push notifications are not yet integrated and IDs are currently generated using `DateTime.now().millisecondsSinceEpoch` prefixes (`user_`, `req_`, `hosp_`, `ann_`).
- **Provider/service methods without UI triggers yet**: `RequestsProvider.completeRequest()`, `RequestsProvider.cancelRequest()`, `DirectoryProvider.addHospital()`, `DirectoryProvider.updateHospitalStock()`, and `DatabaseService.addDonation()` are implemented in the logic/data layers but not yet connected to dedicated UI controls.
- **Settings screen local toggles**: The *Emergency Broadcast Alerts*, *Donation Reminders*, *Hide Contact Information*, and *Hide GPS Pins* switches in `SettingsScreen` currently store ephemeral widget state only and are not yet persisted or enforced in queries.
- **Admin stats hardcoded figures**: In `AdminPanelScreen._buildStatsTab`, the *Verified Hosp.* metric card currently displays `'2'` and the pie chart *Admins* slice uses `1.0`, while Total Accounts, Active Donors, and Regular Users are computed dynamically from `DatabaseService.getAllUsers()`.
- **Test suite**: `test/widget_test.dart` currently contains the default Flutter template counter test and has not yet been updated for `MyApp`.
