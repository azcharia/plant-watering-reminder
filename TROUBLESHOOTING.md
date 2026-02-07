# Troubleshooting Guide

Panduan lengkap untuk mengatasi masalah umum yang mungkin Anda hadapi.

## Table of Contents

1. [Installation Issues](#installation-issues)
2. [Development Issues](#development-issues)
3. [Runtime Issues](#runtime-issues)
4. [Feature Issues](#feature-issues)
5. [Performance Issues](#performance-issues)
6. [Deployment Issues](#deployment-issues)
7. [Getting Help](#getting-help)

## Installation Issues

### Flutter Not Found

**Error**: `flutter: command not found`

**Solutions**:
1. Verify Flutter installation:
   ```bash
   flutter --version
   ```

2. Add Flutter to PATH:
   ```bash
   # macOS/Linux
   export PATH="$PATH:~/flutter/bin"
   
   # Windows
   # Add C:\src\flutter\bin to System Environment Variables
   ```

3. Verify with:
   ```bash
   flutter doctor
   ```

### Pub Get Failed

**Error**: `pub get` fails or hangs

**Solutions**:
1. Clear pub cache:
   ```bash
   flutter pub cache clean
   ```

2. Get dependencies again:
   ```bash
   flutter pub get
   ```

3. Check internet connection
4. Try with verbose output:
   ```bash
   flutter pub get -v
   ```

### Gradle Build Failed (Android)

**Error**: `Gradle build failed`

**Solutions**:
1. Clean build:
   ```bash
   flutter clean
   flutter pub get
   ```

2. Update Gradle:
   ```bash
   cd android
   ./gradlew wrapper --gradle-version 8.0
   cd ..
   ```

3. Check Java version:
   ```bash
   java -version
   # Should be 11 or higher
   ```

4. Clear Gradle cache:
   ```bash
   rm -rf ~/.gradle/caches
   ```

### CocoaPods Error (iOS)

**Error**: `CocoaPods error` or `Pod install failed`

**Solutions**:
1. Clean iOS build:
   ```bash
   cd ios
   rm -rf Pods
   rm Podfile.lock
   pod install
   cd ..
   ```

2. Update CocoaPods:
   ```bash
   sudo gem install cocoapods
   pod repo update
   ```

3. Try again:
   ```bash
   flutter run
   ```

## Development Issues

### Hot Reload Not Working

**Problem**: Changes not reflected after hot reload

**Solutions**:
1. Stop and restart:
   ```bash
   # Press Ctrl+C to stop
   flutter run
   ```

2. Use hot restart:
   ```bash
   # Press Shift+R in terminal
   ```

3. Full rebuild:
   ```bash
   flutter clean
   flutter run
   ```

### Emulator/Simulator Issues

**Problem**: App crashes on emulator

**Solutions**:
1. Restart emulator:
   ```bash
   # Android
   flutter emulators --launch <emulator_id>
   
   # iOS
   open -a Simulator
   ```

2. Clear app data:
   ```bash
   # Android
   adb shell pm clear com.example.plant_watering_reminder
   ```

3. Reinstall app:
   ```bash
   flutter clean
   flutter run
   ```

### Device Not Detected

**Error**: `No devices found`

**Solutions**:
1. List devices:
   ```bash
   flutter devices
   ```

2. Connect device:
   ```bash
   # Android
   adb devices
   
   # iOS
   open -a Simulator
   ```

3. Enable USB debugging (Android):
   - Settings → Developer Options → USB Debugging

4. Trust computer (iOS):
   - Unlock device
   - Tap "Trust" when prompted

## Runtime Issues

### App Crashes on Startup

**Problem**: App crashes immediately after launch

**Solutions**:
1. Check logs:
   ```bash
   flutter run -v
   ```

2. Verify environment variables:
   ```bash
   # Check .env file exists
   cat .env
   ```

3. Check Supabase connection:
   - Verify SUPABASE_URL
   - Verify SUPABASE_ANON_KEY
   - Check Supabase project status

4. Clear app data:
   ```bash
   # Android
   adb shell pm clear com.example.plant_watering_reminder
   
   # iOS
   Delete app and reinstall
   ```

### Authentication Failed

**Error**: `Authentication failed` or `Invalid credentials`

**Solutions**:
1. Verify credentials in `.env`:
   ```bash
   cat .env
   ```

2. Check Supabase project:
   - Go to Supabase dashboard
   - Verify project is active
   - Check API keys

3. Create test user:
   - Go to Supabase → Authentication
   - Create new user manually
   - Try logging in

4. Check network:
   ```bash
   ping supabase.co
   ```

### Database Connection Error

**Error**: `Connection refused` or `Database error`

**Solutions**:
1. Check internet connection
2. Verify Supabase URL:
   ```bash
   # Should be like: https://xxxxx.supabase.co
   echo $SUPABASE_URL
   ```

3. Check Supabase status:
   - Go to Supabase dashboard
   - Check project status

4. Verify RLS policies:
   - Go to Supabase → SQL Editor
   - Check RLS policies are enabled

### Offline Mode Not Working

**Problem**: App doesn't work offline

**Solutions**:
1. Verify SQLite database:
   - Check `offline_database_service.dart`
   - Ensure database is initialized

2. Check connectivity service:
   ```bash
   # Disable internet and test
   ```

3. Verify sync service:
   - Check sync status in app
   - Check logs for sync errors

## Feature Issues

### Notifications Not Working

**Problem**: Notifications not appearing

**Solutions**:
1. Check permissions:
   - Android: Settings → Apps → Permissions → Notifications
   - iOS: Settings → Notifications → Plant Watering Reminder

2. Verify notification settings:
   - Open app settings
   - Check "Enable Notifications"
   - Check quiet hours

3. Check notification service:
   ```bash
   # Look for notification logs
   flutter run -v | grep -i notification
   ```

4. Test notification:
   - Add a plant
   - Wait for notification
   - Check notification center

### AI Recommendations Not Loading

**Problem**: AI recommendations show error or don't load

**Solutions**:
1. Check Gemini API key:
   ```bash
   echo $GEMINI_API_KEY
   ```

2. Verify API is enabled:
   - Go to Google Cloud Console
   - Check Generative Language API is enabled

3. Check API quota:
   - Go to Google Cloud Console
   - Check API usage and quota

4. Check network:
   ```bash
   ping ai.google.dev
   ```

5. Check logs:
   ```bash
   flutter run -v | grep -i gemini
   ```

### Sync Not Working

**Problem**: Data not syncing to cloud

**Solutions**:
1. Check connectivity:
   - Verify internet connection
   - Check connectivity service logs

2. Check Supabase:
   - Verify Supabase is online
   - Check RLS policies

3. Check sync service:
   - Look for sync errors in logs
   - Check sync status in app

4. Manual sync:
   - Go to Settings
   - Tap "Sync Now"
   - Check for errors

### Analytics Not Showing

**Problem**: Analytics dashboard is empty

**Solutions**:
1. Add care events:
   - Add plants
   - Record watering events
   - Wait for data to accumulate

2. Check analytics service:
   - Verify care events are saved
   - Check database for data

3. Refresh dashboard:
   - Close and reopen app
   - Pull to refresh

## Performance Issues

### App Slow or Laggy

**Problem**: App performance is poor

**Solutions**:
1. Check device resources:
   - Close other apps
   - Restart device
   - Check available storage

2. Clear cache:
   ```bash
   # Android
   adb shell pm clear com.example.plant_watering_reminder
   ```

3. Optimize database:
   - Go to Settings
   - Tap "Optimize Database"

4. Disable animations:
   - Go to Settings
   - Disable animations

5. Check logs for errors:
   ```bash
   flutter run -v
   ```

### High Battery Usage

**Problem**: App drains battery quickly

**Solutions**:
1. Disable notifications:
   - Go to Settings
   - Disable notifications

2. Reduce sync frequency:
   - Go to Settings
   - Increase sync interval

3. Disable location:
   - Go to Settings
   - Disable location services

4. Check background processes:
   - Close other apps
   - Disable background refresh

### High Data Usage

**Problem**: App uses too much data

**Solutions**:
1. Disable image sync:
   - Go to Settings
   - Disable image sync

2. Reduce sync frequency:
   - Go to Settings
   - Increase sync interval

3. Use WiFi only:
   - Go to Settings
   - Enable WiFi only mode

4. Compress images:
   - Go to Settings
   - Enable image compression

## Deployment Issues

### Build Failed

**Error**: Build fails during release build

**Solutions**:
1. Clean build:
   ```bash
   flutter clean
   flutter pub get
   ```

2. Check version:
   ```bash
   # Verify pubspec.yaml version
   grep "^version:" pubspec.yaml
   ```

3. Check signing:
   - Verify keystore exists
   - Verify key.properties is correct

4. Check dependencies:
   ```bash
   flutter pub outdated
   flutter pub upgrade
   ```

### App Store Rejection

**Problem**: App rejected from App Store

**Solutions**:
1. Read rejection reason carefully
2. Common issues:
   - Missing privacy policy
   - Missing terms of service
   - Incomplete app information
   - Performance issues

3. Fix issues and resubmit

### Play Store Rejection

**Problem**: App rejected from Google Play

**Solutions**:
1. Read rejection reason carefully
2. Common issues:
   - Insufficient content rating
   - Missing privacy policy
   - Permissions not justified
   - Malware detected

3. Fix issues and resubmit

## Getting Help

### Check Documentation

1. [README.md](README.md) - Feature overview
2. [SETUP.md](SETUP.md) - Setup guide
3. [ARCHITECTURE.md](ARCHITECTURE.md) - Architecture
4. [CONTRIBUTING.md](CONTRIBUTING.md) - Contributing

### Search Issues

1. [GitHub Issues](https://github.com/azcharia/plant-watering-reminder/issues)
2. [Stack Overflow](https://stackoverflow.com/questions/tagged/flutter)
3. [Flutter Community](https://flutter.dev/community)

### Report Issue

1. Check if issue already exists
2. Provide:
   - Clear description
   - Steps to reproduce
   - Expected vs actual behavior
   - Device/OS information
   - App version
   - Logs if available

3. Create issue on [GitHub](https://github.com/azcharia/plant-watering-reminder/issues)

### Contact Support

- Email: support@example.com
- GitHub: [@azcharia](https://github.com/azcharia)

## Debug Mode

### Enable Verbose Logging

```bash
flutter run -v
```

### Check Logs

```bash
# Android
adb logcat | grep flutter

# iOS
log stream --predicate 'process == "Runner"'
```

### Debug Database

```bash
# Android
adb shell
sqlite3 /data/data/com.example.plant_watering_reminder/databases/plant_care_offline.db
```

### Performance Profiling

```bash
flutter run --profile
```

## Common Error Messages

### "PlatformException"
- Check platform-specific permissions
- Verify platform configuration
- Check device settings

### "TimeoutException"
- Check network connection
- Increase timeout value
- Check server status

### "FormatException"
- Check data format
- Verify API response
- Check JSON parsing

### "StateError"
- Check widget lifecycle
- Verify state management
- Check initialization order

---

**Still having issues?** Create an issue on [GitHub](https://github.com/azcharia/plant-watering-reminder/issues) with detailed information! 🆘
