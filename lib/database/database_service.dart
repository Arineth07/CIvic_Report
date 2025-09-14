import 'dart:io';
import 'dart:math' as math;
import 'package:sqflite/sqflite.dart';
import '../models/user_model.dart';
import '../models/report_model.dart';
import '../models/community_model.dart';
import '../models/task_model.dart';
import '../config/app_config.dart';
import 'local_database.dart';

/// Enhanced database service that wraps the existing LocalDatabase
/// Provides high-level operations for the civic report app
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  final LocalDatabase _localDb = LocalDatabase.instance;

  // USER OPERATIONS

  /// Save user profile to local database
  Future<void> saveUser(UserModel user) async {
    try {
      await _localDb.insertOrUpdateUserProfile({
        'id': user.id,
        'phone_number': user.phone,
        'name': user.name,
        'email': user.email,
        'profile_image_url': user.profileImageUrl,
        'address': user.address,
        'city': user.address?.split(',').last.trim(),
        'created_at': user.createdAt.toIso8601String(),
        'updated_at': user.updatedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to save user: $e');
    }
  }

  /// Get user by phone number
  Future<UserModel?> getUserByPhone(String phone) async {
    try {
      final profile = await _localDb.getUserProfile(phone);
      if (profile != null) {
        return UserModel(
          id: profile['id'] as String,
          phone: profile['phone_number'] as String,
          name: profile['name'] as String?,
          email: profile['email'] as String?,
          role: AppConfig.citizenRole, // Default role for citizens
          createdAt: DateTime.parse(profile['created_at'] as String),
          updatedAt: profile['updated_at'] != null 
              ? DateTime.parse(profile['updated_at'] as String)
              : null,
          isVerified: true, // Assume verified if in database
          profileImageUrl: profile['profile_image_url'] as String?,
          address: profile['address'] as String?,
        );
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }

  /// Update user profile
  Future<void> updateUser(UserModel user) async {
    try {
      await _localDb.updateUserProfile(user.phone, {
        'name': user.name,
        'email': user.email,
        'profile_image_url': user.profileImageUrl,
        'address': user.address,
        'city': user.address?.split(',').last.trim(),
      });
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  // REPORT OPERATIONS

  /// Submit a new report
  Future<String> submitReport(ReportModel report) async {
    try {
      final reportData = {
        'id': report.id,
        'latitude': report.latitude,
        'longitude': report.longitude,
        'status': report.status,
        'is_public': 1, // All reports are public by default
        'created_at': report.createdAt.toIso8601String(),
        'category': report.category,
        'description': report.description,
        'ai_description': report.aiDescription,
        'severity': _getPriorityText(report.priority),
        'ai_severity': _getPriorityText(report.priority),
        'image_url': report.localImagePath, // Store local path initially
      };

      await _localDb.insertReport(reportData);
      return report.id;
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  /// Get user's reports
  Future<List<ReportModel>> getUserReports(String userId, {int? limit}) async {
    try {
      // Since the existing database doesn't have user_id field in reports,
      // we'll need to work with what we have and enhance gradually
      final reports = await _localDb.fetchReports(limit: limit ?? 50);
      return reports.map((reportData) => _mapToReportModel(reportData, userId)).toList();
    } catch (e) {
      throw Exception('Failed to get user reports: $e');
    }
  }

  /// Get reports by status
  Future<List<ReportModel>> getReportsByStatus(String status, {int? limit}) async {
    try {
      final reports = await _localDb.fetchReportsByStatus(status, limit: limit ?? 50);
      return reports.map((reportData) => _mapToReportModel(reportData, 'current_user')).toList();
    } catch (e) {
      throw Exception('Failed to get reports by status: $e');
    }
  }

  /// Get all reports (for admin)
  Future<List<ReportModel>> getAllReports({int? limit}) async {
    try {
      final reports = await _localDb.fetchReports(limit: limit ?? 100);
      return reports.map((reportData) => _mapToReportModel(reportData, 'current_user')).toList();
    } catch (e) {
      throw Exception('Failed to get all reports: $e');
    }
  }

  /// Get nearby completed reports
  Future<List<ReportModel>> getNearbyCompletedReports(
    double latitude, 
    double longitude, 
    {double? radiusKm, int? limit}
  ) async {
    try {
      // Get completed reports
      final completedReports = await getReportsByStatus(AppConfig.statusCompleted, limit: limit);
      
      // Filter by distance (simple implementation)
      final nearbyReports = completedReports.where((report) {
        final distance = _calculateDistance(
          latitude, longitude, 
          report.latitude, report.longitude
        );
        return distance <= (radiusKm ?? AppConfig.nearbyRadius);
      }).toList();

      return nearbyReports;
    } catch (e) {
      throw Exception('Failed to get nearby reports: $e');
    }
  }

  /// Update report status
  Future<void> updateReportStatus(String reportId, String status, {String? rejectionReason}) async {
    try {
      await _localDb.updateReportStatus(reportId, status);
      // TODO: Handle rejection reason and completion timestamp
    } catch (e) {
      throw Exception('Failed to update report status: $e');
    }
  }

  /// Get community reports for engagement feed
  Future<List<ReportModel>> getCommunityReports({int? limit}) async {
    try {
      // Get recent reports that are public and not completed
      final reports = await _localDb.fetchReports(limit: limit ?? 20);
      return reports
          .where((report) => 
              report['status'] != AppConfig.statusCompleted && 
              report['is_public'] == 1)
          .map((reportData) => _mapToReportModel(reportData, 'current_user'))
          .toList();
    } catch (e) {
      throw Exception('Failed to get community reports: $e');
    }
  }

  // ANALYTICS AND ADMIN OPERATIONS

  /// Get report statistics for dashboard
  Future<Map<String, int>> getReportStatistics() async {
    try {
      final db = await _localDb.database;
      Map<String, int> stats = {};

      for (String status in AppConfig.reportStatuses) {
        final count = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM reports WHERE status = ?',
          [status],
        )) ?? 0;
        stats[status] = count;
      }

      return stats;
    } catch (e) {
      throw Exception('Failed to get report statistics: $e');
    }
  }

  /// Get reports grouped by category
  Future<Map<String, int>> getReportsByCategory() async {
    try {
      final db = await _localDb.database;
      final results = await db.rawQuery('''
        SELECT category, COUNT(*) as count 
        FROM reports 
        WHERE category IS NOT NULL
        GROUP BY category 
        ORDER BY count DESC
      ''');

      Map<String, int> categoryStats = {};
      for (final result in results) {
        categoryStats[result['category'] as String] = result['count'] as int;
      }

      return categoryStats;
    } catch (e) {
      throw Exception('Failed to get reports by category: $e');
    }
  }

  /// Get penalty information (for admin)
  Future<List<Map<String, dynamic>>> getPenalties({int? limit}) async {
    try {
      return await _localDb.fetchPenalties(limit: limit ?? 50);
    } catch (e) {
      throw Exception('Failed to get penalties: $e');
    }
  }

  /// Add penalty (admin only)
  Future<void> addPenalty({
    String? reportId,
    String? userId,
    required String penaltyType,
    int penaltyPoints = 1,
    required String reason,
  }) async {
    try {
      await _localDb.addPenalty(
        reportId: reportId,
        userId: userId,
        penaltyType: penaltyType,
        penaltyPoints: penaltyPoints,
        reason: reason,
      );
    } catch (e) {
      throw Exception('Failed to add penalty: $e');
    }
  }

  // UTILITY METHODS

  /// Save image to local storage and return path
  Future<String> saveImage(File imageFile) async {
    try {
      return await _localDb.copyImageToAppDir(imageFile);
    } catch (e) {
      throw Exception('Failed to save image: $e');
    }
  }

  /// Save profile image to local storage
  Future<String> saveProfileImage(File imageFile) async {
    try {
      return await _localDb.copyProfileImageToAppDir(imageFile);
    } catch (e) {
      throw Exception('Failed to save profile image: $e');
    }
  }

  /// Clear all data (for testing/reset)
  Future<void> resetDatabase() async {
    try {
      await _localDb.resetDatabase();
    } catch (e) {
      throw Exception('Failed to reset database: $e');
    }
  }

  /// Get total reports count
  Future<int> getReportsCount() async {
    try {
      return await _localDb.getReportsCount();
    } catch (e) {
      throw Exception('Failed to get reports count: $e');
    }
  }

  // COMMUNITY OPERATIONS

  /// Create a new community task
  Future<String> createCommunityTask(CommunityModel community) async {
    try {
      final db = await _localDb.database;
      await db.insert('community_tasks', community.toJson());
      return community.id;
    } catch (e) {
      throw Exception('Failed to create community task: $e');
    }
  }

  /// Get community tasks
  Future<List<CommunityModel>> getCommunityTasks({int? limit, String? status}) async {
    try {
      final db = await _localDb.database;
      String whereClause = '';
      List<dynamic> whereArgs = [];
      
      if (status != null) {
        whereClause = 'WHERE status = ?';
        whereArgs.add(status);
      }
      
      final results = await db.rawQuery('''
        SELECT * FROM community_tasks $whereClause
        ORDER BY created_at DESC
        ${limit != null ? 'LIMIT $limit' : ''}
      ''', whereArgs);
      
      return results.map((data) => CommunityModel.fromJson(data)).toList();
    } catch (e) {
      // Return empty list if table doesn't exist yet
      return [];
    }
  }

  /// Join a community task as volunteer
  Future<void> joinCommunityTask(String taskId, String userId) async {
    try {
      final db = await _localDb.database;
      
      // Get current task
      final result = await db.query('community_tasks', where: 'id = ?', whereArgs: [taskId]);
      if (result.isEmpty) throw Exception('Community task not found');
      
      final task = CommunityModel.fromJson(result.first);
      
      // Add user to volunteers if not already joined
      if (!task.volunteerIds.contains(userId) && task.canJoinVolunteers) {
        final updatedVolunteers = [...task.volunteerIds, userId];
        
        await db.update('community_tasks', {
          'volunteers_joined': task.volunteersJoined + 1,
          'volunteer_ids': updatedVolunteers.join(','),
          'updated_at': DateTime.now().toIso8601String(),
        }, where: 'id = ?', whereArgs: [taskId]);
      }
    } catch (e) {
      throw Exception('Failed to join community task: $e');
    }
  }

  /// Update community task status
  Future<void> updateCommunityTaskStatus(String taskId, String status) async {
    try {
      final db = await _localDb.database;
      await db.update('community_tasks', {
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [taskId]);
    } catch (e) {
      throw Exception('Failed to update community task status: $e');
    }
  }

  // TASK OPERATIONS

  /// Create a new task
  Future<String> createTask(TaskModel task) async {
    try {
      final db = await _localDb.database;
      await db.insert('tasks', task.toJson());
      return task.id;
    } catch (e) {
      throw Exception('Failed to create task: $e');
    }
  }

  /// Get nearby tasks
  Future<List<TaskModel>> getNearbyTasks(
    double latitude, 
    double longitude, 
    {double? radiusKm, int? limit, String? status}
  ) async {
    try {
      final db = await _localDb.database;
      String whereClause = '';
      List<dynamic> whereArgs = [];
      
      if (status != null) {
        whereClause = 'WHERE status = ?';
        whereArgs.add(status);
      }
      
      final results = await db.rawQuery('''
        SELECT * FROM tasks $whereClause
        ORDER BY created_at DESC
        ${limit != null ? 'LIMIT $limit' : ''}
      ''', whereArgs);
      
      final tasks = results.map((data) => TaskModel.fromJson(data)).toList();
      
      // Filter by distance
      final nearbyTasks = tasks.where((task) {
        final distance = _calculateDistance(
          latitude, longitude, 
          task.latitude, task.longitude
        );
        return distance <= (radiusKm ?? AppConfig.nearbyRadius);
      }).toList();
      
      return nearbyTasks;
    } catch (e) {
      // Return empty list if table doesn't exist yet
      return [];
    }
  }

  /// Get user's assigned tasks
  Future<List<TaskModel>> getUserTasks(String userId, {String? status}) async {
    try {
      final db = await _localDb.database;
      String whereClause = 'WHERE assigned_to_user_id = ?';
      List<dynamic> whereArgs = [userId];
      
      if (status != null) {
        whereClause += ' AND status = ?';
        whereArgs.add(status);
      }
      
      final results = await db.rawQuery('''
        SELECT * FROM tasks $whereClause
        ORDER BY created_at DESC
      ''', whereArgs);
      
      return results.map((data) => TaskModel.fromJson(data)).toList();
    } catch (e) {
      // Return empty list if table doesn't exist yet
      return [];
    }
  }

  /// Assign task to user
  Future<void> assignTask(String taskId, String userId) async {
    try {
      final db = await _localDb.database;
      await db.update('tasks', {
        'assigned_to_user_id': userId,
        'status': 'assigned',
        'updated_at': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [taskId]);
    } catch (e) {
      throw Exception('Failed to assign task: $e');
    }
  }

  /// Complete task
  Future<void> completeTask(
    String taskId, 
    {String? completionProofUrl, 
    double? completionLatitude, 
    double? completionLongitude, 
    String? completionNotes}
  ) async {
    try {
      final db = await _localDb.database;
      await db.update('tasks', {
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
        'completion_proof_url': completionProofUrl,
        'completion_latitude': completionLatitude,
        'completion_longitude': completionLongitude,
        'completion_notes': completionNotes,
        'updated_at': DateTime.now().toIso8601String(),
      }, where: 'id = ?', whereArgs: [taskId]);
    } catch (e) {
      throw Exception('Failed to complete task: $e');
    }
  }

  /// Initialize database tables for new models
  Future<void> initializeNewTables() async {
    try {
      final db = await _localDb.database;
      
      // Create community_tasks table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS community_tasks (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          status TEXT NOT NULL,
          created_by_user_id TEXT NOT NULL,
          assigned_to_user_id TEXT,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          address TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT,
          due_date TEXT,
          volunteers_needed INTEGER NOT NULL,
          volunteers_joined INTEGER DEFAULT 0,
          volunteer_ids TEXT DEFAULT '',
          image_url TEXT,
          local_image_path TEXT,
          priority INTEGER DEFAULT 1,
          reward REAL,
          is_synced INTEGER DEFAULT 0
        )
      ''');
      
      // Create tasks table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS tasks (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          type TEXT NOT NULL,
          status TEXT NOT NULL,
          assigned_to_user_id TEXT,
          latitude REAL NOT NULL,
          longitude REAL NOT NULL,
          address TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT,
          due_date TEXT,
          completed_at TEXT,
          reward REAL,
          image_url TEXT,
          local_image_path TEXT,
          priority INTEGER DEFAULT 1,
          estimated_time_minutes INTEGER DEFAULT 30,
          required_skills TEXT DEFAULT '',
          is_synced INTEGER DEFAULT 0,
          completion_proof_url TEXT,
          completion_latitude REAL,
          completion_longitude REAL,
          completion_notes TEXT
        )
      ''');
      
      print('✅ New database tables initialized successfully');
    } catch (e) {
      print('❌ Failed to initialize new tables: $e');
    }
  }

  // PRIVATE HELPER METHODS

  /// Map database row to ReportModel
  ReportModel _mapToReportModel(Map<String, dynamic> reportData, String userId) {
    return ReportModel(
      id: reportData['id'] as String,
      userId: userId, // Using provided userId as we don't store it in current schema
      title: reportData['category'] as String? ?? 'Civic Issue',
      description: reportData['description'] as String? ?? '',
      category: reportData['category'] as String? ?? 'Other',
      status: reportData['status'] as String,
      latitude: reportData['latitude'] as double,
      longitude: reportData['longitude'] as double,
      address: reportData['address'] as String?,
      imageUrl: reportData['image_url'] as String?,
      localImagePath: reportData['image_url'] as String?,
      createdAt: DateTime.parse(reportData['created_at'] as String),
      updatedAt: reportData['updated_at'] != null 
          ? DateTime.parse(reportData['updated_at'] as String)
          : null,
      upvotes: 0, // Not implemented in current schema
      isSynced: false, // Assume not synced initially
      aiDescription: reportData['ai_description'] as String?,
      priority: _getPriorityFromText(reportData['severity'] as String?),
    );
  }

  /// Convert priority number to text
  String _getPriorityText(int priority) {
    switch (priority) {
      case 5: return 'Critical';
      case 4: return 'High';
      case 3: return 'Medium';
      case 2: return 'Low';
      default: return 'Normal';
    }
  }

  /// Convert priority text to number
  int _getPriorityFromText(String? priorityText) {
    switch (priorityText?.toLowerCase()) {
      case 'critical': return 5;
      case 'high': return 4;
      case 'medium': return 3;
      case 'low': return 2;
      default: return 1;
    }
  }

  /// Simple distance calculation (Haversine formula approximation)
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    
    double dLat = _degreeToRadians(lat2 - lat1);
    double dLon = _degreeToRadians(lon2 - lon1);
    
    double a = (dLat / 2).sin() * (dLat / 2).sin() +
        lat1.cos() * lat2.cos() * (dLon / 2).sin() * (dLon / 2).sin();
    double c = 2 * a.sqrt().asin();
    
    return earthRadius * c;
  }

  double _degreeToRadians(double degree) {
    return degree * (3.141592653589793 / 180);
  }
}

// Extension to add math functions
extension MathExtension on double {
  double sin() => math.sin(this);
  double cos() => math.cos(this);
  double asin() => math.asin(this);
  double sqrt() => math.sqrt(this);
}
