import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'database/local_database.dart';
import 'services/gemini_ai_service.dart';
import 'screens/report_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  // New report state
  File? _selectedImage; // 1. Image file selected by the user
  Position? _currentPosition; // 2. User's GPS coordinates
  bool _isSubmitting = false; // 3. Loading indicator for submit
  String _locationMessage = "Initializing..."; // 4. Location status message
  String?
      _selectedCategory; // 5. Optional: local category selection (not persisted if column missing)
  Key _categoryDropdownKey = UniqueKey(); // Key to reset dropdown
  final TextEditingController _descController =
      TextEditingController(); // 6. Optional description
  String? _aiDescription; // 7. AI-generated description
  bool _isGeneratingDescription = false; // 8. Loading state for AI generation

  // Severity detection
  String? _selectedSeverity; // 9. Severity level
  String? _aiSeverity; // 10. AI-determined severity
  bool _isClassifyingSeverity =
      false; // 11. Loading state for severity classification

  // Dashboard state
  bool _isLoadingReports = false;
  List<dynamic> _myReports = const [];
  List<dynamic> _nearbyCompleted = const [];

  // Local categories list (expand as needed)
  final List<String> _categories = const <String>[
    'Garbage',
    'Road Damage',
    'Street Light',
    'Water Supply',
    'Public Toilet',
    'Other',
  ];

  // Severity levels
  final List<String> _severityLevels = const <String>[
    'Low',
    'Medium',
    'High',
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadReports();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  // 1. Get current location with permission handling
  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locationMessage =
              "Location permissions are permanently denied. Please enable them from settings.";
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
          desiredAccuracy: LocationAccuracy.high);

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _locationMessage =
            'Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationMessage = "Could not get location. Please enable GPS.";
      });
    }
  }

  // 2. Pick image from camera
  Future<void> _pickImageFromCamera() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: ImageSource.camera);
      if (picked != null) {
        if (!mounted) return;
        setState(() {
          _selectedImage = File(picked.path);
          _aiDescription =
              null; // Reset AI description when new image is selected
        });

        // Automatically generate AI description, suggest category, and classify severity
        await _generateAIDescription();
        await _suggestCategory();
        await _classifySeverity();
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  // Generate AI description from image
  Future<void> _generateAIDescription() async {
    if (_selectedImage == null) return;

    final geminiService = GeminiAIService();
    if (!geminiService.isConfigured()) {
      debugPrint('Gemini AI service not configured');
      return;
    }

    setState(() {
      _isGeneratingDescription = true;
    });

    try {
      final description =
          await geminiService.generateCivicReportDescription(_selectedImage!);
      if (!mounted) return;
      setState(() {
        _aiDescription = description;
      });
    } catch (e) {
      debugPrint('Error generating AI description: $e');
      if (mounted) {
        setState(() {
          _aiDescription =
              'Error generating description. Please add a manual description.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingDescription = false;
        });
      }
    }
  }

  // Suggest category using AI
  Future<void> _suggestCategory() async {
    if (_selectedImage == null) return;

    final geminiService = GeminiAIService();
    if (!geminiService.isConfigured()) return;

    try {
      final suggestedCategory =
          await geminiService.suggestCategory(_selectedImage!);
      if (suggestedCategory != null && mounted) {
        setState(() {
          _selectedCategory = suggestedCategory;
        });
      }
    } catch (e) {
      debugPrint('Error suggesting category: $e');
    }
  }

  // Use AI description as manual description
  void _useAIDescription() {
    if (_aiDescription != null &&
        !_aiDescription!.toLowerCase().contains('error')) {
      setState(() {
        _descController.text = _aiDescription!;
      });
    }
  }

  // Classify severity using AI
  Future<void> _classifySeverity() async {
    if (_aiDescription == null ||
        _aiDescription!.toLowerCase().contains('error')) {
      return;
    }

    setState(() {
      _isClassifyingSeverity = true;
    });

    try {
      // Use AI to classify severity based on the description
      final geminiService = GeminiAIService();
      if (!geminiService.isConfigured()) {
        debugPrint('Gemini AI service not configured');
        return;
      }

      // Create a prompt for severity classification
      final severityPrompt = '''
Based on the following civic issue description, classify the severity level as Low, Medium, or High.

Description: $_aiDescription

Classification criteria:
- Low: Minor issues that don't pose immediate risks (e.g., minor littering, small decorative issues)
- Medium: Issues that affect daily life or could worsen if not addressed (e.g., broken street lights, moderate road damage, public facility maintenance)
- High: Critical issues that pose immediate safety or health risks (e.g., dangerous road damage, major water leaks, large garbage accumulations, safety hazards)

Respond with only one word: Low, Medium, or High.''';

      final severity = await geminiService.classifyTextSeverity(severityPrompt);
      if (severity != null && mounted) {
        setState(() {
          _aiSeverity = severity;
          _selectedSeverity =
              severity; // Auto-select the AI-determined severity
        });
      }
    } catch (e) {
      debugPrint('Error classifying severity: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isClassifyingSeverity = false;
        });
      }
    }
  }

  // 3. Submit the report to local DB (and Supabase if available)
  Future<void> _submitReport() async {
    // Validation: ensure both image and location are available
    if (_selectedImage == null || _currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please capture a photo and ensure location is enabled.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Loading state on
    setState(() {
      _isSubmitting = true;
    });

    try {
      final pos = _currentPosition!;
      String? imageUrl;

      // Save image locally and use file path as image_url
      if (_selectedImage != null) {
        try {
          final localPath =
              await LocalDatabase.instance.copyImageToAppDir(_selectedImage!);
          imageUrl = 'file://$localPath';
        } catch (e) {
          debugPrint('Failed to save image locally: $e');
        }
      }

      final data = <String, dynamic>{
        'image_url': imageUrl,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'status': 'submitted',
        'is_public': true,
        'created_at': DateTime.now().toIso8601String(),
        'category': _selectedCategory,
        'description': _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        'ai_description': _aiDescription,
        'severity': _selectedSeverity,
        'ai_severity': _aiSeverity,
      };

      // Insert into local DB first
      await LocalDatabase.instance.insertReport(data);

      // Try Supabase upload non-blocking; if it fails, local DB still has it
      try {
        final filePath = _selectedImage!.path;
        final fileExt =
            filePath.contains('.') ? filePath.split('.').last : 'jpg';
        final uniqueName =
            'public/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final supabase = Supabase.instance.client;
        await supabase.storage
            .from('report_images')
            .upload(uniqueName, _selectedImage!);
        final publicUrl =
            supabase.storage.from('report_images').getPublicUrl(uniqueName);
        final supabaseData = Map<String, dynamic>.from(data);
        supabaseData['image_url'] = publicUrl;
        await supabase.from('reports').insert(supabaseData);
      } catch (e) {
        debugPrint('Supabase upload failed, using local DB only: $e');
      }

      debugPrint('Report submitted to local DB successfully with data: $data');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Reset form fields and refresh reports
      setState(() {
        _selectedImage = null;
        _descController.clear();
        _selectedCategory = null;
        _categoryDropdownKey = UniqueKey();
        _aiDescription = null;
        _selectedSeverity = null;
        _aiSeverity = null;
        _isSubmitting = false;
      });

      // Refresh the reports list
      await _loadReports();
    } catch (e) {
      debugPrint('Submit error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to submit report. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      // On failure, just stop the loading indicator.
      setState(() {
        _isSubmitting = false;
      });
    } finally {
      // Ensure loading state is always reset
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoadingReports = true;
    });

    try {
      // Load from local DB
      final myReports = await LocalDatabase.instance.fetchReports(limit: 50);

      // Completed near you (within ~1km) from local DB
      final completed = await LocalDatabase.instance
          .fetchReportsByStatus('completed', limit: 200);

      final pos = _currentPosition;
      List<dynamic> nearby = completed;
      if (pos != null) {
        nearby = completed.where((r) {
          final lat = (r['latitude'] as num?)?.toDouble();
          final lon = (r['longitude'] as num?)?.toDouble();
          if (lat == null || lon == null) return false;
          final d = Geolocator.distanceBetween(
            pos.latitude,
            pos.longitude,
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

  Widget _buildNewReportTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Image preview
          if (_selectedImage == null)
            Container(
              height: 200,
              width: double.infinity,
              color: Colors.grey.shade300,
              alignment: Alignment.center,
              child: const Text('No photo selected.'),
            )
          else
            Image.file(
              _selectedImage!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),

          const SizedBox(height: 16),

          // 2. Location
          Row(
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

          const SizedBox(height: 16),

          // 3. Category (local only)
          DropdownButtonFormField<String>(
            key: _categoryDropdownKey,
            initialValue: _selectedCategory,
            items: _categories
                .map((c) => DropdownMenuItem<String>(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => _selectedCategory = v,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // 4. Severity Selection
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedSeverity,
                  items: _severityLevels
                      .map((s) => DropdownMenuItem<String>(
                            value: s,
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _getSeverityColor(s),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(s),
                              ],
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSeverity = v),
                  decoration: const InputDecoration(
                    labelText: 'Severity',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (_isClassifyingSeverity)
                const Padding(
                  padding: EdgeInsets.only(left: 8.0),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              if (_aiSeverity != null && !_isClassifyingSeverity)
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Tooltip(
                    message: 'AI suggested: $_aiSeverity',
                    child: Icon(
                      Icons.auto_awesome,
                      color: Colors.blue.shade600,
                      size: 20,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // 5. AI-Generated Description
          if (_selectedImage != null) _buildAIDescriptionSection(),

          const SizedBox(height: 16),

          // 5. Manual Description (optional)
          TextField(
            controller: _descController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Description (optional)',
              hintText: 'Short note about this issue',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // 5. Button to capture photo
          ElevatedButton.icon(
            onPressed: _pickImageFromCamera,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Capture Photo'),
          ),

          const SizedBox(height: 12),

          // 6. Submit Report button
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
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
        ],
      ),
    );
  }

  Widget _buildReportsList(
    List<dynamic> reports, {
    String emptyMessage = 'No reports found.',
  }) {
    if (_isLoadingReports) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      );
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
        final r = reports[index] as Map<String, dynamic>;
        final img = r['image_url'] as String?;
        final status = (r['status'] as String?) ?? 'Unknown';
        final lat = (r['latitude'] as num?)?.toDouble();
        final lon = (r['longitude'] as num?)?.toDouble();

        return Card(
          elevation: 1,
          child: ListTile(
            leading: img != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: _buildImage(img),
                  )
                : const Icon(Icons.image_not_supported),
            title: Text('Status: $status'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lat != null && lon != null
                      ? 'Location: ${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}'
                      : 'Location: N/A',
                ),
                if (r['category'] != null)
                  Text(
                    'Category: ${r['category']}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                if (r['severity'] != null)
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _getSeverityColor(r['severity']),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Severity: ${r['severity']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ReportDetailScreen(report: r),
                ),
              );
            },
          ),
        );
      },
    );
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
                    emptyMessage: 'No reports yet.',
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

  Widget _buildImage(String urlOrPath) {
    if (urlOrPath.startsWith('file://')) {
      return Image.file(
        File(urlOrPath.replaceFirst('file://', '')),
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
      );
    }
    return Image.network(
      urlOrPath,
      width: 56,
      height: 56,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
    );
  }

  Widget _buildAIDescriptionSection() {
    return Card(
      elevation: 1,
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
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
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
                const Spacer(),
                if (_isGeneratingDescription)
                  const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isGeneratingDescription)
              const Text(
                'Analyzing image...',
                style: TextStyle(fontStyle: FontStyle.italic),
              )
            else if (_aiDescription != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      _aiDescription!,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!_aiDescription!.toLowerCase().contains('error'))
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: _useAIDescription,
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Use as Description'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.blue.shade700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: _generateAIDescription,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Regenerate'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                ],
              )
            else
              Column(
                children: [
                  const Text(
                    'AI description not available. Please ensure you have configured your Gemini API key.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _generateAIDescription,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Try Again'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // Get color for severity level
  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green.shade800,
          title: const Text('Civic Report'),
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
        ),
      ),
    );
  }
}
