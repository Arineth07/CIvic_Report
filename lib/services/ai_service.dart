import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class AIService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  static const Duration _requestTimeout = Duration(seconds: 30);
  
  // Check if AI service is available
  static bool get isAvailable => AppConfig.isAIAvailable;
  
  /// Initialize AI service
  static Future<bool> initialize() async {
    if (!isAvailable) {
      print('⚠️ AI service not available - API key not configured');
      return false;
    }
    
    try {
      // Test connection with a simple request
      final response = await http.get(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash'),
        headers: {'x-goog-api-key': AppConfig.geminiApiKey},
      ).timeout(_requestTimeout);
      
      if (response.statusCode == 200) {
        print('✅ AI service initialized successfully');
        return true;
      } else {
        print('❌ AI service initialization failed: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ AI service initialization error: $e');
      return false;
    }
  }

  // Generate risk level (low, moderate, high) based on description (and optional image)
  static Future<String> generateRiskLevel(String description, {File? imageFile}) async {
    if (!isAvailable) {
      return 'moderate';
    }

    try {
      final parts = <Map<String, dynamic>>[
        {
          'text': '''
Assess the risk level for this civic issue. Consider:
- Immediate safety risks to people
- Public health impact
- Environmental hazards
- Infrastructure damage potential
- Traffic/pedestrian safety

Respond with exactly one word: low, moderate, or high

Description: $description'''
        }
      ];

      if (imageFile != null && await imageFile.exists()) {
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
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent'),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': AppConfig.geminiApiKey,
        },
        body: jsonEncode({
          'contents': [
            {'parts': parts}
          ],
          'generationConfig': {
            'maxOutputTokens': 10,
            'temperature': 0.1,
          }
        }),
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = (data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '').trim().toLowerCase();
        
        if (text.contains('high')) return 'high';
        if (text.contains('low')) return 'low';
        return 'moderate'; // Default to moderate
        
      } else {
        print('❌ Gemini Risk Error: ${response.statusCode} - ${response.body}');
        return 'moderate';
      }
    } catch (e) {
      print('❌ Error generating risk level: $e');
      return 'moderate';
    }
  }

  // Generate description from image using Gemini Vision API
  static Future<String> generateDescriptionFromImage(File imageFile) async {
    if (!isAvailable) {
      return 'AI description unavailable - API key not configured';
    }
    
    try {
      // Validate image file
      if (!await imageFile.exists()) {
        throw Exception('Image file does not exist');
      }
      
      final fileSize = await imageFile.length();
      if (fileSize > AppConfig.maxImageSize) {
        throw Exception('Image file too large');
      }
      
      // Convert image to base64
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      
      // Determine MIME type based on file extension
      final extension = imageFile.path.toLowerCase().split('.').last;
      String mimeType = 'image/jpeg';
      if (extension == 'png') mimeType = 'image/png';
      if (extension == 'webp') mimeType = 'image/webp';

      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': '''
Analyze this image of a civic issue and provide a clear, concise description of what you see. 

Focus on:
1. The type of problem (e.g., pothole, garbage, broken streetlight, etc.)
2. Severity level and potential impact
3. Location context (residential, commercial, public space)
4. Any safety concerns or urgency factors

Keep the description under 150 words and make it informative for local authorities.
'''
              },
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Image
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'maxOutputTokens': 200,
          'temperature': 0.3,
          'topP': 0.8,
          'topK': 40
        },
        'safetySettings': [
          {
            'category': 'HARM_CATEGORY_HARASSMENT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_HATE_SPEECH',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          }
        ]
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-1.5-flash:generateContent'),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': AppConfig.geminiApiKey,
        },
        body: jsonEncode(requestBody),
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['candidates'] != null && 
            data['candidates'].isNotEmpty && 
            data['candidates'][0]['content'] != null &&
            data['candidates'][0]['content']['parts'] != null &&
            data['candidates'][0]['content']['parts'].isNotEmpty) {
          
          final description = data['candidates'][0]['content']['parts'][0]['text'] as String?;
          if (description != null && description.trim().isNotEmpty) {
            print('✅ AI description generated successfully');
            return description.trim();
          }
        }
        
        print('❌ No valid content in AI response');
        return 'AI could not analyze this image. Please provide a manual description.';
        
      } else if (response.statusCode == 429) {
        print('❌ AI service rate limit exceeded');
        return 'AI service temporarily unavailable due to high demand. Please try again later.';
        
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        print('❌ AI service authentication failed');
        return 'AI service authentication failed. Please check configuration.';
        
      } else {
        print('❌ Gemini API Error: ${response.statusCode} - ${response.body}');
        return 'AI description temporarily unavailable. Please provide a manual description.';
      }
      
    } catch (e) {
      print('❌ Error generating AI description: $e');
      
      if (e.toString().contains('timeout')) {
        return 'AI service timeout. Please check your internet connection and try again.';
      } else if (e.toString().contains('socket')) {
        return 'Network error. Please check your internet connection.';
      } else {
        return 'AI description unavailable. Please provide a manual description.';
      }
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
