# Firebase SMS Authentication Setup

## Current Issue
Your app shows: `BILLING_NOT_ENABLED` when trying to send SMS OTP.

## Required Steps

### 1. Enable Billing on Firebase Project
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project: `civic-report-app-78077`
3. Go to **Project Settings** → **Usage and billing**
4. Click **Details & settings** → **Modify plan**
5. Upgrade to **Blaze (Pay as you go)** plan
   - Don't worry: Firebase has generous free quotas
   - Phone Auth: 10,000 verifications/month free

### 2. Enable Phone Authentication
1. In Firebase Console → **Authentication** → **Sign-in method**
2. Click **Phone** → **Enable**
3. Add your phone number to **Test phone numbers** for development:
   - Phone: `+91XXXXXXXXXX` (your number)
   - Code: `123456` (test code)

### 3. Configure reCAPTCHA (for web)
1. Go to **Authentication** → **Settings** → **Authorized domains**
2. Add your domain if using web version

### 4. Add SHA Certificate Fingerprints (Android)
1. Get your SHA-1 fingerprint:
   ```bash
   cd android
   ./gradlew signingReport
   ```
2. In Firebase Console → **Project Settings** → **Your apps** → Android app
3. Add the SHA-1 fingerprint

## Test Configuration
Once setup is complete, you can test with:
- Real phone numbers (costs apply after free quota)
- Test phone numbers (free, no SMS sent)

## Cost Information
- Phone Authentication: $0.01 - $0.06 per verification
- 10,000 free verifications per month
- Perfect for development and small scale apps

## Verification Steps
1. Enable billing ✓
2. Enable phone auth ✓
3. Add test numbers ✓
4. Test OTP flow ✓
