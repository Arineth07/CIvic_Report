import 'package:flutter/material.dart';
import '../../database/database_service.dart';
import '../../models/report_model.dart';
import '../../config/app_config.dart';
import '../../widgets/report_card.dart';
import '../report_detail_screen.dart';

/// Advanced report management screen for admins
/// Features: filtering, search, bulk operations, status updates
class ReportManagementScreen extends StatefulWidget {
  final VoidCallback? onReportUpdated;

  const ReportManagementScreen({
    Key? key,
    this.onReportUpdated,
  }) : super(key: key);

  @override
  State<ReportManagementScreen> createState() => _ReportManagementScreenState();
}

class _ReportManagementScreenState extends State<ReportManagementScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final TextEditingController _searchController = TextEditingController();
  
  List<ReportModel> _allReports = [];
  List<ReportModel> _filteredReports = [];
  Set<String> _selectedReports = <String>{};
  
  String _selectedStatusFilter = 'All';
  String _selectedCategoryFilter = 'All';
  String _selectedPriorityFilter = 'All';
  String _sortBy = 'created_at';
  bool _sortAscending = false;
  
  bool _isLoading = true;
  bool _isBulkMode = false;

  final List<String> _statusFilters = [
    'All',
    'Reported',
    'New',
    'Assigned',
    'In Progress',
    'Completed',
    'Rejected',
  ];

  final List<String> _categoryFilters = [
    'All',
    ...AppConfig.reportCategories,
  ];

  final List<String> _priorityFilters = [
    'All',
    'Low (1-2)',
    'Medium (3)',
    'High (4)',
    'Critical (5)',
  ];

  final List<String> _sortOptions = [
    'created_at',
    'priority',
    'status',
    'category',
  ];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Load all reports from database
  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final reports = await _databaseService.getAllReports();
      setState(() {
        _allReports = reports;
        _filteredReports = reports;
      });
      _applyFilters();
    } catch (e) {
      print('Error loading reports: $e');
      _showErrorSnackBar('Failed to load reports');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Apply all active filters and sorting
  void _applyFilters() {
    List<ReportModel> filtered = List.from(_allReports);

    // Apply search filter
    final searchQuery = _searchController.text.toLowerCase();
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((report) {
        return report.title.toLowerCase().contains(searchQuery) ||
               report.description.toLowerCase().contains(searchQuery) ||
               report.category.toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Apply status filter
    if (_selectedStatusFilter != 'All') {
      final statusKey = _selectedStatusFilter.toLowerCase().replaceAll(' ', '_');
      filtered = filtered.where((report) => report.status == statusKey).toList();
    }

    // Apply category filter
    if (_selectedCategoryFilter != 'All') {
      filtered = filtered.where((report) => report.category == _selectedCategoryFilter).toList();
    }

    // Apply priority filter
    if (_selectedPriorityFilter != 'All') {
      switch (_selectedPriorityFilter) {
        case 'Low (1-2)':
          filtered = filtered.where((report) => report.priority <= 2).toList();
          break;
        case 'Medium (3)':
          filtered = filtered.where((report) => report.priority == 3).toList();
          break;
        case 'High (4)':
          filtered = filtered.where((report) => report.priority == 4).toList();
          break;
        case 'Critical (5)':
          filtered = filtered.where((report) => report.priority == 5).toList();
          break;
      }
    }

    // Apply sorting
    filtered.sort((a, b) {
      int comparison;
      switch (_sortBy) {
        case 'priority':
          comparison = a.priority.compareTo(b.priority);
          break;
        case 'status':
          comparison = a.status.compareTo(b.status);
          break;
        case 'category':
          comparison = a.category.compareTo(b.category);
          break;
        default: // created_at
          comparison = a.createdAt.compareTo(b.createdAt);
          break;
      }
      return _sortAscending ? comparison : -comparison;
    });

    setState(() {
      _filteredReports = filtered;
    });
  }

  /// Toggle bulk selection mode
  void _toggleBulkMode() {
    setState(() {
      _isBulkMode = !_isBulkMode;
      if (!_isBulkMode) {
        _selectedReports.clear();
      }
    });
  }

  /// Toggle report selection
  void _toggleReportSelection(String reportId) {
    setState(() {
      if (_selectedReports.contains(reportId)) {
        _selectedReports.remove(reportId);
      } else {
        _selectedReports.add(reportId);
      }
    });
  }

  /// Select all filtered reports
  void _selectAllReports() {
    setState(() {
      _selectedReports = _filteredReports.map((r) => r.id).toSet();
    });
  }

  /// Clear all selections
  void _clearSelection() {
    setState(() {
      _selectedReports.clear();
    });
  }

  /// Update status of selected reports
  Future<void> _bulkUpdateStatus(String newStatus) async {
    if (_selectedReports.isEmpty) return;

    try {
      for (final reportId in _selectedReports) {
        await _databaseService.updateReportStatus(reportId, newStatus);
      }

      _showSuccessSnackBar('${_selectedReports.length} reports updated successfully');
      
      setState(() {
        _selectedReports.clear();
        _isBulkMode = false;
      });
      
      await _loadReports();
      widget.onReportUpdated?.call();
    } catch (e) {
      print('Error updating reports: $e');
      _showErrorSnackBar('Failed to update reports');
    }
  }

  /// Update single report status
  Future<void> _updateReportStatus(String reportId, String newStatus) async {
    try {
      await _databaseService.updateReportStatus(reportId, newStatus);
      _showSuccessSnackBar('Report status updated successfully');
      await _loadReports();
      widget.onReportUpdated?.call();
    } catch (e) {
      print('Error updating report: $e');
      _showErrorSnackBar('Failed to update report');
    }
  }

  /// Show bulk actions dialog
  void _showBulkActionsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Bulk Actions (${_selectedReports.length} selected)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppConfig.reportStatuses.map((status) {
            return ListTile(
              title: Text('Mark as ${status.split('_').map((word) => 
                  word[0].toUpperCase() + word.substring(1)).join(' ')}'),
              onTap: () {
                Navigator.pop(context);
                _bulkUpdateStatus(status);
              },
            );
          }).toList(),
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

  /// Show status update dialog for single report
  void _showStatusUpdateDialog(ReportModel report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update Status: ${report.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppConfig.reportStatuses
              .where((status) => status != report.status)
              .map((status) {
            return ListTile(
              title: Text(status.split('_').map((word) => 
                  word[0].toUpperCase() + word.substring(1)).join(' ')),
              onTap: () {
                Navigator.pop(context);
                _updateReportStatus(report.id, status);
              },
            );
          }).toList(),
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
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Column(
      children: [
        // Search and filters header
        _buildFiltersHeader(),
        
        // Bulk actions bar (if in bulk mode)
        if (_isBulkMode) _buildBulkActionsBar(),
        
        // Reports list
        Expanded(
          child: _filteredReports.isEmpty
              ? _buildEmptyState()
              : _buildReportsList(),
        ),
      ],
    );
  }

  /// Build filters header
  Widget _buildFiltersHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search reports...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) => _applyFilters(),
          ),
          
          const SizedBox(height: 16),
          
          // Filter row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Status filter
                _buildFilterDropdown(
                  'Status',
                  _selectedStatusFilter,
                  _statusFilters,
                  (value) => setState(() {
                    _selectedStatusFilter = value!;
                    _applyFilters();
                  }),
                ),
                
                const SizedBox(width: 16),
                
                // Category filter
                _buildFilterDropdown(
                  'Category',
                  _selectedCategoryFilter,
                  _categoryFilters,
                  (value) => setState(() {
                    _selectedCategoryFilter = value!;
                    _applyFilters();
                  }),
                ),
                
                const SizedBox(width: 16),
                
                // Priority filter
                _buildFilterDropdown(
                  'Priority',
                  _selectedPriorityFilter,
                  _priorityFilters,
                  (value) => setState(() {
                    _selectedPriorityFilter = value!;
                    _applyFilters();
                  }),
                ),
                
                const SizedBox(width: 16),
                
                // Sort options
                _buildSortButton(),
                
                const SizedBox(width: 16),
                
                // Bulk mode toggle
                ElevatedButton.icon(
                  onPressed: _toggleBulkMode,
                  icon: Icon(_isBulkMode ? Icons.check_box : Icons.check_box_outline_blank),
                  label: Text(_isBulkMode ? 'Exit Bulk' : 'Bulk Select'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isBulkMode ? Colors.orange : Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          
          // Results count
          const SizedBox(height: 8),
          Text(
            'Showing ${_filteredReports.length} of ${_allReports.length} reports',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  /// Build filter dropdown
  Widget _buildFilterDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(
              item,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  /// Build sort button
  Widget _buildSortButton() {
    return PopupMenuButton<String>(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[400]!),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort, size: 20),
            const SizedBox(width: 8),
            Text('Sort: ${_sortBy.replaceAll('_', ' ')}'),
            Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 16),
          ],
        ),
      ),
      itemBuilder: (context) => [
        ..._sortOptions.map((option) => 
          PopupMenuItem(
            value: option,
            child: Text(option.replaceAll('_', ' ').toUpperCase()),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'toggle_order',
          child: Row(
            children: [
              Icon(_sortAscending ? Icons.arrow_downward : Icons.arrow_upward),
              const SizedBox(width: 8),
              Text(_sortAscending ? 'Sort Descending' : 'Sort Ascending'),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'toggle_order') {
          setState(() {
            _sortAscending = !_sortAscending;
            _applyFilters();
          });
        } else {
          setState(() {
            _sortBy = value!;
            _applyFilters();
          });
        }
      },
    );
  }

  /// Build bulk actions bar
  Widget _buildBulkActionsBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        border: Border(bottom: BorderSide(color: Colors.orange[200]!)),
      ),
      child: Row(
        children: [
          Text(
            '${_selectedReports.length} selected',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.orange[800],
            ),
          ),
          const SizedBox(width: 16),
          TextButton(
            onPressed: _selectAllReports,
            child: const Text('Select All'),
          ),
          TextButton(
            onPressed: _clearSelection,
            child: const Text('Clear'),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _selectedReports.isNotEmpty ? _showBulkActionsDialog : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Actions'),
          ),
        ],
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
            Icons.assignment_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No reports found',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: TextStyle(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  /// Build reports list
  Widget _buildReportsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredReports.length,
      itemBuilder: (context, index) {
        final report = _filteredReports[index];
        final isSelected = _selectedReports.contains(report.id);
        
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.orange : Colors.transparent,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              ReportCard(
                report: report,
                onTap: () {
                  if (_isBulkMode) {
                    _toggleReportSelection(report.id);
                  } else {
                    // Navigate to report details
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ReportDetailScreen(
                          report: report.toJson(),
                        ),
                      ),
                    );
                  }
                },
              ),
              
              // Admin actions overlay
              if (!_isBulkMode)
                Positioned(
                  top: 8,
                  right: 8,
                  child: PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.more_vert, size: 20),
                    ),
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
                        value: 'status',
                        child: ListTile(
                          leading: Icon(Icons.update),
                          title: Text('Update Status'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'assign',
                        child: ListTile(
                          leading: Icon(Icons.person_add),
                          title: Text('Assign'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                    onSelected: (value) {
                      switch (value) {
                        case 'view':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReportDetailScreen(
                                report: report.toJson(),
                              ),
                            ),
                          );
                          break;
                        case 'status':
                          _showStatusUpdateDialog(report);
                          break;
                        case 'assign':
                          _showErrorSnackBar('Assignment feature coming soon');
                          break;
                      }
                    },
                  ),
                ),
              
              // Selection indicator
              if (_isBulkMode)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Checkbox(
                      value: isSelected,
                      onChanged: (value) => _toggleReportSelection(report.id),
                      activeColor: Colors.orange,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
