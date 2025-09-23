import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../auth/auth_service.dart';
import '../auth/mock_auth_service.dart';

class CrowdsourcingScreen extends StatefulWidget {
  const CrowdsourcingScreen({super.key});

  @override
  State<CrowdsourcingScreen> createState() => _CrowdsourcingScreenState();
}

class _CrowdsourcingScreenState extends State<CrowdsourcingScreen> {
  final MockAuthService _authService = MockAuthService();
  
  bool _isLoading = true;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _allReports = [];
  String _selectedFilter = 'all';
  String _sortBy = 'upvotes';
  
  // Store user votes locally
  final Set<String> _userUpvotes = {};

  final List<String> _filterOptions = [
    'all',
    'submitted',
    'assigned',
    'in_progress',
    'completed',
  ];

  final List<String> _sortOptions = [
    'upvotes',
    'recent',
    'priority',
    'distance',
  ];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(milliseconds: 500)); // Simulate network delay

    try {
      // Generate mock reports if not already loaded
      if (_allReports.isEmpty) {
        _allReports = _generateMockReports();
      }

      // Filter reports
      List<Map<String, dynamic>> filteredReports = _allReports;
      if (_selectedFilter != 'all') {
        filteredReports = _allReports
            .where((report) => report['status'] == _selectedFilter)
            .toList();
      }

      // Sort reports
      switch (_sortBy) {
        case 'upvotes':
          filteredReports.sort((a, b) => (b['upvotes'] ?? 0).compareTo(a['upvotes'] ?? 0));
          break;
        case 'recent':
          filteredReports.sort((a, b) => DateTime.parse(b['created_at'])
              .compareTo(DateTime.parse(a['created_at'])));
          break;
        case 'priority':
          final priorityOrder = {'urgent': 4, 'high': 3, 'medium': 2, 'low': 1};
          filteredReports.sort((a, b) => 
              (priorityOrder[b['priority']] ?? 0).compareTo(priorityOrder[a['priority']] ?? 0));
          break;
        case 'distance':
          // For mock data, just sort by recent as placeholder
          filteredReports.sort((a, b) => DateTime.parse(b['created_at'])
              .compareTo(DateTime.parse(a['created_at'])));
          break;
        default:
          filteredReports.sort((a, b) => DateTime.parse(b['created_at'])
              .compareTo(DateTime.parse(a['created_at'])));
      }

      setState(() {
        _reports = filteredReports;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading reports: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _upvoteReport(String reportId) {
    setState(() {
      if (_userUpvotes.contains(reportId)) {
        // Remove upvote
        _userUpvotes.remove(reportId);
        // Find report and decrease upvote count
        for (var report in _allReports) {
          if (report['id'] == reportId) {
            report['upvotes'] = (report['upvotes'] ?? 1) - 1;
            break;
          }
        }
        _showSnackBar('Upvote removed', Colors.orange);
      } else {
        // Add upvote
        _userUpvotes.add(reportId);
        // Find report and increase upvote count
        for (var report in _allReports) {
          if (report['id'] == reportId) {
            report['upvotes'] = (report['upvotes'] ?? 0) + 1;
            break;
          }
        }
        _showSnackBar('Report upvoted!', Colors.green);
      }
    });
    // Refresh the filtered and sorted reports
    _loadReports();
  }

  void _reportDuplicate(String reportId, String duplicateOfId) {
    // For mock data, just mark as duplicate in the local data
    setState(() {
      for (var report in _allReports) {
        if (report['id'] == reportId) {
          report['status'] = 'duplicate';
          break;
        }
      }
    });
    _loadReports();
    _showSnackBar('Report marked as duplicate', Colors.orange);
  }
  
  List<Map<String, dynamic>> _generateMockReports() {
    final now = DateTime.now();
    return [
      {
        'id': 'mock-crowd-1',
        'title': 'Massive Garbage Accumulation',
        'description': 'Huge pile of garbage blocking the entire sidewalk, creating health hazards.',
        'ai_generated_description': 'AI: Critical garbage accumulation detected; immediate cleanup required to prevent health risks and restore pedestrian access.',
        'status': 'submitted',
        'priority': 'high',
        'upvotes': 45,
        'downvotes': 2,
        'severity': 'high',
        'image_url': 'https://picsum.photos/seed/garbage1/400/300',
        'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
        'categories': {'name': 'Garbage', 'icon': 'delete', 'color': '#FF5722'},
        'users': {'phone_number': '+91-9876543210', 'role': 'citizen'},
        'assigned_user': null,
      },
      {
        'id': 'mock-crowd-2',
        'title': 'Dangerous Pothole',
        'description': 'Very deep pothole causing accidents on the main road.',
        'ai_generated_description': 'AI: Severe road damage identified; high risk to vehicle safety and pedestrian movement.',
        'status': 'in_progress',
        'priority': 'urgent',
        'upvotes': 72,
        'downvotes': 1,
        'severity': 'high',
        'image_url': 'https://picsum.photos/seed/pothole2/400/300',
        'created_at': now.subtract(const Duration(hours: 6)).toIso8601String(),
        'categories': {'name': 'Road Damage', 'icon': 'construction', 'color': '#FF9800'},
        'users': {'phone_number': '+91-9123456789', 'role': 'citizen'},
        'assigned_user': {'phone_number': '+91-9999999999', 'role': 'admin'},
      },
      {
        'id': 'mock-crowd-3',
        'title': 'Broken Street Light',
        'description': 'Street light not working for over a week, area is very dark at night.',
        'ai_generated_description': 'AI: Street lighting outage detected; moderate safety concern for nighttime visibility.',
        'status': 'assigned',
        'priority': 'medium',
        'upvotes': 28,
        'downvotes': 3,
        'severity': 'medium',
        'image_url': 'https://picsum.photos/seed/streetlight3/400/300',
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        'categories': {'name': 'Street Light', 'icon': 'lightbulb', 'color': '#FFC107'},
        'users': {'phone_number': '+91-9555555555', 'role': 'citizen'},
        'assigned_user': {'phone_number': '+91-9888888888', 'role': 'technician'},
      },
      {
        'id': 'mock-crowd-4',
        'title': 'Water Leakage',
        'description': 'Continuous water leakage from main pipeline, wasting water.',
        'ai_generated_description': 'AI: Water infrastructure issue detected; resource wastage and potential property damage risk.',
        'status': 'completed',
        'priority': 'high',
        'upvotes': 15,
        'downvotes': 0,
        'severity': 'medium',
        'image_url': 'https://picsum.photos/seed/water4/400/300',
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
        'categories': {'name': 'Water Supply', 'icon': 'water_drop', 'color': '#2196F3'},
        'users': {'phone_number': '+91-9777777777', 'role': 'citizen'},
        'assigned_user': {'phone_number': '+91-9666666666', 'role': 'admin'},
      },
      {
        'id': 'mock-crowd-5',
        'title': 'Illegal Construction',
        'description': 'Someone is building without proper permits, blocking public space.',
        'ai_generated_description': 'AI: Unauthorized construction activity identified; potential violation of building regulations and public space encroachment.',
        'status': 'submitted',
        'priority': 'medium',
        'upvotes': 33,
        'downvotes': 8,
        'severity': 'medium',
        'image_url': 'https://picsum.photos/seed/construction5/400/300',
        'created_at': now.subtract(const Duration(days: 1, hours: 12)).toIso8601String(),
        'categories': {'name': 'Illegal Construction', 'icon': 'gavel', 'color': '#9C27B0'},
        'users': {'phone_number': '+91-9444444444', 'role': 'citizen'},
        'assigned_user': null,
      },
      {
        'id': 'mock-crowd-6',
        'title': 'Noise Pollution',
        'description': 'Loud music and noise from nearby construction site during night hours.',
        'ai_generated_description': 'AI: Excessive noise levels detected during restricted hours; potential violation of noise regulations.',
        'status': 'in_progress',
        'priority': 'low',
        'upvotes': 19,
        'downvotes': 5,
        'severity': 'low',
        'image_url': 'https://picsum.photos/seed/noise6/400/300',
        'created_at': now.subtract(const Duration(hours: 18)).toIso8601String(),
        'categories': {'name': 'Noise Pollution', 'icon': 'volume_up', 'color': '#607D8B'},
        'users': {'phone_number': '+91-9333333333', 'role': 'citizen'},
        'assigned_user': {'phone_number': '+91-9222222222', 'role': 'inspector'},
      },
      {
        'id': 'mock-crowd-7',
        'title': 'Stray Dogs Issue',
        'description': 'Pack of aggressive stray dogs in residential area, safety concern for children.',
        'ai_generated_description': 'AI: Animal safety concern identified; potential risk to public safety, especially vulnerable populations.',
        'status': 'assigned',
        'priority': 'high',
        'upvotes': 56,
        'downvotes': 2,
        'severity': 'high',
        'image_url': 'https://picsum.photos/seed/dogs7/400/300',
        'created_at': now.subtract(const Duration(days: 3)).toIso8601String(),
        'categories': {'name': 'Animal Control', 'icon': 'pets', 'color': '#4CAF50'},
        'users': {'phone_number': '+91-9111111111', 'role': 'citizen'},
        'assigned_user': {'phone_number': '+91-9000000000', 'role': 'animal_control'},
      },
      {
        'id': 'mock-crowd-8',
        'title': 'Public Toilet Maintenance',
        'description': 'Public toilet in very poor condition, needs immediate cleaning and repair.',
        'ai_generated_description': 'AI: Public sanitation facility requires urgent maintenance; hygiene and health implications for community.',
        'status': 'submitted',
        'priority': 'medium',
        'upvotes': 24,
        'downvotes': 1,
        'severity': 'medium',
        'image_url': 'https://picsum.photos/seed/toilet8/400/300',
        'created_at': now.subtract(const Duration(hours: 10)).toIso8601String(),
        'categories': {'name': 'Public Facilities', 'icon': 'wc', 'color': '#795548'},
        'users': {'phone_number': '+91-9787878787', 'role': 'citizen'},
        'assigned_user': null,
      },
    ];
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

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: _filterOptions.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(filter.toUpperCase()),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = filter;
                });
                _loadReports();
              },
              selectedColor: Colors.green.shade100,
              checkmarkColor: Colors.green.shade800,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: DropdownButtonFormField<String>(
        initialValue: _sortBy,
        decoration: const InputDecoration(
          labelText: 'Sort by',
          border: OutlineInputBorder(),
          isDense: true,
        ),
        items: _sortOptions.map((sort) {
          return DropdownMenuItem(
            value: sort,
            child: Text(sort.toUpperCase()),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            _sortBy = value ?? 'upvotes';
          });
          _loadReports();
        },
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final category = report['categories'] as Map<String, dynamic>?;
    final user = report['users'] as Map<String, dynamic>?;
    final assignedUser = report['assigned_user'] as Map<String, dynamic>?;
    final upvotes = report['upvotes'] ?? 0;
    final downvotes = report['downvotes'] ?? 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with image and basic info
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
            
            // Description
            if (report['description'] != null) ...[
              const SizedBox(height: 12),
              Text(
                report['description'],
                style: TextStyle(color: Colors.grey.shade700),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            
            // AI Generated Description
            if (report['ai_generated_description'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        report['ai_generated_description'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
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
                // Upvote Button
                InkWell(
                  onTap: () => _upvoteReport(report['id']),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.thumb_up,
                          size: 16,
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$upvotes',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Downvote Button
                InkWell(
                  onTap: () {
                    // Implement downvote functionality
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.thumb_down,
                          size: 16,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$downvotes',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const Spacer(),
                
                // Report Duplicate Button
                TextButton.icon(
                  onPressed: () => _showDuplicateDialog(report),
                  icon: const Icon(Icons.flag, size: 16),
                  label: const Text('Report Duplicate'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.orange.shade700,
                  ),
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
      case 'duplicate':
        return Colors.grey;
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

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown date';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Unknown date';
    }
  }

  void _showDuplicateDialog(Map<String, dynamic> report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report as Duplicate'),
        content: const Text('Are you sure this report is a duplicate of another one?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _reportDuplicate(report['id'], '');
            },
            child: const Text('Report Duplicate'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Reports'),
        backgroundColor: Colors.green.shade800,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReports,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterChips(),
          _buildSortDropdown(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _reports.isEmpty
                    ? const Center(
                        child: Text('No reports found. Be the first to submit one!'),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadReports,
                        child: ListView.builder(
                          itemCount: _reports.length,
                          itemBuilder: (context, index) {
                            return _buildReportCard(_reports[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
