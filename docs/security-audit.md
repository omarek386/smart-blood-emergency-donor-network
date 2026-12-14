# Security & Privacy Audit — Smart Blood Emergency Donor Network

**Repository:** `omarek386/smart-blood-emergency-donor-network`  
**Audit Date:** 2026-12-14  
**Audited Revision:** `main` (`a7df853`)  
**Scope:** Static source-code and configuration audit of all Dart application files (`lib/`), tests (`test/`), dependency manifests (`pubspec.yaml`, `pubspec.lock`), Firebase configuration (`firebase.json`, `android/app/google-services.json`), and platform manifests/entitlements (`android/`, `ios/`, `macos/`, `web/`, `linux/`, `windows/`).  
**Constraint:** Read-only code audit; no application code was modified. No live Firebase backend, deployed Firestore rules, or network endpoints were probed. Items that cannot be verified from the repository alone are explicitly marked **`Needs Verification`**.

> **Credential & Secret Handling Notice:** No API keys, tokens, project identifiers, app IDs, or secrets are reproduced in this document; all references to configuration values are generic.

---

## 1. Executive Summary

The **Smart Blood Emergency Donor Network** (`smart_blood_donor_app` / "RedSaver Network") is a Flutter application that handles **sensitive health data** (blood group, medical eligibility status, donation history, clinical emergency notes), **personally identifiable information (PII)** (full name, email, age, gender, phone number), and **location data** (city and latitude/longitude coordinates).

The audit identified **16 factual findings** across security, privacy, authentication/authorization, medical safety, and platform hardening:

| Severity | Count | Key Themes |
| :--- | :---: | :--- |
| **Critical** | 4 | Absent Firestore security rules in repo; passwordless auth bypass in default Demo/Mock mode; client-controlled RBAC (`role` written from client); non-functional privacy toggles ("Hide Contact" / "Hide GPS Pins") |
| **High** | 3 | Overbroad PII/health/location broadcast to all clients; broken & incomplete account deletion flow; Android release build signed with debug keystore & backup enabled |
| **Medium** | 5 | Committed `google-services.json` / `firebase.json` vs. missing `firebase_options.dart`; unvalidated `tel:`/`sms:` URI construction & missing platform query declarations; account enumeration & weak validation; unencrypted local persistence/Firestore cache; medical eligibility & race-condition gaps |
| **Low** | 4 | Unused & outdated dependencies (including unused `firebase_messaging`); OSM tile metadata/placeholder user-agent; missing explicit platform network/sandbox configs; predictable timestamp document IDs |

---

## 2. Attack Surface Overview

```
┌────────────────────────────────────────────────────────────────────────────┐
│                        Flutter Client (Android/iOS/Web/Desktop)            │
│                                                                            │
│  UI Screens (lib/features/*)                                               │
│  ├─ Unauthenticated: LoginScreen (+ Demo DB switch), RegisterScreen        │
│  ├─ Authenticated:   Dashboard, DonorSearch, CreateRequest, Directory/Map, │
│  │                   DonationHistory, Settings                             │
│  └─ Privileged UI:   AdminPanelScreen (hidden only by UI condition)        │
│                                                                            │
│  Local Storage & In-Memory State                                           │
│  ├─ SharedPreferences: saved_uid, use_mock_db, is_dark_mode (plaintext)    │
│  ├─ MockDataService: in-memory seeded users (incl. admin), requests, etc.  │
│  └─ Cloud Firestore SDK local SQLite cache (default on mobile)             │
└───────────────┬───────────────────────────────┬────────────────────────────┘
                │                               │
                ▼                               ▼
┌──────────────────────────────┐  ┌──────────────────────────────────────────┐
│ External OS Intents          │  │ External Network Services (HTTPS)        │
│ ├─ tel:<contactNumber>       │  │ ├─ Firebase Auth (Email/Password)        │
│ └─ sms:<contactNumber>?body= │  │ ├─ Cloud Firestore (5 collections)       │
│    (via url_launcher)        │  │ └─ OpenStreetMap Tile Server             │
│                              │  │    (tile.openstreetmap.org via           │
│                              │  │     flutter_map)                         │
└──────────────────────────────┘  └──────────────────────────────────────────┘
```

### Trust Boundaries & Entry Points
1. **Unauthenticated Surface:** `LoginScreen` (`lib/features/auth/presentation/screens/login_screen.dart`), `RegisterScreen` (`lib/features/auth/presentation/screens/register_screen.dart`), password reset dialog, and the exposed **Demo DB Mode** switch.
2. **Client-to-Firestore Direct Data Plane:** `DatabaseService` (`lib/core/services/database_service.dart`) executes direct client reads/writes/deletes on five top-level collections (`users`, `requests`, `hospitals`, `donations`, `announcements`) with no intermediary backend API or Cloud Functions present in the repository.
3. **Peer-to-Peer Contact Surface:** `DonorSearchScreen` and `DirectoryScreen` invoke OS dialer (`tel:`) and SMS (`sms:`) URIs using user-entered phone strings.
4. **Third-Party Map Tiles:** `DirectoryScreen` requests map tiles directly from OpenStreetMap centered on the user's stored coordinates.

