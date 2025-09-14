import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class LocalDatabase {
  LocalDatabase._internal();
  static final LocalDatabase instance = LocalDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, 'civic_report_app.db');
    final db = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (Database db, int version) async {
        await _createSchema(db);
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        await _onUpgrade(db, oldVersion, newVersion);
      },
    );

    // Seed mock data if empty
    await _seedIfEmpty(db);
    return db;
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reports (
        id TEXT PRIMARY KEY,
        image_url TEXT,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        status TEXT NOT NULL,
        is_public INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        category TEXT,
        description TEXT,
        ai_description TEXT,
        severity TEXT,
        ai_severity TEXT
      );
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_reports_created_at ON reports(created_at DESC);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_reports_status ON reports(status);');

    // Works (admin tasks)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS works (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        status TEXT NOT NULL DEFAULT 'assigned',
        report_id TEXT,
        assigned_to TEXT,
        created_at TEXT NOT NULL
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_works_status ON works(status);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_works_created_at ON works(created_at DESC);');

    // Penalties
    await db.execute('''
      CREATE TABLE IF NOT EXISTS penalties (
        id TEXT PRIMARY KEY,
        report_id TEXT,
        user_id TEXT,
        penalty_type TEXT NOT NULL,
        penalty_points INTEGER NOT NULL DEFAULT 1,
        reason TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_penalties_created_at ON penalties(created_at DESC);');
    
    // User Profiles
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_profiles (
        id TEXT PRIMARY KEY,
        phone_number TEXT UNIQUE NOT NULL,
        name TEXT,
        email TEXT,
        profile_image_url TEXT,
        address TEXT,
        city TEXT,
        state TEXT,
        pincode TEXT,
        date_of_birth TEXT,
        gender TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_user_profiles_phone ON user_profiles(phone_number);');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS works (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          status TEXT NOT NULL DEFAULT 'assigned',
          report_id TEXT,
          assigned_to TEXT,
          created_at TEXT NOT NULL
        );
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_works_status ON works(status);');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_works_created_at ON works(created_at DESC);');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS penalties (
          id TEXT PRIMARY KEY,
          report_id TEXT,
          user_id TEXT,
          penalty_type TEXT NOT NULL,
          penalty_points INTEGER NOT NULL DEFAULT 1,
          reason TEXT NOT NULL,
          created_at TEXT NOT NULL
        );
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_penalties_created_at ON penalties(created_at DESC);');
    }
    if (oldVersion < 3) {
      // Check if ai_description column exists before adding it
      final tableInfo = await db.rawQuery("PRAGMA table_info(reports)");
      final columnNames = tableInfo.map((row) => row['name'] as String).toList();
      
      if (!columnNames.contains('ai_description')) {
        await db.execute('ALTER TABLE reports ADD COLUMN ai_description TEXT;');
        debugPrint('Added ai_description column to reports table');
      } else {
        debugPrint('AI description column already exists, skipping');
      }
    }
    if (oldVersion < 4) {
      // Check if severity columns exist before adding them
      final tableInfo = await db.rawQuery("PRAGMA table_info(reports)");
      final columnNames = tableInfo.map((row) => row['name'] as String).toList();
      
      if (!columnNames.contains('severity')) {
        await db.execute('ALTER TABLE reports ADD COLUMN severity TEXT;');
        debugPrint('Added severity column to reports table');
      } else {
        debugPrint('Severity column already exists, skipping');
      }
      
      if (!columnNames.contains('ai_severity')) {
        await db.execute('ALTER TABLE reports ADD COLUMN ai_severity TEXT;');
        debugPrint('Added ai_severity column to reports table');
      } else {
        debugPrint('AI severity column already exists, skipping');
      }
      
      // Add user profiles table (using CREATE TABLE IF NOT EXISTS)
      await db.execute('''
        CREATE TABLE IF NOT EXISTS user_profiles (
          id TEXT PRIMARY KEY,
          phone_number TEXT UNIQUE NOT NULL,
          name TEXT,
          email TEXT,
          profile_image_url TEXT,
          address TEXT,
          city TEXT,
          state TEXT,
          pincode TEXT,
          date_of_birth TEXT,
          gender TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        );
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_user_profiles_phone ON user_profiles(phone_number);');
      debugPrint('User profiles table and index created/verified');
    }
  }

  Future<void> _seedIfEmpty(Database db) async {
    final reportsCount = Sqflite.firstIntValue((await db.rawQuery('SELECT COUNT(*) FROM reports')));
    if ((reportsCount ?? 0) == 0) {
      final now = DateTime.now();
      final seedRows = [
        {
          'id': const Uuid().v4(),
          'image_url': null,
          'latitude': 12.9716,
          'longitude': 77.5946,
          'status': 'submitted',
          'is_public': 1,
          'created_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
          'category': 'Garbage',
          'description': 'Garbage pile near the main road.'
        },
        {
          'id': const Uuid().v4(),
          'image_url': null,
          'latitude': 12.9725,
          'longitude': 77.5952,
          'status': 'completed',
          'is_public': 1,
          'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
          'category': 'Street Light',
          'description': 'Street light not working on 5th cross.'
        },
        {
          'id': const Uuid().v4(),
          'image_url': null,
          'latitude': 12.9702,
          'longitude': 77.5922,
          'status': 'in_progress',
          'is_public': 1,
          'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
          'category': 'Road Damage',
          'description': 'Pothole causing traffic congestion.'
        },
        {
          'id': const Uuid().v4(),
          'image_url': null,
          'latitude': 28.6139,
          'longitude': 77.2090,
          'status': 'completed',
          'is_public': 1,
          'created_at': now.subtract(const Duration(hours: 6)).toIso8601String(),
          'category': 'Water Supply',
          'description': 'Water leakage near the park.'
        },
        {
          'id': const Uuid().v4(),
          'image_url': null,
          'latitude': 19.0760,
          'longitude': 72.8777,
          'status': 'submitted',
          'is_public': 1,
          'created_at': now.subtract(const Duration(minutes: 30)).toIso8601String(),
          'category': 'Public Toilet',
          'description': 'Public toilet maintenance needed.'
        },
      ];

      final batch = db.batch();
      for (final row in seedRows) {
        batch.insert('reports', row);
      }
      await batch.commit(noResult: true);
    }

    // Seed works if empty
    final worksCount = Sqflite.firstIntValue((await db.rawQuery('SELECT COUNT(*) FROM works')));
    if ((worksCount ?? 0) == 0) {
      final now = DateTime.now();
      // Try to fetch some report ids to associate
      final reportRows = await db.query('reports', limit: 3);
      final reportId1 = reportRows.isNotEmpty ? reportRows[0]['id'] as String : null;
      final reportId2 = reportRows.length > 1 ? reportRows[1]['id'] as String : null;

      final works = [
        {
          'id': const Uuid().v4(),
          'title': 'Clean garbage near main road',
          'description': 'Deploy sanitation team to clear garbage heap.',
          'status': 'assigned',
          'report_id': reportId1,
          'assigned_to': 'admin_1',
          'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
        },
        {
          'id': const Uuid().v4(),
          'title': 'Fix street light on 5th cross',
          'description': 'Replace bulb and check wiring.',
          'status': 'in_progress',
          'report_id': reportId2,
          'assigned_to': 'admin_2',
          'created_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
        },
        {
          'id': const Uuid().v4(),
          'title': 'Patch pothole on Main St',
          'description': 'Fill and level pothole.',
          'status': 'completed',
          'report_id': null,
          'assigned_to': 'admin_3',
          'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
        },
      ];

      final batch = db.batch();
      for (final w in works) {
        batch.insert('works', w);
      }
      await batch.commit(noResult: true);
    }

    // Seed one penalty for demo
    final penaltiesCount = Sqflite.firstIntValue((await db.rawQuery('SELECT COUNT(*) FROM penalties')));
    if ((penaltiesCount ?? 0) == 0) {
      final reportRows = await db.query('reports', limit: 1);
      final reportId = reportRows.isNotEmpty ? reportRows[0]['id'] as String? : null;
      await db.insert('penalties', {
        'id': const Uuid().v4(),
        'report_id': reportId,
        'user_id': 'admin_2',
        'penalty_type': 'delay',
        'penalty_points': 1,
        'reason': 'Delayed completion beyond SLA',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<String> copyImageToAppDir(File imageFile) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'reports_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(imageFile.path);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    final savePath = p.join(imagesDir.path, fileName);
    final saved = await imageFile.copy(savePath);
    return saved.path; // local file path
  }

  // Reports
  Future<void> insertReport(Map<String, dynamic> report) async {
    final db = await database;
    final data = Map<String, dynamic>.from(report);
    data['id'] ??= const Uuid().v4();
    data['is_public'] = (data['is_public'] == true || data['is_public'] == 1) ? 1 : 0;
    
    // Debug: Log the data being inserted
    debugPrint('Inserting report with data: $data');
    
    try {
      await db.insert('reports', data, conflictAlgorithm: ConflictAlgorithm.replace);
      debugPrint('Report inserted successfully with ID: ${data['id']}');
    } catch (e) {
      debugPrint('Error inserting report: $e');
      
      // Try to insert with just the required fields if the full insert fails
      final minimalData = <String, dynamic>{
        'id': data['id'],
        'latitude': data['latitude'],
        'longitude': data['longitude'],
        'status': data['status'] ?? 'submitted',
        'is_public': data['is_public'] ?? 1,
        'created_at': data['created_at'] ?? DateTime.now().toIso8601String(),
      };
      
      // Add optional fields if they exist
      if (data['image_url'] != null) minimalData['image_url'] = data['image_url'];
      if (data['category'] != null) minimalData['category'] = data['category'];
      if (data['description'] != null) minimalData['description'] = data['description'];
      if (data['ai_description'] != null) minimalData['ai_description'] = data['ai_description'];
      if (data['severity'] != null) minimalData['severity'] = data['severity'];
      if (data['ai_severity'] != null) minimalData['ai_severity'] = data['ai_severity'];
      
      debugPrint('Trying minimal insert with data: $minimalData');
      await db.insert('reports', minimalData, conflictAlgorithm: ConflictAlgorithm.replace);
      debugPrint('Minimal report inserted successfully');
    }
  }

  Future<void> updateReportStatus(String id, String newStatus) async {
    final db = await database;
    await db.update('reports', {'status': newStatus}, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> fetchReports({int limit = 50}) async {
    final db = await database;
    final rows = await db.query(
      'reports',
      orderBy: 'datetime(created_at) DESC',
      limit: limit,
    );
    return rows;
  }

  Future<List<Map<String, dynamic>>> fetchReportsByStatus(String status, {int limit = 200}) async {
    final db = await database;
    final rows = await db.query(
      'reports',
      where: 'status = ?',
      whereArgs: [status],
      limit: limit,
    );
    return rows;
  }

  // Works
  Future<void> insertWork(Map<String, dynamic> work) async {
    final db = await database;
    final data = Map<String, dynamic>.from(work);
    data['id'] ??= const Uuid().v4();
    data['created_at'] ??= DateTime.now().toIso8601String();
    await db.insert('works', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> fetchWorks({int limit = 100}) async {
    final db = await database;
    return db.query('works', orderBy: 'datetime(created_at) DESC', limit: limit);
  }

  Future<void> updateWorkStatus(String id, String newStatus) async {
    final db = await database;
    await db.update('works', {'status': newStatus}, where: 'id = ?', whereArgs: [id]);
  }

  // Penalties
  Future<void> addPenalty({String? reportId, String? userId, required String penaltyType, int penaltyPoints = 1, required String reason}) async {
    final db = await database;
    await db.insert('penalties', {
      'id': const Uuid().v4(),
      'report_id': reportId,
      'user_id': userId,
      'penalty_type': penaltyType,
      'penalty_points': penaltyPoints,
      'reason': reason,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> fetchPenalties({int limit = 100}) async {
    final db = await database;
    return db.query('penalties', orderBy: 'datetime(created_at) DESC', limit: limit);
  }
  
  // User Profiles
  Future<void> insertOrUpdateUserProfile(Map<String, dynamic> profile) async {
    final db = await database;
    final data = Map<String, dynamic>.from(profile);
    data['id'] ??= const Uuid().v4();
    data['updated_at'] = DateTime.now().toIso8601String();
    data['created_at'] ??= DateTime.now().toIso8601String();
    await db.insert('user_profiles', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  
  Future<Map<String, dynamic>?> getUserProfile(String phoneNumber) async {
    final db = await database;
    final results = await db.query(
      'user_profiles',
      where: 'phone_number = ?',
      whereArgs: [phoneNumber],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }
  
  Future<void> updateUserProfile(String phoneNumber, Map<String, dynamic> updates) async {
    final db = await database;
    final data = Map<String, dynamic>.from(updates);
    data['updated_at'] = DateTime.now().toIso8601String();
    await db.update(
      'user_profiles',
      data,
      where: 'phone_number = ?',
      whereArgs: [phoneNumber],
    );
  }
  
  Future<String> copyProfileImageToAppDir(File imageFile) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'profile_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = p.extension(imageFile.path);
    final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    final savePath = p.join(imagesDir.path, fileName);
    final saved = await imageFile.copy(savePath);
    return saved.path; // local file path
  }
  
  // Debug and management methods
  Future<int> getReportsCount() async {
    final db = await database;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM reports'));
    return count ?? 0;
  }
  
  Future<void> clearAllReports() async {
    final db = await database;
    await db.delete('reports');
    debugPrint('All reports cleared from database');
  }
  
  Future<List<Map<String, dynamic>>> getAllReportsDebug() async {
    final db = await database;
    final reports = await db.query('reports', orderBy: 'created_at DESC');
    debugPrint('Total reports in DB: ${reports.length}');
    for (final report in reports) {
      debugPrint('Report: $report');
    }
    return reports;
  }
  
  Future<void> resetDatabase() async {
    final db = await database;
    await db.delete('reports');
    await db.delete('works');
    await db.delete('penalties');
    await db.delete('user_profiles');
    debugPrint('Database reset complete');
    
    // Reseed with fresh data
    await _seedIfEmpty(db);
  }
}
