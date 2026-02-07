# Architecture Documentation

## Overview

Plant Watering Reminder follows a layered architecture with clear separation of concerns:

```
┌─────────────────────────────────────────┐
│         Presentation Layer              │
│  (Screens, Widgets, UI Components)      │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│         Business Logic Layer            │
│  (Services, State Management)           │
└──────────────────┬──────────────────────┘
                   │
┌──────────────────▼──────────────────────┐
│         Data Layer                      │
│  (Local DB, Remote API, Cache)          │
└─────────────────────────────────────────┘
```

## Layer Details

### 1. Presentation Layer

**Location**: `lib/screens/`, `lib/widgets/`

**Responsibilities**:
- Display UI to users
- Handle user interactions
- Show loading/error states
- Navigate between screens

**Key Components**:
- **Screens** (17 total)
  - `home_screen.dart` - Main plant list
  - `plant_detail_screen.dart` - Individual plant view
  - `analytics_dashboard_screen.dart` - Analytics overview
  - `add_plant_screen.dart` - Add new plant
  - `settings_screen.dart` - App settings
  - And 12 more...

- **Widgets** (8 reusable)
  - `plant_card.dart` - Plant display card
  - `plant_health_indicator.dart` - Health status
  - `animated_gradient_background.dart` - Visual effects
  - And 5 more...

**State Management**:
- `ValueNotifier` for theme
- `StreamController` for connectivity
- `StatefulWidget` for local state

### 2. Business Logic Layer

**Location**: `lib/services/`

**Responsibilities**:
- Implement business rules
- Coordinate between data and presentation
- Handle complex operations
- Manage application state

**Service Categories**:

#### Core Services
- **PlantService** - Plant CRUD operations
- **CareEventService** - Care event management
- **ProfileService** - User profile management

#### Data Sync & Offline
- **OfflineDatabaseService** - Local SQLite management
- **SyncService** - Bidirectional sync
- **ConnectivityService** - Network monitoring
- **OfflinePlantService** - Offline plant operations
- **OfflineCareEventService** - Offline care events

#### Notifications & Scheduling
- **SmartNotificationService** - Intelligent notifications
- **NotificationService** - Local notifications

#### AI & Analytics
- **AIPlantCareService** - Gemini AI integration
- **AnalyticsService** - App analytics
- **CareHistoryAnalyticsService** - Care analytics

#### Data Management
- **BackupService** - Backup/restore
- **ExportImportService** - Export/import
- **LocalStorageService** - Image storage
- **MigrationService** - Data migration

#### Utilities
- **LoggerService** - Structured logging
- **LanguageService** - Localization
- **ConnectivityService** - Network status

### 3. Data Layer

**Location**: `lib/models/`, Supabase, SQLite

**Responsibilities**:
- Manage data persistence
- Handle API communication
- Cache data locally
- Sync with remote

**Components**:

#### Local Storage
```
SQLite Database
├── plants table
│   ├── id (PRIMARY KEY)
│   ├── name
│   ├── type
│   ├── last_watered
│   ├── created_at
│   ├── local_image_path
│   ├── notes
│   ├── watering_interval
│   ├── user_id
│   ├── sync_status
│   ├── last_modified
│   └── is_deleted
│
└── care_events table
    ├── id (PRIMARY KEY)
    ├── plant_id (FOREIGN KEY)
    ├── type
    ├── timestamp
    ├── note
    ├── user_id
    ├── sync_status
    ├── last_modified
    └── is_deleted
```

#### Remote Storage (Supabase)
- PostgreSQL database
- Row-level security (RLS)
- Real-time subscriptions
- Authentication

#### Data Models
- `Plant` - Plant entity
- `CareEvent` - Care event entity
- `Profile` - User profile
- `PlantCareRecommendation` - AI recommendation
- `PlantHealthScore` - Health assessment

## Offline-First Architecture

### Design Principles

1. **Local First**
   - All data stored locally
   - Works without internet
   - Instant user feedback

2. **Sync When Possible**
   - Automatic sync when online
   - Periodic sync (every 5 minutes)
   - Manual sync option

3. **Conflict Resolution**
   - Server data takes precedence
   - Soft deletes for consistency
   - Sync status tracking

### Sync Flow

