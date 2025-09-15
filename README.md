# Civic Report App - Crowd-sourced Civic Issue Reporting and Resolution System

A comprehensive Flutter application for reporting and managing civic issues with AI-powered features, real-time notifications, and multi-role administration.

## 🚀 Features

### For Citizens
- **Phone Number Authentication**: Secure login with OTP verification
- **Quick Photo Reporting**: Capture and report issues instantly with GPS location
- **AI-Powered Analysis**: Automatic description generation and categorization
- **Real-time Notifications**: Get updates on report status changes
- **Community Engagement**: Upvote/downvote reports and view community activity
- **Multi-language Support**: Available in English, Hindi, Tamil, Telugu, and Bengali
- **Status Tracking**: Monitor your reports from submission to completion

### For Administrators
- **Comprehensive Dashboard**: Analytics, statistics, and report management
- **Role-based Access**: SuperAdmin, Admin, and SubAdmin roles with different permissions
- **Report Assignment**: Assign reports to specific administrators
- **Performance Tracking**: Monitor admin performance and penalties
- **Real-time Updates**: Instant notifications for new urgent reports
- **Filtering & Sorting**: Advanced filtering by status, priority, category, and department

### AI Features
- **Smart Categorization**: Automatically categorize reports based on images
- **Priority Assessment**: AI determines report priority level
- **Description Generation**: Generate detailed descriptions from photos
- **Duplicate Detection**: Identify potential duplicate reports

## 🏗️ Architecture

### Frontend
- **Flutter**: Cross-platform mobile application
- **Material Design 3**: Modern, responsive UI components
- **State Management**: Provider pattern for state management
- **Localization**: Multi-language support with Flutter's i18n

### Backend
- **Supabase**: Backend-as-a-Service for database and authentication
- **PostgreSQL**: Robust relational database with PostGIS for location data
- **Real-time Subscriptions**: Live updates using Supabase real-time
- **Row Level Security**: Secure data access with RLS policies

### AI Integration
- **Google Gemini**: Image analysis and description generation
- **Custom AI Models**: Categorization and priority assessment

## 📱 Screenshots

### Citizen Interface
- Phone authentication with OTP
- Camera-based report submission
- AI-generated descriptions and categories
- Community reports with upvoting
- Real-time status updates

### Admin Interface
- Comprehensive dashboard with analytics
- Report management and assignment
- User management and role assignment
- Performance tracking and penalties

## 🛠️ Installation

### Prerequisites
- Flutter SDK (3.9.2 or higher)
- Dart SDK
- Android Studio / Xcode
- Firebase project
- Supabase project

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd civic_report_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a Firebase project
   - Add Android/iOS apps to your Firebase project
   - Download and place configuration files:
     - `android/app/google-services.json` (Android)
     - `ios/Runner/GoogleService-Info.plist` (iOS)

4. **Configure Supabase**
   - Create a Supabase project
   - Update `lib/supabase_credentials.dart` with your Supabase URL and anon key
   - Run the database schema from `lib/database/database_schema.sql`

5. **Configure OpenAI API**
   - Get a Google Gemini API key from Google AI Studio.
   - Update `lib/config/app_config.dart` with your API key.

6. **Run the application**
   ```bash
   flutter run
   ```

## 🗄️ Database Schema

The application uses a comprehensive PostgreSQL schema with the following main tables:

- **users**: User authentication and role management
- **reports**: Main civic issue reports
- **categories**: Report categorization
- **departments**: Government departments
- **notifications**: Real-time notifications
- **comments**: Report discussions
- **admin_assignments**: Work assignment tracking
- **penalties**: Performance tracking

See `lib/database/database_schema.sql` for the complete schema.

## 🔐 Security Features

- **Phone Number Authentication**: Secure OTP-based login
- **Role-based Access Control**: Different permissions for different user types
- **Row Level Security**: Database-level security policies
- **Image Upload Security**: Secure file upload with validation
- **Location Privacy**: Optional location sharing with user consent

## 🌐 Localization

The app supports multiple Indian languages:
- English (en_US)
- Hindi (hi_IN)
- Tamil (ta_IN)
- Telugu (te_IN)
- Bengali (bn_IN)

## 📊 Analytics & Reporting

### Citizen Analytics
- Personal report history
- Community engagement metrics
- Report resolution tracking

### Admin Analytics
- Report volume and trends
- Resolution time analysis
- Department performance metrics
- User engagement statistics

## 🚀 Deployment

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

### Web
```bash
flutter build web --release
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support and questions:
- Create an issue in the repository
- Contact the development team
- Check the documentation

## 🔮 Future Enhancements

- [ ] Machine learning for better duplicate detection
- [ ] Advanced analytics dashboard
- [ ] Integration with government APIs
- [ ] Offline mode support
- [ ] Voice reporting feature
- [ ] Augmented reality for issue visualization
- [ ] Blockchain integration for transparency
- [ ] Advanced notification preferences
- [ ] Report sharing on social media
- [ ] Integration with smart city infrastructure

## 📈 Performance Optimizations

- Image compression and caching
- Lazy loading for large lists
- Database query optimization
- Real-time subscription management
- Memory usage optimization
- Network request batching

## 🧪 Testing

```bash
# Run unit tests
flutter test

# Run integration tests
flutter test integration_test/

# Run widget tests
flutter test test/widget_test.dart
```

## 📱 Supported Platforms

- Android (API level 21+)
- iOS (iOS 11.0+)
- Web (Chrome, Firefox, Safari)
- Windows (Windows 10+)
- macOS (macOS 10.14+)
- Linux (Ubuntu 18.04+)

## 🔧 Configuration

### Environment Variables
- `SUPABASE_URL`: Your Supabase project URL
- `SUPABASE_ANON_KEY`: Your Supabase anonymous key
- `GEMINI_API_KEY`: Your Google Gemini API key

### App Configuration
- Update app name and description in `pubspec.yaml`
- Configure app icons and splash screens
- Set up push notifications
- Configure deep linking

## 📚 API Documentation

### Authentication Endpoints
- `POST /auth/phone` - Send OTP
- `POST /auth/verify` - Verify OTP
- `POST /auth/logout` - Logout user

### Report Endpoints
- `GET /reports` - Get reports
- `POST /reports` - Create report
- `PUT /reports/:id` - Update report
- `DELETE /reports/:id` - Delete report

### Admin Endpoints
- `GET /admin/dashboard` - Get dashboard data
- `POST /admin/assign` - Assign report
- `PUT /admin/status` - Update report status

## 🎯 Key Benefits

### For Citizens
- **Easy Reporting**: Simple, intuitive interface
- **Quick Response**: Fast issue resolution
- **Transparency**: Track report progress
- **Community**: Engage with other citizens

### For Government
- **Efficient Management**: Streamlined workflow
- **Data Insights**: Comprehensive analytics
- **Accountability**: Performance tracking
- **Cost Reduction**: Automated processes

### For Society
- **Better Infrastructure**: Improved civic services
- **Transparency**: Open governance
- **Participation**: Increased citizen engagement
- **Development**: Data-driven city planning

---

**Built with ❤️ for better civic governance and citizen engagement.**