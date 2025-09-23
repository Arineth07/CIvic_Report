import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../config/app_config.dart';

/// User management screen for super admins
/// Features: user list, role management, permissions, user statistics
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  
  late TabController _tabController;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isLoading = true;
  
  String _selectedRoleFilter = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _roleFilters = [
    'All',
    'Citizen',
    'Admin',
    'Sub Admin',
    'Super Admin',
  ];

  final List<String> _availableRoles = [
    AppConfig.citizenRole,
    AppConfig.adminRole,
    AppConfig.subAdminRole,
    AppConfig.superAdminRole,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Load all users (mock data for now)
  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Mock user data - in real app, this would come from the database
      await Future.delayed(const Duration(seconds: 1));
      
      final mockUsers = [
        {
          'id': 'user_1',
          'phone': '+91123456789',
          'name': 'John Doe',
          'email': 'john@example.com',
          'role': 'citizen',
          'created_at': DateTime.now().subtract(const Duration(days: 30)).toIso8601String(),
          'last_login': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
          'is_active': true,
          'reports_count': 5,
        },
        {
          'id': 'user_2',
          'phone': '+91234567890',
          'name': 'Jane Smith',
          'email': 'jane@example.com',
          'role': 'admin',
          'created_at': DateTime.now().subtract(const Duration(days: 60)).toIso8601String(),
          'last_login': DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String(),
          'is_active': true,
          'reports_count': 12,
        },
        {
          'id': 'user_3',
          'phone': '+91345678901',
          'name': 'Mike Johnson',
          'email': 'mike@example.com',
          'role': 'sub_admin',
          'created_at': DateTime.now().subtract(const Duration(days: 45)).toIso8601String(),
          'last_login': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
          'is_active': false,
          'reports_count': 8,
        },
        {
          'id': 'user_4',
          'phone': '+91456789012',
          'name': 'Sarah Wilson',
          'email': 'sarah@example.com',
          'role': 'citizen',
          'created_at': DateTime.now().subtract(const Duration(days: 15)).toIso8601String(),
          'last_login': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
          'is_active': true,
          'reports_count': 3,
        },
        {
          'id': 'user_5',
          'phone': '+91567890123',
          'name': 'Admin User',
          'email': 'admin@example.com',
          'role': 'super_admin',
          'created_at': DateTime.now().subtract(const Duration(days: 90)).toIso8601String(),
          'last_login': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
          'is_active': true,
          'reports_count': 0,
        },
      ];

      setState(() {
        _users = mockUsers;
        _filteredUsers = mockUsers;
      });
      
      _applyFilters();
    } catch (e) {
      print('Error loading users: $e');
      _showErrorSnackBar('Failed to load users');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Apply search and role filters
  void _applyFilters() {
    List<Map<String, dynamic>> filtered = List.from(_users);

    // Apply search filter
    final searchQuery = _searchController.text.toLowerCase();
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((user) {
        final name = user['name']?.toString().toLowerCase() ?? '';
        final phone = user['phone']?.toString().toLowerCase() ?? '';
        final email = user['email']?.toString().toLowerCase() ?? '';
        return name.contains(searchQuery) || 
               phone.contains(searchQuery) || 
               email.contains(searchQuery);
      }).toList();
    }

    // Apply role filter
    if (_selectedRoleFilter != 'All') {
      final roleKey = _selectedRoleFilter.toLowerCase().replaceAll(' ', '_');
      filtered = filtered.where((user) => user['role'] == roleKey).toList();
    }

    setState(() {
      _filteredUsers = filtered;
    });
  }

  /// Show user details dialog
  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('User Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildUserDetailRow('Name', user['name']?.toString() ?? 'Unknown'),
              _buildUserDetailRow('Phone', user['phone']?.toString() ?? 'Unknown'),
              _buildUserDetailRow('Email', user['email']?.toString() ?? 'Not provided'),
              _buildUserDetailRow('Role', _getRoleDisplayName(user['role']?.toString() ?? 'citizen')),
              _buildUserDetailRow('Status', user['is_active'] == true ? 'Active' : 'Inactive'),
              _buildUserDetailRow('Reports Count', user['reports_count']?.toString() ?? '0'),
              _buildUserDetailRow('Created', _formatDate(user['created_at'])),
              _buildUserDetailRow('Last Login', _formatDate(user['last_login'])),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showEditUserDialog(user);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  /// Show edit user dialog
  void _showEditUserDialog(Map<String, dynamic> user) {
    final TextEditingController nameController = TextEditingController(text: user['name']?.toString() ?? '');
    final TextEditingController emailController = TextEditingController(text: user['email']?.toString() ?? '');
    String selectedRole = user['role']?.toString() ?? AppConfig.citizenRole;
    bool isActive = user['is_active'] == true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit User: ${user['name']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: _availableRoles.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(_getRoleDisplayName(role)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedRole = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                
                SwitchListTile(
                  title: const Text('Active Status'),
                  subtitle: Text(isActive ? 'User is active' : 'User is inactive'),
                  value: isActive,
                  onChanged: (value) {
                    setDialogState(() {
                      isActive = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                // In real app, this would update the user in the database
                _showSuccessSnackBar('User updated successfully');
                Navigator.pop(context);
                await _loadUsers();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build user detail row
  Widget _buildUserDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  /// Get role display name
  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'citizen':
        return 'Citizen';
      case 'admin':
        return 'Admin';
      case 'sub_admin':
        return 'Sub Admin';
      case 'super_admin':
        return 'Super Admin';
      default:
        return 'Unknown';
    }
  }

  /// Get role color
  Color _getRoleColor(String role) {
    switch (role) {
      case 'citizen':
        return Colors.blue;
      case 'admin':
        return Colors.green;
      case 'sub_admin':
        return Colors.orange;
      case 'super_admin':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  /// Format date for display
  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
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
    } catch (e) {
      return 'Invalid date';
    }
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
    return Column(
      children: [
        // Tab bar
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.purple,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.purple,
            tabs: const [
              Tab(text: 'Users', icon: Icon(Icons.people)),
              Tab(text: 'Statistics', icon: Icon(Icons.bar_chart)),
            ],
          ),
        ),
        
        // Tab view content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUsersTab(),
              _buildStatisticsTab(),
            ],
          ),
        ),
      ],
    );
  }

  /// Build users management tab
  Widget _buildUsersTab() {
    return Column(
      children: [
        // Header and search
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            border: Border(bottom: BorderSide(color: Colors.purple[200]!)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.people_alt, color: Colors.purple[700], size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'User Management',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showErrorSnackBar('Add user feature coming soon'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Search and filter row
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search users...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onChanged: (value) => _applyFilters(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedRoleFilter,
                      decoration: InputDecoration(
                        labelText: 'Role',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _roleFilters.map((role) {
                        return DropdownMenuItem(
                          value: role,
                          child: Text(role),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedRoleFilter = value!;
                        });
                        _applyFilters();
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              Text(
                'Showing ${_filteredUsers.length} of ${_users.length} users',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        // Users list
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredUsers.isEmpty
                  ? _buildEmptyState()
                  : _buildUsersList(),
        ),
      ],
    );
  }

  /// Build statistics tab
  Widget _buildStatisticsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Calculate statistics
    final totalUsers = _users.length;
    final activeUsers = _users.where((u) => u['is_active'] == true).length;
    final citizenCount = _users.where((u) => u['role'] == 'citizen').length;
    final adminCount = _users.where((u) => u['role'] == 'admin').length;
    final subAdminCount = _users.where((u) => u['role'] == 'sub_admin').length;
    final superAdminCount = _users.where((u) => u['role'] == 'super_admin').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overview cards
          const Text(
            'User Overview',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: _buildStatCard('Total Users', totalUsers.toString(), Icons.people, Colors.blue),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard('Active Users', activeUsers.toString(), Icons.check_circle, Colors.green),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Role breakdown
          const Text(
            'Role Distribution',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          _buildRoleCard('Citizens', citizenCount, Colors.blue),
          const SizedBox(height: 8),
          _buildRoleCard('Admins', adminCount, Colors.green),
          const SizedBox(height: 8),
          _buildRoleCard('Sub Admins', subAdminCount, Colors.orange),
          const SizedBox(height: 8),
          _buildRoleCard('Super Admins', superAdminCount, Colors.red),
          
          const SizedBox(height: 24),
          
          // Recent activity
          const Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recent Logins',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  ..._users.take(5).map((user) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _getRoleColor(user['role']?.toString() ?? 'citizen'),
                      child: Text(
                        user['name']?.toString().substring(0, 1).toUpperCase() ?? '?',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(user['name']?.toString() ?? 'Unknown'),
                    subtitle: Text(_getRoleDisplayName(user['role']?.toString() ?? 'citizen')),
                    trailing: Text(
                      _formatDate(user['last_login']),
                      style: const TextStyle(fontSize: 12),
                    ),
                  )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build statistics card
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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

  /// Build role breakdown card
  Widget _buildRoleCard(String role, int count, Color color) {
    final percentage = _users.isNotEmpty ? (count / _users.length * 100).round() : 0;
    
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  count.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Text(
              '$percentage%',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No users found',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  /// Build users list
  Widget _buildUsersList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredUsers.length,
      itemBuilder: (context, index) {
        final user = _filteredUsers[index];
        final role = user['role']?.toString() ?? 'citizen';
        final isActive = user['is_active'] == true;
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          child: InkWell(
            onTap: () => _showUserDetails(user),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: _getRoleColor(role),
                    child: Text(
                      user['name']?.toString().substring(0, 1).toUpperCase() ?? '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 16),
                  
                  // User info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              user['name']?.toString() ?? 'Unknown',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getRoleColor(role),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _getRoleDisplayName(role),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user['phone']?.toString() ?? 'No phone',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Last login: ${_formatDate(user['last_login'])}',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Status indicator
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: isActive ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 10,
                          color: isActive ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Action button
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'view':
                          _showUserDetails(user);
                          break;
                        case 'edit':
                          _showEditUserDialog(user);
                          break;
                        case 'deactivate':
                          _showErrorSnackBar('User deactivation coming soon');
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: ListTile(
                          leading: Icon(Icons.visibility),
                          title: Text('View Details'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          leading: Icon(Icons.edit),
                          title: Text('Edit'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'deactivate',
                        child: ListTile(
                          leading: Icon(
                            isActive ? Icons.block : Icons.check_circle,
                            color: isActive ? Colors.red : Colors.green,
                          ),
                          title: Text(isActive ? 'Deactivate' : 'Activate'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
