# Code Review & Technical Assessment — Smart Blood Emergency Donor Network

**Repository:** `omarek386/smart-blood-emergency-donor-network`  
**Review Date:** 2026-12-14  
**Reviewed Revision:** `main` (`a7df853`)  
**Toolchain Used for Verification:** Flutter `3.50.0`, Dart `3.14.0`  
**Scope:** End-to-end review of architecture, state management, matching/location/notification logic, code quality, performance, accessibility, and test coverage. No application code was modified.

---

## 1. Executive Summary & Static Check Results

The repository implements a functional early-stage Flutter prototype ("RedSaver Network") with a clean visual theme and a feature-oriented folder layout (`lib/core/` + `lib/features/*`). However, clean-checkout compilation is currently broken due to an unguarded import of a gitignored file (`lib/firebase_options.dart`), several core workflows are incomplete or unwired from the UI, runtime bugs exist in stream lifecycle and string interpolation, and test coverage is effectively zero.

### Static Analysis & Test Execution Summary

| Command Executed | Result | Key Findings |
| :--- | :--- | :--- |
| `flutter analyze` | **106 issues** (2 errors, 104 infos) | **2 compile errors** (`lib/main.dart:4:8` missing `firebase_options.dart`, `lib/main.dart:21:16` undefined `DefaultFirebaseOptions`); **4** `use_build_context_synchronously`; **5** `curly_braces_in_flow_control_structures`; **1** `unnecessary_nullable_for_final_variable_declarations`; **94** `deprecated_member_use` (`withOpacity`, `activeColor`, `DropdownButtonFormField.value`, `ColorScheme.background`, and Flutter 3.47+ `material.dart` deprecation notice). |
| `dart analyze` | **106 issues** (2 errors, 104 infos) | Matches `flutter analyze`. |
| `flutter test` | **Compilation failed** | `test/widget_test.dart` fails to compile due to missing `lib/firebase_options.dart`. Even if compilable, it is the unmodified Flutter counter template testing `Icons.add` against `MyApp()` without `MultiProvider`. |
| `flutter pub outdated --no-color` | **Completed** | 45 upgradable locked packages; 13 direct/transitive packages behind latest major versions. |

### Documentation vs. Implementation Drift (Prior `README.md`)

Comparing claims in the prior `README.md` against the actual codebase revealed notable drift:

| Prior README Claim | Actual Implementation in Code | Evidence |
| :--- | :--- | :--- |
| Eligibility Tracker & Platform Analytics on **Dashboard** | Eligibility countdown is on `DonationHistoryScreen`; platform analytics/charts are in `AdminPanelScreen` (with hardcoded `'2'` verified hospitals and hardcoded `1.0` admin pie value). | `dashboard_screen.dart`, `donation_history_screen.dart:51-107`, `admin_panel_screen.dart:123-258` |
| **Donation Drives** listed in Interactive Directory | No donation drive model, data, or UI exists anywhere in `lib/`. | `directory_screen.dart`, `directory_provider.dart`, `mock_data_service.dart` |
| **Light, Dark, or System** theme preferences | Only boolean Light/Dark toggle (`ThemeProvider._isDarkMode`); `ThemeMode.system` is not implemented. | `lib/core/theme/theme_provider.dart:5-24`, `lib/main.dart:56` |
| Request **Completion / Cancellation** & **Log Past Donations** flows | `completeRequest()`, `cancelRequest()`, and `addDonation()` exist in providers/service, but **no UI screen calls them**. | `requests_provider.dart:83-129`, `database_service.dart:391-419` |
| Instant notifications sent to matching donors | `firebase_messaging` has **0 imports**; `MockNotification` is unused; dashboard bell displays admin `Announcements`. | `create_request_screen.dart:110`, `dashboard_screen.dart:20-71,130-137` |
| Automatic fallback to Mock Mode if Firebase fails | `DatabaseService` and `AuthProvider` eagerly access `FirebaseFirestore.instance` / `FirebaseAuth.instance` in field initializers, throwing `[core/no-app]` if `Firebase.initializeApp()` failed. | `lib/main.dart:19-27`, `database_service.dart:25`, `auth_provider.dart:18` |

