import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/enhanced_report_screen.dart';
import 'screens/admin_dashboard.dart';
import 'auth/mock_auth_service.dart';
import 'widgets/error_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // A variable to hold the future that fetches our data
  late Future<List<Map<String, dynamic>>> _reportsFuture;
  final supabase = Supabase.instance.client;
  final MockAuthService _authService = MockAuthService(); // Using mock auth for now

  @override
  void initState() {
    super.initState();
    // Fetch the data when the widget is first created
    _reportsFuture = _getReports();
  }

  // Function to fetch data from the 'reports' table
  Future<List<Map<String, dynamic>>> _getReports() async {
    final data = await supabase
        .from('reports')
        .select()
        .order('created_at', ascending: false); // Show newest first
    return data;
  }

  // Function to be called by the RefreshIndicator
  Future<void> _refresh() async {
    setState(() {
      _reportsFuture = _getReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userRole = _authService.userRole;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Civic Report System'),
        backgroundColor: Colors.green.shade800,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await _authService.signOut();
              if (mounted) {
                navigator.pushReplacementNamed('/');
              }
            },
          ),
        ],
      ),
      // Use a FutureBuilder to handle loading/error/data states
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          // 1. If we are still waiting for data, show a loading spinner
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2. If there was an error
          if (snapshot.hasError) {
            return AppErrorWidget(
              message: 'Failed to load reports: ${snapshot.error}',
              onRetry: _refresh,
            );
          }
          // 3. If data is loaded successfully
          final reports = snapshot.data!;
          if (reports.isEmpty) {
            return EmptyStateWidget(
              message: "No reports found. Be the first to submit one!",
              icon: Icons.assignment_outlined,
              action: FloatingActionButton(
                onPressed: () {
                  Widget targetScreen;
                  if (userRole == 'admin' || userRole == 'superadmin') {
                    targetScreen = const AdminDashboard();
                  } else {
                    targetScreen = const EnhancedReportScreen();
                  }
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => targetScreen),
                  ).then((_) => _refresh());
                },
                child: const Icon(Icons.add),
              ),
            );
          }

          // Use a RefreshIndicator to allow pull-to-refresh
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final report = reports[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    // Use Image.network to load the image from the URL
                    leading: Image.network(
                      report['image_url'],
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      // Show a placeholder while loading
                      loadingBuilder: (context, child, progress) {
                        return progress == null
                            ? child
                            : const SizedBox(width: 80, height: 80, child: Center(child: CircularProgressIndicator()));
                      },
                    ),
                    title: Text(
                      'Status: ${report['status'] ?? 'N/A'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Reported on: ${report['created_at'] != null ? report['created_at'].substring(0, 10) : 'Unknown date'}'
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      // Floating action button to navigate to the appropriate screen
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Widget targetScreen;
          if (userRole == 'admin' || userRole == 'superadmin') {
            targetScreen = const AdminDashboard();
          } else {
            targetScreen = const EnhancedReportScreen();
          }
          
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => targetScreen),
          ).then((_) => _refresh());
        },
        backgroundColor: Colors.green,
        child: Icon(userRole == 'admin' || userRole == 'superadmin' 
            ? Icons.admin_panel_settings 
            : Icons.add),
      ),
    );
  }
}