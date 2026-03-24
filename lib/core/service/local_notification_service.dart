import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter/material.dart';

/// Service for handling local notifications for due date reminders
class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone data
    tz_data.initializeTimeZones();

    // Android initialization settings
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // Initialization settings
    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    // Initialize the plugin
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions for Android 13+
    await _requestPermissions();

    _isInitialized = true;
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    }
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - can be extended to navigate to specific screen
    // The payload contains the customer ID for navigation
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      // Navigate to credit management page with the customer ID
      _navigateToCreditPage(payload);
    }
  }

  /// Navigate to the credit management page
  void _navigateToCreditPage(String customerId) {
    // This will be handled by the app's navigation system
    // We store the navigation intent to be processed when app resumes
    _pendingNavigation = customerId;
  }

  /// Pending navigation target (set when notification is tapped)
  String? _pendingNavigation;

  /// Get pending navigation and clear it
  String? getPendingNavigation() {
    final nav = _pendingNavigation;
    _pendingNavigation = null;
    return nav;
  }

  /// Schedule a notification for a due date
  /// The notification will fire at 9:00 AM on the specified due date
  Future<void> scheduleDueDateNotification({
    required int id,
    required String title,
    required String body,
    required DateTime dueDate,
    String? payload, // Customer ID for navigation
  }) async {
    // Schedule the notification for 9:00 AM on the due date
    final scheduledDate = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
      9, // Hour: 9 AM
      0, // Minute: 0
    );

    // Don't schedule if the date has already passed
    if (scheduledDate.isBefore(DateTime.now())) {
      return;
    }

    // Convert to timezone-aware datetime
    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    // Android notification details with View Details action
    const androidDetails = AndroidNotificationDetails(
      'due_date_reminders',
      'Due Date Reminders',
      channelDescription: 'Notifications for credit payment due dates',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'view_details',
          'View Details',
          showsUserInterface: true,
        ),
      ],
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    // Schedule the notification with payload for navigation
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tzScheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
      payload: payload, // Pass customer ID as payload
    );
  }

  /// Cancel a scheduled notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  /// Cancel all scheduled notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  /// Show an immediate notification (for testing)
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'due_date_reminders',
      'Due Date Reminders',
      channelDescription: 'Notifications for credit payment due dates',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await _notifications.show(id, title, body, notificationDetails);
  }
}