---

## 2. Architecture Review

### 2.1 Structure & Layering
```
lib/
├── main.dart                     # App bootstrap, MultiProvider, AuthWrapper
├── core/
│   ├── models/                   # 5 models coupled to cloud_firestore.Timestamp
│   ├── services/database_service.dart  # Monolithic dual-mode singleton (459 lines)
│   ├── theme/                    # AppTheme, ThemeProvider
│   ├── utils/                    # LocationHelper, MockDataService (365 lines)
│   └── widgets/                  # CustomButton, GlassmorphicContainer
└── features/
    ├── admin/presentation/screens/
    ├── auth/presentation/{providers,screens}/
    ├── dashboard/presentation/{providers,screens}/
    ├── directory/presentation/{providers,screens}/
    ├── donors/presentation/screens/
    ├── history/presentation/screens/
    ├── requests/presentation/{providers,screens}/
    └── settings/presentation/screens/
```

**Observations:**
1. **No Domain or Repository Abstraction:** Despite `features/*/presentation/` folder naming (suggesting Clean Architecture), there are no `domain/` or `data/` layers. Presentation providers and screens directly call the concrete `DatabaseService` singleton (`lib/core/services/database_service.dart`).
2. **Duplicate Data Models:** `lib/core/utils/mock_data_service.dart` defines parallel mutable classes (`MockUser`, `MockBloodRequest`, `MockHospital`, `MockDonation`, `MockAnnouncement`) duplicating the immutable models in `lib/core/models/*`. `DatabaseService` spends ~150 lines manually converting back and forth between them.
3. **Models Coupled to Firestore:** Four core models (`user_model.dart`, `blood_request_model.dart`, `donation_model.dart`, `announcement_model.dart`) import `package:cloud_firestore/cloud_firestore.dart` directly for `Timestamp` serialization instead of isolating Firestore DTOs in a data layer.
4. **Clean-Checkout Build Blocker:** `lib/main.dart:4` imports `firebase_options.dart`, which is excluded in `.gitignore:46`, preventing `flutter analyze`, `flutter test`, and `flutter run` from succeeding on a fresh clone without manual FlutterFire setup.
5. **Eager Firebase Singletons Defeat Offline Fallback:** `DatabaseService` (`database_service.dart:25`) initializes `final FirebaseFirestore _firestore = FirebaseFirestore.instance;` and `AuthProvider` (`auth_provider.dart:18`) initializes `final FirebaseAuth? _firebaseAuth = FirebaseAuth.instance;` at construction time — crashing immediately if `Firebase.initializeApp()` failed in `main.dart:19-27`.
6. **Significant Dead / Unwired Code:**
   - Unused methods: `AuthProvider.updateProfile()`, `RequestsProvider.completeRequest()`, `RequestsProvider.cancelRequest()`, `DirectoryProvider.addHospital()`, `DirectoryProvider.updateHospitalStock()`, `DatabaseService.addDonation()`.
   - Unused models/widgets: `MockNotification` (`mock_data_service.dart:136-150,347-362`), "View All" `TextButton` (`dashboard_screen.dart:337-342`), `GlassmorphicContainer.borderGradientColor1`/`borderGradientColor2` (`glassmorphic_container.dart:8-9`).
   - Unused dependencies: `firebase_messaging`, `uuid`, `cupertino_icons`.

---

## 3. State Management Review (`provider`)

The app registers 6 `ChangeNotifierProvider` instances in `MultiProvider` (`lib/main.dart:30-38`), but several architectural flaws undermine reactivity and lifecycle safety:

1. **Broken Mode Switching Across Providers:**
   - `AuthProvider`, `RequestsProvider`, `DirectoryProvider`, and `AnnouncementsProvider` each subscribe to `DatabaseService` streams **only once in their constructors**.
   - When a user toggles Mock Mode ↔ Live Firebase Mode via `DatabaseService.setUseMock()` (`login_screen.dart:348`, `settings_screen.dart:207`), none of these providers cancel their old subscription or resubscribe to the new backing source. Notably, switching from Mock to Firebase on `LoginScreen` leaves `AuthProvider` without an `authStateChanges()` listener, causing Firebase logins to hang in `AuthStatus.authenticating`.
2. **Broadcast `StreamController` Replay Bug (Infinite Spinner):**
   - `DatabaseService` uses non-replaying `StreamController<...>.broadcast()` instances (`database_service.dart:29-35`). `_refreshMockStreams()` emits once during `_loadMode()` at startup.
   - Any widget subscribing later — notably `DonorSearchScreen`'s `StreamBuilder(stream: _dbService.getDonorsStream())` (`donor_search_screen.dart:172-177`) — misses the initial event and stays stuck on `CircularProgressIndicator` until an unrelated write triggers `_refreshMockStreams()`.
3. **Hybrid Singleton + Provider Access:**
   - `DatabaseService` is registered in `MultiProvider` (`main.dart:33`), yet `DonorSearchScreen`, `DonationHistoryScreen`, `AdminPanelScreen`, `SettingsScreen`, and all feature providers bypass `Provider.of<DatabaseService>(context)` and call `DatabaseService()` directly. This makes dependency injection and unit testing difficult.
4. **Unmanaged Stream Lifecycles:**
   - `DatabaseService` never overrides `dispose()` to close its four `StreamController`s.
   - `AuthProvider` never stores or cancels its `_firebaseAuth?.authStateChanges().listen(...)` `StreamSubscription` (`auth_provider.dart:42`).
5. **Coarse-Grained Rebuilds:**
   - Every screen uses `Provider.of<T>(context)` at the top of `build()` rather than `context.select` or scoped `Consumer` widgets, causing entire scaffolds to rebuild on unrelated provider notifications.

---

## 4. Matching, Location & Notification Logic (As Implemented)

### 4.1 Location Resolution & Distance (`lib/core/utils/location_helper.dart`)
- **Static Lookup Table:** Maps 12 Jordanian cities and 3 Amman/Zarqa hospital keywords to hardcoded `[lat, lng]` pairs (`location_helper.dart:24-45`), with Amman `[31.9539, 35.9106]` as default fallback.
- **Substring Matching Defect (`location_helper.dart:54`):**
  ```dart
  if (cleanQuery.contains(entry.key) || entry.key.contains(cleanQuery))
  ```
  Because `entry.key.contains(cleanQuery)` is checked against keys in insertion order, empty strings or single characters (e.g., `"a"`, `"m"`, `"n"`) immediately match `'amman'`, `"z"` matches `'zarqa'`, and `" "` matches `'jordan university hospital'`.
- **Silent Coordinate Fallback on Forms:** On `RegisterScreen` (`register_screen.dart:31-32,79-94`) and `CreateRequestScreen` (`create_request_screen.dart:27-28,76-94`), coordinates are **only** resolved if the user taps the "Pin/Resolve GPS" button. Submitting after typing `"Aqaba"` or `"Irbid"` without tapping the button silently stores Amman coordinates `(31.9539, 35.9106)`.
- **Haversine Formula (`location_helper.dart:5-17`):** Standard spherical distance calculation (`R = 6371 km`), though `sqrt(1 - a)` does not clamp `a` to `[0.0, 1.0]`, which can theoretically yield `NaN` from floating-point rounding on antipodal coordinates.

