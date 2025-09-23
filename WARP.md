# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

This is a **Flutter-based civic reporting application** that allows citizens to report civic issues using photos, GPS location, and AI-powered descriptions. It features multi-role administration (citizen/admin/superadmin), real-time notifications, and AI integration for automatic categorization and description generation.

## Key Technologies
- **Flutter** (3.9.2+): Cross-platform mobile framework
- **Firebase**: Authentication (Phone/OTP) and core services
- **Supabase**: PostgreSQL database with real-time features and storage
- **Google Gemini AI**: Image analysis and description generation
- **SQLite (sqflite)**: Local database with offline support

## Development Commands

### Setup & Installation
```bash
# Install dependencies
flutter pub get

# Check Flutter setup
flutter doctor

# Run the app
flutter run

# For Windows users with path issues
.\run_flutter.ps1 run
# or
.\run_flutter.bat run
```

### Development Workflow
```bash
# Hot reload during development (press 'r' in terminal)
flutter run

# Clean build cache
flutter clean
flutter pub get

# Analyze code quality
flutter analyze

# Run tests
flutter test

# Run single test file
flutter test test/widget_test.dart

# Format code
dart format lib/

# Generate code (if using build_runner)
flutter packages pub run build_runner build
```

### Building for Production
```bash
# Android
flutter build apk --release            # APK for sideloading
flutter build appbundle --release      # For Play Store

# iOS
flutter build ios --release

# Web
flutter build web --release

# Windows (if enabled)
flutter build windows --release

# Check app size
flutter build apk --analyze-size
```

### Testing & Debugging
```bash
# Run with verbose output
flutter run -v

# Debug mode with hot reload
flutter run --debug

# Profile performance
flutter run --profile

# Widget inspector (VS Code/Android Studio)
flutter inspector

# Performance profiling
flutter run --profile --trace-startup
```

## Architecture Overview

### Application Structure
```
lib/
├── main.dart              # App entry point with Firebase/Supabase initialization
├── auth/                  # Authentication system (Phone OTP, Mock auth)
├── screens/               # UI screens (Admin dashboard, report forms, etc.)
├── services/              # Business logic (AI service, notifications)
├── database/              # Local SQLite database management
├── models/                # Data models and entities
├── config/                # Configuration (API keys, environment)
└── widgets/               # Reusable UI components
```

### Key Architecture Patterns

**Authentication Flow**:
- Uses Firebase Phone Authentication with OTP verification
- Fallback to MockAuthService for development
- AuthWrapper manages login state across app lifecycle

**Database Strategy**:
- **Local-first**: SQLite for offline support and fast access
- **Cloud sync**: Supabase for real-time features and backup
- **Graceful degradation**: App works even if cloud services fail

**AI Integration**:
- Google Gemini AI for image analysis and description generation
- Automatic category suggestion based on image content
- Severity classification for priority assessment
- Fallback to manual input if AI services are unavailable

**State Management**:
- Uses StatefulWidget with setState for local state
- Future-based patterns for async operations
- Error boundaries with graceful error handling

### Critical Configuration Files

1. **`pubspec.yaml`**: Dependencies and app metadata
2. **`firebase_options.dart`**: Firebase configuration (auto-generated)
3. **`lib/config/app_config.dart`**: API keys, feature flags, and environment variables
4. **`lib/supabase_credentials.dart`**: Supabase connection details
5. **`analysis_options.yaml`**: Linting rules and code quality settings

### Development Workflow

**New Feature Development**:
1. Create feature branch from main
2. Add new screens in `lib/screens/`
3. Create corresponding services in `lib/services/`
4. Update database schema if needed in `lib/database/`
5. Test locally with `flutter run`
6. Ensure both online and offline modes work

**Database Changes**:
- Local DB: Update `lib/database/local_database.dart`
- Cloud DB: Run SQL migrations in Supabase dashboard
- Always maintain backward compatibility

**AI Features**:
- Test with valid Gemini API key in `lib/config/app_config.dart`
- Implement graceful fallback for when AI is unavailable
- Consider cost implications of AI API calls

## Important Setup Requirements

### Required API Keys & Services
1. **Firebase Project**: Phone authentication, core services
2. **Supabase Project**: Database, storage, real-time features  
3. **Google Gemini AI**: Image analysis and description generation

### Platform-specific Setup
- **Android**: Place `google-services.json` in `android/app/`
- **iOS**: Place `GoogleService-Info.plist` in `ios/Runner/`
- **Permissions**: Camera, location, storage access configured in platform manifests

### Environment Configuration
Update these files with actual credentials (never commit real API keys):
- `lib/config/app_config.dart` - Gemini API key
- `lib/firebase_options.dart` - Firebase config
- `lib/supabase_credentials.dart` - Supabase URL and keys

## Testing Strategy

### Test Structure
```bash
test/
├── widget_test.dart       # Basic widget tests
└── [additional tests]     # Add unit/integration tests as needed
```

### Development Testing
- Use Firebase test phone numbers for authentication
- Test offline mode by disabling network
- Verify AI fallbacks work without API keys
- Test location services on physical devices (GPS doesn't work well in emulators)

### User Roles for Testing
- **Citizen**: Default role, can submit reports
- **Admin**: Can manage reports, access dashboard
- **SuperAdmin**: Full system access, user management

## Troubleshooting Common Issues

### Firebase Authentication Issues
- Verify `google-services.json`/`GoogleService-Info.plist` are in correct locations
- Check Firebase Console for enabled authentication methods
- Ensure test phone numbers are configured in Firebase Console

### Supabase Connection Issues  
- Verify URL and anon key in `supabase_credentials.dart`
- Check Row Level Security (RLS) policies in Supabase dashboard
- Ensure storage bucket exists and has proper permissions

### AI Integration Issues 
- Confirm Gemini API key is valid in `lib/config/app_config.dart`
- Check API quotas and billing in Google AI Studio
- Test network connectivity for API calls

### Platform-specific Issues
- **Android**: Check gradle sync, enable multidex if needed
- **iOS**: Verify provisioning profiles and code signing
- **Location**: Test on physical device, check permissions in device settings

### Performance Issues
- Use `flutter run --profile` to identify bottlenecks  
- Check image sizes and implement compression if needed
- Monitor database query performance with large datasets

## Security Considerations

- Never commit API keys or credentials to version control
- Use Firebase security rules and Supabase RLS policies
- Validate and sanitize all user inputs
- Implement proper image upload validation
- Consider data privacy implications for location data
