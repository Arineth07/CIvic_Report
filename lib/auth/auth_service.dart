import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final firebase_auth.FirebaseAuth _firebaseAuth = firebase_auth.FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  firebase_auth.User? get currentUser {
    try {
      return _firebaseAuth.currentUser;
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }
  
  bool get isLoggedIn {
    try {
      return currentUser != null;
    } catch (e) {
      print('Error checking login status: $e');
      return false;
    }
  }

  // User role management
  String _userRole = 'citizen';
  String get userRole => _userRole;

  // Phone number authentication
  Future<String> sendOTP(String phoneNumber) async {
    try {
      print('Attempting to send OTP to: $phoneNumber'); // Debug print
      
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (firebase_auth.PhoneAuthCredential credential) async {
          print('Auto-verification completed'); // Debug print
          await _firebaseAuth.signInWithCredential(credential);
        },
        verificationFailed: (firebase_auth.FirebaseAuthException e) {
          print('Verification failed: ${e.code} - ${e.message}'); // Debug print
          throw Exception('Verification failed: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          print('Code sent successfully, verification ID: $verificationId'); // Debug print
          // Store verification ID for later use
          _verificationId = verificationId;
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          print('Code auto-retrieval timeout'); // Debug print
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
      return 'OTP sent successfully';
    } catch (e) {
      print('Send OTP error: $e'); // Debug print
      throw Exception('Failed to send OTP: $e');
    }
  }

  String? _verificationId;

  Future<bool> verifyOTP(String otp) async {
    try {
      if (_verificationId == null) {
        throw Exception('No verification ID found');
      }

      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      
      if (userCredential.user != null) {
        await _saveUserData(userCredential.user!);
        return true;
      }
      return false;
    } catch (e) {
      throw Exception('OTP verification failed: $e');
    }
  }

  Future<void> _saveUserData(firebase_auth.User user) async {
    try {
      // Check if user exists in Supabase
      final existingUser = await _supabase
          .from('users')
          .select()
          .eq('phone_number', user.phoneNumber ?? '')
          .maybeSingle();

      if (existingUser == null) {
        // Create new user in Supabase
        await _supabase.from('users').insert({
          'id': user.uid,
          'phone_number': user.phoneNumber ?? '',
          'role': 'citizen',
          'created_at': DateTime.now().toIso8601String(),
          'is_active': true,
        });
        _userRole = 'citizen';
      } else {
        _userRole = existingUser['role'] ?? 'citizen';
      }

      // Save to local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_id', user.uid);
      await prefs.setString('phone_number', user.phoneNumber ?? '');
      await prefs.setString('user_role', _userRole);
    } catch (e) {
      print('Error saving user data: $e');
    }
  }

  Future<void> loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      final phoneNumber = prefs.getString('phone_number');
      final userRole = prefs.getString('user_role');

      if (userId != null && phoneNumber != null && userRole != null) {
        _userRole = userRole;
        // Verify user still exists in Supabase
        final user = await _supabase
            .from('users')
            .select()
            .eq('id', userId)
            .maybeSingle();
        
        if (user != null && user['is_active'] == true) {
          return;
        }
      }
      
      // If no valid user data, sign out
      await signOut();
    } catch (e) {
      print('Error loading user data: $e');
      await signOut();
    }
  }

  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      _userRole = 'citizen';
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  Future<bool> updateUserRole(String newRole) async {
    try {
      if (currentUser == null) return false;
      
      await _supabase
          .from('users')
          .update({'role': newRole})
          .eq('id', currentUser!.uid);
      
      _userRole = newRole;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_role', newRole);
      
      return true;
    } catch (e) {
      print('Error updating user role: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      if (currentUser == null) return null;
      
      final user = await _supabase
          .from('users')
          .select()
          .eq('id', currentUser!.uid)
          .maybeSingle();
      
      return user;
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }
}