### 4.2 Donor Matching (`lib/features/donors/presentation/screens/donor_search_screen.dart`)
- **Filtering Pipeline (`lines 184-218`):**
  1. Excludes `donor.uid == currentUser.uid`.
  2. Requires `donor.isAvailable == true`.
  3. Exact blood group match (`donor.bloodGroup == _selectedBloodGroup`) unless `'All'` is selected.
  4. Case-insensitive substring match on `donor.name` or `donor.city`.
  5. Distance `<= _searchDistance` (slider `5..100 km`, default `25 km`).
  6. Sorts ascending by Haversine distance.
- **Logic & Clinical Gaps:**
  - **Ignores Donor Eligibility:** Never checks `donor.isEligible` (`medicalEligible` or 90-day cooldown). In Mock Mode, `user_1` (last donated 45 days ago) is returned as an active match.
  - **No ABO/Rh Compatibility Matrix:** Searching for `AB+` only returns `AB+` donors instead of compatible blood types (e.g., `O-`, `O+`, `A-`, `A+`, `B-`, `B+`, `AB-`, `AB+`).
  - **SMS Template Interpolation Bug (`donor_search_screen.dart:301`):**
    `'Hello ${donor.name}, this is $currentUser.name from RedSaver network...'` lacks curly braces around `${currentUser.name}`, outputting `"Instance of 'UserModel'.name"` into the SMS composer.

### 4.3 Emergency Request Acceptance & Eligibility (`dashboard_screen.dart`, `requests_provider.dart`, `donation_history_screen.dart`, `user_model.dart`)
- **Acceptance Logic (`dashboard_screen.dart:410-425`, `requests_provider.dart:59-81`):**
  - Only prevents accepting one's own request (`req.requesterUid == user.uid`).
  - Does **not** verify `user.isEligible`, blood type compatibility, or that `req.status == 'active'` atomically (vulnerable to double-acceptance race conditions in Firestore).
  - Unawaited call (`requestProvider.acceptRequest(...)`) displays a green `"Accepted!"` SnackBar immediately even if the Firestore write throws an error.
  - No UI exists to view accepted requests, coordinate arrival, mark a request `completed`, or log the resulting donation (`DatabaseService.addDonation` is never called).
- **Eligibility Edge Case (`user_model.dart:38-52`, `donation_history_screen.dart:23-25,89-101`):**
  - If `user.medicalEligible == false` and `lastDonationDate == null`, `isEligible` is `false`, `upcomingEligibilityDate` returns `DateTime.now()`, and `daysUntilEligible` returns `0`. `DonationHistoryScreen` then computes `progress = (90 - 0) / 90.0 = 1.0` and displays `"Eligible in 0 days — Minimum 90 days required between donations"` instead of a medical ineligibility notice.

### 4.4 Notifications Logic
- **Not Implemented:** Despite `firebase_messaging: ^16.4.1` in `pubspec.yaml`, a `MockNotification` class in `MockDataService`, notification preference switches in `SettingsScreen`, and a confirmation dialog in `CreateRequestScreen:110` stating matching donors will receive an instant notification, **no push notification registration, FCM token storage, topic subscription, local notification display, or backend dispatch exists**.
- The Dashboard bell icon (`dashboard_screen.dart:130-137`) displays `AnnouncementsProvider.announcements` (global admin broadcasts) with the badge showing total count (no read/unread tracking).

---

## 5. Code Quality & Concrete Defects