---

## 3. Authentication & Authorization Audit

### 3.1 Dual-Mode Authentication (`AuthProvider`)
- **Mock Mode (Default):** `DatabaseService._useMock` defaults to `true` (`lib/core/services/database_service.dart:21-22,39`). In Mock Mode:
  - `AuthProvider.signIn()` (`lib/features/auth/presentation/providers/auth_provider.dart:82-98`) looks up the user **by email only** and **never verifies the password**. Any non-empty password of 6+ characters passes UI validation and signs in as any seeded user, including the seeded admin (`admin@teyzix.com`, `lib/core/utils/mock_data_service.dart:216-230`).
  - Failed mock logins leak valid sample emails in the error message (`'User not found. Try ahmad@example.com or sarah@example.com'`, `auth_provider.dart:88`).
  - Mock `resetPassword()` (`auth_provider.dart:218-224`) reveals whether an email address is registered (`'No account registered with this email.'`).
  - Session state is persisted as a raw UID in `SharedPreferences` under key `'saved_uid'` (`auth_provider.dart:30,95,158`).
- **Live Firebase Mode:**
  - Uses `FirebaseAuth.instance.signInWithEmailAndPassword`, `createUserWithEmailAndPassword`, `sendPasswordResetEmail`, and `signOut` (`auth_provider.dart:100-104,164-167,210,225`).
  - **No email verification enforcement:** `User.emailVerified` is never checked and `sendEmailVerification()` is never called.
  - **No MFA / re-authentication:** Sensitive operations (account deletion, role/profile changes) do not require re-authentication (`reauthenticateWithCredential`).
  - **Mode-switch desynchronization:** `_initAuth()` (`auth_provider.dart:25-74`) only runs once in the constructor. If a user starts in Mock Mode (the default) and toggles to Firebase Mode via `LoginScreen` or `SettingsScreen`, the `_firebaseAuth?.authStateChanges()` listener is never attached; `signIn()` completes on Firebase Auth without transitioning `AuthProvider.status` to `AuthStatus.authenticated`.
  - **Eager singleton initialization:** `AuthProvider` (`auth_provider.dart:18`) and `DatabaseService` (`database_service.dart:25`) eagerly read `FirebaseAuth.instance` and `FirebaseFirestore.instance` as field initializers. Even though `main.dart:19-27` wraps `Firebase.initializeApp()` in a `try/catch`, fallback to Mock Mode throws a runtime `[core/no-app]` exception when Firebase initialization fails.

### 3.2 Authorization & RBAC
- **Client-Controlled `role` Field:** `UserModel.role` (`'user'`, `'donor'`, `'admin'`) is serialized in `UserModel.toMap()` (`lib/core/models/user_model.dart:104`) and written directly to `users/{uid}` via `DatabaseService.createUser()` / `updateUser()` (`lib/core/services/database_service.dart:194-200`). No Firebase Auth Custom Claims or server-side role verification exist in the repository.
- **UI-Only Admin Gate:** `DashboardScreen` (`lib/features/dashboard/presentation/screens/dashboard_screen.dart:251`) conditionally renders the Admin Panel button if `user.role == 'admin'`. `AdminPanelScreen` (`lib/features/admin/presentation/screens/admin_panel_screen.dart`) itself performs **no role check**, and `DatabaseService` methods (`getAllUsers`, `deleteUser`, `deleteRequest`, `updateHospital`, `createAnnouncement`) perform **no client or server authorization check** in code.
- **Admin Role Overwrite Bug:** `AuthProvider.updateAvailability()` (`auth_provider.dart:241-249`) sets `role: isAvailable ? 'donor' : 'user'`, silently stripping `'admin'` privileges if an admin toggles donor availability on `DashboardScreen`.

---

## 4. Sensitive Data & Privacy Audit

### 4.1 Data Inventory (As Actually Implemented)

