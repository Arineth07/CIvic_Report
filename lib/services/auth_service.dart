import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/user_model.dart';
import '../database/database_service.dart';
import '../config/app_config.dart';

/// Authentication service handling Firebase Phone OTP and user management
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final DatabaseService _databaseService = DatabaseService();
  
  // Stream controllers for authentication state
  final StreamController<UserModel?> _userController = StreamController<UserModel?>.broadcast();
  Stream<UserModel?> get userStream => _userController.stream;
  
  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  
  String? _verificationId;
  int? _resendToken;
  
  /// Initialize authentication service
  Future<void> initialize() async {
    // Listen to Firebase auth state changes
    _firebaseAuth.authStateChanges().listen(_handleAuthStateChanged);
    
    // Check if user is already logged in
    final currentFirebaseUser = _firebaseAuth.currentUser;
    if (currentFirebaseUser != null) {
      await _loadUserFromDatabase(currentFirebaseUser.phoneNumber!);
    }
  }

  /// Handle Firebase auth state changes
  Future<void> _handleAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser != null && firebaseUser.phoneNumber != null) {
      await _loadUserFromDatabase(firebaseUser.phoneNumber!);
    } else {
      _currentUser = null;
      _userController.add(null);
      await _clearUserSession();
    }
  }

  /// Load user from local database
  Future<void> _loadUserFromDatabase(String phoneNumber) async {
    try {
      final user = await _databaseService.getUserByPhone(phoneNumber);
      if (user != null) {
        _currentUser = user;
        _userController.add(user);
        await _saveUserSession(user);
      } else {
        // Create new user if not found in database
        await _createNewUser(phoneNumber);
      }
    } catch (e) {
      print('Error loading user from database: $e');
    }
  }

  /// Create a new user in the database
  Future<void> _createNewUser(String phoneNumber) async {
    try {
      final newUser = UserModel(
        id: const Uuid().v4(),
        phone: phoneNumber,
        role: AppConfig.citizenRole,
        createdAt: DateTime.now(),
        isVerified: true,
      );

      await _databaseService.saveUser(newUser);
      _currentUser = newUser;
      _userController.add(newUser);
      await _saveUserSession(newUser);
    } catch (e) {
      print('Error creating new user: $e');
      throw Exception('Failed to create user account');
    }
  }

  /// Start phone verification process
  Future<void> sendOTP(String phoneNumber) async {
    try {
      // Development bypass for testing without SMS
      if (!AppConfig.enableSMSAuth) {
        print('🔧 Development mode: SMS bypass enabled');
        _verificationId = 'dev_verification_id';
        print('OTP bypass enabled for development');
        return;
      }

      // Format phone number (ensure it starts with +)
      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        formattedPhone = '+91$formattedPhone'; // Default to India, adjust as needed
      }

      if (!AppConfig.isValidPhoneNumber(formattedPhone)) {
        throw Exception('Invalid phone number format');
      }

      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification (happens on some Android devices)
          await _signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          print('Phone verification failed: ${e.message}');
          throw Exception(_getErrorMessage(e.code));
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          print('OTP sent to $formattedPhone');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
      );
    } catch (e) {
      print('Error sending OTP: $e');
      rethrow;
    }
  }

  /// Verify OTP and complete authentication
  Future<bool> verifyOTP(String otp) async {
    try {
      if (_verificationId == null) {
        throw Exception('No verification in progress');
      }

      // Development bypass for testing
      if (!AppConfig.enableSMSAuth && _verificationId == 'dev_verification_id') {
        print('🔧 Development mode: OTP bypass - using any 6-digit code');
        if (otp.length == 6 && RegExp(r'^\d{6}$').hasMatch(otp)) {
          await _createDevelopmentUser();
          return true;
        } else {
          throw Exception('Please enter a 6-digit code (any numbers for dev mode)');
        }
      }

      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      await _signInWithCredential(credential);
      return true;
    } catch (e) {
      print('Error verifying OTP: $e');
      throw Exception('Invalid OTP. Please try again.');
    }
  }

  /// Create development user for testing
  Future<void> _createDevelopmentUser() async {
    try {
      final devUser = UserModel(
        id: 'dev_user_123',
        phone: '+919999999999',
        name: 'Development User',
        email: 'dev@example.com',
        role: AppConfig.superAdminRole, // Give super admin access for testing
        createdAt: DateTime.now(),
        isVerified: true,
      );

      await _databaseService.saveUser(devUser);
      _currentUser = devUser;
      _userController.add(devUser);
      await _saveUserSession(devUser);
      print('🔧 Development user created with super admin access');
    } catch (e) {
      print('Error creating development user: $e');
      throw Exception('Failed to create development user');
    }
  }

  /// Sign in with phone auth credential
  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);
      final User? firebaseUser = userCredential.user;
      
      if (firebaseUser != null && firebaseUser.phoneNumber != null) {
        await _loadUserFromDatabase(firebaseUser.phoneNumber!);
      } else {
        throw Exception('Authentication failed');
      }
    } catch (e) {
      print('Error signing in with credential: $e');
      rethrow;
    }
  }

  /// Resend OTP
  Future<void> resendOTP(String phoneNumber) async {
    await sendOTP(phoneNumber);
  }

  /// Update user profile
  Future<void> updateProfile({
    String? name,
    String? email,
    String? address,
    String? profileImageUrl,
  }) async {
    try {
      if (_currentUser == null) {
        throw Exception('User not authenticated');
      }

      final updatedUser = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        email: email ?? _currentUser!.email,
        address: address ?? _currentUser!.address,
        profileImageUrl: profileImageUrl ?? _currentUser!.profileImageUrl,
        updatedAt: DateTime.now(),
      );

      await _databaseService.updateUser(updatedUser);
      _currentUser = updatedUser;
      _userController.add(updatedUser);
      await _saveUserSession(updatedUser);
    } catch (e) {
      print('Error updating profile: $e');
      throw Exception('Failed to update profile');
    }
  }

  /// Sign out user
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
      _currentUser = null;
      _verificationId = null;
      _resendToken = null;
      _userController.add(null);
      await _clearUserSession();
    } catch (e) {
      print('Error signing out: $e');
      throw Exception('Failed to sign out');
    }
  }

  /// Check if user is authenticated
  bool get isAuthenticated => _currentUser != null;

  /// Check if user has completed profile
  bool get hasCompletedProfile {
    return _currentUser?.name != null && _currentUser!.name!.isNotEmpty;
  }

  /// Save user session to shared preferences
  Future<void> _saveUserSession(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', user.id);
      await prefs.setString('user_phone', user.phone);
      await prefs.setString('user_role', user.role);
      if (user.name != null) {
        await prefs.setString('user_name', user.name!);
      }
      await prefs.setBool('is_authenticated', true);
    } catch (e) {
      print('Error saving user session: $e');
    }
  }

  /// Clear user session from shared preferences
  Future<void> _clearUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_id');
      await prefs.remove('user_phone');
      await prefs.remove('user_role');
      await prefs.remove('user_name');
      await prefs.setBool('is_authenticated', false);
    } catch (e) {
      print('Error clearing user session: $e');
    }
  }

  /// Load user session from shared preferences
  Future<bool> loadUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isAuthenticated = prefs.getBool('is_authenticated') ?? false;
      final userPhone = prefs.getString('user_phone');
      
      if (isAuthenticated && userPhone != null) {
        await _loadUserFromDatabase(userPhone);
        return true;
      }
      return false;
    } catch (e) {
      print('Error loading user session: $e');
      return false;
    }
  }

  /// Delete user account (admin only or self-delete)
  Future<void> deleteAccount() async {
    try {
      if (_currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Delete Firebase user
      final firebaseUser = _firebaseAuth.currentUser;
      if (firebaseUser != null) {
        await firebaseUser.delete();
      }

      // Clear local data
      await signOut();
    } catch (e) {
      print('Error deleting account: $e');
      throw Exception('Failed to delete account');
    }
  }

  /// Get user error message from Firebase error code
  String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'invalid-phone-number':
        return 'Invalid phone number format';
      case 'too-many-requests':
        return 'Too many requests. Please try again later';
      case 'session-expired':
        return 'Verification session expired. Please request a new OTP';
      case 'invalid-verification-code':
        return 'Invalid verification code';
      case 'network-request-failed':
        return 'Network error. Please check your connection';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'operation-not-allowed':
        return 'Phone authentication is not enabled';
      default:
        return 'Authentication failed. Please try again';
    }
  }

  /// Get current user role
  String get userRole => _currentUser?.role ?? AppConfig.citizenRole;

  /// Check if current user is admin
  bool get isAdmin => userRole == AppConfig.adminRole || userRole == AppConfig.superAdminRole;

  /// Check if current user is sub-admin
  bool get isSubAdmin => userRole == AppConfig.subAdminRole;

  /// Check if current user has admin privileges
  bool get hasAdminPrivileges => isAdmin || isSubAdmin;

  /// Dispose resources
  void dispose() {
    _userController.close();
  }

  // ADMIN METHODS (for admin panel)

  /// Get all users (admin only)
  Future<List<UserModel>> getAllUsers() async {
    if (!hasAdminPrivileges) {
      throw Exception('Access denied');
    }
    
    // TODO: Implement get all users from database
    // This would need to be added to DatabaseService
    throw UnimplementedError('Get all users not implemented yet');
  }

  /// Update user role (super admin only)
  Future<void> updateUserRole(String userId, String newRole) async {
    if (userRole != AppConfig.superAdminRole) {
      throw Exception('Access denied');
    }

    // TODO: Implement role update in database
    throw UnimplementedError('Update user role not implemented yet');
  }

  /// Block/unblock user (admin only)
  Future<void> toggleUserStatus(String userId, bool isBlocked) async {
    if (!hasAdminPrivileges) {
      throw Exception('Access denied');
    }

    // TODO: Implement user blocking in database
    throw UnimplementedError('Toggle user status not implemented yet');
  }
}