| Category | Defect | Location |
| :--- | :--- | :--- |
| **Runtime Crash** | `user.name.substring(0, 1).toUpperCase()` throws `RangeError` if `user.name` is empty. | `dashboard_screen.dart:152`, `settings_screen.dart:108` |
| **User-Facing Bug** | `$currentUser.name` renders `"Instance of 'UserModel'.name"` in outgoing SMS body. | `donor_search_screen.dart:301` |
| **Incorrect Admin Metrics** | `'Verified Hosp.'` is hardcoded to `'2'`, and Admin pie slice is hardcoded to `1.0` regardless of actual data; `PieChart` with zero counts can render malformed slices. | `admin_panel_screen.dart:174,222` |
| **Broken Admin Delete** | `_dbService.deleteUser(u.uid)` is unawaited, shows success SnackBar unconditionally, lacks confirmation dialog, and allows an admin to delete themselves. | `admin_panel_screen.dart:335-344` |
| **Async Gap `BuildContext`** | `Navigator.pop(context)` / `ScaffoldMessenger.of(context)` called after `await` without `context.mounted` checks. | `login_screen.dart:69-70`, `admin_panel_screen.dart:388`, `settings_screen.dart:220` |
| **Resource Leaks** | `_mapController` in `DirectoryScreen` and `emailController` in `LoginScreen._showForgotPasswordDialog()` are never disposed. | `directory_screen.dart:22,34-37`, `login_screen.dart:31` |
| **Missing Error Handling** | All `StreamBuilder` / `FutureBuilder` widgets ignore `snapshot.hasError`; Firestore mutations in `RequestsProvider`, `DirectoryProvider`, `AnnouncementsProvider`, `CreateRequestScreen`, and `AdminPanelScreen` lack `try/catch`. | `donor_search_screen.dart:174`, `donation_history_screen.dart:120,166`, `admin_panel_screen.dart:126,301` |
| **Unused Parameters** | `GlassmorphicContainer` accepts `borderGradientColor1` and `borderGradientColor2` but ignores them in `build()`. | `glassmorphic_container.dart:8-9,55-58` |
| **Deprecated APIs** | 94 analyzer infos across `lib/` (`Color.withOpacity`, `Switch.activeColor`, `DropdownButtonFormField.value`, `ColorScheme.fromSeed.background`, plus Flutter 3.47+ `material.dart` notice). | Across `lib/` (see `flutter analyze` summary) |

---

## 6. Performance Review

1. **Firestore Stream & Future Thrashing Inside `build()`:**
   - `DonorSearchScreen` calls `_dbService.getDonorsStream()` inside `build()` (`donor_search_screen.dart:173`). Every keystroke in the search bar, blood-group chip tap, or distance slider drag triggers `setState()`, which tears down and recreates a **brand-new Firestore `.snapshots()` subscription** (multiplying reads and billing).
   - `DonationHistoryScreen` calls `dbService.getDonationHistory(user.uid)` **twice** in `build()` (`donation_history_screen.dart:119,165`) — once for badges and once for the list — creating duplicate Firestore listeners on every rebuild.
   - `AdminPanelScreen` calls `_dbService.getAllUsers()` inside `build()` in both `_buildStatsTab` (`line 125`) and `_buildUsersTab` (`line 300`), re-fetching the entire `users` collection on every rebuild or tab switch.
2. **Unbounded Full-Collection Queries:**
   - `getDonorsStream()`, `getRequestsStream()`, `getHospitalsStream()`, `getAnnouncementsStream()`, and `getAllUsers()` have no `.limit()`, pagination, or server-side geohash/blood-group filtering (`database_service.dart:206-436`). This will degrade latency, memory, and Firestore read costs linearly with user growth.
3. **Triple Haversine Computation Per Donor:**
   - `DonorSearchScreen` computes `LocationHelper.calculateDistance()` three separate times per donor per frame: once in `.where()` (`line 204`), again in `.sort()` (`lines 215-216`, $O(n \log n)$ calls), and a third time in `itemBuilder` (`line 229`).
4. **GPU Overdraw from Multiple `BackdropFilter` Widgets:**
   - `GlassmorphicContainer` applies `ImageFilter.blur(sigmaX: 15, sigmaY: 15)` (`glassmorphic_container.dart:50`). `DashboardScreen` renders 5 blurred containers simultaneously (status card + 4 quick-action grid tiles) inside a `SingleChildScrollView`, which can drop frames on mid-/low-range Android devices.
5. **Non-Virtualized Nested Lists:**
   - `DashboardScreen` (`lines 285,355`), `DonationHistoryScreen` (`lines 123,181`), and `AdminPanelScreen` (`line 146`) nest `shrinkWrap: true` `GridView`/`ListView` widgets inside `SingleChildScrollView`, forcing eager layout of all children instead of using `CustomScrollView` + `SliverList`/`SliverGrid`.

