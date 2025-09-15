import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:civic_report_app/database/local_database.dart';
import 'package:civic_report_app/services/gemini_ai_service.dart';
import 'package:civic_report_app/screens/report_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  File? _selectedImage;
  Position? _currentPosition;
  bool _isSubmitting = false;
  String _locationMessage = "Initializing...";
  String? _selectedCategory;
  final TextEditingController _descController = TextEditingController();
  String? _aiDescription;
  bool _isGeneratingDescription = false;

  final List<String> _categories = const [
    'Garbage', 'Road Damage', 'Street Light', 'Water Supply', 'Public Toilet', 'Other'
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    // ... (Your existing _getCurrentLocation logic is good, keep it)
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: ImageSource.camera);
      if (picked != null) {
        if (!mounted) return;
        setState(() {
          _selectedImage = File(picked.path);
          _aiDescription = null;
        });
        await _generateAIDescription();
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  Future<void> _generateAIDescription() async {
    if (_selectedImage == null) return;
    
    final geminiService = GeminiAIService();
    geminiService.initialize(); // Ensure it's initialized
    
    if (!geminiService.isConfigured()) {
      debugPrint('Gemini AI service not configured');
      return;
    }
    
    setState(() => _isGeneratingDescription = true);
    
    try {
      final description = await geminiService.generateCivicReportDescription(_selectedImage!);
      if (mounted) setState(() => _aiDescription = description);
    } catch (e) {
      debugPrint('Error generating AI description: $e');
      if (mounted) setState(() => _aiDescription = 'Error generating description.');
    } finally {
      if (mounted) setState(() => _isGeneratingDescription = false);
    }
  }

  Future<void> _submitReport() async {
    if (_selectedImage == null || _currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture a photo and ensure location is enabled.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final pos = _currentPosition!;
      final localPath = await LocalDatabase.instance.copyImageToAppDir(_selectedImage!);
      final imageUrl = 'file://$localPath';

      final data = {
        'image_url': imageUrl,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'status': 'submitted',
        'is_public': 1,
        'created_at': DateTime.now().toIso8601String(),
        'category': _selectedCategory,
        'description': _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        'ai_description': _aiDescription,
      };

      await LocalDatabase.instance.insertReport(data);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted successfully!'), backgroundColor: Colors.green),
      );

      setState(() {
        _selectedImage = null;
        _descController.clear();
        _selectedCategory = null;
        _aiDescription = null;
        _isSubmitting = false;
      });

    } catch (e) {
      debugPrint('Submit error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit report.'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ... Keep the rest of your UI build methods from `report_screen.dart`
  // Make sure the submit button calls `_submitReport` and the camera button calls `_pickImageFromCamera`.
  
  @override
  Widget build(BuildContext context) {
    // This should be the UI from your `report_screen.dart` file.
    // It is already quite good. Just ensure the buttons are connected correctly.
    return Scaffold(
      // ... your existing UI ...
    );
  }
}