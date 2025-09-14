import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/ai_service.dart';
import '../auth/auth_service.dart';

class EnhancedReportScreen extends StatefulWidget {
  const EnhancedReportScreen({super.key});

  @override
  State<EnhancedReportScreen> createState() => _EnhancedReportScreenState();
}

class _EnhancedReportScreenState extends State<EnhancedReportScreen> {
  // Report state
  File? _selectedImage;
  Position? _currentPosition;
  bool _isSubmitting = false;
  bool _isGeneratingAI = false;
  String _locationMessage = "Initializing...";
  String _selectedCategory = 'Other';
  String _aiGeneratedDescription = '';
  String _aiGeneratedCategory = 'Other';
  String _aiGeneratedPriority = 'medium';
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  // Dashboard state
  bool _isLoadingReports = false;
  List<dynamic> _myReports = const [];
  List<dynamic> _nearbyCompleted = const [];
  List<Map<String, dynamic>> _categories = const [
    {'id': 1, 'name': 'Garbage', 'icon': '🗑️', 'color': '#FF5722'},
    {'id': 2, 'name': 'Road Damage', 'icon': '🛣️', 'color': '#795548'},
    {'id': 3, 'name': 'Street Light', 'icon': '💡', 'color': '#FFC107'},
    {'id': 4, 'name': 'Water Supply', 'icon': '💧', 'color': '#2196F3'},
    {'id': 5, 'name': 'Public Toilet', 'icon': '🚻', 'color': '#9C27B0'},
    {'id': 6, 'name': 'Traffic Signal', 'icon': '🚦', 'color': '#F44336'},
    {'id': 7, 'name': 'Drainage', 'icon': '🌊', 'color': '#00BCD4'},
    {'id': 8, 'name': 'Parks & Gardens', 'icon': '🌳', 'color': '#4CAF50'},
    {'id': 9, 'name': 'Other', 'icon': '📋', 'color': '#607D8B'},
  ];

  final AuthService _authService = AuthService();
  final SupabaseClient _supabase = Supabase.instance.client;