---

## 7. Accessibility (a11y) Review

1. **Missing Semantic Labels & Tooltips:**
   - Zero `Semantics` widgets exist in `lib/`.
   - All `IconButton`s lack `tooltip` / `semanticLabel`: notification bell (`dashboard_screen.dart:130`), password visibility toggle (`login_screen.dart:239`), call & SMS actions (`donor_search_screen.dart:293,297`), bookmark & close map card buttons (`directory_screen.dart:164,408,433,442`), and admin delete buttons (`admin_panel_screen.dart:332,384`). Screen readers (TalkBack / VoiceOver) cannot announce their purpose.
2. **Non-Semantic `GestureDetector` Controls:**
   - `"Register Now"` (`login_screen.dart:295`), profile avatar (`dashboard_screen.dart:139`), `"Access Admin Control Panel"` (`dashboard_screen.dart:253`), and map hospital markers (`directory_screen.dart:315`) use raw `GestureDetector` without `Semantics(button: true)`, keyboard focusability, ink feedback, or guaranteed 48×48dp minimum touch targets.
3. **Text Scaling & Overflow Fragility:**
   - Fixed heights and tight aspect ratios — e.g., `SizedBox(height: 40)` for blood-group chips (`donor_search_screen.dart:115`), `SizedBox(height: 30)` for blood stock chips (`directory_screen.dart:475`), `GlassmorphicContainer(height: 250)` (`admin_panel_screen.dart:189`), and `GridView.count` with `childAspectRatio: 1.5 / 1.6 / 0.85` — risk clipping or `RenderFlex` overflow when users enable large OS accessibility font scales.
4. **Color-Only Status Encoding:**
   - Hospital verification icons (`green` vs `orange`), announcement urgency icons (`red`/`orange`/`grey`), and locked/unlocked badges rely primarily on color without explicit text/semantic status descriptions.
5. **Color Contrast (`Needs Verification`):**
   - Several combinations — `Colors.grey` subtitles on tinted glassmorphic cards, `Colors.white60`/`Colors.white70` on dark backgrounds, and `Colors.orange` on light cards — appear close to or below WCAG 2.1 AA 4.5:1 contrast ratios and require runtime contrast auditing.
6. **Localization & RTL Support:**
   - The app targets Jordan (Amman, Zarqa, Irbid, Aqaba, etc.) but has no `flutter_localizations`, `intl` message catalogs, or Arabic RTL layout support (`Directionality` / mirrored icons).

---

## 8. Test & CI Gaps

| Area | Current State | Gap |
| :--- | :--- | :--- |
| **Unit Tests** | **0** | No tests for `UserModel` eligibility/cooldown edge cases, `LocationHelper` Haversine & coordinate lookup, `AuthProvider`, `RequestsProvider`, `DirectoryProvider`, `AnnouncementsProvider`, or `DatabaseService`. |
| **Widget Tests** | **1 broken template** (`test/widget_test.dart`) | Default Flutter counter test; fails to compile and does not reflect `MyApp` / `MultiProvider`. |
| **Integration Tests** | **0** | No end-to-end tests covering auth, registration, donor search, request creation/acceptance, or settings persistence. |
| **Firestore Security Rules Tests** | **0** | No `firestore.rules` or emulator-based `@firebase/rules-unit-testing` suite. |
| **CI/CD Automation** | **None** (no `.github/workflows/`) | No automated PR checks for `flutter analyze`, `flutter test`, dependency audits, or secret scanning. |

---

## 9. Prioritized Remediation Roadmap