| Data Category | Exact Fields in Code | Source | Storage / Persistence | Transmission & Visibility |
| :--- | :--- | :--- | :--- | :--- |
| **Health / Medical** | `bloodGroup`, `medicalEligible`, `lastDonationDate` (`UserModel`); `bloodGroup`, `unitsRequired`, `notes` (free-text clinical details, e.g., ICU/surgery/thalassemia) (`BloodRequestModel`); `units`, `date`, `hospitalName`, `recipientName` (`DonationModel`) | `register_screen.dart`, `create_request_screen.dart`, `mock_data_service.dart` | Firestore (`users`, `requests`, `donations`) + default mobile SQLite offline cache; in-memory `MockDataService` | Streamed to **all authenticated clients** via `getDonorsStream()` and `getRequestsStream()`; `getDonationHistory(uid)` queries by `donorUid` |
| **PII & Contact** | `uid`, `name`, `email`, `age`, `gender`, `contactNumber` (`UserModel`); `requesterUid`, `requesterName`, `acceptedByUid`, `acceptedByName` (`BloodRequestModel`); `recipientName` (`DonationModel`) | `register_screen.dart`, `auth_provider.dart`, `requests_provider.dart` | Firestore (`users`, `requests`, `donations`); `saved_uid` in plaintext `SharedPreferences` | Donor `name`, `age`, `gender`, `bloodGroup`, `city`, distance, and `contactNumber` (via Call/SMS buttons) exposed to every user in `DonorSearchScreen`; `email` downloaded in every `UserModel` document |
| **Location** | `city`, `latitude`, `longitude` (`UserModel`); `hospitalName`, `hospitalAddress`, `latitude`, `longitude` (`BloodRequestModel`) | Manual text input mapped via static lookup dictionary (`LocationHelper.getCoordinates`, `lib/core/utils/location_helper.dart:24-61`) — **no hardware GPS** | Firestore (`users`, `requests`) | Exact stored `latitude`/`longitude` downloaded to every client in `getDonorsStream()` and `getRequestsStream()`; `currentUser` coordinates sent implicitly via tile coordinates to OpenStreetMap (`directory_screen.dart:281-292`) |
| **Preferences** | `is_dark_mode`, `use_mock_db`, `saved_uid`, `savedHospitals` | `theme_provider.dart`, `database_service.dart`, `auth_provider.dart` | Plaintext `SharedPreferences` (`is_dark_mode`, `use_mock_db`, `saved_uid`); Firestore `users/{uid}.savedHospitals` | `savedHospitals` included in `users` document downloaded by `getDonorsStream()` / `getAllUsers()` |

### 4.2 Critical Privacy Deficiencies
1. **Non-Functional Privacy Toggles (`SettingsScreen`):**
   - `lib/features/settings/presentation/screens/settings_screen.dart:18-21,151-194` renders four `SwitchListTile` controls:
     - **"Hide Contact Information"** (*"Only verified hospitals can dial your phone"*) → `_hideContact`
     - **"Hide GPS Pins"** (*"Display city region instead of precise location pin"*) → `_hideLocation`
     - **"Emergency Broadcast Alerts"** → `_requestsNotif`
     - **"Donation Reminders"** → `_remindersNotif`
   - None of these booleans are stored in `UserModel`, `SharedPreferences`, or Firestore; they reset to defaults (`false`/`false`/`true`/`true`) every time `SettingsScreen` is recreated, and `DonorSearchScreen` never checks them. This creates a material privacy misrepresentation to donors.
2. **Direct Unconsented Contact Exposure:**
   - Every logged-in user can search donors by name/city/blood group in `DonorSearchScreen` (`lib/features/donors/presentation/screens/donor_search_screen.dart:172-306`) and immediately dial or send SMS to any available donor's raw `contactNumber` without donor opt-in per request, number masking, or hospital verification.
3. **Full User Document Over-Fetching:**
   - `DatabaseService.getDonorsStream()` (`lib/core/services/database_service.dart:206-214`) fetches entire `users` documents (including `email`, `contactNumber`, `medicalEligible`, `lastDonationDate`, `savedHospitals`, `latitude`, `longitude`), even fields never rendered on `DonorSearchScreen`.
4. **Broken Account Deletion / Erasure Promise:**
   - `SettingsScreen._showDeleteAccountConfirm()` (`settings_screen.dart:29-51`) tells users *"All your profile information, donor records, and donation histories will be permanently deleted from the database."*
   - In implementation, `await authProvider.signOut()` runs **before** `await dbService.deleteUser(uid)`, which will fail under authenticated Firestore rules; it does not delete the Firebase Auth account (`User.delete()`), does not delete `donations` or `requests` documents referencing the user, and does not clear local Firestore offline cache (`clearPersistence()`).
5. **No Consent / Privacy Notice:**
   - `RegisterScreen` collects sensitive health data (`bloodGroup`, `age`, `gender`) and contact details with no Privacy Policy link, Terms of Service, or explicit medical-data processing consent checkbox. Regulatory compliance (e.g., Jordan Personal Data Protection Law / GDPR) **`Needs Verification`**.

