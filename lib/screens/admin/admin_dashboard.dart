import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/auth_service.dart';
import '../../database/database_service.dart';
import '../../models/report_model.dart';
import '../../config/app_config.dart';
import '../../widgets/report_card.dart';

/// Admin dashboard with role-based access control and analytics
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final DatabaseService _databaseService = DatabaseService();

  late TabController _tabController;
  Map<String, int> _reportStats = {};
  Map<String, int> _categoryStats = {};
  List<ReportModel> _allReports = [];
  List<ReportModel> _filteredReports = [];
  List<Map<String, dynamic>> _penalties = [];

  String _selectedStatusFilter = 'All';
  bool _isLoading = true;

  final List<String> _statusFilters = [
    'All',
    ...AppConfig.reportStatuses.map((s) => s.split('_').map(
      (word) => word[0].toUpperCase() + word.substring(1)
    ).join(' ')),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _checkAccessAndLoadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Check admin access and load data
  Future<void> _checkAccessAndLoadData() async {
    try {
      // Check if user has admin privileges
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

  /// Load all dashboard data
  Future<void> _loadDashboardData() async {
    try {
      // Load statistics
      final stats = await _databaseService.getReportStatistics();
      final categoryStats = await _databaseService.getReportsByCategory();
      
      // Load all reports
      final reports = await _databaseService.getAllReports();
      
      // Load penalties (if super admin)
      List<Map<String, dynamic>> penalties = [];
      if (_authService.userRole == AppConfig.superAdminRole) {
        penalties = await _databaseService.getPenalties();
      }

      if (mounted) {
        setState(() {
          _reportStats = stats;
          _categoryStats = categoryStats;
          _allReports = reports;
          _filteredReports = reports;
          _penalties = penalties;
        });
      }
    } catch (e) {
      print('Error loading dashboard data: $e');
      rethrow;
    }
  }

  /// Filter reports by status
  void _filterReports(String status) {
    setState(() {
      _selectedStatusFilter = status;
      if (status == 'All') {
        _filteredReports = _allReports;
      } else {
        final statusKey = status.toLowerCase().replaceAll(' ', '_');
        _filteredReports = _allReports
            .where((report) => report.status == statusKey)
            .toList();
      }
    });
  }

  /// Update report status
  Future<void> _updateReportStatus(String reportId, String newStatus) async {
    try {
      await _databaseService.updateReportStatus(reportId, newStatus);
      await _loadDashboardData();
      _showSuccessSnackBar('Report status updated successfully');
    } catch (e) {
      print('Error updating report status: $e');
      _showErrorSnackBar('Failed to update report status');
    }
  }

  /// Add penalty (super admin only)
  Future<void> _addPenalty(String userId, String penaltyType, String reason) async {
    if (_authService.userRole != AppConfig.superAdminRole) {
      _showErrorSnackBar('Access denied');
      return;
    }

    try {
      await _databaseService.addPenalty(
        userId: userId,
        penaltyType: penaltyType,
        reason: reason,
      );
      await _loadDashboardData();
      _showSuccessSnackBar('Penalty added successfully');
    } catch (e) {
      print('Error adding penalty: $e');
      _showErrorSnackBar('Failed to add penalty');
    }
  }

  /// Show access denied dialog
  void _showAccessDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Access Denied'),
        content: const Text('You do not have permission to access the admin dashboard.'),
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
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'refresh':
                  await _loadDashboardData();
                  break;
                case 'export':
                  // TODO: Implement data export
                  _showErrorSnackBar('Export feature coming soon');
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Refresh Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export Data'),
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
              icon: Icon(Icons.list),
              text: 'Reports',
            ),
            const Tab(
              icon: Icon(Icons.analytics),
              text: 'Analytics',
            ),
            if (_authService.userRole == AppConfig.superAdminRole)
              const Tab(
                icon: Icon(Icons.gavel),
                text: 'Penalties',
              ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildReportsTab(),
          _buildAnalyticsTab(),
          if (_authService.userRole == AppConfig.superAdminRole)
            _buildPenaltiesTab(),
        ],
      ),
    );
  }

  /// Build overview tab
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
                  Text(
                    'Welcome, ${_authService.currentUser?.name ?? 'Admin'}!',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Role: ${_authService.userRole.replaceAll('_', ' ').toUpperCase()}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dashboard last updated: ${DateTime.now().toString().substring(0, 16)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Quick stats grid
          GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildStatCard(
                'Total Reports',
                _allReports.length.toString(),
                Icons.assignment,
                Colors.blue,
              ),
              _buildStatCard(
                'Pending',
                ((_reportStats[AppConfig.statusReported] ?? 0) +
                    (_reportStats[AppConfig.statusNew] ?? 0)).toString(),
                Icons.pending,
                Colors.orange,
              ),
              _buildStatCard(
                'In Progress',
                ((_reportStats[AppConfig.statusAssigned] ?? 0) +
                    (_reportStats[AppConfig.statusInProgress] ?? 0)).toString(),
                Icons.construction,
                Colors.purple,
              ),
              _buildStatCard(
                'Completed',
                (_reportStats[AppConfig.statusCompleted] ?? 0).toString(),
                Icons.check_circle,
                Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Recent reports
          const Text(
            'Recent Reports',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          ..._allReports.take(3).map((report) => ReportCard(
            report: report,
            onTap: () {
              // TODO: Navigate to report details
            },
          )),
        ],
      ),
    );
  }

  /// Build stat card
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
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
          ],
        ),
      ),
    );
  }

  /// Build reports management tab
  Widget _buildReportsTab() {
    return Column(
      children: [
        // Filter bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
          ),
          child: Row(
            children: [
              const Text('Filter by status:'),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButton<String>(
                  value: _selectedStatusFilter,
                  isExpanded: true,
                  items: _statusFilters.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(status),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      _filterReports(value);
                    }
                  },
                ),
              ),
            ],
          ),
        ),

        // Reports list
        Expanded(
          child: _filteredReports.isEmpty
              ? const Center(
                  child: Text(
                    'No reports found',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filteredReports.length,
                  itemBuilder: (context, index) {
                    final report = _filteredReports[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ReportCard(
                              report: report,
                              onTap: () {
                                // TODO: Navigate to report details
                              },
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Admin actions
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: AppConfig.reportStatuses
                                  .where((status) => status != report.status)
                                  .map((status) {
                                return ElevatedButton(
                                  onPressed: () => _updateReportStatus(report.id, status),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _getStatusButtonColor(status),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  child: Text(
                                    'Mark as ${status.split('_').map((word) => word[0].toUpperCase() + word.substring(1)).join(' ')}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Build analytics tab
  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status distribution chart
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reports by Status',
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
                        : PieChart(
                            PieChartData(
                              sections: _reportStats.entries
                                  .map((entry) => PieChartSectionData(
                                        value: entry.value.toDouble(),
                                        title: '${entry.value}',
                                        color: _getStatusButtonColor(entry.key),
                                        radius: 60,
                                      ))
                                  .toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Category distribution
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reports by Category',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._categoryStats.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(entry.key)),
                          Text(
                            entry.value.toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build penalties tab (super admin only)
  Widget _buildPenaltiesTab() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red[50],
            border: Border(bottom: BorderSide(color: Colors.red[200]!)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning, color: Colors.red[700]),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Penalty Management (Super Admin Only)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  // TODO: Show add penalty dialog
                  _showErrorSnackBar('Add penalty feature coming soon');
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Add Penalty'),
              ),
            ],
          ),
        ),

        // Penalties list
        Expanded(
          child: _penalties.isEmpty
              ? const Center(
                  child: Text(
                    'No penalties issued',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _penalties.length,
                  itemBuilder: (context, index) {
                    final penalty = _penalties[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        leading: Icon(
                          Icons.gavel,
                          color: Colors.red[700],
                        ),
                        title: Text(penalty['penalty_type'] ?? 'Unknown'),
                        subtitle: Text(penalty['reason'] ?? 'No reason provided'),
                        trailing: Text(
                          'Points: ${penalty['penalty_points'] ?? 0}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Get color for status button
  Color _getStatusButtonColor(String status) {
    switch (status.toLowerCase()) {
      case 'new':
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
}