  final List<String> _priorityLevels = ['low', 'medium', 'high', 'urgent'];
  final Map<String, Color> _priorityColors = {
    'low': Colors.green,
    'medium': Colors.orange,
    'high': Colors.red,
    'urgent': Colors.purple,
  };

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadCategories();
    _loadReports();
  }

  @override
  void dispose() {
    _descController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locationMessage = "Location permissions are permanently denied. Please enable them from settings.";
        });
        return;
      }

      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        setState(() {
          _locationMessage = "Location permissions are denied.";
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _locationMessage = 'Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationMessage = "Could not get location. Please enable GPS.";
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _supabase.from('categories').select().eq('is_active', true);
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      print('Error loading categories: $e');
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: ImageSource.camera);
      if (picked != null) {
        if (!mounted) return;
        setState(() {
          _selectedImage = File(picked.path);
        });
        
        // Generate AI description and categorization
        _generateAIData();
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  Future<void> _generateAIData() async {
    if (_selectedImage == null) return;

    setState(() {
      _isGeneratingAI = true;
    });

    try {
      // Generate AI description
      final description = await AIService.generateDescriptionFromImage(_selectedImage!);
      
      // Generate AI category
      final category = await AIService.categorizeIssue(_selectedImage!, description);
      
      // Generate AI priority
      final priority = await AIService.generatePriority(_selectedImage!, description);

      if (!mounted) return;
      setState(() {
        _aiGeneratedDescription = description;
        _aiGeneratedCategory = category;
        _aiGeneratedPriority = priority;
        _selectedCategory = category;
        _isGeneratingAI = false;
      });

      // Auto-fill title based on category
      _titleController.text = '${category.replaceAll('_', ' ')} Issue';
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGeneratingAI = false;
      });
      print('Error generating AI data: $e');
    }
  }

  Future<void> _submitReport() async {
    if (_selectedImage == null || _currentPosition == null) {
      _showSnackBar('Please capture a photo and ensure location is enabled.', Colors.red);
      return;
    }

    if (_titleController.text.trim().isEmpty) {
      _showSnackBar('Please enter a title for your report.', Colors.red);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final filePath = _selectedImage!.path;
      final fileExt = filePath.contains('.') ? filePath.split('.').last : 'jpg';
      final uniqueName = 'public/${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      // Upload to Supabase Storage
      await _supabase.storage
          .from('report_images')
          .upload(uniqueName, _selectedImage!);

      final publicUrl = _supabase.storage
          .from('report_images')
          .getPublicUrl(uniqueName);

      // Find category ID
      String? categoryId;
      if (_categories.isNotEmpty) {
        try {
          final category = _categories.firstWhere(
            (cat) => cat['name'] == _selectedCategory,
            orElse: () => _categories.first,
          );
          categoryId = category['id'];
        } catch (e) {
          print('Error finding category: $e');
          categoryId = _categories.isNotEmpty ? _categories.first['id'] : null;
        }
      }

      // Insert into Supabase table with simplified structure
      final data = <String, dynamic>{
        'user_id': _authService.currentUser?.uid ?? 'mock_user',
        'title': _titleController.text.trim(),
        'description': _descController.text.trim().isEmpty ? _aiGeneratedDescription : _descController.text.trim(),
        'ai_generated_description': _aiGeneratedDescription,
        'category': _selectedCategory,
        'status': 'submitted',
        'is_public': true,
        'priority': _aiGeneratedPriority,
        'image_url': publicUrl,
        'latitude': _currentPosition!.latitude,
        'longitude': _currentPosition!.longitude,
        'created_at': DateTime.now().toIso8601String(),
        'phone_number': _authService.currentUser?.phoneNumber ?? '+919040432934',
      };

      try {
        await _supabase.from('reports').insert(data);
      } catch (e) {
        // Fallback to minimal schema if columns are missing
        final minimal = <String, dynamic>{
          'image_url': publicUrl,
          'latitude': _currentPosition!.latitude,
          'longitude': _currentPosition!.longitude,
          'status': 'submitted',
          'created_at': DateTime.now().toIso8601String(),
        };
        await _supabase.from('reports').insert(minimal);
      }

      if (!mounted) return;
      _showSnackBar('Report submitted successfully!', Colors.green);

      // Reset form
      setState(() {
        _selectedImage = null;
        _titleController.clear();
        _descController.clear();
        _aiGeneratedDescription = '';
        _selectedCategory = 'Other';
        _aiGeneratedCategory = 'Other';
        _aiGeneratedPriority = 'medium';
        _isSubmitting = false;
      });

      await _loadReports();
    } catch (e) {
      debugPrint('Submit error: $e');
      if (!mounted) return;
      _showSnackBar('Failed to submit report. Please try again.', Colors.red);
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoadingReports = true;
    });

    try {
      final userId = _authService.currentUser?.uid ?? 'mock_user';

      // Load user's reports
      final myReports = await _supabase
          .from('reports')
          .select('''
            *,
            categories(name, icon, color),
            users(phone_number)
          ''')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      // Load completed reports near user
      final completedReports = await _supabase
          .from('reports')
          .select('''
            *,
            categories(name, icon, color),
            users(phone_number)
          ''')
          .eq('status', 'completed')
          .limit(200);

      List<dynamic> nearby = completedReports;
      if (_currentPosition != null) {
        nearby = completedReports.where((r) {
          final lat = (r['latitude'] as num?)?.toDouble();
          final lon = (r['longitude'] as num?)?.toDouble();
          if (lat == null || lon == null) return false;
          final d = Geolocator.distanceBetween(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            lat,
            lon,
          );
          return d <= 1000; // within 1km
        }).toList();
      }

      if (!mounted) return;
      setState(() {
        _myReports = myReports;
        _nearbyCompleted = nearby;
      });
    } catch (e) {
      debugPrint('Load reports error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingReports = false;
        });
      }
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

  Widget _buildNewReportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title Input
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Report Title *',
              hintText: 'Brief title for your report',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.title),
            ),
          ),
          const SizedBox(height: 16),

          // Image preview with AI processing
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _selectedImage == null
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt, size: 50, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('No photo selected'),
                      ],
                    ),
                  )
                : Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          _selectedImage!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (_isGeneratingAI)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 8),
                                Text('AI is analyzing...', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),

          // Location
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _locationMessage,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh location',
                    onPressed: _getCurrentLocation,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // AI Generated Description
          if (_aiGeneratedDescription.isNotEmpty)
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'AI Generated Description',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_aiGeneratedDescription),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Category Selection
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            items: _categories
                .map((c) => DropdownMenuItem<String>(
                      value: c['name'],
                      child: Row(
                        children: [
                          _buildCategoryIcon(c['icon']),
                          const SizedBox(width: 8),
                          Text(c['name']),
                        ],
                      ),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _selectedCategory = v ?? 'Other'),
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.category),
            ),
          ),
          const SizedBox(height: 16),

          // Priority Selection
          DropdownButtonFormField<String>(
            initialValue: _aiGeneratedPriority,
            items: _priorityLevels
                .map((p) => DropdownMenuItem<String>(
                      value: p,
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _priorityColors[p],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(p.toUpperCase()),
                        ],
                      ),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _aiGeneratedPriority = v ?? 'medium'),
            decoration: const InputDecoration(
              labelText: 'Priority',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.priority_high),
            ),
          ),
          const SizedBox(height: 16),

          // Description
          TextField(
            controller: _descController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Additional Description (optional)',
              hintText: 'Add any additional details about this issue',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.description),
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickImageFromCamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture Photo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Submit Report'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList(List<dynamic> reports, {String emptyMessage = 'No reports found.'}) {
    if (_isLoadingReports) {
      return const Center(child: CircularProgressIndicator());
    }

    if (reports.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(emptyMessage),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final report = reports[index] as Map<String, dynamic>;
        final category = report['categories'] as Map<String, dynamic>?;
        final status = (report['status'] as String?) ?? 'Unknown';
        final priority = (report['priority'] as String?) ?? 'medium';
        final img = report['image_url'] as String?;

        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: img != null
                          ? CachedNetworkImage(
                              imageUrl: img,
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
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _priorityColors[priority]?.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  priority.toUpperCase(),
                                  style: TextStyle(
                                    color: _priorityColors[priority],
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(status).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    color: _getStatusColor(status),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (report['ai_generated_description'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Container(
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
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(report['created_at']),
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    const Spacer(),
                    if (report['upvotes'] != null && report['upvotes'] > 0)
                      Row(
                        children: [
                          Icon(Icons.thumb_up, size: 16, color: Colors.green.shade600),
                          const SizedBox(width: 4),
                          Text(
                            '${report['upvotes']}',
                            style: TextStyle(color: Colors.green.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown date';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Unknown date';
    }
  }

  // Safely render category icon from various formats (int code, numeric string, emoji/text)
  Widget _buildCategoryIcon(dynamic icon) {
    if (icon == null) {
      return const Icon(Icons.category, size: 18, color: Colors.grey);
    }
    if (icon is int) {
      return Icon(IconData(icon, fontFamily: 'MaterialIcons'), size: 18);
    }
    if (icon is String) {
      final code = int.tryParse(icon);
      if (code != null) {
        return Icon(IconData(code, fontFamily: 'MaterialIcons'), size: 18);
      }
      // Non-numeric string (emoji or label)
      return Text(icon, style: const TextStyle(fontSize: 16));
    }
    return const Icon(Icons.category, size: 18, color: Colors.grey);
  }

  Widget _buildMyReportsTab() {
    return RefreshIndicator(
      onRefresh: _loadReports,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              labelColor: Colors.green.shade800,
              tabs: const [
                Tab(text: 'My Reports'),
                Tab(text: 'Completed Near You'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildReportsList(
                    _myReports,
                    emptyMessage: 'No reports yet. Submit your first report!',
                  ),
                  _buildReportsList(
                    _nearbyCompleted,
                    emptyMessage: 'No completed reports near you.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green.shade800,
          title: const Text('Civic Report'),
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
          bottom: const TabBar(
            tabs: [
              Tab(text: 'New Report', icon: Icon(Icons.add_a_photo_outlined)),
              Tab(text: 'Dashboard', icon: Icon(Icons.dashboard_outlined)),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildNewReportTab(), _buildMyReportsTab()],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _pickImageFromCamera,
          icon: const Icon(Icons.camera_alt),
          label: const Text('Capture'),
          backgroundColor: Colors.green.shade700,
        ),
      ),
    );
  }
}
