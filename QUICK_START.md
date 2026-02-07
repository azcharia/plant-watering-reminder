# 🚀 Quick Start Guide

Panduan cepat untuk memulai dengan Plant Watering Reminder.

## ⚡ 5 Menit Setup

### 1. Clone Repository
```bash
git clone https://github.com/azcharia/plant-watering-reminder.git
cd plant-watering-reminder
```

### 2. Setup Environment
```bash
cp .env.example .env
# Edit .env dengan credentials Anda
```

### 3. Install Dependencies
```bash
flutter pub get
```

### 4. Run App
```bash
flutter run
```

Done! 🎉

---

## 📋 Checklist Setup

### Prerequisites
- [ ] Flutter 3.7.2+ installed
- [ ] Dart 3.7.2+ installed
- [ ] Git installed
- [ ] Android Studio / Xcode installed

### Credentials Needed
- [ ] Supabase URL
- [ ] Supabase Anon Key
- [ ] Gemini API Key

### Setup Steps
- [ ] Clone repository
- [ ] Copy .env.example to .env
- [ ] Add credentials to .env
- [ ] Run `flutter pub get`
- [ ] Run `flutter run`

---

## 🔑 Getting Credentials

### Supabase
1. Go to [supabase.com](https://supabase.com)
2. Create project
3. Go to Settings → API
4. Copy Project URL and Anon Key

### Gemini API
1. Go to [aistudio.google.com](https://aistudio.google.com)
2. Click "Get API Key"
3. Create new API key
4. Copy the key

---

## 📱 Running on Different Platforms

### Android
```bash
flutter run -d android
```

### iOS
```bash
flutter run -d ios
```

### Web
```bash
flutter run -d chrome
```

### Desktop
```bash
flutter run -d windows
# or
flutter run -d macos
# or
flutter run -d linux
```

---

## 🛠️ Common Commands

### Development
```bash
# Run app
flutter run

# Run with verbose output
flutter run -v

# Hot reload (press 'r' in terminal)
# Hot restart (press 'R' in terminal)

# Run tests
flutter test

# Analyze code
flutter analyze

# Format code
flutter format .
```

### Building
```bash
# Build APK (Android)
flutter build apk --release

# Build App Bundle (Android)
flutter build appbundle --release

# Build IPA (iOS)
flutter build ios --release

# Build Web
flutter build web --release
```

### Cleaning
```bash
# Clean build
flutter clean

# Get dependencies
flutter pub get

# Upgrade dependencies
flutter pub upgrade
```

---

## 📚 Documentation

| Document | Purpose |
|----------|---------|
| [README.md](README.md) | Main documentation |
| [SETUP.md](SETUP.md) | Detailed setup guide |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Code architecture |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Contributing guide |
| [DEPLOYMENT.md](DEPLOYMENT.md) | Deployment guide |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Problem solving |
| [SECURITY.md](SECURITY.md) | Security policy |

---

## 🎯 First Steps

### 1. Explore the App
- [ ] Create account
- [ ] Add a plant
- [ ] Record watering
- [ ] Check analytics
- [ ] View recommendations

### 2. Explore Code
- [ ] Check `lib/main.dart`
- [ ] Review `lib/services/`
- [ ] Check `lib/screens/`
- [ ] Review `lib/models/`

### 3. Make Changes
- [ ] Create feature branch
- [ ] Make changes
- [ ] Test changes
- [ ] Commit and push

---

## 🐛 Troubleshooting

### App won't run
```bash
flutter clean
flutter pub get
flutter run -v
```

### Build fails
```bash
flutter clean
flutter pub get
flutter analyze
```

### Emulator issues
```bash
flutter emulators --launch <emulator_id>
# or
open -a Simulator
```

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for more help.

---

## 🔗 Useful Links

- [Flutter Docs](https://flutter.dev/docs)
- [Dart Docs](https://dart.dev/guides)
- [Supabase Docs](https://supabase.com/docs)
- [Google Generative AI](https://ai.google.dev)
- [GitHub Repository](https://github.com/azcharia/plant-watering-reminder)

---

## 💡 Tips

### Development
- Use `flutter run -v` for debugging
- Use `flutter analyze` before committing
- Use `flutter format .` to format code
- Use hot reload for faster development

### Performance
- Use `flutter run --profile` for profiling
- Check memory usage in DevTools
- Monitor network requests
- Optimize database queries

### Testing
- Write tests for new features
- Run tests before committing
- Test on real devices
- Test on multiple screen sizes

---

## 🚀 Next Steps

1. **Read Documentation**
   - Start with [README.md](README.md)
   - Check [SETUP.md](SETUP.md) for detailed setup

2. **Explore Code**
   - Check [ARCHITECTURE.md](ARCHITECTURE.md)
   - Review service implementations
   - Understand data flow

3. **Make Changes**
   - Read [CONTRIBUTING.md](CONTRIBUTING.md)
   - Create feature branch
   - Make changes and test

4. **Deploy**
   - Read [DEPLOYMENT.md](DEPLOYMENT.md)
   - Build for release
   - Deploy to stores

---

## ❓ FAQ

### Q: How do I add a new feature?
A: Read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

### Q: How do I report a bug?
A: Create an issue on [GitHub](https://github.com/azcharia/plant-watering-reminder/issues).

### Q: How do I deploy the app?
A: Read [DEPLOYMENT.md](DEPLOYMENT.md) for instructions.

### Q: How do I set up development environment?
A: Read [SETUP.md](SETUP.md) for step-by-step guide.

### Q: Where do I find API keys?
A: Check [SETUP.md](SETUP.md) for credential setup.

---

## 📞 Support

- 📖 Read documentation
- 🔍 Search GitHub issues
- 🐛 Report bugs on GitHub
- 💬 Start a discussion

---

**Happy coding!** 🌱

For more information, see [README.md](README.md).
