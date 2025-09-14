import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'auth/auth_service.dart';

class TestPhoneAuthScreen extends StatefulWidget {
  const TestPhoneAuthScreen({super.key});

  @override
  State<TestPhoneAuthScreen> createState() => _TestPhoneAuthScreenState();
}

class _TestPhoneAuthScreenState extends State<TestPhoneAuthScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _verificationId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Phone Auth'),
        backgroundColor: Colors.green.shade800,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Test Phone Authentication',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            // Phone Number Input
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number (with country code)',
                hintText: '+1234567890',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            
            // Send OTP Button
            ElevatedButton(
              onPressed: _isLoading ? null : _sendOTP,
              child: _isLoading 
                ? const CircularProgressIndicator()
                : const Text('Send OTP'),
            ),
            const SizedBox(height: 20),
            
            // OTP Input (only show after sending OTP)
            if (_verificationId != null) ...[
              TextField(
                controller: _otpController,
                decoration: const InputDecoration(
                  labelText: 'Enter OTP',
                  hintText: '123456',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              // Verify OTP Button
              ElevatedButton(
                onPressed: _verifyOTP,
                child: const Text('Verify OTP'),
              ),
            ],
            
            const SizedBox(height: 20),
            
            // Debug Info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Debug Info:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Current User: ${_authService.currentUser?.phoneNumber ?? "None"}'),
                  Text('Is Logged In: ${_authService.isLoggedIn}'),
                  Text('Verification ID: ${_verificationId ?? "None"}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendOTP() async {
    if (_phoneController.text.isEmpty) {
      _showSnackBar('Please enter phone number', Colors.red);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('Sending OTP to: ${_phoneController.text}');
      
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _phoneController.text,
        verificationCompleted: (firebase_auth.PhoneAuthCredential credential) async {
          print('Auto-verification completed');
          await FirebaseAuth.instance.signInWithCredential(credential);
          _showSnackBar('Auto-verification successful!', Colors.green);
        },
        verificationFailed: (firebase_auth.FirebaseAuthException e) {
          print('Verification failed: ${e.code} - ${e.message}');
          _showSnackBar('Verification failed: ${e.message}', Colors.red);
        },
        codeSent: (String verificationId, int? resendToken) {
          print('Code sent! Verification ID: $verificationId');
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
          _showSnackBar('OTP sent successfully!', Colors.green);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          print('Auto-retrieval timeout');
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      print('Error sending OTP: $e');
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error: $e', Colors.red);
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpController.text.isEmpty) {
      _showSnackBar('Please enter OTP', Colors.red);
      return;
    }

    if (_verificationId == null) {
      _showSnackBar('No verification ID found', Colors.red);
      return;
    }

    try {
      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otpController.text,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      _showSnackBar('Verification successful!', Colors.green);
      setState(() {}); // Refresh UI
    } catch (e) {
      print('Error verifying OTP: $e');
      _showSnackBar('Verification failed: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }
}
