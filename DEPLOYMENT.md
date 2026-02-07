# Deployment Guide

Complete guide for deploying Plant Watering Reminder to production.

## Table of Contents

1. [Pre-Deployment Checklist](#pre-deployment-checklist)
2. [Version Management](#version-management)
3. [Android Deployment](#android-deployment)
4. [iOS Deployment](#ios-deployment)
5. [Web Deployment](#web-deployment)
6. [Post-Deployment](#post-deployment)
7. [Monitoring](#monitoring)
8. [Rollback Procedures](#rollback-procedures)

## Pre-Deployment Checklist

### Code Quality
- [ ] All tests passing: `flutter test`
- [ ] No analysis issues: `flutter analyze`
- [ ] Code formatted: `flutter format .`
- [ ] No hardcoded secrets
- [ ] No debug prints
- [ ] No TODO comments in critical code

### Security
- [ ] API keys in environment variables
- [ ] HTTPS enabled for all API calls
- [ ] Authentication working correctly
- [ ] Authorization policies enforced
- [ ] No sensitive data in logs
- [ ] Security headers configured

### Performance
- [ ] App performance tested
- [ ] Memory usage acceptable
- [ ] Battery usage optimized
- [ ] Network requests optimized
- [ ] Database queries optimized

### Documentation
- [ ] README updated
- [ ] CHANGELOG updated
- [ ] API documentation current
- [ ] Setup guide accurate
- [ ] Known issues documented

### Testing
- [ ] Unit tests passing
- [ ] Integration tests passing
- [ ] Manual testing on real devices
- [ ] Tested on multiple Android versions
- [ ] Tested on multiple iOS versions
- [ ] Tested on different screen sizes

## Version Management

### Semantic Versioning

Format: `MAJOR.MINOR.PATCH`

- **MAJOR**: Breaking changes
- **MINOR**: New features (backward compatible)
- **PATCH**: Bug fixes

### Update Version

1. **Update pubspec.yaml**
```yaml
version: 1.0.1+3
```

2. **Update CHANGELOG.md**
```markdown
## [1.0.1] - 2025-02-07

### Fixed
- Fixed sync issue with offline data
- Improved notification reliability

### Changed
- Updated dependencies
```

3. **Commit and tag**
```bash
git add pubspec.yaml CHANGELOG.md
git commit -m "chore: bump version to 1.0.1"
git tag -a v1.0.1 -m "Release version 1.0.1"
git push origin main --tags
```

## Android Deployment

### 1. Prepare for Release

```bash
# Clean build
flutter clean

# Get latest dependencies
flutter pub get

# Build release APK
flutter build apk --release

# Or build App Bundle (recommended for Play Store)
flutter build appbundle --release
```

### 2. Sign Application

#### Create Keystore (first time only)
```bash
keytool -genkey -v -keystore ~/key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload-key
```

#### Create key.properties
Create `android/key.properties`:
```properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload-key
storeFile=<path-to-key.jks>
```

#### Build Signed APK
```bash
flutter build apk --release
```

### 3. Upload to Google Play Store

1. Go to [Google Play Console](https://play.google.com/console)
2. Select your app
3. Go to Release → Production
4. Click "Create new release"
5. Upload App Bundle (`.aab` file)
6. Add release notes
7. Review and publish

### 4. Monitor Release

- Check crash reports
- Monitor user ratings
- Review user feedback
- Monitor performance metrics

## iOS Deployment

### 1. Prepare for Release

```bash
# Clean build
flutter clean

# Get latest dependencies
flutter pub get

# Build release
flutter build ios --release
```

### 2. Configure in Xcode

1. Open `ios/Runner.xcworkspace`
2. Select Runner project
3. Go to Build Settings
4. Update:
   - Bundle Identifier
   - Version Number
   - Build Number
   - Team ID

### 3. Create Archive

```bash
# Using Flutter
flutter build ios --release

# Or using Xcode
xcodebuild -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -derivedDataPath build/ios_build \
  -arch arm64 \
  archive -archivePath build/ios_build/Runner.xcarchive
```

### 4. Upload to App Store

1. Go to [App Store Connect](https://appstoreconnect.apple.com)
2. Select your app
3. Go to TestFlight or App Store
4. Click "Create new version"
5. Upload build using Transporter
6. Add release notes
7. Submit for review

### 5. App Store Review

- Apple reviews app (typically 24-48 hours)
- May request changes
- Once approved, app goes live

## Web Deployment

### 1. Build Web

```bash
flutter build web --release
```

Output: `build/web/`

### 2. Deploy to Firebase Hosting

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Initialize Firebase
firebase init hosting

# Deploy
firebase deploy
```

### 3. Deploy to Other Platforms

#### Netlify
```bash
# Install Netlify CLI
npm install -g netlify-cli

# Deploy
netlify deploy --prod --dir=build/web
```

#### Vercel
```bash
# Install Vercel CLI
npm install -g vercel

# Deploy
vercel --prod
```

#### GitHub Pages
```bash
# Build
flutter build web --release

# Deploy to gh-pages branch
git subtree push --prefix build/web origin gh-pages
```

## Post-Deployment

### 1. Verify Deployment

- [ ] App loads correctly
- [ ] All features working
- [ ] No console errors
- [ ] Performance acceptable
- [ ] Analytics tracking working

### 2. Monitor Metrics

- [ ] Crash reports
- [ ] User engagement
- [ ] Performance metrics
- [ ] Error rates
- [ ] User feedback

### 3. Update Documentation

- [ ] Update version in docs
- [ ] Update feature list
- [ ] Update known issues
- [ ] Update roadmap

### 4. Announce Release

- [ ] Update GitHub releases
- [ ] Post on social media
- [ ] Send email to users
- [ ] Update website

## Monitoring

### Set Up Monitoring

1. **Crash Reporting**
   - Firebase Crashlytics
   - Sentry
   - Custom logging

2. **Analytics**
   - Firebase Analytics
   - Custom events
   - User behavior tracking

3. **Performance**
   - Firebase Performance Monitoring
   - Custom metrics
   - Network monitoring

### Monitor Key Metrics

```
Daily Active Users (DAU)
Monthly Active Users (MAU)
Crash Rate
Error Rate
Session Duration
Feature Usage
User Retention
```

### Set Up Alerts

- Crash rate > 1%
- Error rate > 5%
- Performance degradation
- Unusual user behavior

## Rollback Procedures

### Android Rollback

1. **Google Play Store**
   - Go to Release → Production
   - Click "Manage release"
   - Select previous version
   - Click "Rollback release"

2. **Manual Rollback**
   - Build previous version
   - Upload to Play Store
   - Mark as production

### iOS Rollback

1. **App Store**
   - Go to App Store Connect
   - Select previous version
   - Click "Revert to this version"

2. **Manual Rollback**
   - Build previous version
   - Submit to App Store
   - Wait for approval

### Web Rollback

```bash
# Firebase
firebase hosting:rollback

# Netlify
netlify deploy --prod --dir=build/web

# GitHub Pages
git revert <commit-hash>
git push origin main
```

## Emergency Procedures

### Critical Bug Found

1. **Immediate Actions**
   - Assess severity
   - Notify users if needed
   - Disable affected features if possible

2. **Fix Bug**
   - Create hotfix branch
   - Fix issue
   - Test thoroughly
   - Deploy immediately

3. **Communication**
   - Inform users
   - Provide workaround if needed
   - Update status page

### Security Issue

1. **Immediate Actions**
   - Assess severity
   - Disable affected features
   - Notify security team

2. **Fix Issue**
   - Create security patch
   - Test thoroughly
   - Deploy immediately

3. **Communication**
   - Notify affected users
   - Provide guidance
   - Update security policy

## Deployment Checklist

### Before Deployment
- [ ] Version updated
- [ ] CHANGELOG updated
- [ ] All tests passing
- [ ] Code reviewed
- [ ] Security checked
- [ ] Performance tested
- [ ] Documentation updated

### During Deployment
- [ ] Build successful
- [ ] Signing successful
- [ ] Upload successful
- [ ] Review submitted
- [ ] Monitoring active

### After Deployment
- [ ] App live and working
- [ ] Metrics normal
- [ ] No critical errors
- [ ] Users notified
- [ ] Documentation updated

## Deployment Timeline

### Typical Timeline

- **Day 1**: Prepare release
- **Day 2**: Submit to stores
- **Day 3-5**: App Store review (iOS)
- **Day 3-7**: Google Play review (Android)
- **Day 7**: All platforms live

### Expedited Timeline

- **Day 1**: Prepare and submit
- **Day 2**: App Store review (expedited)
- **Day 2**: Google Play live
- **Day 3**: iOS live

## Support

For deployment issues:
1. Check [SETUP.md](SETUP.md)
2. Review [TROUBLESHOOTING.md](SETUP.md#troubleshooting)
3. Check GitHub Issues
4. Contact support

---

**Safe deployments!** 🚀