### 4.3 Location Handling Assessment
- **Positive:** OS hardware location permissions (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `NSLocationWhenInUseUsageDescription`) are **not** requested; `geolocator` was removed (commit `dfebe30`). Coordinates are derived client-side from a static dictionary of 12 Jordanian cities and 3 hospitals (`lib/core/utils/location_helper.dart:24-45`), defaulting to Amman `(31.9539, 35.9106)`.
- **Privacy Note:** Even though coordinates are city/hospital-level in current code, `UserModel` and `BloodRequestModel` persist raw `latitude`/`longitude` floats to Firestore and download them to all clients; if hardware GPS is ever re-introduced, the existing schema and full-document broadcast would immediately leak precise user locations.

---

## 5. Permissions & Platform Configuration Audit

| Platform | File(s) Audited | Findings |
| :--- | :--- | :--- |
| **Android** | `android/app/src/main/AndroidManifest.xml`, `debug/AndroidManifest.xml`, `profile/AndroidManifest.xml`, `android/app/build.gradle.kts`, `android/settings.gradle.kts` | • **No dangerous runtime permissions** (no location, camera, contacts, SMS-send, call-phone permissions declared).<br>• **`INTERNET` permission omitted** in `main/AndroidManifest.xml` (only declared in `debug/` and `profile/`; relies on transitive Firebase manifest merging in release builds — `Needs Verification` on merged APK manifest).<br>• **Missing `<queries>` for `tel` and `sms` intents** (`AndroidManifest.xml:39-44`): `canLaunchUrl()` for calls/SMS will return `false` on Android 11+ (API 30+).<br>• **`android:allowBackup` not set to `false`** (and no `android:dataExtractionRules`), risking cloud/ADB backup of local `SharedPreferences` and Firestore cache.<br>• **No `android:networkSecurityConfig`** explicitly forbidding cleartext traffic.<br>• **Release build signed with debug key** (`build.gradle.kts:40`: `signingConfig = signingConfigs.getByName("debug")`), no R8/ProGuard minification (`isMinifyEnabled`), and placeholder `applicationId = "com.example.smart_blood_donor_app"`.<br>• `com.google.gms.google-services` Gradle plugin pinned to `4.3.15` (`settings.gradle.kts:24`). |
| **iOS** | `ios/Runner/Info.plist`, `ios/Runner/AppDelegate.swift`, `ios/Runner.xcodeproj/project.pbxproj` | • **No sensitive usage descriptions** (no location/camera/contacts keys); App Transport Security (ATS) remains enabled by default (good).<br>• **Missing `LSApplicationQueriesSchemes`** (`tel`, `sms`) in `Info.plist`: `url_launcher`'s `canLaunchUrl()` will return `false` on iOS.<br>• Placeholder bundle ID `com.example.smartBloodDonorApp`; deployment target iOS 13.0.<br>• No `GoogleService-Info.plist` committed (relies on gitignored `lib/firebase_options.dart`). |
| **macOS** | `macos/Runner/DebugProfile.entitlements`, `macos/Runner/Release.entitlements`, `macos/Runner/Configs/AppInfo.xcconfig` | • App Sandbox enabled (`com.apple.security.app-sandbox = true`), but **`com.apple.security.network.client` is missing** in both debug and release entitlements, blocking outbound HTTPS (Firebase, OSM tiles).<br>• Placeholder bundle ID `com.example.smartBloodDonorApp`. |
| **Web** | `web/index.html`, `web/manifest.json` | • No Content Security Policy (CSP) meta tag or security headers in `web/index.html`; hosting-layer headers (`Strict-Transport-Security`, `X-Frame-Options`, `Referrer-Policy`) **`Needs Verification`**.<br>• Default Flutter template metadata (`"A new Flutter project."`). |
| **Linux / Windows** | `linux/`, `windows/` | • Default Flutter runner scaffolds; no custom native code or extra permissions added. |

---

## 6. Network Endpoints & Firebase Configuration Audit

### 6.1 Network Endpoints (Generic References Only)

| Service / Endpoint | Protocol | Where Used | Purpose & Data Sent |
| :--- | :--- | :--- | :--- |
| **Firebase Authentication** (Google Identity Toolkit APIs via `firebase_auth`) | HTTPS (TLS) | `lib/features/auth/presentation/providers/auth_provider.dart` | Email/password login, registration, password reset, auth state tokens |
| **Cloud Firestore** (gRPC/HTTPS via `cloud_firestore`) | TLS | `lib/core/services/database_service.dart` | Direct CRUD and realtime streams for collections: `users`, `requests`, `hospitals`, `donations`, `announcements` |
| **OpenStreetMap Raster Tiles** (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) | HTTPS (TLS) | `lib/features/directory/presentation/screens/directory_screen.dart:288-292` | Map tile fetching centered on user's stored lat/lng; sends `userAgentPackageName: 'com.example.smartBloodDonorApp'` |
| **Firebase Cloud Messaging** (`firebase_messaging`) | TLS (if invoked) | Declared in `pubspec.yaml:38` only; **0 imports in `lib/`** | Unused in Dart code; native SDK still bundled |

