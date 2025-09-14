import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import '../models/report_model.dart';
import '../services/auth_service.dart';
import '../services/gemini_ai_service.dart';
import '../database/database_service.dart';
import '../config/app_config.dart';

/// Screen for submitting new civic reports
/// Includes camera integration, location tracking, and AI-powered descriptions
class ReportScreen extends StatefulWidget {
  const ReportScreen({Key? key}) : super(key: key);

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  final ImagePicker _imagePicker = ImagePicker();
  final AuthService _authService = AuthService();
  final GeminiAIService _aiService = GeminiAIService();
  final DatabaseService _databaseService = DatabaseService();
  
  File? _selectedImage;
  String _selectedCategory = AppConfig.reportCategories.first;
  Position? _currentPosition;
  String? _currentAddress;
  bool _isLoadingLocation = false;
  bool _isLoadingAI = false;
  bool _isSubmitting = false;
  String _aiDescription = '';
  int _aiSeverity = 1;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Get current location with permission handling
  Future<void> _getCurrentLocation() async {
    if (!AppConfig.enableLocationTracking) {
      return;
    }

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      // Check location permission
      final permission = await Permission.location.request();
      if (permission.isDenied) {
        _showErrorSnackBar('Location permission is required to submit reports');
        return;
      }

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showErrorSnackBar('Please enable location services');
        return;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: AppConfig.locationTimeoutSeconds),
      );

      setState(() {
        _currentPosition = position;
      });

      // Get address from coordinates (reverse geocoding)
      await _getAddressFromCoordinates(position);

    } catch (e) {
      print('Error getting location: $e');
      _showErrorSnackBar('Failed to get current location');
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  /// Get address from coordinates using reverse geocoding
  Future<void> _getAddressFromCoordinates(Position position) async {
    try {
      // For now, we'll use a simple format. In a real app, you'd use geocoding service
      setState(() {
        _currentAddress = '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
      });
    } catch (e) {
      print('Error getting address: $e');
    }
  }

  /// Take photo using camera
  Future<void> _takePhoto() async {
    try {
      // Request camera permission
      final permission = await Permission.camera.request();
      if (permission.isDenied) {
        _showErrorSnackBar('Camera permission is required');
        return;
      }

      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera, // Enforce live photo capture only
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (photo != null) {
        setState(() {
          _selectedImage = File(photo.path);
        });

        // Generate AI description if enabled
        if (AppConfig.enableAI && _aiService.isConfigured()) {
          await _generateAIDescription();
        }
      }
    } catch (e) {
      print('Error taking photo: $e');
      _showErrorSnackBar('Failed to take photo');
    }
  }

  /// Generate AI description from the selected image
  Future<void> _generateAIDescription() async {
    if (_selectedImage == null) return;

    setState(() {
      _isLoadingAI = true;
    });

    try {
      // Generate description
      final description = await _aiService.generateCivicReportDescription(_selectedImage!);
      
      // Suggest category
      final suggestedCategory = await _aiService.suggestCategory(_selectedImage!);
      
      // Assess severity
      final severity = await _aiService.assessSeverity(description, imageFile: _selectedImage);

      setState(() {
        _aiDescription = description;
        _aiSeverity = severity;
        if (suggestedCategory != null && AppConfig.reportCategories.contains(suggestedCategory)) {
          _selectedCategory = suggestedCategory;
        }
        
        // Auto-fill the description if it's empty
        if (_descriptionController.text.trim().isEmpty) {
          _descriptionController.text = description;
        }
      });

      _showSuccessSnackBar('AI analysis completed');
    } catch (e) {
      print('Error generating AI description: $e');
      _showErrorSnackBar('AI analysis failed: ${e.toString()}');
    } finally {
      setState(() {
        _isLoadingAI = false;
      });
    }
  }

  /// Submit the report
  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedImage == null) {
      _showErrorSnackBar('Please take a photo of the issue');
      return;
    }

    if (_currentPosition == null) {
      _showErrorSnackBar('Location is required. Please enable location services');
      return;
    }

    final currentUser = _authService.currentUser;
    if (currentUser == null) {
      _showErrorSnackBar('User not authenticated');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Save image to local storage
      final imagePath = await _databaseService.saveImage(_selectedImage!);

      // Create report model
      final report = ReportModel(
        id: const Uuid().v4(),
        userId: currentUser.id,
        title: _titleController.text.trim().isNotEmpty 
            ? _titleController.text.trim() 
            : _selectedCategory, // Use category as title if no title provided
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        status: AppConfig.statusReported,
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        address: _currentAddress,
        localImagePath: imagePath,
        createdAt: DateTime.now(),
        aiDescription: _aiDescription.isNotEmpty ? _aiDescription : null,
        priority: _aiSeverity,
      );

      // Submit to local database
      await _databaseService.submitReport(report);

      // Show success and navigate back
      _showSuccessSnackBar('Report submitted successfully!');
      
      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }

    } catch (e) {
      print('Error submitting report: $e');
      _showErrorSnackBar('Failed to submit report: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  /// Show error snackbar
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Show success snackbar
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Issue'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          if (_isLoadingLocation || _isLoadingAI || _isSubmitting)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Photo section
              _buildPhotoSection(),
              
              const SizedBox(height: 24),
              
              // Location section
              _buildLocationSection(),
              
              const SizedBox(height: 24),
              
              // Category selection
              _buildCategorySection(),
              
              const SizedBox(height: 24),
              
              // Title field (optional)
              _buildTitleField(),
              
              const SizedBox(height: 16),
              
              // Description field
              _buildDescriptionField(),
              
              if (_aiDescription.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildAISection(),
              ],
              
              const SizedBox(height: 32),
              
              // Submit button
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Photo Evidence *',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Take a live photo of the civic issue',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            
            if (_selectedImage != null) ...[
              // Show selected image
              Container(
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    _selectedImage!,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Take photo button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: Text(_selectedImage != null ? 'Retake Photo' : 'Take Photo'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Location',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_isLoadingLocation) ...[
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            
            if (_currentPosition != null) ...[
              Text(
                _currentAddress ?? 'Location detected',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                'Lat: ${_currentPosition!.latitude.toStringAsFixed(6)}, '
                'Lng: ${_currentPosition!.longitude.toStringAsFixed(6)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ] else ...[
              const Text(
                'Getting location...',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ],
            
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _getCurrentLocation,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Refresh Location'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Category *',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              items: AppConfig.reportCategories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedCategory = value;
                  });
                }
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a category';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: InputDecoration(
        labelText: 'Title (Optional)',
        hintText: 'Brief title for the issue',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        prefixIcon: const Icon(Icons.title),
      ),
      maxLength: AppConfig.maxTitleLength,
      validator: (value) {
        if (value != null && value.isNotEmpty && !AppConfig.isValidTitle(value)) {
          return 'Title is too long';
        }
        return null;
      },
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      decoration: InputDecoration(
        labelText: 'Description *',
        hintText: 'Describe the civic issue in detail...',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        prefixIcon: const Icon(Icons.description),
      ),
      maxLines: 4,
      maxLength: AppConfig.maxDescriptionLength,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please provide a description';
        }
        if (!AppConfig.isValidDescription(value)) {
          return 'Description is too long';
        }
        return null;
      },
    );
  }

  Widget _buildAISection() {
    return Card(
      elevation: 2,
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.smart_toy, color: Colors.blue[700], size: 20),
                const SizedBox(width: 8),
                Text(
                  'AI Analysis',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue[700],
                  ),
                ),
                if (_isLoadingAI) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[700]!),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            
            Text(
              _aiDescription,
              style: const TextStyle(fontSize: 14),
            ),
            
            const SizedBox(height: 8),
            
            Row(
              children: [
                Text(
                  'Severity: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.blue[700],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(_aiSeverity),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _getSeverityText(_aiSeverity),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitReport,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 2,
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text(
                'Submit Report',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Color _getSeverityColor(int severity) {
    switch (severity) {
      case 5: return Colors.red[700]!;
      case 4: return Colors.orange[700]!;
      case 3: return Colors.yellow[700]!;
      case 2: return Colors.blue[700]!;
      default: return Colors.green[700]!;
    }
  }

  String _getSeverityText(int severity) {
    switch (severity) {
      case 5: return 'Critical';
      case 4: return 'High';
      case 3: return 'Medium';
      case 2: return 'Low';
      default: return 'Normal';
    }
  }
}
