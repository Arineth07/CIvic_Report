import 'package:shared_preferences/shared_preferences.dart';

class MockAuthService {
  static final MockAuthService _instance = MockAuthService._internal();
  factory MockAuthService() => _instance;
  MockAuthService._internal();

  String? _currentUser;
  String? _userRole = 'citizen';

  String? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null && _currentUser!.isNotEmpty;
  String get userRole => _userRole ?? 'citizen';

  // Mock phone authentication
  Future<String> sendOTP(String phoneNumber) async {
    print('Mock: Sending OTP to $phoneNumber');
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    return 'OTP sent successfully (Mock)';
  }

  // Mock OTP verification
  Future<bool> verifyOTP(String otp) async {
    print('Mock: Verifying OTP: $otp');
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    
    // Accept any 6-digit OTP for testing
    if (otp.length == 6) {
      _currentUser = '+919040432934'; // Mock phone number
      await _saveUserData();
      return true;
    }
    return false;
  }

  // Mock user data saving
  Future<void> _saveUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mock_user_phone', _currentUser ?? '');
    await prefs.setString('mock_user_role', _userRole ?? 'citizen');
    print('Mock: User data saved');
  }

  // Mock user data loading
  Future<void> loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUser = prefs.getString('mock_user_phone');
    _userRole = prefs.getString('mock_user_role') ?? 'citizen';
    print('Mock: User data loaded: $_currentUser');
    print('Mock: Is logged in: $isLoggedIn');
  }

  // Check login status from SharedPreferences
  Future<bool> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('mock_user_phone');
    final isLoggedIn = phone != null && phone.isNotEmpty;
    print('Mock: Checking login status: $isLoggedIn (phone: $phone)');
    return isLoggedIn;
  }

  // Mock sign out
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mock_user_phone');
    await prefs.remove('mock_user_role');
    _currentUser = null;
    _userRole = 'citizen';
    print('Mock: User signed out');
  }

  // Mock role management
  void setUserRole(String role) {
    _userRole = role;
  }

  // Quick admin access for testing
  void makeAdmin() {
    _userRole = 'admin';
    print('Mock: User role changed to admin');
  }
}