- **Cleartext HTTP Check:** No `http://` network endpoints exist in `lib/` (grep across the repository found only XML schema namespace URIs in Android/iOS/Windows manifests).

### 6.2 Firebase & Backend Rules Assessment
- **Committed Files:**
  - `firebase.json`: Contains FlutterFire CLI mappings referencing a Firebase project ID, platform app IDs (Android, iOS, macOS, Web, Windows), `android/app/google-services.json`, and `lib/firebase_options.dart` (all identifiers omitted here). Contains **no** `firestore`, `storage`, `functions`, or `hosting` sections.
  - `android/app/google-services.json`: Committed in version control; contains `project_info` (`project_number`, `project_id`, `storage_bucket`), `client_info` (`mobilesdk_app_id`, `package_name`), and `api_key[0].current_key` (redacted).
  - `.gitignore:46`: Ignores `lib/firebase_options.dart`, which is absent from the repository (confirmed never committed in git history).
- **Missing Backend Security Artifacts:**
  - **No `firestore.rules`**, **no `firestore.indexes.json`**, and **no `functions/`** directory exist in the repository.
  - Note: `DatabaseService.getDonationHistory()` (`database_service.dart:378-382`) queries `.where('donorUid', isEqualTo: uid).orderBy('date', descending: true)`, which requires a Firestore composite index (`Needs Verification` in live Firebase project).
- **Live Firebase Posture (`Needs Verification`):**
  - Deployed Firestore Security Rules, Google Cloud API key restrictions (Android package + SHA-1), Firebase App Check enforcement, Firebase Auth email enumeration protection, and quota/billing alerts cannot be verified from source control and must be audited directly in the Firebase / Google Cloud Console.

---

## 7. Input Validation & Injection Audit

| Input / Surface | Location | Current Validation | Security / Integrity Risk |
| :--- | :--- | :--- | :--- |
| Email (Login / Register) | `login_screen.dart:223-229`, `register_screen.dart:175-179` | Non-empty & `val.contains('@')` only | Accepts malformed emails (e.g., `"@"`); no length cap |
| Email (Forgot Password) | `login_screen.dart:61` | `emailController.text.isNotEmpty` only | No format validation before calling `resetPassword()` |
| Password | `login_screen.dart:253-259`, `register_screen.dart:190` | `length >= 6` only | Weak minimum length; no confirmation field on register; no password complexity/breach checks |
| Full Name / City | `register_screen.dart:164,265` | Non-empty only | No max length or whitespace-only rejection (`"   "` passes); empty name in Firestore causes `RangeError` crash in `user.name.substring(0, 1)` (`dashboard_screen.dart:152`, `settings_screen.dart:108`) |
| Contact Number | `register_screen.dart:255`, `donor_search_screen.dart:27,40`, `directory_screen.dart:40` | Non-empty only; strips spaces (`replaceAll(' ', '')`) before `Uri.parse('tel:...')` / `Uri.parse('sms:...')` | Arbitrary characters (`*`, `#`, `;`, `?`, `&`) are interpolated directly into `tel:` / `sms:` URIs |
| Age | `register_screen.dart:220-225` | Integer `17 <= age <= 70` (UI only) | No server-side validation in Firestore rules; `UserModel.fromMap` accepts any integer |
| Emergency Request Form | `create_request_screen.dart:185-254` | `units`: `1..10`; `hospitalName`, `hospitalAddress`, `notes`: non-empty only | No max length on free-text `notes`/hospital fields; no rate limiting or spam prevention; unverified clinical notes broadcast to all users |
| Admin Announcements | `admin_panel_screen.dart:42-65` | `title.isNotEmpty && content.isNotEmpty` only | No `Form` validation, no length bounds, no confirmation before broadcasting critical alerts |
| Location Lookup Query | `location_helper.dart:49-61` | `cleanQuery.contains(entry.key) \|\| entry.key.contains(cleanQuery)` | Short/arbitrary input (`"a"`, `"s"`, `""`) falsely matches dictionary keys (e.g., `'amman'`, `'salt'`) |

---

## 8. Dependency Risks (Pinned Versions)

Checked against `pubspec.yaml`, `pubspec.lock`, and `flutter pub outdated --no-color` (executed 2026-12-14 with Flutter 3.50.0 / Dart 3.14.0).

