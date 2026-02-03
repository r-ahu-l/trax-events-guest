# Firebase Configuration Setup

This project requires Firebase configuration files that are NOT included in version control for security reasons.

## Required Files

### 1. Firebase Options (Dart)
**File:** `lib/firebase_options.dart`

Run the FlutterFire CLI to generate this file:
```bash
flutterfire configure
```

Or copy from `lib/firebase_options.dart.example` and replace with your actual Firebase credentials.

### 2. Google Services (Android)
**File:** `android/app/google-services.json`

1. Download from Firebase Console: Project Settings → Your Apps → Android app
2. Place in `android/app/` directory
3. Or copy from `android/app/google-services.json.example` and replace with actual values

### 3. Google Services (iOS)
**File:** `ios/Runner/GoogleService-Info.plist`

1. Download from Firebase Console: Project Settings → Your Apps → iOS app
2. Place in `ios/Runner/` directory

## Important Security Notes

⚠️ **NEVER commit these files to version control!**

These files contain sensitive API keys and should remain in `.gitignore`:
- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `.env` files
- Any files with `.key`, `.pem`, `.p12`, `.jks`, `.keystore` extensions

## First Time Setup

1. Clone the repository
2. Run `flutterfire configure` to generate Firebase config files
3. Or manually create the files from `.example` templates
4. Run `flutter pub get`
5. Build and run the app

## Regenerating Firebase Configuration

If you need to regenerate the Firebase configuration:

```bash
# Install FlutterFire CLI if not already installed
dart pub global activate flutterfire_cli

# Configure Firebase for your project
flutterfire configure
```

This will create/update:
- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
