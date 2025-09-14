import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../auth/auth_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  late TabController _tabController;
  bool _isLoading = true;
  
  // Data
  List<dynamic> _reports = [];
  List<dynamic> _users = [];
  List<dynamic> _departments = [];
  Map<String, dynamic> _statistics = {};
  
  // Filters
  String _selectedStatus = 'all';
  final String _selectedCategory = 'all';
  String _selectedPriority = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.wait([
        _loadReports(),
        _loadUsers(),
        _loadDepartments(),
        _loadStatistics(),
      ]);
    } catch (e) {
      print('Error loading data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadReports() async {
    try {
      final reports = await _supabase
          .from('reports')
          .select('''
            *,
            categories(name, icon, color),
            users(phone_number, role),
            assigned_user:users!assigned_to(phone_number, role)
          ''')
          .order('created_at', ascending: false)
          .limit(100);
      
      setState(() {
        _reports = reports;
      });
    } catch (e) {
      print('Error loading reports: $e');
    }
  }

  Future<void> _loadUsers() async {
    try {
      final users = await _supabase
          .from('users')
          .select()
          .order('created_at', ascending: false);
      
      setState(() {
        _users = users;
      });
    } catch (e) {
      print('Error loading users: $e');
    }
  }

  Future<void> _loadDepartments() async {
    try {
      final departments = await _supabase
          .from('departments')
          .select()
          .eq('is_active', true);
      
      setState(() {
        _departments = departments;
      });
    } catch (e) {
      print('Error loading departments: $e');
    }
  }

  Future<void> _loadStatistics() async {
    try {
      // Process statistics
      Map<String, dynamic> processedStats = {
        'total_reports': _reports.length,
        'submitted': _reports.where((r) => (r['status'] as String?) == 'submitted').length,
        'in_progress': _reports.where((r) => (r['status'] as String?) == 'in_progress').length,
        'completed': _reports.where((r) => (r['status'] as String?) == 'completed').length,
        'urgent': _reports.where((r) => (r['priority'] as String?) == 'urgent').length,
      };
      
      setState(() {
        _statistics = processedStats;
      });
    } catch (e) {
      print('Error loading statistics: $e');
    }
  }

  Future<void> _updateReportStatus(String reportId, String newStatus) async {
    try {
      await _supabase
          .from('reports')
          .update({'status': newStatus, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', reportId);
      
      await _loadReports();
      _showSnackBar('Report status updated successfully', Colors.green);
    } catch (e) {
      _showSnackBar('Failed to update report status', Colors.red);
    }
  }

  Future<void> _assignReport(String reportId, String userId) async {
    try {
      await _supabase
          .from('reports')
          .update({
            'assigned_to': userId,
            'status': 'assigned',
            'assigned_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reportId);
      
      await _loadReports();
      _showSnackBar('Report assigned successfully', Colors.green);
    } catch (e) {
      _showSnackBar('Failed to assign report', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<dynamic> _getFilteredReports() {
    return _reports.where((report) {
      bool statusMatch = _selectedStatus == 'all' || report['status'] == _selectedStatus;
      bool categoryMatch = _selectedCategory == 'all' || 
          (report['categories'] != null && report['categories']['name'] == _selectedCategory);
      bool priorityMatch = _selectedPriority == 'all' || report['priority'] == _selectedPriority;
      
      return statusMatch && categoryMatch && priorityMatch;
    }).toList();
  }

  Widget _buildStatisticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard Overview',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          // Statistics Cards
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.5,
            children: [
              _buildStatCard(
                'Total Reports',
                '${_statistics['total_reports'] ?? 0}',
                Icons.assignment,
                Colors.blue,
              ),
              _buildStatCard(
                'Submitted',
                '${_statistics['submitted'] ?? 0}',
                Icons.pending,
                Colors.orange,
              ),
              _buildStatCard(
                'In Progress',
                '${_statistics['in_progress'] ?? 0}',
                Icons.work,
                Colors.purple,
              ),
              _buildStatCard(
                'Completed',
                '${_statistics['completed'] ?? 0}',
                Icons.check_circle,
                Colors.green,
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Recent Activity
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Activity',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._reports.take(5).map((report) => _buildActivityItem(report)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> report) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: _getStatusColor(report['status']).withValues(alpha: 0.2),
            child: Icon(
              _getStatusIcon(report['status']),
              size: 16,
              color: _getStatusColor(report['status']),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report['title'] ?? 'Untitled',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${report['status']?.toString().toUpperCase()} • ${_formatDate(report['created_at'])}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab() {
    final filteredReports = _getFilteredReports();
    
    return Column(
      children: [
        // Filters
        Container(
          padding: const EdgeInsets.all(16.0),
          color: Colors.grey.shade100,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All Status')),
                        const DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                        const DropdownMenuItem(value: 'assigned', child: Text('Assigned')),
                        const DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                        const DropdownMenuItem(value: 'completed', child: Text('Completed')),
                      ],
                      onChanged: (value) => setState(() => _selectedStatus = value ?? 'all'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedPriority,
                      decoration: const InputDecoration(
                        labelText: 'Priority',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All Priority')),
                        const DropdownMenuItem(value: 'low', child: Text('Low')),
                        const DropdownMenuItem(value: 'medium', child: Text('Medium')),
                        const DropdownMenuItem(value: 'high', child: Text('High')),
                        const DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                      ],
                      onChanged: (value) => setState(() => _selectedPriority = value ?? 'all'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // Reports List
        Expanded(
          child: filteredReports.isEmpty
              ? const Center(child: Text('No reports found'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: filteredReports.length,
                  itemBuilder: (context, index) {
                    final report = filteredReports[index];
                    return _buildReportCard(report);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final category = report['categories'] as Map<String, dynamic>?;
    final user = report['users'] as Map<String, dynamic>?;
    final assignedUser = report['assigned_user'] as Map<String, dynamic>?;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: report['image_url'] != null
                      ? CachedNetworkImage(
                          imageUrl: report['image_url'],
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorWidget: (context, url, error) => const Icon(Icons.image_not_supported),
                        )
                      : const Icon(Icons.image_not_supported, size: 80),
                ),
                const SizedBox(width: 12),
                
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report['title'] ?? 'Untitled Report',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      
                      if (category != null)
                        Chip(
                          label: Text(category['name'] ?? 'Unknown'),
                          backgroundColor: Colors.green.shade100,
                          labelStyle: TextStyle(color: Colors.green.shade800),
                        ),
                      
                      const SizedBox(height: 8),
                      
                      Row(
                        children: [
                          _buildStatusChip(report['status']),
                          const SizedBox(width: 8),
                          _buildPriorityChip(report['priority']),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            if (report['description'] != null) ...[
              const SizedBox(height: 12),
              Text(
                report['description'],
                style: TextStyle(color: Colors.grey.shade700),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Report Info
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  'Reported by: ${user?['phone_number'] ?? 'Unknown'}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                const Spacer(),
                Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  _formatDate(report['created_at']),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
            
            if (assignedUser != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.assignment_ind, size: 16, color: Colors.blue.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Assigned to: ${assignedUser['phone_number'] ?? 'Unknown'}',
                    style: TextStyle(color: Colors.blue.shade600, fontSize: 12),
                  ),
                ],
              ),
            ],
            
            const SizedBox(height: 12),
            
            // Action Buttons
            Row(
              children: [
                if (report['status'] == 'submitted')
                  ElevatedButton.icon(
                    onPressed: () => _showAssignDialog(report),
                    icon: const Icon(Icons.assignment_ind, size: 16),
                    label: const Text('Assign'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                    ),
                  ),
                
                const SizedBox(width: 8),
                
                if (report['status'] == 'assigned' || report['status'] == 'in_progress')
                  ElevatedButton.icon(
                    onPressed: () => _updateReportStatus(report['id'], 'completed'),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Complete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                    ),
                  ),
                
                const Spacer(),
                
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'view') {
                      _showReportDetails(report);
                    } else if (value == 'reject') {
                      _updateReportStatus(report['id'], 'rejected');
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'view', child: Text('View Details')),
                    const PopupMenuItem(value: 'reject', child: Text('Reject')),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPriorityChip(String priority) {
    final color = _getPriorityColor(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'submitted':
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

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      case 'urgent':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'submitted':
        return Icons.pending;
      case 'assigned':
        return Icons.assignment_ind;
      case 'in_progress':
        return Icons.work;
      case 'completed':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown date';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Unknown date';
    }
  }

  void _showAssignDialog(Map<String, dynamic> report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Assign "${report['title']}" to:'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Select Admin',
                border: OutlineInputBorder(),
              ),
                      items: _users
                          .where((user) => user['role'] == 'admin' || user['role'] == 'subadmin')
                          .map((user) => DropdownMenuItem<String>(
                                value: user['id'] as String,
                                child: Text('${user['phone_number']} (${user['role']})'),
                              ))
                          .toList(),
              onChanged: (userId) {
                if (userId != null) {
                  _assignReport(report['id'], userId);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showReportDetails(Map<String, dynamic> report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(report['title'] ?? 'Report Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (report['image_url'] != null)
                CachedNetworkImage(
                  imageUrl: report['image_url'],
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              const SizedBox(height: 16),
              Text('Status: ${report['status']}'),
              Text('Priority: ${report['priority']}'),
              Text('Created: ${_formatDate(report['created_at'])}'),
              if (report['description'] != null) ...[
                const SizedBox(height: 8),
                Text('Description: ${report['description']}'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8.0),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _getRoleColor(user['role']).withValues(alpha: 0.2),
              child: Icon(
                _getRoleIcon(user['role']),
                color: _getRoleColor(user['role']),
              ),
            ),
            title: Text(user['phone_number'] ?? 'Unknown'),
            subtitle: Text('${user['role']?.toString().toUpperCase()} • ${_formatDate(user['created_at'])}'),
            trailing: user['is_active'] == true
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.cancel, color: Colors.red),
          ),
        );
      },
    );
  }

  Widget _buildSettingsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Admin Settings',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign Out'),
              onTap: () async {
                await _authService.signOut();
                if (mounted) {
                  Navigator.of(context).pushReplacementNamed('/');
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return Colors.purple;
      case 'admin':
        return Colors.blue;
      case 'subadmin':
        return Colors.orange;
      case 'citizen':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return Icons.admin_panel_settings;
      case 'admin':
        return Icons.admin_panel_settings;
      case 'subadmin':
        return Icons.supervisor_account;
      case 'citizen':
        return Icons.person;
      default:
        return Icons.help;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.green.shade800,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.assignment), text: 'Reports'),
            Tab(icon: Icon(Icons.people), text: 'Users'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStatisticsTab(),
          _buildReportsTab(),
          _buildUsersTab(),
          _buildSettingsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadData,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
