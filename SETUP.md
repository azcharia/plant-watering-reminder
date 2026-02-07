# Setup Guide

Complete step-by-step guide to set up Plant Watering Reminder for development and deployment.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Development Setup](#development-setup)
3. [Supabase Configuration](#supabase-configuration)
4. [Gemini AI Setup](#gemini-ai-setup)
5. [Deep Link Configuration](#deep-link-configuration)
6. [Running the App](#running-the-app)
7. [Building for Release](#building-for-release)
8. [Troubleshooting](#troubleshooting)

## Prerequisites

### System Requirements
- macOS 10.15+, Windows 10+, or Linux (Ubuntu 18.04+)
- 4GB RAM minimum (8GB recommended)
- 5GB free disk space

### Software Requirements
- Flutter 3.7.2 or higher
- Dart 3.7.2 or higher
- Git
- Android Studio / Xcode (for mobile development)
- VS Code or IntelliJ IDEA (recommended)

### Accounts Required
- GitHub account (for version control)
- Supabase account (free tier available)
- Google account (for Gemini API)

## Development Setup

### 1. Install Flutter

#### macOS
```bash
# Using Homebrew
brew install flutter

# Or download from flutter.dev
# Then add to PATH
export PATH="$PATH:~/flutter/bin"
```

#### Windows
```bash
# Download from https://flutter.dev/docs/get-started/install/windows
# Extract to C:\src\flutter
# Add to PATH: C:\src\flutter\bin
```

#### Linux
```bash
# Download from https://flutter.dev/docs/get-started/install/linux
# Extract to ~/flutter
export PATH="$PATH:~/flutter/bin"
```

### 2. Verify Installation

```bash
flutter --version
dart --version
flutter doctor
```

### 3. Clone Repository

```bash
git clone https://github.com/azcharia/plant-watering-reminder.git
cd plant-watering-reminder
```

### 4. Install Dependencies

```bash
flutter pub get
```

### 5. Create Environment File

```bash
cp .env.example .env
```

Edit `.env` with your credentials (see sections below).

## Supabase Configuration

### 1. Create Supabase Project

1. Go to [supabase.com](https://supabase.com)
2. Click "New Project"
3. Fill in project details:
   - Name: `plant-watering-reminder`
   - Database Password: (generate strong password)
   - Region: (choose closest to you)
4. Click "Create new project"
5. Wait for project to initialize (2-3 minutes)

### 2. Get Credentials

1. Go to Project Settings → API
2. Copy:
   - **Project URL** → `SUPABASE_URL`
   - **Anon Key** → `SUPABASE_ANON_KEY`
3. Paste into `.env` file

### 3. Set Up Authentication

1. Go to Authentication → Providers
2. Enable "Email" provider
3. Configure email settings:
   - Go to Email Templates
   - Update password reset URL to: `myapp://reset-password`

### 4. Create Database Tables

Run migrations:

```bash
# Option 1: Using Supabase CLI
supabase db push

# Option 2: Manual SQL
# Copy SQL from supabase/migrations/ and run in SQL Editor
```

Or manually create tables:

```sql
-- Plants table
CREATE TABLE plants (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  last_watered TIMESTAMP NOT NULL,
  created_at TIMESTAMP NOT NULL,
  local_image_path TEXT,
  notes TEXT,
  watering_interval INTEGER,
  user_id TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES auth.users(id)
);

-- Care events table
CREATE TABLE care_events (
  id TEXT PRIMARY KEY,
  plant_id TEXT NOT NULL,
  type TEXT NOT NULL,
  timestamp TIMESTAMP NOT NULL,
  note TEXT,
  user_id TEXT NOT NULL,
  FOREIGN KEY (plant_id) REFERENCES plants(id),
  FOREIGN KEY (user_id) REFERENCES auth.users(id)
);

-- Profiles table
CREATE TABLE profiles (
  id TEXT PRIMARY KEY,
  username TEXT,
  created_at TIMESTAMP,
  profile_image_url TEXT,
  FOREIGN KEY (id) REFERENCES auth.users(id)
);
```

### 5. Enable Row-Level Security (RLS)

```sql
-- Enable RLS on all tables
ALTER TABLE plants ENABLE ROW LEVEL SECURITY;
ALTER TABLE care_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Create policies for plants
CREATE POLICY "Users can view their own plants"
  ON plants FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own plants"
  ON plants FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own plants"
  ON plants FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own plants"
  ON plants FOR DELETE
  USING (auth.uid() = user_id);

-- Similar policies for care_events and profiles
```

## Gemini AI Setup

### 1. Get API Key

1. Go to [Google AI Studio](https://aistudio.google.com)
2. Click "Get API Key"
3. Create new API key
4. Copy the key

### 2. Add to Environment

Add to `.env`:
```env
GEMINI_API_KEY=your_api_key_here
```

### 3. Enable API

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Create new project
3. Enable "Generative Language API"
4. Create API key with restrictions

## Deep Link Configuration

### Android Setup

Edit `android/app/src/main/AndroidManifest.xml`:

```xml
<activity
    android:name=".MainActivity"
    android:exported="true"
    android:launchMode="singleTop"
    android:theme="@style/LaunchTheme"
    android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
    android:hardwareAccelerated="true"
    android:windowSoftInputMode="adjustResize">
    
    <!-- Deep link intent filter -->
    <intent-filter>
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data
            android:scheme="myapp"
            android:host="reset-password" />
    </intent-filter>
    
    <!-- Other intent filters -->
    <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.LAUNCHER" />
    </intent-filter>
</activity>
```

### iOS Setup

Edit `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>myapp</string>
        </array>
        <key>CFBundleURLName</key>
        <string>reset-password</string>
    </dict>
</array>
```

## Running the App

### Development Mode

```bash
# Run on connected device/emulator
flutter run

# Run with specific device
flutter run -d <device_id>

# Run in debug mode with verbose logging
flutter run -v

# Run with hot reload
flutter run
# Then press 'r' to hot reload
```

### Web

```bash
flutter run -d chrome
```

### Desktop (Windows/macOS/Linux)

```bash
flutter run -d windows
# or
flutter run -d macos
# or
flutter run -d linux
```

## Building for Release

### Android

#### Build APK
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

#### Build App Bundle (for Play Store)
```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

#### Sign APK
```bash
jarsigner -verbose -sigalg SHA1withRSA -digestalg SHA1 \
  -keystore ~/key.jks \
  build/app/outputs/flutter-apk/app-release.apk \
  alias_name
```

### iOS

#### Build IPA
```bash
flutter build ios --release
```

#### Archive and Export
```bash
# Use Xcode
open ios/Runner.xcworkspace

# Or use command line
xcodebuild -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -derivedDataPath build/ios_build \
  -arch arm64 \
  build
```

### Web

```bash
flutter build web --release
# Output: build/web/
```

## Troubleshooting

### Flutter Issues

#### "Flutter not found"
```bash
# Add Flutter to PATH
export PATH="$PATH:~/flutter/bin"
# Or on Windows: Add C:\src\flutter\bin to PATH
```

#### "Gradle build failed"
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

#### "CocoaPods error" (iOS)
```bash
cd ios
rm -rf Pods
rm Podfile.lock
pod install
cd ..
flutter run
```

### Supabase Issues

#### "Connection refused"
- Check internet connection
- Verify Supabase URL in `.env`
- Check Supabase project status

#### "Authentication failed"
- Verify API keys in `.env`
- Check Supabase project settings
- Ensure user is created in Supabase

#### "RLS policy error"
- Check RLS policies are created
- Verify user_id matches auth.uid()
- Check table permissions

### Gemini API Issues

#### "API key invalid"
- Verify API key in `.env`
- Check API is enabled in Google Cloud
- Ensure API key has correct permissions

#### "Rate limit exceeded"
- Wait before making more requests
- Check API quota in Google Cloud Console
- Consider upgrading plan

### Deep Link Issues

#### "App doesn't open from link"
- Verify intent filter in AndroidManifest.xml
- Check CFBundleURLTypes in Info.plist
- Test with: `adb shell am start -a android.intent.action.VIEW -d "myapp://reset-password#access_token=test"`

#### "Deep link not recognized"
- Ensure app is installed
- Check URL scheme matches configuration
- Verify deep link format

## Environment Variables

### Required
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your_anon_key
GEMINI_API_KEY=your_gemini_key
```

### Optional
```env
AZURE_OPENAI_ENDPOINT=https://your-resource.openai.azure.com/
AZURE_OPENAI_API_KEY=your_azure_key
```

## Next Steps

1. Read [README.md](README.md) for feature overview
2. Check [ARCHITECTURE.md](ARCHITECTURE.md) for code structure
3. Review [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines
4. See [SECURITY.md](SECURITY.md) for security best practices

## Support

For issues:
1. Check [Troubleshooting](#troubleshooting) section
2. Search [GitHub Issues](https://github.com/azcharia/plant-watering-reminder/issues)
3. Create new issue with details

---

**Happy coding!** 🌱
