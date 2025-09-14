import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/env_config.dart';

class GeminiAIService {
  static final GeminiAIService _instance = GeminiAIService._internal();
  factory GeminiAIService() => _instance;
  GeminiAIService._internal();

  GenerativeModel? _model;

  /// Initialize the Gemini AI model
  void initialize() {
    if (EnvConfig.geminiApiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      debugPrint('Warning: Please set your actual Gemini API key in env_config.dart');
      return;
    }

    _model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: EnvConfig.geminiApiKey,
    );
  }

  /// Generate description for civic report from image
  Future<String> generateCivicReportDescription(File imageFile) async {
    try {
      if (_model == null) {
        initialize();
        if (_model == null) {
          throw Exception('Gemini AI model not initialized. Please check your API key.');
        }
      }

      // Read image bytes
      final Uint8List imageBytes = await imageFile.readAsBytes();

      // Create the prompt for civic issue analysis
      const prompt = '''
Analyze this image and provide a brief, professional description for a civic report. 
Focus on identifying:
1. What type of civic issue this is (road damage, garbage, infrastructure problem, etc.)
2. The severity and specific details of the problem
3. Any safety concerns or urgency

Please provide a concise description (2-3 sentences) that would be helpful for city officials to understand and prioritize this issue. Be objective and descriptive.
''';

      // Generate content with image
      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', imageBytes),
        ])
      ];

      final response = await _model!.generateContent(content);
      
      if (response.text == null || response.text!.isEmpty) {
        return 'Unable to generate description for this image.';
      }

      return response.text!.trim();
    } catch (e) {
      debugPrint('Error generating AI description: $e');
      if (e.toString().contains('API_KEY_INVALID') || e.toString().contains('permission')) {
        return 'Invalid API key. Please check your Gemini API key configuration.';
      } else if (e.toString().contains('quota') || e.toString().contains('limit')) {
        return 'API quota exceeded. Please try again later.';
      } else if (e.toString().contains('network') || e.toString().contains('connection')) {
        return 'Network error. Please check your internet connection and try again.';
      } else {
        return 'Unable to generate description. Please try again or add a manual description.';
      }
    }
  }

  /// Generate a suggested category based on the image
  Future<String?> suggestCategory(File imageFile) async {
    try {
      if (_model == null) {
        initialize();
        if (_model == null) return null;
      }

      final Uint8List imageBytes = await imageFile.readAsBytes();

      const prompt = '''
Based on this image, suggest the most appropriate category from these options:
- Garbage
- Road Damage
- Street Light
- Water Supply
- Public Toilet
- Other

Respond with ONLY the category name, nothing else.
''';

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', imageBytes),
        ])
      ];

      final response = await _model!.generateContent(content);
      
      if (response.text == null || response.text!.isEmpty) {
        return null;
      }

      final suggestion = response.text!.trim();
      
      // Validate that the response matches one of our categories
      const validCategories = [
        'Garbage',
        'Road Damage',
        'Street Light',
        'Water Supply',
        'Public Toilet',
        'Other'
      ];
      
      for (final category in validCategories) {
        if (suggestion.toLowerCase().contains(category.toLowerCase())) {
          return category;
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('Error suggesting category: $e');
      return null;
    }
  }

  /// Classify severity of a text-based description
  Future<String?> classifyTextSeverity(String prompt) async {
    try {
      if (_model == null) {
        initialize();
        if (_model == null) return null;
      }

      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      
      if (response.text == null || response.text!.isEmpty) {
        return null;
      }

      final severity = response.text!.trim();
      
      // Validate that the response matches one of our severity levels
      const validSeverityLevels = ['Low', 'Medium', 'High'];
      
      for (final level in validSeverityLevels) {
        if (severity.toLowerCase().contains(level.toLowerCase())) {
          return level;
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('Error classifying severity: $e');
      return null;
    }
  }

  /// Check if the service is properly configured
  bool isConfigured() {
    return EnvConfig.geminiApiKey != 'YOUR_GEMINI_API_KEY_HERE' && 
           EnvConfig.geminiApiKey.isNotEmpty;
  }
}
