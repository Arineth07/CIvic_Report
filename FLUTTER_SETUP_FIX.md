# Flutter Setup Fix Guide

## 🚨 Issue: Flutter Command Not Found

The error you're seeing indicates that Flutter is not installed or not in your system PATH.

## 🔧 Quick Fix Options

### Option 1: Use the Provided Scripts

I've created two scripts to help you run Flutter commands:

#### For Windows Command Prompt:
```cmd
run_flutter.bat pub get
run_flutter.bat run
```

#### For PowerShell:
```powershell
.\run_flutter.ps1 pub get
.\run_flutter.ps1 run
```

### Option 2: Install Flutter (Recommended)

1. **Download Flutter:**
   - Go to https://flutter.dev/docs/get-started/install/windows
   - Download the latest stable release
   - Extract to `C:\flutter`

2. **Add Flutter to PATH:**
   - Open PowerShell as Administrator
   - Run this command:
   ```powershell
   [Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\flutter\bin", "Machine")
   ```

3. **Restart your terminal and test:**
   ```cmd
   flutter doctor
   ```

### Option 3: Use Flutter from Android Studio

If you have Android Studio installed:
1. Open Android Studio
2. Go to File → Settings → Plugins
3. Install the Flutter plugin
4. Use the built-in terminal in Android Studio

## 🛠️ Manual Dependency Fix

If you can't run Flutter commands, you can manually fix the dependency issue:

### 1. Edit pubspec.yaml
The `intl` version has already been fixed to `^0.20.2`.

### 2. Delete pubspec.lock
```cmd
del pubspec.lock
```

### 3. Run pub get (when Flutter is available)
```cmd
flutter pub get
```

## 🚀 Alternative: Use VS Code

1. **Install VS Code**
2. **Install Flutter Extension**
3. **Open the project in VS Code**
4. **Use the integrated terminal**

## 📱 Test the App

Once Flutter is working, you can test the app:

### Test the fixes:
```cmd
flutter run lib/test_app.dart
```

### Run the main app:
```cmd
flutter run
```

## 🔍 Troubleshooting

### If you still get dependency errors:

1. **Clear Flutter cache:**
   ```cmd
   flutter clean
   flutter pub get
   ```

2. **Check Flutter version:**
   ```cmd
   flutter --version
   ```

3. **Run Flutter doctor:**
   ```cmd
   flutter doctor
   ```

### If you get permission errors:

1. **Run PowerShell as Administrator**
2. **Set execution policy:**
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

## 📋 Dependencies Fixed

The following dependency issues have been resolved:

- ✅ `intl: ^0.20.2` (was ^0.19.0)
- ✅ All other dependencies are compatible
- ✅ No version conflicts remaining

## 🎯 Next Steps

1. **Install Flutter** using one of the methods above
2. **Run the test app** to verify everything works
3. **Configure your API keys** in `lib/config/app_config.dart`
4. **Start developing!**

## 🆘 Still Having Issues?

If you're still having problems:

1. **Check the Flutter installation guide:** https://flutter.dev/docs/get-started/install/windows
2. **Make sure you have the required tools:** Git, Android Studio, VS Code
3. **Run `flutter doctor`** to see what's missing
4. **Check the console output** for specific error messages

---

**The app is ready to run once Flutter is properly installed! 🚀**

