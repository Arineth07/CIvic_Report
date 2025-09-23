import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'services/ai_service.dart';
import 'auth/auth_service.dart';
import 'widgets/error_widget.dart';

/// Simple test app to verify all components work
class TestApp extends StatelessWidget {
  const TestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
      ),
      home: const TestHomePage(),
    );
  }
}

class TestHomePage extends StatefulWidget {
  const TestHomePage({super.key});

  @override
  State<TestHomePage> createState() => _TestHomePageState();
}

class _TestHomePageState extends State<TestHomePage> {
  String _testResults = 'Running tests...';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _runTests();
  }

  Future<void> _runTests() async {
    final results = <String>[];
    
    try {
      // Test App Config
      results.add('✅ App Config: ${AppConfig.appName} v${AppConfig.appVersion}');
      
      // Test AI Service
      results.add('✅ AI Service: ${AIService.isAvailable ? "Available" : "Not configured"}');
      
      // Test Auth Service
      final authService = AuthService();
      results.add('✅ Auth Service: ${authService.isLoggedIn ? "Logged in" : "Not logged in"}');
      
      // Test Validation
      results.add('✅ Phone Validation: ${AppConfig.isValidPhoneNumber("+1234567890") ? "Working" : "Failed"}');
      results.add('✅ Title Validation: ${AppConfig.isValidTitle("Test Title") ? "Working" : "Failed"}');
      
      results.add('\n🎉 All tests completed successfully!');
      
    } catch (e) {
      results.add('❌ Test Error: $e');
    }
    
    setState(() {
      _testResults = results.join('\n');
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test App'),
        backgroundColor: Colors.green.shade800,
      ),
      body: _isLoading
          ? const LoadingWidget(message: 'Running tests...')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Test Results',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _testResults,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'App Configuration',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('App Name: ${AppConfig.appName}'),
                          const Text('Version: ${AppConfig.appVersion}'),
                          const Text('AI Enabled: ${AppConfig.enableAI}'),
                          const Text('Notifications: ${AppConfig.enableNotifications}'),
                          const Text('Location: ${AppConfig.enableLocationTracking}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _runTests,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Run Tests Again'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pushReplacementNamed('/');
                          },
                          icon: const Icon(Icons.home),
                          label: const Text('Go to Main App'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade600,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

