import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:convert';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize local notifications
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      
      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      _isInitialized = true;
    } catch (e) {
      print('Error initializing notifications: $e');
      // Continue without notifications if initialization fails
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    print('Notification tapped: ${response.payload}');
  }

  Future<void> sendNotification({
    required String userId,
    required String reportId,
    required String type,
    required String title,
    required String message,
  }) async {
    try {
      // Save to database
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'report_id': reportId,
        'type': type,
        'title': title,
        'message': message,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Send local notification
      await _showLocalNotification(
        title: title,
        body: message,
        payload: jsonEncode({
          'reportId': reportId,
          'type': type,
        }),
      );
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'civic_reports',
      'Civic Report Notifications',
      channelDescription: 'Notifications for civic report updates',
      importance: Importance.max,
      priority: Priority.high,
    );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails();

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );
  }

  Future<List<Map<String, dynamic>>> getUserNotifications(String userId) async {
    try {
      final notifications = await _supabase
          .from('notifications')
          .select('''
            *,
            reports(title, status)
          ''')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(notifications);
    } catch (e) {
      print('Error fetching notifications: $e');
      return [];
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (e) {
      print('Error marking all notifications as read: $e');
    }
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      final result = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);

      return result.length;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  // Real-time subscription for notifications
  RealtimeChannel? _notificationChannel;

  void subscribeToNotifications(String userId, Function(Map<String, dynamic>) onNotification) {
    _notificationChannel = _supabase
        .channel('notifications_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            onNotification(payload.newRecord);
          },
        )
        .subscribe();
  }

  void unsubscribeFromNotifications() {
    _notificationChannel?.unsubscribe();
    _notificationChannel = null;
  }

  // Send notification when report status changes
  Future<void> notifyReportStatusChange({
    required String reportId,
    required String userId,
    required String newStatus,
    required String reportTitle,
  }) async {
    String title;
    String message;

    switch (newStatus.toLowerCase()) {
      case 'assigned':
        title = 'Report Assigned';
        message = 'Your report "$reportTitle" has been assigned to an admin.';
        break;
      case 'in_progress':
        title = 'Work Started';
        message = 'Work has started on your report "$reportTitle".';
        break;
      case 'completed':
        title = 'Report Completed';
        message = 'Your report "$reportTitle" has been completed!';
        break;
      case 'rejected':
        title = 'Report Rejected';
        message = 'Your report "$reportTitle" has been rejected.';
        break;
      default:
        return;
    }

    await sendNotification(
      userId: userId,
      reportId: reportId,
      type: 'status_update',
      title: title,
      message: message,
    );
  }

  // Send notification when report is commented on
  Future<void> notifyReportComment({
    required String reportId,
    required String userId,
    required String reportTitle,
    required String commenterName,
  }) async {
    await sendNotification(
      userId: userId,
      reportId: reportId,
      type: 'comment',
      title: 'New Comment',
      message: '$commenterName commented on your report "$reportTitle".',
    );
  }

  // Send notification for urgent reports
  Future<void> notifyUrgentReport({
    required String reportId,
    required String adminUserId,
    required String reportTitle,
    required String category,
  }) async {
    await sendNotification(
      userId: adminUserId,
      reportId: reportId,
      type: 'urgent_report',
      title: 'Urgent Report',
      message: 'New urgent $category report: "$reportTitle"',
    );
  }
}
