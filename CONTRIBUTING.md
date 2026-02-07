# Contributing to Plant Watering Reminder

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to the project.

## Code of Conduct

Be respectful, inclusive, and professional in all interactions.

## Getting Started

### Prerequisites
- Flutter 3.7.2+
- Dart 3.7.2+
- Git
- A code editor (VS Code, Android Studio, or IntelliJ)

### Setup Development Environment

1. **Fork and clone the repository**
```bash
git clone https://github.com/YOUR_USERNAME/plant-watering-reminder.git
cd plant-watering-reminder
```

2. **Create a feature branch**
```bash
git checkout -b feature/your-feature-name
```

3. **Install dependencies**
```bash
flutter pub get
```

4. **Set up environment variables**
```bash
cp .env.example .env
# Edit .env with your credentials
```

## Development Workflow

### Code Style

- Follow [Dart Style Guide](https://dart.dev/guides/language/effective-dart/style)
- Use `flutter analyze` to check for issues
- Format code with `flutter format`
- Use meaningful variable and function names

### Naming Conventions

- **Classes**: PascalCase (e.g., `PlantService`)
- **Functions/Methods**: camelCase (e.g., `getPlants()`)
- **Constants**: camelCase (e.g., `maxRetries`)
- **Private members**: Leading underscore (e.g., `_database`)
- **Files**: snake_case (e.g., `plant_service.dart`)

### File Organization

```
lib/
├── models/          # Data models
├── services/        # Business logic
├── screens/         # UI screens
├── widgets/         # Reusable components
├── utils/           # Utility functions
└── l10n/            # Localization
```

## Making Changes

### Before You Start

1. Check existing issues and PRs to avoid duplicates
2. Create an issue for major features
3. Discuss significant changes before implementing

### Implementation Guidelines

#### Services
- Use singleton pattern for services
- Implement proper error handling
- Add logging for debugging
- Document public methods

Example:
```dart
class MyService {
  static final MyService _instance = MyService._internal();
  factory MyService() => _instance;
  MyService._internal();

  final _logger = LoggerService();

  /// Description of what this method does
  Future<void> myMethod() async {
    try {
      _logger.info('Starting operation');
      // Implementation
    } catch (e) {
      _logger.error('Operation failed: $e');
      rethrow;
    }
  }
}
```

#### Screens
- Use StatefulWidget for interactive screens
- Implement proper error handling
- Show loading states
- Handle empty states

#### Widgets
- Keep widgets focused and reusable
- Document widget parameters
- Use const constructors when possible
- Implement proper key handling

### Testing

Write tests for new features:

```bash
flutter test
```

Test file structure:
```
test/
├── services/
│   └── my_service_test.dart
├── models/
│   └── my_model_test.dart
└── widgets/
    └── my_widget_test.dart
```

## Commit Guidelines

### Commit Message Format

```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation
- `style`: Code style changes
- `refactor`: Code refactoring
- `perf`: Performance improvements
- `test`: Test additions/changes
- `chore`: Build, dependencies, etc.

### Examples

```
feat(notifications): add quiet hours support

Add ability to set quiet hours for notifications.
Users can now configure start and end times.

Closes #123
```

```
fix(sync): resolve conflict handling issue

Fix race condition in sync service when
multiple updates occur simultaneously.
```

## Pull Request Process

1. **Update your branch**
```bash
git fetch origin
git rebase origin/main
```

2. **Run tests and checks**
```bash
flutter analyze
flutter test
flutter format --set-exit-if-changed .
```

3. **Push your changes**
```bash
git push origin feature/your-feature-name
```

4. **Create a Pull Request**
   - Use a clear title
   - Describe changes in detail
   - Reference related issues
   - Include screenshots for UI changes

### PR Checklist
- [ ] Code follows style guidelines
- [ ] Tests added/updated
- [ ] Documentation updated
- [ ] No breaking changes (or documented)
- [ ] Commits are clean and descriptive

## Documentation

### Code Documentation

Use dartdoc comments for public APIs:

```dart
/// Calculates the optimal watering interval for a plant.
///
/// Takes into account the plant type, care history, and current season.
/// Returns the recommended interval in days.
///
/// Example:
/// ```dart
/// final interval = await service.getOptimalWateringInterval(plant, history);
/// ```
Future<int?> getOptimalWateringInterval(
  Plant plant,
  List<CareEvent> careHistory,
) async {
  // Implementation
}
```

### README Updates

Update README.md if you:
- Add new features
- Change configuration
- Add new dependencies
- Modify project structure

## Reporting Issues

### Bug Reports

Include:
- Clear description of the issue
- Steps to reproduce
- Expected behavior
- Actual behavior
- Device/OS information
- App version
- Logs if available

### Feature Requests

Include:
- Clear description of the feature
- Use case/motivation
- Proposed implementation (optional)
- Related issues/features

## Review Process

- Maintainers will review your PR
- Changes may be requested
- Be responsive to feedback
- Discussions are collaborative

## Merging

Once approved:
- Squash commits if needed
- Ensure CI passes
- Merge to main branch
- Delete feature branch

## Release Process

Releases follow semantic versioning (MAJOR.MINOR.PATCH):

1. Update version in `pubspec.yaml`
2. Update `CHANGELOG.md`
3. Create git tag
4. Create GitHub release

## Questions?

- Check existing documentation
- Search closed issues
- Open a discussion
- Contact maintainers

## Additional Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Dart Language Tour](https://dart.dev/guides/language/language-tour)
- [Supabase Documentation](https://supabase.com/docs)
- [Google Generative AI](https://ai.google.dev)

---

Thank you for contributing! 🌱
