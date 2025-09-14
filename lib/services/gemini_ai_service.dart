import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/app_config.dart';

class GeminiAIService {
  static final GeminiAIService _instance = GeminiAIService._internal();
  factory GeminiAIService() => _instance;
  GeminiAIService._internal();

  GenerativeModel? _model;

  /// Initialize the Gemini AI model
  void initialize() {
    if (!AppConfig.enableAI || !AppConfig.isAIAvailable) {
      debugPrint('Warning: Please set your actual Gemini API key in app_config.dart');
      return;
    }

    _model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: AppConfig.geminiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.4,
        topK: 32,
        topP: 1,
        maxOutputTokens: 512,
      ),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.medium),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.medium),
      ],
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

final categories = AppConfig.reportCategories.join('\n- ');
      final prompt = '''
Based on this image, suggest the most appropriate category from these options:
- $categories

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
      for (final category in AppConfig.reportCategories) {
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
    return AppConfig.enableAI && AppConfig.isAIAvailable;
  }
  
  /// Generate severity assessment from image and description
  Future<int> assessSeverity(String description, {File? imageFile}) async {
    try {
      if (_model == null) {
        initialize();
        if (_model == null) return 1;
      }

      final prompt = '''
Assess the severity of this civic issue: "$description"

Rate the severity on a scale of 1-5 where:
1 = Low (minor inconvenience, can wait)
2 = Medium-Low (noticeable issue, should be addressed soon)
3 = Medium (affects daily life, needs attention)
4 = High (serious issue, urgent attention needed)
5 = Critical (emergency, immediate action required)

Respond with only the number (1-5), nothing else.
''';

      List<Part> parts = [TextPart(prompt)];
      
      // Add image if available for better assessment
      if (imageFile != null) {
        try {
          final imageBytes = await imageFile.readAsBytes();
          parts.add(DataPart('image/jpeg', imageBytes));
        } catch (e) {
          debugPrint('Could not read image for severity assessment: $e');
        }
      }

      final content = [Content.multi(parts)];
      final response = await _model!.generateContent(content);
      
      if (response.text != null && response.text!.isNotEmpty) {
        final severityText = response.text!.trim();
        final severity = int.tryParse(severityText);
        
        if (severity != null && severity >= 1 && severity <= 5) {
          return severity;
        }
      }
      
      return 1; // Default severity if parsing fails
      
    } catch (e) {
      debugPrint('Error assessing severity: $e');
      return 1; // Default severity
    }
  }
  
  /// Test AI connection
  Future<bool> testConnection() async {
    try {
      if (!isConfigured()) {
        return false;
      }

      if (_model == null) {
        initialize();
        if (_model == null) return false;
      }

      final content = [Content.text('Hello, are you working?')];
      final response = await _model!.generateContent(content);
      
      return response.text != null && response.text!.isNotEmpty;
    } catch (e) {
      debugPrint('AI connection test failed: $e');
      return false;
    }
  }
}
