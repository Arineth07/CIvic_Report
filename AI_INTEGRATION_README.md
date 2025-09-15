# AI Description Generator Integration

## Overview

Your civic report app now includes an AI-powered description generator using Google's Gemini AI. When users capture photos, the app will automatically:

1. **Generate detailed descriptions** of civic issues from the uploaded images
2. **Suggest appropriate categories** based on the image content
3. **Store AI descriptions** alongside manual descriptions in the database

## Setup Instructions

### 1. Install Dependencies

The required dependency has been added to `pubspec.yaml`. Run:

```bash
flutter pub get
```

### 2. Get Your Gemini API Key

1. Visit [Google AI Studio](https://makersuite.google.com/app/apikey)
2. Sign in with your Google account
3. Create a new API key
4. Copy the API key

### 3. Configure API Key

Open `lib/config/app_config.dart` and replace the placeholder with your actual API key:

```dart
class AppConfig {
  // Replace with your actual Gemini API key
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';
  
  static const bool isProduction = false;
}
```

⚠️ **Security Note**: Never commit your actual API key to version control. Consider using environment variables or flutter_dotenv for production apps.

## Features

### AI Description Generation

- **Automatic Analysis**: When users capture a photo, the AI automatically analyzes the image
- **Professional Descriptions**: Generates concise, objective descriptions suitable for city officials
- **Error Handling**: Graceful fallback when AI is unavailable or fails
- **Manual Override**: Users can still add their own descriptions

### Category Suggestion

- **Smart Categorization**: AI suggests the most appropriate category from available options:
  - Garbage
  - Road Damage
  - Street Light
  - Water Supply
  - Public Toilet
  - Other

### Database Integration

- **AI Description Storage**: AI-generated descriptions are stored in the `ai_description` field
- **Database Migration**: Existing databases will be automatically upgraded to support the new field
- **Dual Descriptions**: Both AI-generated and manual descriptions are preserved

## User Experience

1. **Capture Photo**: User takes a photo using the camera
2. **AI Processing**: App shows "Analyzing image..." indicator
3. **Results Display**: AI description appears in a blue card with AI icon
4. **User Actions**: Users can:
   - Use AI description as manual description
   - Regenerate AI description
   - Add their own manual description
   - Modify suggested category

## File Structure

```
lib/
├── config/
│   └── env_config.dart          # API key configuration
├── services/
│   └── gemini_ai_service.dart   # AI service implementation
├── database/
│   └── local_database.dart      # Updated with AI description field
└── report_screen.dart           # Enhanced with AI features
```

## API Usage and Costs

- **Model Used**: Gemini 1.5 Flash (optimized for speed and cost)
- **Request Types**: 
  - Image analysis for descriptions
  - Category suggestion
- **Rate Limits**: Respects Google AI Studio rate limits
- **Cost**: Check current [Gemini API pricing](https://ai.google.dev/pricing)

## Troubleshooting

### "Gemini AI service not configured"
- Ensure your API key is correctly set in `env_config.dart`
- Verify the API key is valid and has proper permissions

### "API quota exceeded"
- You've reached your API usage limit
- Check your quota in Google AI Studio
- Consider upgrading your plan if needed

### "Network error"
- Check internet connection
- Verify the device can reach Google's servers
- Ensure no firewall blocks the requests

### AI description shows error messages
- API key might be invalid
- Network connectivity issues
- Try regenerating the description

## Testing

To test the AI integration:

1. Ensure you have a valid API key configured
2. Run the app: `flutter run`
3. Navigate to the "New Report" tab
4. Capture a photo of a civic issue
5. Wait for AI analysis to complete
6. Verify the description and category suggestion

## Privacy and Data

- **Image Processing**: Images are sent to Google's Gemini API for analysis
- **No Storage**: Google does not store your images permanently
- **Local Data**: All reports and descriptions are stored locally in your app's database
- **User Control**: Users can choose whether to use AI descriptions

## Support

For issues related to:
- **AI Integration**: Check this README and troubleshooting section
- **Gemini API**: Visit [Google AI Studio documentation](https://ai.google.dev/docs)
- **App Development**: Refer to the main project documentation

## Future Enhancements

Potential improvements you could add:
- **Multiple Languages**: Support for description generation in different languages
- **Severity Assessment**: AI-powered urgency/priority scoring
- **Image Quality Check**: Validate image quality before processing
- **Offline Mode**: Cache common descriptions for offline use
- **Batch Processing**: Process multiple images at once
