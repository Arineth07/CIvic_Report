
class AppConfig {
  // Feature flags
  static const bool enableAI = true; // AI features enabled with Gemini API
  static const bool enableNotifications = true;
  static const bool enableLocationTracking = true;
  static const bool enableImageUpload = true;
  static const bool enableSMSAuth = false; // Set to false for development bypass
  
  // API Configuration
  static const String geminiApiKey = 'AIzaSyDyee_x_UyVs0KHqVzBNTH3QTCdOxQSYrA'; // Your Gemini API key
  static const String openaiApiKey = 'YOUR_OPENAI_API_KEY'; // Keep for future OpenAI integration
  static bool get isAIAvailable => geminiApiKey.isNotEmpty;
  
  // Supabase Configuration
  static const String supabaseUrl = 'YOUR_SUPABASE_URL_HERE'; // Replace with your Supabase URL
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY_HERE'; // Replace with your Supabase anon key
  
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
  static const double defaultLatitude = 28.6139; // Default to Delhi, India - change as needed
  static const double defaultLongitude = 77.2090;
  static const double nearbyRadius = 5.0; // 5km radius for nearby reports
  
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
  
  // Report Categories
  static const List<String> reportCategories = [
    'Garbage/Waste Management',
    'Pothole/Road Issues',
    'Street Light',
    'Water Supply',
    'Drainage/Sewage',
    'Traffic Issues',
    'Noise Pollution',
    'Air Pollution',
    'Public Transportation',
    'Infrastructure Damage',
    'Illegal Construction',
    'Public Safety',
    'Other',
  ];
  
  // User Roles
  static const String citizenRole = 'citizen';
  static const String adminRole = 'admin';
  static const String subAdminRole = 'sub_admin';
  static const String superAdminRole = 'super_admin';
  
  // Report Status
  static const String statusReported = 'reported';
  static const String statusNew = 'new';
  static const String statusAssigned = 'assigned';
  static const String statusInProgress = 'in_progress';
  static const String statusCompleted = 'completed';
  static const String statusRejected = 'rejected';
  
  static const List<String> reportStatuses = [
    statusReported,
    statusNew,
    statusAssigned,
    statusInProgress,
    statusCompleted,
    statusRejected,
  ];
  
  static bool isValidConfig() {
    return geminiApiKey.isNotEmpty &&
           supabaseUrl != 'YOUR_SUPABASE_URL_HERE' &&
           supabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY_HERE';
  }
}
