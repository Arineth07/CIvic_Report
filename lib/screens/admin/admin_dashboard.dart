import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../auth/auth_service.dart';
import '../../database/database_service.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../config/app_config.dart';
import '../../widgets/report_card.dart';
import 'report_management_screen.dart';
import 'user_management_screen.dart';
import 'analytics_screen.dart';
import 'penalties_screen.dart';

/// Admin dashboard with comprehensive features
/// Supports role-based access control and advanced analytics
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final DatabaseService _databaseService = DatabaseService();

  late TabController _tabController;

  // Dashboard data
  Map<String, int> _reportStats = {};
  Map<String, int> _categoryStats = {};
  List<ReportModel> _recentReports = [];
  List<ReportModel> _criticalReports = [];
  Map<String, dynamic> _performanceMetrics = {};

  bool _isLoading = true;
  String _selectedTimePeriod = 'week';

  final List<String> _timePeriods = ['week', 'month', 'quarter', 'year'];

  @override
  void initState() {
    super.initState();
    _initializeTabs();
    _checkAccessAndLoadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Initialize tab controller based on user role
  void _initializeTabs() {
    int tabCount = 3; // Default: Overview, Reports, Analytics

    if (_authService.userRole == AppConfig.superAdminRole) {
      tabCount = 5; // Add User Management and Penalties
    } else if (_authService.isAdmin) {
      tabCount = 4; // Add Penalties
    }

    _tabController = TabController(length: tabCount, vsync: this);
  }

  /// Check admin access and load data
  Future<void> _checkAccessAndLoadData() async {
    try {
      if (!_authService.hasAdminPrivileges) {
        _showAccessDeniedDialog();
        return;
      }

      await _loadDashboardData();
    } catch (e) {
      print('Error loading dashboard: $e');
      _showErrorSnackBar('Failed to load dashboard data');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Load comprehensive dashboard data
  Future<void> _loadDashboardData() async {
    try {
      // Load basic statistics
      final stats = await _databaseService.getReportStatistics();
      final categoryStats = await _databaseService.getReportsByCategory();

      // Load recent reports (last 10)
      final allReports = await _databaseService.getAllReports(limit: 50);
      final recentReports = allReports.take(10).toList();

      // Load critical reports (priority 4-5)
      final criticalReports =
          allReports.where((report) => report.priority >= 4).take(5).toList();

      // Calculate performance metrics
      final performanceMetrics = await _calculatePerformanceMetrics(allReports);

      if (mounted) {
        setState(() {
          _reportStats = stats;
          _categoryStats = categoryStats;
          _recentReports = recentReports;
          _criticalReports = criticalReports;
          _performanceMetrics = performanceMetrics;
        });
      }
    } catch (e) {
      print('Error loading dashboard data: $e');
      rethrow;
    }
  }

  /// Calculate performance metrics for analytics
  Future<Map<String, dynamic>> _calculatePerformanceMetrics(
      List<ReportModel> reports) async {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    final reportsThisWeek =
        reports.where((r) => r.createdAt.isAfter(weekAgo)).length;
    final completedThisWeek = reports
        .where((r) =>
            r.createdAt.isAfter(weekAgo) &&
            r.status == AppConfig.statusCompleted)
        .length;

    final completionRate = reportsThisWeek > 0
        ? (completedThisWeek / reportsThisWeek * 100).round()
        : 0;

    // Calculate average resolution time (mock data for now)
    const avgResolutionHours =
        48; // TODO: Calculate from actual completion times

    return {
      'reportsThisWeek': reportsThisWeek,
      'completedThisWeek': completedThisWeek,
      'completionRate': completionRate,
      'avgResolutionHours': avgResolutionHours,
      'totalReports': reports.length,
      'pendingReports': reports
          .where((r) =>
              r.status == AppConfig.statusReported ||
              r.status == AppConfig.statusNew)
          .length,
    };
  }

  /// Refresh dashboard data
  Future<void> _refreshData() async {
    setState(() {
      _isLoading = true;
    });
    await _loadDashboardData();
    setState(() {
      _isLoading = false;
    });
  }

  /// Show access denied dialog
  void _showAccessDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Access Denied'),
        content: const Text(
            'You do not have permission to access the admin dashboard.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Show error snackbar
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// Show success snackbar
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading admin dashboard...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Admin Dashboard'),
            Text(
              _authService.userRole.replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          // Time period filter
          PopupMenuButton<String>(
            icon: const Icon(Icons.date_range),
            onSelected: (value) {
              setState(() {
                _selectedTimePeriod = value;
              });
              _refreshData();
            },
            itemBuilder: (context) => _timePeriods.map((period) {
              return PopupMenuItem(
                value: period,
                child: Text(period.toUpperCase()),
              );
            }).toList(),
          ),

          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Refresh Data',
          ),

          // Settings menu
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'export':
                  _showErrorSnackBar('Export feature coming soon');
                  break;
                case 'settings':
                  _showErrorSnackBar('Settings coming soon');
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export Data'),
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
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: [
            const Tab(
              icon: Icon(Icons.dashboard),
              text: 'Overview',
            ),
            const Tab(
              icon: Icon(Icons.list_alt),
              text: 'Reports',
            ),
            const Tab(
              icon: Icon(Icons.analytics),
              text: 'Analytics',
            ),
            if (_authService.isAdmin)
              const Tab(
                icon: Icon(Icons.gavel),
                text: 'Penalties',
              ),
            if (_authService.userRole == AppConfig.superAdminRole)
              const Tab(
                icon: Icon(Icons.people),
                text: 'Users',
              ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          ReportManagementScreen(
            onReportUpdated: _refreshData,
          ),
          AnalyticsScreen(
            reportStats: _reportStats,
            categoryStats: _categoryStats,
            performanceMetrics: _performanceMetrics,
            timePeriod: _selectedTimePeriod,
          ),
          if (_authService.isAdmin)
            PenaltiesScreen(
              canAddPenalty: _authService.userRole == AppConfig.superAdminRole,
              onPenaltyAdded: _refreshData,
            ),
          if (_authService.userRole == AppConfig.superAdminRole)
            const UserManagementScreen(),
        ],
      ),
    );
  }

  /// Build overview tab with key metrics and charts
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome card
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.indigo,
                        child: Text(
                          _authService.currentUser?.name
                                  ?.substring(0, 1)
                                  .toUpperCase() ??
                              'A',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome, ${_authService.currentUser?.name ?? 'Admin'}!',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _authService.userRole
                                  .replaceAll('_', ' ')
                                  .toUpperCase(),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green[200]!),
                        ),
                        child: Text(
                          'Online',
                          style: TextStyle(
                            color: Colors.green[700],
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Last updated: ${DateTime.now().toString().substring(0, 16)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Key metrics grid
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            children: [
              _buildMetricCard(
                'Total Reports',
                _performanceMetrics['totalReports']?.toString() ?? '0',
                Icons.assignment,
                Colors.blue,
                '+12% vs last week',
              ),
              _buildMetricCard(
                'Completion Rate',
                '${_performanceMetrics['completionRate'] ?? 0}%',
                Icons.trending_up,
                Colors.green,
                'Good performance',
              ),
              _buildMetricCard(
                'Pending Reports',
                _performanceMetrics['pendingReports']?.toString() ?? '0',
                Icons.pending_actions,
                Colors.orange,
                'Needs attention',
              ),
              _buildMetricCard(
                'Avg Resolution',
                '${_performanceMetrics['avgResolutionHours'] ?? 0}h',
                Icons.timer,
                Colors.purple,
                'Within SLA',
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Charts section
          Row(
            children: [
              // Status distribution pie chart
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status Distribution',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 200,
                          child: _reportStats.isEmpty
                              ? const Center(child: Text('No data available'))
                              : PieChart(_buildPieChartData()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Category breakdown
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Top Categories',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 200,
                          child: _categoryStats.isEmpty
                              ? const Center(child: Text('No data available'))
                              : _buildCategoryList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Critical reports section
          if (_criticalReports.isNotEmpty) ...[
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.priority_high, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Critical Reports',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            _tabController
                                .animateTo(1); // Switch to Reports tab
                          },
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ..._criticalReports.take(3).map(
                          (report) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ReportCard(
                              report: report,
                              onTap: () {
                                // TODO: Navigate to report details
                              },
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Recent activity
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.history, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text(
                        'Recent Activity',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          _tabController.animateTo(1); // Switch to Reports tab
                        },
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ..._recentReports.take(5).map(
                        (report) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(report.status),
                            radius: 12,
                          ),
                          title: Text(
                            report.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${report.category} • ${report.statusText}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            _formatDate(report.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build metric card widget
  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build pie chart data for status distribution
  PieChartData _buildPieChartData() {
    final sections = _reportStats.entries.map((entry) {
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}',
        color: _getStatusColor(entry.key),
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return PieChartData(
      sections: sections,
      centerSpaceRadius: 40,
      sectionsSpace: 2,
    );
  }

  /// Build category list widget
  Widget _buildCategoryList() {
    final sortedCategories = _categoryStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: sortedCategories.take(5).map((entry) {
        final percentage = _categoryStats.values.isEmpty
            ? 0
            : (entry.value /
                    _categoryStats.values.reduce((a, b) => a + b) *
                    100)
                .round();

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  entry.key,
                  style: const TextStyle(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 2,
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[400]!),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${entry.value}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// Get color for status
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'new':
      case 'reported':
        return Colors.orange;
      case 'assigned':
        return Colors.blue;
      case 'in_progress':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