### P0 — Release Blockers (Security, Privacy & Buildability)
1. **Unblock Clean Builds & Lazy-Init Firebase:** Guard `DefaultFirebaseOptions` initialization or provide a clean setup/config strategy; make `FirebaseAuth.instance` and `FirebaseFirestore.instance` lazy getters so Mock Mode genuinely works without Firebase initialization.
2. **Author & Deploy Firestore Security Rules + Custom Claims RBAC:** Add `firestore.rules` and `firestore.indexes.json` to the repo; remove client-side `role` writes; enforce admin claims server-side; fix `updateAvailability()` role overwrite bug.
3. **Gate Demo/Mock Mode:** Restrict Mock Mode to debug/dev builds (`kDebugMode` / flavor) and default production builds to Firebase Auth.
4. **Fix Privacy Controls & Account Deletion:** Either wire `_hideContact`/`_hideLocation` to a minimized Firestore donor projection + server-enforced rules or remove misleading toggles; fix deletion order (delete Firestore data & linked records + Firebase Auth user + clear local cache before signing out).
5. **Harden Android Release Config:** Configure real release signing, unique `applicationId`, R8 minification, `android:allowBackup="false"`, and `tel`/`sms` `<queries>` (+ iOS `LSApplicationQueriesSchemes`).

### P1 — Stability, Clinical Safety & Core Bugs
1. **Fix Stream & Provider Architecture:** Cache streams in `State.initState` or expose them from providers (never instantiate streams/futures inside `build()`); replace broadcast `StreamController`s with replaying streams (or initial emit on subscribe); resubscribe providers when switching DB mode; dispose all controllers/subscriptions.
2. **Fix High-Impact Bugs:** Fix `$currentUser.name` SMS interpolation bug, guard empty `user.name` before `.substring(0, 1)`, fix `LocationHelper.getCoordinates` reverse-substring bug and auto-resolve coordinates on form submit, fix `DonationHistoryScreen` ineligible-with-0-days display, and replace hardcoded admin counts/pie values with real data.
3. **Enforce Medical Safety Rules:** Filter by `donor.isEligible` in `DonorSearchScreen` and `acceptRequest`, implement ABO/Rh compatibility matching, and use a Firestore transaction for atomic request acceptance.
4. **Sanitize External URIs & Inputs:** Validate phone numbers/emails/lengths and construct `tel:`/`sms:` URIs with `Uri(scheme: ..., path: ...)`.

### P2 — Feature Completeness, Testing & Scale
1. **Complete Unwired Workflows:** Wire request lifecycle UI (`accepted` → `completed` / `cancelled`), donation logging (`addDonation`), profile editing (`updateProfile`), and hospital management.
2. **Implement Real Notifications (or Remove Unused `firebase_messaging`):** Either build server-side FCM dispatch via Cloud Functions on new emergency requests or remove `firebase_messaging` and update UI copy honestly.
3. **Add Pagination & Geo-Queries:** Replace unbounded collection streams with geohash bounding-box queries and paginated limits.
4. **Build Test Suite & CI:** Replace `test/widget_test.dart`; add unit tests for models/helpers/providers, widget tests for key screens, Firestore rules emulator tests, and a GitHub Actions workflow running `flutter analyze` and `flutter test`.

### P3 — Accessibility, Localization & Maintainability
1. **Accessibility Overhaul:** Add `tooltip`/`Semantics` to all icon buttons and custom tap targets, convert `GestureDetector` links/cards to accessible buttons, support dynamic text scaling, verify WCAG AA contrast, and replace nested `shrinkWrap` lists with `CustomScrollView`/Slivers.
2. **Migrate Deprecated Flutter APIs:** Replace `withOpacity` → `withValues`, `activeColor` → `activeThumbColor`, `DropdownButtonFormField.value` → `initialValue`, `ColorScheme.background` → `surface`, and fix all `use_build_context_synchronously` infos.
3. **Refactor Data Layer:** Eliminate duplicate `Mock*` classes by sharing core domain models behind a `DatabaseRepository` interface; decouple Firestore `Timestamp` serialization into DTOs; add OSM attribution and Arabic/RTL localization.
