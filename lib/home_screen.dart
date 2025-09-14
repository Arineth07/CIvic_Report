import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'services/auth_service.dart';
import 'database/database_service.dart';
import 'models/report_model.dart';
import 'models/user_model.dart';
import 'models/community_model.dart';
import 'models/task_model.dart';
import 'config/app_config.dart';
import 'screens/report_screen.dart';
import 'screens/auth/phone_auth_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/user_profile_screen.dart';
import 'widgets/colorful_panels.dart';

/// Main dashboard screen for citizens
/// Features: My Reports, Completed Nearby, Community Engagement
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final DatabaseService _databaseService = DatabaseService();

  late TabController _tabController;
  UserModel? _currentUser;
  Position? _currentPosition;

  List<ReportModel> _myReports = [];
  List<ReportModel> _nearbyReports = [];
  List<ReportModel> _communityReports = [];
  List<CommunityModel> _communityTasks = [];
  List<TaskModel> _nearbyTasks = [];

  bool _isLoading = true;
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _initializeData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Initialize user data and load reports
  Future<void> _initializeData() async {
    try {
      _currentUser = _authService.currentUser;
      if (_currentUser == null) {
        _navigateToAuth();
        return;
      }

      await _loadReports();
      await _loadCommunityTasks();
      await _getCurrentLocation();
    } catch (e) {
      print('Error initializing data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Load all types of reports
  Future<void> _loadReports() async {
    if (_currentUser == null) return;

    try {
      // Load user's reports
      final myReports = await _databaseService.getUserReports(_currentUser!.id);

      // Load community reports for engagement
      final communityReports = await _databaseService.getCommunityReports(
        limit: 20,
      );

      if (mounted) {
        setState(() {
          _myReports = myReports;
          _communityReports = communityReports;
        });
      }

      // Load nearby reports if we have location
      if (_currentPosition != null) {
        await _loadNearbyReports();
      }
    } catch (e) {
      print('Error loading reports: $e');
    }
  }

  /// Load community tasks and nearby tasks
  Future<void> _loadCommunityTasks() async {
    try {
      // Initialize new database tables if needed
      await _databaseService.initializeNewTables();

      // Load community tasks
      final communityTasks = await _databaseService.getCommunityTasks(
        limit: 10,
        status: 'open',
      );

      if (mounted) {
        setState(() {
          _communityTasks = communityTasks;
        });
      }
    } catch (e) {
      print('Error loading community tasks: $e');
    }
  }

  /// Load nearby tasks
  Future<void> _loadNearbyTasks() async {
    if (_currentPosition == null) return;

    try {
      final nearbyTasks = await _databaseService.getNearbyTasks(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        limit: 10,
        status: 'available',
      );

      if (mounted) {
        setState(() {
          _nearbyTasks = nearbyTasks;
        });
      }
    } catch (e) {
      print('Error loading nearby tasks: $e');
    }
  }

  /// Get current location for nearby reports
  Future<void> _getCurrentLocation() async {
    if (!AppConfig.enableLocationTracking) return;

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );

      setState(() {
        _currentPosition = position;
      });

      await _loadNearbyReports();
      await _loadNearbyTasks();
    } catch (e) {
      print('Error getting location: $e');
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  /// Load nearby completed reports
  Future<void> _loadNearbyReports() async {
    if (_currentPosition == null) return;

    try {
      final nearbyReports = await _databaseService.getNearbyCompletedReports(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        limit: 15,
      );

      if (mounted) {
        setState(() {
          _nearbyReports = nearbyReports;
        });
      }
    } catch (e) {
      print('Error loading nearby reports: $e');
    }
  }

  /// Navigate to authentication screen
  void _navigateToAuth() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const PhoneAuthScreen()),
      (route) => false,
    );
  }

  /// Refresh all data
  Future<void> _refreshData() async {
    await _loadReports();
    await _loadCommunityTasks();
    if (_currentPosition != null) {
      await _loadNearbyReports();
      await _loadNearbyTasks();
    }
  }

  /// Navigate to report screen
  Future<void> _navigateToReportScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ReportScreen()),
    );

    if (result == true) {
      // Report was submitted successfully, refresh data
      await _refreshData();
    }
  }

  /// Sign out user
  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        _navigateToAuth();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error signing out: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConfig.appName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (_currentUser?.name != null)
              Text(
                'Hello, ${_currentUser!.name!}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
          ],
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          // Admin dashboard access for admins
          if (_authService.hasAdminPrivileges)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminDashboard(),
                  ),
                );
              },
              tooltip: 'Admin Dashboard',
            ),

          // Settings/Profile menu
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'profile':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UserProfileScreen(),
                    ),
                  );
                  break;
                case 'settings':
                  // TODO: Navigate to settings screen
                  break;
                case 'logout':
                  await _signOut();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: ListTile(
                  leading: Icon(Icons.person),
                  title: Text('Profile'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings),
                  title: Text('Settings'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout, color: Colors.red),
                  title: Text('Sign Out', style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.assignment), text: 'My Reports'),
            Tab(icon: Icon(Icons.location_on), text: 'Nearby'),
            Tab(icon: Icon(Icons.people), text: 'Community'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMyReportsTab(),
          _buildNearbyTab(),
          _buildCommunityTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToReportScreen,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Report Issue'),
      ),
    );
  }

  /// Build My Reports tab
  Widget _buildMyReportsTab() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: _myReports.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No reports yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap the button below to report your first civic issue',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _myReports.length,
              itemBuilder: (context, index) {
                return ReportPanel(
                  report: _myReports[index],
                  showDistance: false,
                  onTap: () {
                    // TODO: Navigate to report details
                  },
                );
              },
            ),
    );
  }

  /// Build Nearby tab
  Widget _buildNearbyTab() {
    return RefreshIndicator(
      onRefresh: () async {
        await _getCurrentLocation();
        await _refreshData();
      },
      child: Column(
        children: [
          // Location status bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Row(
              children: [
                Icon(Icons.location_on, color: Colors.blue[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentPosition != null
                        ? 'Showing completed reports within ${AppConfig.nearbyRadius}km'
                        : 'Location not available',
                    style: TextStyle(color: Colors.blue[700], fontSize: 14),
                  ),
                ),
                if (_isLoadingLocation)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.blue[700]!,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Reports list
          Expanded(
            child: _nearbyReports.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _currentPosition == null
                              ? Icons.location_off
                              : Icons.location_on_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _currentPosition == null
                              ? 'Location required'
                              : 'No nearby completed reports',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _currentPosition == null
                              ? 'Enable location to see completed reports near you'
                              : 'Check back later for updates',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Nearby completed reports section
                      if (_nearbyReports.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          color: Colors.green.shade50,
                          child: Text(
                            'Completed Reports Nearby',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _nearbyReports.length,
                            itemBuilder: (context, index) {
                              return ReportPanel(
                                report: _nearbyReports[index],
                                showDistance: true,
                                currentPosition: _currentPosition,
                                onTap: () {
                                  // TODO: Navigate to report details
                                },
                              );
                            },
                          ),
                        ),
                      ],

                      // Nearby tasks section
                      if (_nearbyTasks.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          color: Colors.purple.shade50,
                          child: Text(
                            'Available Tasks Nearby',
                            style: TextStyle(
                              color: Colors.purple.shade700,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _nearbyTasks.length,
                            itemBuilder: (context, index) {
                              return TaskPanel(
                                task: _nearbyTasks[index],
                                currentUserId: _currentUser?.id,
                                onTap: () {
                                  // TODO: Navigate to task details
                                },
                                onTakeTask: (taskId) async {
                                  try {
                                    if (_currentUser?.id != null) {
                                      await _databaseService.assignTask(
                                        taskId,
                                        _currentUser!.id,
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Task assigned successfully!',
                                          ),
                                        ),
                                      );
                                      await _loadNearbyTasks();
                                    }
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Error assigning task: $e',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        ),
                      ],

                      // Empty state when no content
                      if (_nearbyReports.isEmpty && _nearbyTasks.isEmpty)
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _currentPosition == null
                                      ? Icons.location_off
                                      : Icons.location_on_outlined,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _currentPosition == null
                                      ? 'Location required'
                                      : 'Nothing nearby right now',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _currentPosition == null
                                      ? 'Enable location to see nearby content'
                                      : 'Check back later for updates',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// Build Community tab
  Widget _buildCommunityTab() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: Column(
        children: [
          // Community info bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.orange[50],
            child: Row(
              children: [
                Icon(Icons.people, color: Colors.orange[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recent community reports - help prioritize by engaging',
                    style: TextStyle(color: Colors.orange[700], fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          // Community content
          Expanded(
            child: Column(
              children: [
                // Community reports section
                if (_communityReports.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    color: Colors.blue.shade50,
                    child: Text(
                      'Community Reports',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _communityReports.length,
                      itemBuilder: (context, index) {
                        return ReportPanel(
                          report: _communityReports[index],
                          showDistance: false,
                          showUpvoteButton: true,
                          currentUserId: _currentUser?.id,
                          onTap: () {
                            // TODO: Navigate to report details
                          },
                          onUpvote: (reportId) {
                            // TODO: Handle upvote
                          },
                        );
                      },
                    ),
                  ),
                ],

                // Community tasks section
                if (_communityTasks.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    color: Colors.green.shade50,
                    child: Text(
                      'Community Volunteer Tasks',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _communityTasks.length,
                      itemBuilder: (context, index) {
                        return CommunityPanel(
                          community: _communityTasks[index],
                          currentUserId: _currentUser?.id,
                          onTap: () {
                            // TODO: Navigate to community task details
                          },
                          onJoin: (taskId) async {
                            try {
                              if (_currentUser?.id != null) {
                                await _databaseService.joinCommunityTask(
                                  taskId,
                                  _currentUser!.id,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Joined community task successfully!',
                                    ),
                                  ),
                                );
                                await _loadCommunityTasks();
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error joining task: $e'),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],

                // Empty state
                if (_communityReports.isEmpty && _communityTasks.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No community content',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Community reports and tasks will appear here',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
