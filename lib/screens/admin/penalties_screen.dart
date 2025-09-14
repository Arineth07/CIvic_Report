import 'package:flutter/material.dart';
import '../../database/database_service.dart';
import '../../services/auth_service.dart';

/// Penalties management screen for tracking admin performance
class PenaltiesScreen extends StatefulWidget {
  final bool canAddPenalty;
  final VoidCallback? onPenaltyAdded;

  const PenaltiesScreen({
    Key? key,
    required this.canAddPenalty,
    this.onPenaltyAdded,
  }) : super(key: key);

  @override
  State<PenaltiesScreen> createState() => _PenaltiesScreenState();
}

class _PenaltiesScreenState extends State<PenaltiesScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final AuthService _authService = AuthService();
  
  List<Map<String, dynamic>> _penalties = [];
  bool _isLoading = true;

  final List<String> _penaltyTypes = [
    'delay',
    'poor_quality',
    'no_response',
    'incomplete_work',
    'communication_failure',
    'sla_violation',
    'customer_complaint',
  ];

  @override
  void initState() {
    super.initState();
    _loadPenalties();
  }

  /// Load all penalties from database
  Future<void> _loadPenalties() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final penalties = await _databaseService.getPenalties();
      setState(() {
        _penalties = penalties;
      });
    } catch (e) {
      print('Error loading penalties: $e');
      _showErrorSnackBar('Failed to load penalties');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Show add penalty dialog
  void _showAddPenaltyDialog() {
    final TextEditingController userIdController = TextEditingController();
    final TextEditingController reportIdController = TextEditingController();
    final TextEditingController reasonController = TextEditingController();
    String selectedType = _penaltyTypes.first;
    int penaltyPoints = 1;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Penalty'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: userIdController,
                  decoration: const InputDecoration(
                    labelText: 'User ID',
                    hintText: 'Enter admin user ID',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                
                TextField(
                  controller: reportIdController,
                  decoration: const InputDecoration(
                    labelText: 'Report ID (Optional)',
                    hintText: 'Related report ID',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Penalty Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _penaltyTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.replaceAll('_', ' ').toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    const Text('Penalty Points: '),
                    Expanded(
                      child: Slider(
                        value: penaltyPoints.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        label: penaltyPoints.toString(),
                        onChanged: (value) {
                          setDialogState(() {
                            penaltyPoints = value.round();
                          });
                        },
                      ),
                    ),
                    Text(penaltyPoints.toString()),
                  ],
                ),
                const SizedBox(height: 16),
                
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    hintText: 'Explain the penalty reason',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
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
                if (userIdController.text.trim().isEmpty ||
                    reasonController.text.trim().isEmpty) {
                  _showErrorSnackBar('Please fill all required fields');
                  return;
                }

                try {
                  await _databaseService.addPenalty(
                    userId: userIdController.text.trim(),
                    reportId: reportIdController.text.trim().isEmpty 
                        ? null 
                        : reportIdController.text.trim(),
                    penaltyType: selectedType,
                    penaltyPoints: penaltyPoints,
                    reason: reasonController.text.trim(),
                  );

                  Navigator.pop(context);
                  _showSuccessSnackBar('Penalty added successfully');
                  await _loadPenalties();
                  widget.onPenaltyAdded?.call();
                } catch (e) {
                  _showErrorSnackBar('Failed to add penalty: $e');
                }
              },
              child: const Text('Add Penalty'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show penalty details dialog
  void _showPenaltyDetails(Map<String, dynamic> penalty) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Penalty Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Type', penalty['penalty_type']?.toString().replaceAll('_', ' ').toUpperCase() ?? 'Unknown'),
            _buildDetailRow('Points', penalty['penalty_points']?.toString() ?? '0'),
            _buildDetailRow('User ID', penalty['user_id']?.toString() ?? 'Unknown'),
            _buildDetailRow('Report ID', penalty['report_id']?.toString() ?? 'None'),
            _buildDetailRow('Date', _formatDate(penalty['created_at'])),
            const SizedBox(height: 16),
            const Text(
              'Reason:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                penalty['reason']?.toString() ?? 'No reason provided',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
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

  /// Build detail row widget
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  /// Format date for display
  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  /// Get penalty type color
  Color _getPenaltyTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'delay':
        return Colors.orange;
      case 'poor_quality':
        return Colors.red;
      case 'no_response':
        return Colors.purple;
      case 'incomplete_work':
        return Colors.amber;
      case 'communication_failure':
        return Colors.indigo;
      case 'sla_violation':
        return Colors.deepOrange;
      case 'customer_complaint':
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }

  /// Get penalty severity based on points
  String _getPenaltySeverity(int points) {
    if (points >= 8) return 'Critical';
    if (points >= 5) return 'High';
    if (points >= 3) return 'Medium';
    return 'Low';
  }

  /// Get penalty severity color
  Color _getPenaltySeverityColor(int points) {
    if (points >= 8) return Colors.red;
    if (points >= 5) return Colors.orange;
    if (points >= 3) return Colors.amber;
    return Colors.green;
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
        // Header section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red[50],
            border: Border(bottom: BorderSide(color: Colors.red[200]!)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.gavel, color: Colors.red[700], size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Penalty Management',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (widget.canAddPenalty)
                    ElevatedButton.icon(
                      onPressed: _showAddPenaltyDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Penalty'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.canAddPenalty
                    ? 'Track admin performance and issue penalties for violations'
                    : 'View penalty records and performance issues',
                style: TextStyle(
                  color: Colors.red[700],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        // Statistics section
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _buildStatsCard(
                  'Total Penalties',
                  _penalties.length.toString(),
                  Icons.warning,
                  Colors.red,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatsCard(
                  'This Month',
                  _penalties.where((p) {
                    try {
                      final date = DateTime.parse(p['created_at']);
                      final now = DateTime.now();
                      return date.year == now.year && date.month == now.month;
                    } catch (e) {
                      return false;
                    }
                  }).length.toString(),
                  Icons.calendar_month,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatsCard(
                  'Total Points',
                  _penalties.fold<int>(0, (sum, p) => sum + (p['penalty_points'] as int? ?? 0)).toString(),
                  Icons.score,
                  Colors.amber,
                ),
              ),
            ],
          ),
        ),

        // Penalties list
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _penalties.isEmpty
                  ? _buildEmptyState()
                  : _buildPenaltiesList(),
        ),
      ],
    );
  }

  /// Build statistics card
  Widget _buildStatsCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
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
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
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
            Icons.gavel,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No penalties issued',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.canAddPenalty
                ? 'Track admin performance and issue penalties when needed'
                : 'All admins are performing well',
            style: TextStyle(
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Build penalties list
  Widget _buildPenaltiesList() {
    // Sort penalties by date (newest first)
    final sortedPenalties = List.from(_penalties);
    sortedPenalties.sort((a, b) {
      try {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA);
      } catch (e) {
        return 0;
      }
    });

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sortedPenalties.length,
      itemBuilder: (context, index) {
        final penalty = sortedPenalties[index];
        final type = penalty['penalty_type']?.toString() ?? 'unknown';
        final points = penalty['penalty_points'] as int? ?? 0;
        final severity = _getPenaltySeverity(points);
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 2,
          child: InkWell(
            onTap: () => _showPenaltyDetails(penalty),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getPenaltyTypeColor(type),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          type.replaceAll('_', ' ').toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getPenaltySeverityColor(points),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$severity ($points pts)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatDate(penalty['created_at']),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // User info
                  Row(
                    children: [
                      Icon(Icons.person, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 6),
                      Text(
                        'User: ${penalty['user_id'] ?? 'Unknown'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      if (penalty['report_id'] != null)
                        Row(
                          children: [
                            Icon(Icons.assignment, size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 6),
                            Text(
                              'Report: ${penalty['report_id']}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Reason
                  Text(
                    penalty['reason']?.toString() ?? 'No reason provided',
                    style: const TextStyle(fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Action buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showPenaltyDetails(penalty),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text('View Details'),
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