| Direct Dependency | `pubspec.yaml` Constraint | `pubspec.lock` Pinned | Latest (via `pub outdated`) | Used in `lib/`? | Notes / Risk |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `firebase_core` | `^4.11.0` | `4.11.0` | `5.3.0` | Yes (`main.dart`) | Behind 1 major version (`4.15.2` upgradable within constraint) |
| `firebase_auth` | `^6.5.4` | `6.5.4` | `7.2.0` | Yes (`auth_provider.dart`) | Auth-critical SDK; behind minor (`6.7.1`) and major (`7.2.0`) |
| `cloud_firestore` | `^6.6.0` | `6.6.0` | `7.3.0` | Yes (`database_service.dart`, models) | Data-layer SDK; behind minor (`6.10.2`) and major (`7.3.0`) |
| `firebase_messaging` | `^16.4.1` | `16.4.1` | `17.2.0` | **No (0 imports)** | **Unused dependency** inflating binary & native manifest permissions |
| `provider` | `^6.0.5` | `6.1.5+1` | `6.1.6` | Yes | Patch behind |
| `shared_preferences` | `^2.2.0` | `2.5.5` | `2.5.6` | Yes | Plaintext storage only; not suitable for secrets/session tokens |
| `flutter_map` | `^8.3.1` | `8.3.1` | `8.4.0` | Yes (`directory_screen.dart`) | Minor behind |
| `latlong2` | `^0.10.1` | `0.10.1` | `0.10.1` | Yes | Current |
| `intl` | `^0.20.3` | `0.20.3` | `0.20.3` | Yes | Current |
| `fl_chart` | `^1.2.0` | `1.2.0` | `1.3.2` | Yes (`admin_panel_screen.dart`) | Minor behind |
| `uuid` | `^4.5.3` | `4.5.3` | `4.7.0` | **No (0 imports)** | **Unused dependency** (timestamp IDs used instead) |
| `url_launcher` | `^6.1.11` | `6.3.2` | `6.3.3` | Yes (`donor_search_screen.dart`, `directory_screen.dart`) | Patch behind |
| `cupertino_icons` | `^1.0.8` | `1.0.9` | `2.0.0` | **No (0 imports)** | **Unused dependency** |

- **Summary from `flutter pub outdated`:** 45 upgradable dependencies locked in `pubspec.lock`; 13 constrained behind newer major versions (including transitive `http` `1.6.0` → `1.7.0`, `crypto` `3.0.7` → `3.0.8`, `shared_preferences_android` `2.4.23` → `2.5.5`).
- **CVE / Advisory Status:** **`Needs Verification`** — no automated vulnerability scanner (e.g., `osv-scanner`, GitHub Dependabot alerts) was executed during this audit.

---

## 9. Findings Register & Remediation Suggestions

> All remediations below are **Suggestions** for engineering review; no application code was altered during this audit.

