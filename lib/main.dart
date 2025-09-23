import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:civic_report_app/new_home_screen.dart';
import 'package:civic_report_app/auth/mock_phone_auth_screen.dart';
import 'package:civic_report_app/auth/mock_auth_service.dart';
import 'package:civic_report_app/database/local_database.dart';
import 'package:civic_report_app/firebase_options.dart';
import 'package:civic_report_app/supabase_credentials.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    print('Firebase initialization error: $e');
  }

  try {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  } catch (e) {
    print('Supabase initialization error: $e');
  }

  await MockAuthService().loadUserData();
  await LocalDatabase.instance.database;

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Civic Report App',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final MockAuthService _authService = MockAuthService();

  @override
  Widget build(BuildContext context) {
    // INFO: This Stream.periodic is inefficient for checking auth state.
    // It causes the app to rebuild this widget every second, consuming CPU and battery.
    // A better approach is to expose a `Stream` from your `MockAuthService`
    // (e.g., using a StreamController) that only emits new values when the
    // login state actually changes.
    //
    // Example in MockAuthService:
    // final _authController = StreamController<bool>.broadcast();
    // Stream<bool> get authStateChanges => _authController.stream;
    //
    // void login() { /* ... */ _authController.add(true); }
    // void logout() { /* ... */ _authController.add(false); }
    //
    // Then, you would use `stream: _authService.authStateChanges` below.
    return StreamBuilder<bool>(
      stream: Stream.periodic(const Duration(seconds: 1))
          .asyncMap((_) => _authService.checkLoginStatus()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == true) {
          return const NewHomeScreen();
        } else {
          return const MockPhoneAuthScreen();
        }
      },
    );
  }
}
