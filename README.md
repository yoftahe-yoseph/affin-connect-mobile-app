# Affin Connect — Flutter Mobile App (Android & iOS)

Native **Flutter (Dart 3.4+ / Flutter >= 3.27)** mobile marketplace app for **Customers & Verified Sellers** in Hawassa, Sidama Region, Ethiopia.

> **Strict Separation of Concerns:** All platform administration, merchant KYC approval, shop verification/suspension, order dispute resolution, chat mediation, RBAC, and global mobile policy controls live exclusively in the **Web Admin Control System** at the repository root (`/`). There are **no admin screens or admin registration flows** inside `/mobile`.

## Shared Architecture

| Layer | Shared Backend / Project |
|---|---|
| REST API | Existing Express / Vercel backend (`API_BASE_URL`, default `https://affin-connect.vercel.app`) |
| Database | Shared Cloud Firestore (`ai-studio-bcec819d-4eea-4847-b776-a2071d5399a2`) |
| Live Policy Sync | Streams `marketplace_config/global` from the Web Admin Control System (maintenance banner, checkout pause, delivery fee, free delivery threshold, strict shop verification) |
| Real-time Chat | Shared Firestore `trade_chats` collection with self-chat blocking and one-tap escalation to Web Admin mediation |
| Package / Bundle ID | Android `com.affinconnect.app` · iOS `com.affinconnect.app` |

---

## Prerequisites

1. Install **Flutter SDK >= 3.27** (`flutter doctor`)
2. Install **VS Code** with the **Flutter** and **Dart** extensions
3. Android Studio (for Android Emulator / APK / AAB) and/or Xcode (on macOS for iOS Simulator / IPA)

---

## 1. Configure Environment Variables

Never commit real secrets. Create your local `mobile/env.json` from the example template:

```bash
cd mobile
cp env.example.json env.json
```

Fill in your Firebase Web/Mobile app values in `mobile/env.json`:

```json
{
  "API_BASE_URL": "https://affin-connect.vercel.app",
  "FIREBASE_API_KEY": "your-firebase-api-key",
  "FIREBASE_AUTH_DOMAIN": "arctic-nebula-xwpgt.firebaseapp.com",
  "FIREBASE_PROJECT_ID": "arctic-nebula-xwpgt",
  "FIREBASE_STORAGE_BUCKET": "arctic-nebula-xwpgt.firebasestorage.app",
  "FIREBASE_MESSAGING_SENDER_ID": "926825781012",
  "FIREBASE_ANDROID_APP_ID": "your-android-app-id",
  "FIREBASE_IOS_APP_ID": "your-ios-app-id",
  "FIREBASE_WEB_APP_ID": "your-web-app-id",
  "FIREBASE_DATABASE_ID": "ai-studio-bcec819d-4eea-4847-b776-a2071d5399a2"
}
```

> `mobile/env.json` is ignored by `.gitignore`.

---

## 2. Install Dependencies & Run in VS Code

```bash
cd mobile
flutter pub get
flutter run --dart-define-from-file=env.json
```

Or run directly from **VS Code**:
1. Open the `/mobile` folder (or add `--dart-define-from-file=env.json` to `.vscode/launch.json` args).
2. Select an Android Emulator, iOS Simulator, or connected phone in the bottom-right status bar.
3. Press **F5** to launch with hot reload.

---

## 3. Run Static Analysis & Unit Tests

```bash
cd mobile
flutter analyze
flutter test
```

---

## 4. Build Release Binaries

### Android APK (Direct Install / Testing)
```bash
flutter build apk --release --dart-define-from-file=env.json
```

### Android App Bundle (Google Play Store)
```bash
flutter build appbundle --release --dart-define-from-file=env.json
```

### iOS Archive (App Store / TestFlight — macOS only)
```bash
flutter build ipa --release --dart-define-from-file=env.json
```

---

## Key Features Included

- **Home Screen**: Live Web Admin maintenance banner, Hawassa neighborhood selector + native GPS detection (`geolocator`), Dark Teal & Editorial Light theme toggle, 4 languages (`English`, `አማርኛ`, `Afaan Oromo`, `Sidamu Afoo`), Sidama Coffee Traders Hub, featured verified shops, and popular products.
- **Discover Shops**: Search by shop name, category, product types, or Hawassa neighborhood; category & Open Now filters; GPS Nearest & Rating sort; pagination; View Shop & Connect with Owner modal.
- **Shop Details**: Cover & logo branding, verified badge, product types, direct inquiry fallback message when no individual products are listed, native **Call Shop** (`url_launcher` `tel:+251...`), **Chat with Owner**, **Share Shop** (`share_plus`), and Google Maps Directions.
- **Buyer–Seller Chat & Inbox**: Real-time Firestore `trade_chats` messaging, atomic first-message creation matching `firestore.rules`, self-chat protection, and **Request Admin Help** escalation straight into the Web Admin Control System.
- **Seller Portal & Shop Profile Form**: Verified sellers can create, edit, preview, activate, temporarily close, or deactivate shop profiles **without uploading individual product listings**, upload logos/covers (`image_picker`), capture GPS pins, and choose between registered or business phone numbers.
