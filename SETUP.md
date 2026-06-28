# Setup Guide

## 🗺️ Setup Flow Map

```mermaid
flowchart TD
    A([Start]) --> B{First time\non this machine?}
    B -- Yes --> C[1. Prerequisites]
    B -- No --> R[Returning Developer]

    C --> D[2. Clone Repo]
    D --> E[3. Firebase Connection\nCLI · FlutterFire · SHA-1]
    E --> F[4. Android App Installation\nFirst-Time]
    F --> G[5. Run the App]

    R --> P[Pull Latest Changes]
    P --> Q[4. Android App Installation\nExisting User]
    Q --> G

    G --> H([Done ✅])

    style A fill:#4CAF50,color:#fff
    style H fill:#4CAF50,color:#fff
    style R fill:#2196F3,color:#fff
```

---

## 🆕 First-Time Setup

### 1. Prerequisites
- **Flutter SDK** — `flutter --version` should respond without error.
- **Git** — installed and configured.
- **Java 17+** — required for Android builds.
- **Google Account** — for Firebase login.

### 2. Clone the Repository
```bash
git clone https://github.com/poojadevi-r/transaction_tracker.git
cd transaction_tracker
```

### 3. Firebase Connection
This app requires a live Firebase project. Complete all three sub-steps.

#### A. Install Firebase CLI
```bash
curl -sL https://firebase.tools | bash
firebase login
```

#### B. Configure FlutterFire
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
Select the Firebase project **`transaction-tracker-pooja`** (or select/create your new Firebase project ID). This generates `lib/firebase_options.dart`.

#### C. Android SHA-1 (Required for Google Sign-In)
1. Run: `cd android && ./gradlew signingReport`
2. Copy the `SHA1` from the debug key output.
3. Open **Firebase Console** → **Project Settings** → **General**.
4. Scroll to your Android app → **Add fingerprint** → paste and save.

---

## 🔄 Existing Setup (Returning Developer)

### Pull Latest Changes
```bash
git pull origin main
flutter pub get
```
Then proceed directly to **[Android App Installation → Existing User](#existing-user)** below.

---

## 📱 Android App Installation

### First-Time

1. Fetch all Flutter dependencies:
   ```bash
   flutter pub get
   ```
2. Verify the build environment:
   ```bash
   flutter doctor
   ```
3. Build a debug APK to confirm the setup is working:
   ```bash
   flutter build apk --debug
   ```
4. To generate a **release** APK for distribution:
   ```bash
   flutter build apk --release --obfuscate --split-debug-info=v1 --no-tree-shake-icons
   ```
   > `--no-tree-shake-icons` is required because the app uses dynamic Material icons for labels.

### Existing User

1. Refresh dependencies:
   ```bash
   flutter pub get
   ```
2. Build a fresh release APK:
   ```bash
   flutter build apk --release --obfuscate --split-debug-info=v1 --no-tree-shake-icons
   ```
   The output APK is at:
   `build/app/outputs/flutter-apk/app-release.apk`
3. Install the APK on your Android device:
   ```bash
   flutter install --release
   ```
---

## ▶️ Run the App

> Applies to both first-time and returning developers after completing the steps above.

**Web (Chrome)** — uses a fixed port for Google Sign-In compatibility:
```bash
flutter run -d chrome --web-port=62828
```

**Android** — connect a device via USB, then:
```bash
flutter run
```

---

## 🧹 Repo Maintenance

```bash
# Clean build cache
flutter clean && flutter pub get

# Run unit tests
flutter test

# Static analysis
flutter analyze
```

---

## 🔧 Troubleshooting

| Symptom | Fix |
|---|---|
| `Bad state: Future already completed` | Chrome hot-restart conflict with Google Sign-In — do a **full** app restart |
| `Java version mismatch` | Ensure Java 17+ is active (`java -version`) |
| `firebase_options.dart` missing | Re-run `flutterfire configure` (Section 3B) |
| Google Sign-In fails on Android | SHA-1 fingerprint not added to Firebase Console (Section 3C) |
