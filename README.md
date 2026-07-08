# Smart Blood Emergency Donor Network

An elegant, high-performance Flutter application designed to connect blood donors, hospitals, and recipients in real-time. Featuring a dual-mode database engine and a permission-free local GPS coordinator.

---

## 🌟 Key Features

### 1. Unified Dashboard
- **Eligibility Tracker:** Monitors past donation logs and dynamically calculates the 90-day cooldown period. Displays exact days remaining or displays an eligible status badge.
- **Urgent Requests Feed:** Instant alerts showing the most critical emergency blood requests nearby.
- **Platform Analytics:** Real-time summary cards displaying active requests, registered donors, and units required.

### 2. Donor Search & Radial Filters
- **Radial Distance Search:** Filter active donors within a radius of 5km to 100km using the Haversine formula.
- **Direct Communication:** Instantly contact prospective matching donors via Call or SMS.

### 3. Emergency Requests Hub
- **Create Request:** Submit coordinates, units needed, blood type, hospital details, and emergency notes.
- **Acceptance Flow:** Match with a donor, mark a request as accepted/completed, and track progress.

### 4. Interactive Directory & Maps
- **Hospital Markers:** Custom marker overlay of partner and verified medical centers on OpenStreetMap.
- **Donation Drives:** Lists upcoming local blood donation drives and coordinate locations.

### 5. Donation History Tracker
- Log past blood donations and monitor lifetime contribution metrics (e.g., total units donated, lives saved estimation).

### 6. Admin Panel
- Secure workspace to monitor overall system statistics, coordinate demands, and view system logs.

### 7. Core Architecture Settings
- Light, Dark, or System theme preferences.
- Offline Sandbox Mode toggle.

---

## 🛠️ Tech Stack & Dependencies

- **Framework:** Flutter & Dart
- **State Management:** `provider` (MultiProvider architectural flow)
- **Mapping:** `flutter_map` (Leaflet equivalent for Flutter) & `latlong2` (routing/coordinates math)
- **Local Persistence:** `shared_preferences`
- **Charts:** `fl_chart` for dashboard statistics
- **Fonts & Styling:** Outfit/Inter typography, premium glassmorphism widgets, custom red gradient theme.

---

## ⚙️ Advanced Design & Mechanics

### 1. Dual-Mode Database (Firebase / Offline Sandbox)
To support seamless development, testing, and offline presentation, the application implements a dual-mode database service (`DatabaseService`).
- **Firebase Mode:** Connects to live Firebase Authentication and Cloud Firestore.
- **Mock Sandbox Mode:** Uses a local mock database (`MockDataService`) to emulate all user, donor, request, and notification operations inside runtime memory.
- **Switching Modes:** If Firebase fails to initialize (e.g., missing configurations or network issues), the app automatically falls back to Mock Mode. Users can also manually toggle this in **Settings > Offline Sandbox Mode**.

### 2. GPS Permission-Free Coordinates
To ensure user privacy and remove the need to prompt the operating system for hardware location permissions:
- The app does not request or require OS location permissions (`geolocator` is completely removed).
- When a user signs up or posts an emergency request, they enter their City or Hospital Name.
- The coordinates are resolved instantly on the client side using a static mapping dictionary of Jordanian cities (Amman, Zarqa, Irbid, Aqaba, Salt, etc.) and partner hospitals.

---

## 📂 Folder Structure

```
lib/
├── core/
│   ├── models/        # Data models (UserModel, BloodRequestModel, HospitalModel, etc.)
│   ├── services/      # Unified Database Service (handles Firebase vs Mock Database)
│   ├── theme/         # Custom color palettes, dark modes, and Typography
│   ├── utils/         # Math helpers (Location Math, Mock Data Service)
│   └── widgets/       # Shared UI components (Buttons, Glassmorphic Containers)
├── features/
│   ├── admin/         # Administrative dashboards & metrics
│   ├── auth/          # Login, Sign Up, and session state management
│   ├── dashboard/     # Home view, analytics widgets, eligibility cards
│   ├── directory/     # OpenStreetMap visualizer, Hospitals list, donation drives
│   ├── donors/        # Search panels, radial sliders, call/SMS dialogs
│   ├── history/       # Lifetime donation tracker
│   ├── requests/      # Creating, matching, and closing emergency requests
│   └── settings/      # Customization controls (Themes, Offline Mode)
└── main.dart          # App startup and Provider registrations
```

---

## 🚀 Getting Started

### Prerequisites
Make sure you have [Flutter SDK](https://docs.flutter.dev/get-started/install) installed on your machine.

### Installation
1. Clone the repository and navigate to the project directory.
2. Fetch package dependencies:
   ```bash
   flutter pub get
   ```
3. Run the application:
   ```bash
   flutter run
   ```

### Switch Database Modes
By default, the application runs in **Mock Sandbox Mode** for immediate testing. To connect to your own Firebase project:
1. Initialize Firebase inside your project using the FlutterFire CLI.
2. Toggle the **Offline Sandbox Mode** option in the application settings page to connect to Firestore.
