import 'package:flutter/material.dart';
import 'report_screen.dart';
import 'screens/crowdsourcing_screen.dart';
import 'screens/user_profile_screen.dart';
import 'screens/debug_screen.dart';
import 'auth/mock_auth_service.dart';
import 'widgets/error_widget.dart';
import 'database/local_database.dart';
import 'screens/local_reports_screen.dart';
import 'screens/local_admin_panel.dart';
import 'screens/admin_login_screen.dart';
import 'screens/report_detail_screen.dart';

class NewHomeScreen extends StatefulWidget {
  const NewHomeScreen({super.key});

  @override
  State<NewHomeScreen> createState() => _NewHomeScreenState();
}

class _NewHomeScreenState extends State<NewHomeScreen> {
  late Future<List<Map<String, dynamic>>> _reportsFuture;
    final MockAuthService _authService = MockAuthService();

  @override
  void initState() {
    super.initState();
    _reportsFuture = _getReports();
  }

  Future<List<Map<String, dynamic>>> _getReports() async {
    try {
      final data = await LocalDatabase.instance.fetchReports(limit: 100);
      return data;
    } catch (e) {
      print('Error fetching local reports: $e');
      return [];
    }
  }

  List<Map<String, dynamic>> _mockReports() {
    final now = DateTime.now();
    return [
      {
        'id': 'mock-1',
        'title': 'Garbage pile near park',
        'description': 'Large garbage accumulation requiring cleanup.',
        'ai_generated_description': 'AI: Garbage accumulation detected near a public area; potential health hazard.',
        'category': 'Garbage',
        'status': 'submitted',
        'priority': 'medium',
        'image_url': 'https://picsum.photos/seed/garbage/400/300',
        'latitude': 12.9716,
        'longitude': 77.5946,
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        'phone_number': '+910000000001'
      },
      {
        'id': 'mock-2',
        'title': 'Pothole on main road',
        'description': 'Dangerous pothole causing traffic issues.',
        'ai_generated_description': 'AI: Significant pothole observed; risk to vehicles and pedestrians.',
        'category': 'Road Damage',
        'status': 'in_progress',
        'priority': 'high',
        'image_url': 'https://picsum.photos/seed/pothole/400/300',
        'latitude': 19.0760,
        'longitude': 72.8777,
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
        'phone_number': '+910000000002'
      },
      {
        'id': 'mock-3',
        'title': 'Broken street light',
        'description': 'Street light not working for 3 days.',
        'ai_generated_description': 'AI: Street lighting outage; reduced visibility and safety at night.',
        'category': 'Street Light',
        'status': 'completed',
        'priority': 'low',
        'image_url': 'https://picsum.photos/seed/light/400/300',
        'latitude': 28.7041,
        'longitude': 77.1025,
        'created_at': now.subtract(const Duration(days: 3)).toIso8601String(),
        'phone_number': '+910000000003'
      },
    ];
  }

  Future<void> _refresh() async {
    setState(() {
      _reportsFuture = _getReports();
    });
  }

  Future<void> _showAdminLogin() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminLoginScreen(),
      ),
    );

    if (result == true && mounted) {
      // Login was successful, navigate to admin panel
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const LocalAdminPanel(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userRole = _authService.userRole;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Civic Report System'),
        backgroundColor: Colors.green.shade800,
        actions: [
          // Debug button
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bug_report,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DebugScreen(),
                  ),
                );
              },
              tooltip: 'Debug Database',
            ),
          ),
          // Admin button in corner
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.admin_panel_settings,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              onPressed: _showAdminLogin,
              tooltip: 'Admin Panel',
            ),
          ),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome to Civic Report',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Report issues and track progress in your community',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Quick Actions Section
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    'Report Issue',
                    'Submit a new civic issue',
                    Icons.add_a_photo,
                    Colors.blue,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ReportScreen(),
                        ),
                      ).then((_) => _refresh());
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildActionCard(
                    context,
                    'View Reports',
                    'See all submitted reports',
                    Icons.list_alt,
                    Colors.orange,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LocalReportsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    context,
                    'Crowdsourcing',
                    'View community reports',
                    Icons.people,
                    Colors.purple,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CrowdsourcingScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildActionCard(
                    context,
                    'Profile',
                    'Manage your profile',
                    Icons.person,
                    Colors.green,
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UserProfileScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            
            // Recent Reports Section
            const Text(
              'Recent Reports',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Show recent reports or empty state
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _reportsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return AppErrorWidget(
                    message: 'Failed to load reports: ${snapshot.error}',
                    onRetry: _refresh,
                  );
                }
                
                final reports = snapshot.data!;
                if (reports.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No reports yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Be the first to submit a civic issue!',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                
                return Column(
                  children: reports.take(3).map((report) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(report['status']),
                          child: Icon(
                            _getStatusIcon(report['status']),
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          'Status: ${report['status'] ?? 'N/A'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Reported on: ${report['created_at'] != null ? report['created_at'].substring(0, 10) : 'Unknown date'}'
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReportDetailScreen(report: report),
                            ),
                          );
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  void _showReportsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          height: 400,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'All Reports',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _reportsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    
                    final reports = snapshot.data!;
                    if (reports.isEmpty) {
                      return const Center(child: Text('No reports found'));
                    }
                    
                    return ListView.builder(
                      itemCount: reports.length,
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(report['status']),
                            child: Icon(
                              _getStatusIcon(report['status']),
                              color: Colors.white,
                            ),
                          ),
                          title: Text('Status: ${report['status'] ?? 'N/A'}'),
                          subtitle: Text('Date: ${report['created_at']?.substring(0, 10) ?? 'Unknown'}'),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Color _getStatusColor(String? status) {
    switch (status) {
      case 'submitted':
        return Colors.blue;
      case 'in_progress':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
  
  IconData _getStatusIcon(String? status) {
    switch (status) {
      case 'submitted':
        return Icons.send;
      case 'in_progress':
        return Icons.work;
      case 'completed':
        return Icons.check;
      case 'rejected':
        return Icons.close;
      default:
        return Icons.help;
    }
  }
}
