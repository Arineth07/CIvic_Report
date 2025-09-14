# Civic Report App - Setup Guide

This guide will help you set up the Civic Report App on your local development environment.

## Prerequisites

Before you begin, ensure you have the following installed:

- **Flutter SDK** (3.9.2 or higher)
- **Dart SDK** (included with Flutter)
- **Android Studio** (for Android development)
- **Xcode** (for iOS development, macOS only)
- **VS Code** or **Android Studio** (recommended IDEs)
- **Git** (for version control)

## Step 1: Clone the Repository

```bash
git clone <your-repository-url>
cd civic_report_app
```

## Step 2: Install Dependencies

```bash
flutter pub get
```

## Step 3: Firebase Setup

### 3.1 Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project"
3. Enter project name: "Civic Report App"
4. Enable Google Analytics (optional)
5. Create the project

### 3.2 Add Android App

1. In Firebase Console, click "Add app" and select Android
2. Enter package name: `com.example.civic_report_app`
3. Download `google-services.json`
4. Place it in `android/app/google-services.json`

### 3.3 Add iOS App

1. In Firebase Console, click "Add app" and select iOS
2. Enter bundle ID: `com.example.civicReportApp`
3. Download `GoogleService-Info.plist`
4. Place it in `ios/Runner/GoogleService-Info.plist`

### 3.4 Enable Authentication

1. In Firebase Console, go to Authentication
2. Click "Get started"
3. Go to "Sign-in method" tab
4. Enable "Phone" authentication
5. Add your test phone numbers

### 3.5 Update Firebase Configuration

1. In Firebase Console, go to Project Settings
2. Copy your configuration details
3. Update `lib/firebase_options.dart` with your actual configuration

## Step 4: Supabase Setup

### 4.1 Create Supabase Project

1. Go to [Supabase](https://supabase.com/)
2. Sign up/Login and create a new project
3. Choose a region close to your users
4. Set a strong database password

### 4.2 Configure Database

1. In Supabase Dashboard, go to SQL Editor
2. Copy the contents of `lib/database/database_schema.sql`
3. Paste and run the SQL script
4. This will create all necessary tables and relationships

### 4.3 Configure Storage

1. In Supabase Dashboard, go to Storage
2. Create a new bucket named "report_images"
3. Set it to public
4. Configure RLS policies for the bucket

### 4.4 Update Supabase Credentials

1. In Supabase Dashboard, go to Settings > API
2. Copy your Project URL and anon public key
3. Update `lib/supabase_credentials.dart`:

```dart
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

## Step 5: OpenAI Setup (Optional)

### 5.1 Get OpenAI API Key

1. Go to [OpenAI Platform](https://platform.openai.com/)
2. Create an account or sign in
3. Go to API Keys section
4. Create a new API key
5. Copy the key

### 5.2 Update AI Service

1. Open `lib/services/ai_service.dart`
2. Replace `YOUR_OPENAI_API_KEY` with your actual API key
3. Note: AI features will be disabled if no API key is provided

## Step 6: Configure App Permissions

### 6.1 Android Permissions

Update `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

### 6.2 iOS Permissions

Update `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to capture photos of civic issues.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs location access to tag the location of civic issues.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>This app needs location access to tag the location of civic issues.</string>
```

## Step 7: Run the Application

### 7.1 Check Flutter Installation

```bash
flutter doctor
```

Fix any issues reported by Flutter Doctor.

### 7.2 Run on Android

```bash
flutter run
```

Or use Android Studio:
1. Open the project in Android Studio
2. Select an Android device or emulator
3. Click the Run button

### 7.3 Run on iOS

```bash
flutter run
```

Or use Xcode:
1. Open `ios/Runner.xcworkspace` in Xcode
2. Select a simulator or device
3. Click the Run button

## Step 8: Test the Application

### 8.1 Test Authentication

1. Launch the app
2. Enter a phone number
3. Verify OTP (use test numbers from Firebase Console)
4. Check if user is created in Supabase

### 8.2 Test Report Submission

1. Login as a citizen
2. Take a photo of a test issue
3. Submit the report
4. Check if report appears in Supabase database

### 8.3 Test Admin Features

1. In Supabase, manually change a user's role to 'admin'
2. Login with that user
3. Access admin dashboard
4. Test report assignment and status updates

## Troubleshooting

### Common Issues

1. **Firebase Authentication Not Working**
   - Check if phone authentication is enabled
   - Verify `google-services.json` is in the correct location
   - Check if test phone numbers are added

2. **Supabase Connection Issues**
   - Verify URL and API key are correct
   - Check if database schema is properly set up
   - Ensure RLS policies are configured

3. **Image Upload Failing**
   - Check if storage bucket is created and public
   - Verify storage policies are set correctly
   - Check file size limits

4. **Location Not Working**
   - Ensure location permissions are granted
   - Check if GPS is enabled on device
   - Test on physical device (not emulator)

5. **AI Features Not Working**
   - Verify OpenAI API key is correct
   - Check API quota and billing
   - Ensure internet connection is stable

### Debug Mode

Run the app in debug mode to see detailed logs:

```bash
flutter run --debug
```

### Logs

Check logs for specific errors:
- Android: `flutter logs`
- iOS: Check Xcode console
- Web: Browser developer tools

## Production Deployment

### Android

1. Generate signed APK:
```bash
flutter build apk --release
```

2. Generate App Bundle:
```bash
flutter build appbundle --release
```

### iOS

1. Build for iOS:
```bash
flutter build ios --release
```

2. Archive in Xcode for App Store submission

### Web

1. Build for web:
```bash
flutter build web --release
```

2. Deploy to your hosting service

## Environment Configuration

### Development

- Use test phone numbers
- Enable debug logging
- Use development Firebase project

### Production

- Use production Firebase project
- Disable debug logging
- Configure proper security rules
- Set up monitoring and analytics

## Security Considerations

1. **API Keys**: Never commit API keys to version control
2. **Database Security**: Configure proper RLS policies
3. **Image Security**: Validate uploaded images
4. **User Data**: Implement proper data privacy measures
5. **Authentication**: Use secure authentication methods

## Support

If you encounter issues:

1. Check this setup guide
2. Review the main README.md
3. Check Flutter and Firebase documentation
4. Create an issue in the repository
5. Contact the development team

## Next Steps

After successful setup:

1. Customize the app for your specific needs
2. Add your organization's branding
3. Configure additional categories and departments
4. Set up monitoring and analytics
5. Plan for production deployment
6. Train administrators and users

---

**Happy coding! 🚀**