| ID | Severity | Finding | Evidence (File Paths & Lines) | Remediation (Suggestion) |
| :--- | :---: | :--- | :--- | :--- |
| **SEC-01** | **Critical** | **Missing Firestore Security Rules in Repository** (`Needs Verification` in live Firebase Console) | `firebase.json`; no `firestore.rules` in repo; `lib/core/services/database_service.dart:164-456` | **Suggestion:** Add version-controlled `firestore.rules` (and `firestore.indexes.json`) referenced in `firebase.json` enforcing default-deny, auth-required access, strict field-level validation, owner-only profile/donation access, and admin Custom Claim checks; test with Firebase Emulator + `@firebase/rules-unit-testing`. |
| **SEC-02** | **Critical** | **Passwordless Authentication Bypass & Production-Exposed Demo Mode Toggle** | `lib/features/auth/presentation/providers/auth_provider.dart:82-98`; `lib/features/auth/presentation/screens/login_screen.dart:316-363`; `lib/features/settings/presentation/screens/settings_screen.dart:198-210`; `lib/core/services/database_service.dart:21` | **Suggestion:** Default production builds to live Firebase (`_useMock = false`), gate Mock/Demo mode strictly behind `kDebugMode` or a dedicated compile-time flavor (`--dart-define=USE_MOCK=true`), and never bundle seeded admin accounts or passwordless login in release builds. |
| **SEC-03** | **Critical** | **Client-Controlled RBAC (`role` Written Directly from Client) & Missing Admin Guard** | `lib/core/models/user_model.dart:104`; `lib/core/services/database_service.dart:170-200`; `lib/features/auth/presentation/providers/auth_provider.dart:183,235-249`; `lib/features/admin/presentation/screens/admin_panel_screen.dart:12-121` | **Suggestion:** Manage admin roles exclusively via Firebase Auth Custom Claims set by a trusted Admin SDK backend/Cloud Function; block client writes to `role` in Firestore rules; enforce role guards inside `AdminPanelScreen`; fix `updateAvailability()` so it toggles `isAvailable` without mutating `role`. |
| **SEC-04** | **Critical** | **Deceptive / Non-Functional Privacy Controls ("Hide Contact" & "Hide GPS Pins")** | `lib/features/settings/presentation/screens/settings_screen.dart:18-21,151-194`; `lib/features/donors/presentation/screens/donor_search_screen.dart:172-306`; `lib/core/models/user_model.dart:3-19` | **Suggestion:** Persist privacy preferences on the user profile (Firestore), enforce them server-side (splitting private PII into a separate `users_private/{uid}` collection and public donor cards into a minimized `donor_directory/{uid}` projection), or remove unimplemented privacy switches until enforced end-to-end. |
| **SEC-05** | **High** | **Overbroad Exposure of Donor Health Data, PII & Coordinates to All Clients** | `lib/core/services/database_service.dart:202-225`; `lib/features/donors/presentation/screens/donor_search_screen.dart:172-306`; `lib/features/requests/presentation/screens/create_request_screen.dart:245-254` | **Suggestion:** Apply data minimization: separate private user records (`email`, `contactNumber`, `medicalEligible`, `lastDonationDate`, exact coordinates) from a minimal searchable donor projection (blood group, coarse city/geohash, availability); replace direct peer-to-peer phone exposure with an opt-in request/accept or hospital-mediated contact relay; avoid collecting sensitive clinical details in public free-text `notes`. |
| **SEC-06** | **High** | **Broken & Incomplete Account Deletion Flow** | `lib/features/settings/presentation/screens/settings_screen.dart:23-58`; `lib/features/admin/presentation/screens/admin_panel_screen.dart:332-346`; `lib/features/auth/presentation/providers/auth_provider.dart:47-66` | **Suggestion:** Require recent re-authentication, invoke a backend Cloud Function (or ordered authenticated deletion before `signOut()`) that removes `users/{uid}`, `donations`, and user-owned/linked `requests` records, deletes the Firebase Auth user (`User.delete()`), and clears local Firestore persistence; add confirmation and self-delete protection in `AdminPanelScreen`. |
| **SEC-07** | **High** | **Android Release Build Signed with Debug Keystore & Unhardened Manifest** | `android/app/build.gradle.kts:26-42`; `android/app/src/main/AndroidManifest.xml:1-46` | **Suggestion:** Configure a production release keystore injected via CI/environment variables (never committed), set a unique non-`com.example` `applicationId`, enable R8 minification/obfuscation (`isMinifyEnabled = true`, `isShrinkResources = true`), and set `android:allowBackup="false"` with explicit `android:dataExtractionRules`. |
| **SEC-08** | **Medium** | **Committed Firebase Android Config (`google-services.json`) & Missing `firebase_options.dart`** | `android/app/google-services.json`; `firebase.json`; `.gitignore:46`; `lib/main.dart:4` | **Suggestion:** Restrict the Firebase Android API key in Google Cloud Console to the production package name and release SHA-1 fingerprint, enable Firebase App Check (Play Integrity / App Attest), document secret-hygiene consistently (either template/CI-inject all Firebase configs or enforce strict rules + App Check), and provide a safe fallback/template so clean checkouts compile. |
| **SEC-09** | **Medium** | **Unvalidated `tel:` / `sms:` URI Construction & Missing OS Launcher Queries** | `lib/features/donors/presentation/screens/donor_search_screen.dart:26-50`; `lib/features/directory/presentation/screens/directory_screen.dart:39-44`; `android/app/src/main/AndroidManifest.xml:39-44`; `ios/Runner/Info.plist` | **Suggestion:** Validate phone numbers strictly (e.g., E.164 regex `^\+?[0-9]{7,15}$`), construct URIs safely with `Uri(scheme: 'tel', path: sanitized)` and `Uri(scheme: 'sms', path: sanitized, queryParameters: {'body': message})`, and add Android `<queries>` (`tel`/`sms`) plus iOS `LSApplicationQueriesSchemes`. |
| **SEC-10** | **Medium** | **Account Enumeration & Weak Input/Credential Validation** | `lib/features/auth/presentation/providers/auth_provider.dart:87-89,108,194,218-222`; `login_screen.dart:61,223-259`; `register_screen.dart:164-266`; `create_request_screen.dart:185-254`; `admin_panel_screen.dart:42-65` | **Suggestion:** Return generic authentication and password-reset responses (and enable Firebase Auth Email Enumeration Protection), enforce stronger password rules (≥8–12 chars + confirmation), validate email/phone formats, enforce max lengths on all free-text fields, require email verification, and add Firebase App Check / rate limiting. |
| **SEC-11** | **Medium** | **Plaintext Local Storage & Uncleared Firestore Offline Cache** | `lib/features/auth/presentation/providers/auth_provider.dart:30,94-95,157-158,200-213`; `lib/core/services/database_service.dart:25,38-47` | **Suggestion:** Avoid storing session identifiers in `SharedPreferences` (rely on Firebase Auth's OS-backed token storage or `flutter_secure_storage`); on `signOut()`, clear Firestore local persistence (`terminate()` + `clearPersistence()`) or disable disk persistence for sensitive health data. |
| **SEC-12** | **Medium** | **Medical Safety & Concurrency Gaps (Eligibility Bypass, No ABO/Rh Compatibility, Non-Transactional Acceptance)** | `lib/features/donors/presentation/screens/donor_search_screen.dart:184-211`; `lib/features/dashboard/presentation/screens/dashboard_screen.dart:410-425`; `lib/features/requests/presentation/providers/requests_provider.dart:59-81`; `lib/core/models/user_model.dart:38-52` | **Suggestion:** Enforce `donor.isEligible` (`medicalEligible && 90-day cooldown`) in both donor search and request acceptance; implement clinical ABO/Rh compatibility matching with appropriate medical disclaimers; execute `acceptRequest` inside a Firestore transaction verifying `status == 'active'` atomically. |
| **SEC-13** | **Low** | **Unused & Outdated Dependencies** (`Needs Verification` for CVEs) | `pubspec.yaml:30-47`; `pubspec.lock` | **Suggestion:** Remove unused packages (`firebase_messaging` until push notifications are implemented, `cupertino_icons`, or use `uuid` for IDs); update Firebase and Flutter plugins regularly and enable Dependabot / `osv-scanner` in CI. |
| **SEC-14** | **Low** | **OSM Tile Requests Disclose Coordinates & Use Placeholder User-Agent** | `lib/features/directory/presentation/screens/directory_screen.dart:278-292` | **Suggestion:** Replace placeholder `userAgentPackageName` with the real production application ID, add required OpenStreetMap attribution (`RichAttributionWidget`), and document third-party map tile requests in the privacy notice. |
| **SEC-15** | **Low** | **Missing Explicit Platform Network & Sandbox Configurations** | `android/app/src/main/AndroidManifest.xml`; `macos/Runner/DebugProfile.entitlements`; `macos/Runner/Release.entitlements`; `web/index.html` | **Suggestion:** Declare `<uses-permission android:name="android.permission.INTERNET"/>` and a strict `networkSecurityConfig` in `main/AndroidManifest.xml`; add `com.apple.security.network.client` to macOS entitlements if macOS is a supported target; configure CSP and HTTP security headers for web deployments. |
| **SEC-16** | **Low** | **Predictable Timestamp-Based Document IDs** | `lib/features/requests/presentation/providers/requests_provider.dart:41`; `announcements_provider.dart:34`; `directory_provider.dart:38`; `auth_provider.dart:138` | **Suggestion:** Use Firestore auto-generated document IDs (`.collection(...).doc().id`) or UUID v4 via the already-declared `uuid` package to prevent enumeration and concurrent overwrite collisions. |

---

## 10. Static Checks Executed

All checks were executed on **2026-12-14** in the unmodified repository environment (**Flutter 3.50.0**, **Dart 3.14.0**), after which any files auto-touched by `flutter pub get` were restored with `git checkout -- .`:

| Check Command | Outcome | Summary |
| :--- | :--- | :--- |
| `flutter analyze` | **Failed (2 errors, 104 infos; 106 total)** | **2 errors** in `lib/main.dart` (`uri_does_not_exist` on `firebase_options.dart:4:8` and `undefined_identifier` on `DefaultFirebaseOptions:21:16`); **4** `use_build_context_synchronously`; **5** `curly_braces_in_flow_control_structures`; **1** `unnecessary_nullable_for_final_variable_declarations`; **94** `deprecated_member_use`. |
| `dart analyze` | **Failed (2 errors, 104 infos; 106 total)** | Identical findings to `flutter analyze`. |
| `flutter test` | **Failed to compile** | Compilation aborted on missing `lib/firebase_options.dart` imported by `lib/main.dart`. |
| `flutter pub outdated --no-color` | **Succeeded (informational)** | 45 upgradable locked dependencies; 13 constrained behind latest major versions. |
| `grep -rn "http://" lib/ android/ ios/ web/ macos/ linux/ windows/` | **Succeeded** | Zero cleartext `http://` runtime endpoints found (only XML schema URIs). |

### Checks NOT Run (Marked `Needs Verification`)
- Dynamic penetration testing / runtime instrumentation on Android/iOS emulators or devices.
- Live Firebase Console inspection (Firestore Security Rules, Auth settings, Google Cloud API key restrictions, App Check, composite indexes).
- Automated CVE database scanning (`osv-scanner`, `dependabot`, `snyk`).
- Merged release APK/IPA binary inspection (`apktool` / `aapt2` merged manifest check).