```
┌─────────────────────────────────────────┐
│  User Action (Add/Edit/Delete Plant)    │
└──────────────────┬──────────────────────┘
                   │
                   ▼
        ┌──────────────────────┐
        │ Save to Local SQLite │
        │ Mark as 'pending'    │
        └──────────────────────┘
                   │
                   ▼
        ┌──────────────────────┐
        │ Check Connectivity   │
        └──────────────────────┘
                   │
        ┌──────────┴──────────┐
        │                     │
    Online              Offline
        │                     │
        ▼                     ▼
   ┌─────────┐         ┌──────────┐
   │ Sync    │         │ Queue    │
   │ Now     │         │ for Later│
   └─────────┘         └──────────┘
        │
        ▼
   ┌──────────────────┐
   │ Pull from Server │
   │ (Server Wins)    │
   └──────────────────┘
        │
        ▼
   ┌──────────────────┐
   │ Push Local Data  │
   │ (if not deleted) │
   └──────────────────┘
        │
        ▼
   ┌──────────────────┐
   │ Update Status    │
   │ to 'synced'      │
   └──────────────────┘
```

## Service Patterns

### Singleton Pattern

All services use singleton pattern for single instance:

```dart
class MyService {
  static final MyService _instance = MyService._internal();
  factory MyService() => _instance;
  MyService._internal();
}
```

**Advantages**:
- Single instance across app
- Consistent state
- Easy access

**Disadvantages**:
- Harder to test
- Global state
- Tight coupling

### Error Handling

Consistent error handling pattern:

```dart
Future<void> operation() async {
  try {
    _logger.info('Starting operation');
    // Implementation
  } catch (e) {
    _logger.error('Operation failed: $e');
    rethrow;
  }
}
```

### Logging

Structured logging with levels:

```dart
_logger.debug('Debug message', 'ServiceName');
_logger.info('Info message', 'ServiceName');
_logger.warning('Warning message', 'ServiceName');
_logger.error('Error message', 'ServiceName', exception);
```

## Data Flow Examples

### Adding a Plant

```
User Input
    │
    ▼
AddPlantScreen
    │
    ▼
PlantService.addPlant()
    │
    ├─ Save to Local DB
    │
    ├─ If Online:
    │  └─ Sync to Supabase
    │
    └─ Update UI
```

### Getting Care Recommendations

```
User Views Plant
    │
    ▼
PlantDetailScreen
    │
    ▼
AIPlantCareService.getPlantCareRecommendations()
    │
    ├─ Get Plant Data
    │
    ├─ Get Care History
    │
    ├─ Call Gemini API
    │
    ├─ Parse Response
    │
    └─ Display Recommendations
```

### Syncing Data

```
App Starts / Connectivity Restored
    │
    ▼
SyncService.initialize()
    │
    ├─ Listen for Connectivity Changes
    │
    ├─ Periodic Sync (every 5 min)
    │
    └─ On Connection Restored:
       │
       ├─ Pull from Server
       │
       ├─ Resolve Conflicts
       │
       ├─ Push Local Changes
       │
       └─ Update Sync Status
```

## Performance Considerations

### Database Optimization
- Indexes on frequently queried columns
- Soft deletes for consistency
- Pagination for large datasets
- Query optimization

### Caching Strategy
- Local SQLite cache
- SharedPreferences for settings
- In-memory cache for current session
- Cache invalidation on sync

### Network Optimization
- Batch operations
- Compression for large payloads
- Retry with exponential backoff
- Connection pooling

### UI Performance
- Lazy loading
- Virtual scrolling
- Image optimization
- Animation optimization

## Security Architecture

### Authentication Flow
```
User Input (Email/Password)
    │
    ▼
Supabase Auth
    │
    ├─ Validate Credentials
    │
    ├─ Generate Tokens
    │
    └─ Store Securely
```

### Data Protection
- HTTPS for all API calls
- SQLite encryption ready
- Secure token storage
- No sensitive logging

### Authorization
- Row-level security (RLS)
- User-specific data access
- Permission checks
- Token validation

## Testing Strategy

### Unit Tests
- Service logic
- Model serialization
- Utility functions

### Integration Tests
- Service interactions
- Database operations
- API calls

### Widget Tests
- UI components
- User interactions
- State changes

### E2E Tests
- Complete user flows
- Real device testing
- Performance testing

## Deployment Architecture

### Build Process
```
Source Code
    │
    ▼
Flutter Build
    │
    ├─ Android APK/AAB
    │
    ├─ iOS IPA
    │
    ├─ Web
    │
    └─ Desktop
```

### Release Process
1. Version bump
2. Changelog update
3. Build release
4. Test on devices
5. Deploy to stores
6. Monitor metrics

## Future Architecture Improvements

1. **Dependency Injection**
   - Replace singletons
   - Better testability
   - Loose coupling

2. **State Management**
   - Consider Provider/Riverpod
   - Better state organization
   - Easier testing

3. **Repository Pattern**
   - Abstract data access
   - Easier mocking
   - Better separation

4. **Event Bus**
   - Decouple services
   - Event-driven architecture
   - Better scalability

---

For more information, see [README.md](README.md) and [CONTRIBUTING.md](CONTRIBUTING.md).
