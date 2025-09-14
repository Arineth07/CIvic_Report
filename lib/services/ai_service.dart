import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class AIService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  
  // Check if AI service is available
  static bool get isAvailable => AppConfig.isAIAvailable;

  // Generate risk level (low, moderate, high) based on description (and optional image)
  static Future<String> generateRiskLevel(String description, {File? imageFile}) async {
    if (!isAvailable) {
      return 'moderate';
    }

    try {
      final parts = <Map<String, dynamic>>[
        {
          'text': 'Assess the risk level for this civic issue description. Consider safety risk, public impact, urgency, and environmental/health hazards. Respond with ONLY one word: low, moderate, or high.'
        },
        {
          'text': 'Description: $description',
        }
      ];

      if (imageFile != null) {
        final bytes = await imageFile.readAsBytes();
        final base64Image = base64Encode(bytes);
        parts.add({
          'inline_data': {
            'mime_type': 'image/jpeg',
            'data': base64Image,
          }
        });
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent?key=${AppConfig.geminiApiKey}')
            .replace(queryParameters: {'key': AppConfig.geminiApiKey}),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {'parts': parts}
          ],
          'generationConfig': {
            'maxOutputTokens': 5,
            'temperature': 0.2,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = (data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '').trim().toLowerCase();
        if (text.contains('high')) return 'high';
        if (text.contains('moderate') || text.contains('medium')) return 'moderate';
        return 'low';
      } else {
        print('Gemini Risk Error: ${response.statusCode} - ${response.body}');
        return 'moderate';
      }
    } catch (e) {
      print('Error generating risk level: $e');
      return 'moderate';
    }
  }

  // Generate description from image using Gemini Vision API
  static Future<String> generateDescriptionFromImage(File imageFile) async {
    if (!isAvailable) {
      return 'AI description unavailable - API key not configured';
    }
    
    try {
      // Convert image to base64
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent?key=${AppConfig.geminiApiKey}'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': 'Analyze this image of a civic issue and provide a brief, clear description of what you see. Focus on the problem, its severity, and any relevant details that would help authorities understand the issue. Keep it under 100 words.'
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Image
                  }
                }
              ]
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 150,
            'temperature': 0.7
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'] ?? 'Unable to generate description';
      } else {
        print('Gemini API Error: ${response.statusCode} - ${response.body}');
        return 'AI description unavailable';
      }
    } catch (e) {
      print('Error generating AI description: $e');
      return 'AI description unavailable';
    }
  }

  // Categorize the issue based on image and description
  static Future<String> categorizeIssue(File imageFile, String description) async {
    if (!isAvailable) {
      return 'Other';
    }
    
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent?key=${AppConfig.geminiApiKey}'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': 'Based on this image and description, categorize this civic issue into one of these categories: Garbage, Road Damage, Street Light, Water Supply, Public Toilet, Traffic Signal, Drainage, Parks & Gardens, or Other. Respond with only the category name.'
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Image
                  }
                }
              ]
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 20,
            'temperature': 0.3
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final category = data['candidates'][0]['content']['parts'][0]['text']?.trim() ?? 'Other';
        return category;
      } else {
        print('Gemini Categorization Error: ${response.statusCode} - ${response.body}');
        return 'Other';
      }
    } catch (e) {
      print('Error categorizing issue: $e');
      return 'Other';
    }
  }

  // Detect if this might be a duplicate report
  static Future<bool> detectDuplicate(File imageFile, double latitude, double longitude) async {
    try {
      // This is a simplified version - in a real app, you'd compare with existing reports
      // For now, we'll just return false
      return false;
    } catch (e) {
      print('Error detecting duplicate: $e');
      return false;
    }
  }

  // Generate priority level based on image and description
  static Future<String> generatePriority(File imageFile, String description) async {
    if (!isAvailable) {
      return 'medium';
    }
    
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent?key=${AppConfig.geminiApiKey}'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': 'Based on this image and description, determine the priority level for this civic issue. Consider factors like safety risk, public impact, and urgency. Respond with only one of: low, medium, high, urgent'
                },
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Image
                  }
                }
              ]
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 10,
            'temperature': 0.3
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final priority = data['candidates'][0]['content']['parts'][0]['text']?.trim().toLowerCase() ?? 'medium';
        return ['low', 'medium', 'high', 'urgent'].contains(priority) ? priority : 'medium';
      } else {
        print('Gemini Priority Error: ${response.statusCode} - ${response.body}');
        return 'medium';
      }
    } catch (e) {
      print('Error generating priority: $e');
      return 'medium';
    }
  }
}
