
class AppConfig {
  // Feature flags
  static const bool enableAI = true; // AI features enabled with Gemini API
  static const bool enableNotifications = true;
  static const bool enableLocationTracking = true;
  static const bool enableImageUpload = true;
  
  // API Configuration
  static const String geminiApiKey = 'AIzaSyDyee_x_UyVs0KHqVzBNTH3QTCdOxQSYrA'; // Your Gemini API key
  static const String openaiApiKey = 'YOUR_OPENAI_API_KEY'; // Keep for future OpenAI integration
  static bool get isAIAvailable => geminiApiKey.isNotEmpty;
  
  // App Configuration
  static const String appName = 'Civic Report App';
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'support@civicreport.com';
  
  // Database Configuration
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const int maxReportsPerPage = 50;
  static const int maxNotificationsPerPage = 100;
  
  // UI Configuration
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 8.0;
  static const int maxDescriptionLength = 500;
  static const int maxTitleLength = 200;
  
  // Location Configuration
  static const double defaultLocationAccuracy = 10.0; // meters
  static const int locationTimeoutSeconds = 30;
  
  // Notification Configuration
  static const int notificationTimeoutSeconds = 5;
  static const int maxRetryAttempts = 3;
  
  // Validation
  static bool isValidPhoneNumber(String phoneNumber) {
    final regex = RegExp(r'^\+?[1-9]\d{1,14}$');
    return regex.hasMatch(phoneNumber);
  }
  
  static bool isValidImageSize(int sizeInBytes) {
    return sizeInBytes <= maxImageSize;
  }
  
  static bool isValidTitle(String title) {
    return title.trim().isNotEmpty && title.length <= maxTitleLength;
  }
  
  static bool isValidDescription(String description) {
    return description.length <= maxDescriptionLength;
  }
}
