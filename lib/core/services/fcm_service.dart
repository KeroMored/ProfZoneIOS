import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  /// آخر مستخدم اتسجل له الجهاز ده — بنستخدمه لو التوكن اتجدد،
  /// عشان ماكتبش التوكن على الـ anonymous uid بتاع الطالب.
  String? _lastUserId;
  String? _lastRole;

  /// Initialize FCM
  Future<void> initialize() async {
    // Request permission
    await _requestPermission();

    // Configure local notifications
    await _configureLocalNotifications();

    // Get FCM token
    _fcmToken = await _firebaseMessaging.getToken();
    debugPrint('🔔 FCM Token: $_fcmToken');

    // Listen to token refresh
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;
      debugPrint('🔄 FCM Token refreshed: $newToken');
      // Update token in Firestore if user is logged in
      updateTokenInFirestore(newToken);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background messages (already configured in main.dart)
    // FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle notification tap when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Handle notification tap when app is terminated
    _firebaseMessaging.getInitialMessage().then((message) {
      if (message != null) {
        _handleNotificationTap(message);
      }
    });
  }

  /// Request notification permission
  Future<void> _requestPermission() async {
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint('✅ Permission status: ${settings.authorizationStatus}');
  }

  /// Configure local notifications for foreground display
  Future<void> _configureLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // Create Android notification channel
    const androidChannel = AndroidNotificationChannel(
      'high_importance_channel',
      'إشعارات مهمة',
      description: 'قناة الإشعارات المهمة من المدرسين',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  /// Handle foreground message
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('📨 Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    // Show local notification
    _showLocalNotification(
      title: notification.title ?? 'إشعار جديد',
      body: notification.body ?? '',
      payload: message.data.toString(),
    );
  }

  /// Show local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'إشعارات مهمة',
      channelDescription: 'قناة الإشعارات المهمة من المدرسين',
      importance: Importance.high,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
      styleInformation: BigTextStyleInformation(''), // Expandable
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Handle notification tap (background/terminated)
  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('👆 Notification tapped: ${message.notification?.title}');
    // TODO: Navigate to notifications screen
    // You can use a NavigatorKey or other navigation method
  }

  /// Handle local notification tap
  void _onLocalNotificationTap(NotificationResponse response) {
    debugPrint('👆 Local notification tapped: ${response.payload}');
    // TODO: Navigate to notifications screen
  }

  /// Auto-subscribe to topics based on user role and teachers
  /// Called once on app start if user is logged in
  /// ALSO saves FCM token to Firestore!
  Future<void> autoSubscribeToTopics({
    required String userId,
    required String role,
  }) async {
    try {
      debugPrint(
          '🔔 Auto-subscribing to topics for user: $userId (role: $role)');

      _lastUserId = userId;
      _lastRole = role;

      // ✅ SAVE FCM TOKEN TO FIRESTORE FIRST!
      if (_fcmToken != null) {
        await saveFCMToken(
          userId: userId,
          token: _fcmToken!,
          role: role,
        );
        debugPrint('💾 FCM token saved to Firestore');
      } else {
        debugPrint('⚠️ No FCM token available yet');
      }

      // Subscribe to "all_users" topic for everyone
      await subscribeToTopic('all_users');
      debugPrint('✅ Subscribed to all_users topic');

      // If student, subscribe to their teachers' topics
      if (role == 'student') {
        await subscribeStudentToTeachersTopics(userId);
      }

      debugPrint('🎉 Auto-subscribe completed successfully');
    } catch (e) {
      debugPrint('❌ Error auto-subscribing to topics: $e');
      // Don't throw - FCM subscription failure shouldn't block app
    }
  }

  /// Save/Update FCM token in Firestore
  /// Called on token refresh or login
  Future<void> saveFCMToken({
    required String userId,
    required String token,
    String? role,
  }) async {
    try {
      final deviceInfo = await _getDeviceInfo();
      final platform = Platform.isAndroid
          ? 'android'
          : Platform.isIOS
              ? 'ios'
              : 'unknown';

      await FirebaseFirestore.instance
          .collection('fcm_tokens')
          .doc(userId)
          .set({
        'token': token,
        'platform': platform,
        'deviceInfo': deviceInfo,
        'role': role,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('💾 FCM token saved to Firestore for user: $userId');
    } catch (e) {
      debugPrint('❌ Error saving FCM token to Firestore: $e');
      // Don't throw - token saving failure shouldn't block the app
    }
  }

  /// بيسجّل توكن الجهاز للمستخدم الحالي في fcm_tokens/{userId}.
  ///
  /// userId هو معرّف المستخدم في التطبيق (مستند users): للمدرس هو الـ uid،
  /// وللطالب هو مستند الطالب (studentCode) مش الـ anonymous uid — عشان كده
  /// مابنستخدمش FirebaseAuth.currentUser.uid هنا.
  Future<void> registerDevice({
    required String userId,
    required String role,
  }) async {
    if (userId.isEmpty) return;

    _lastUserId = userId;
    _lastRole = role;

    try {
      final token = _fcmToken ?? await _firebaseMessaging.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('⚠️ No FCM token yet — device not registered');
        return;
      }
      _fcmToken = token;
      await saveFCMToken(userId: userId, token: token, role: role);
      debugPrint('✅ Device registered for user: $userId');
    } catch (e) {
      debugPrint('❌ Error registering device: $e');
    }
  }

  /// Update token in Firestore (called on token refresh)
  Future<void> updateTokenInFirestore(String newToken) async {
    try {
      final userId = _lastUserId;
      if (userId == null || userId.isEmpty) {
        debugPrint('⚠️ No registered user yet, token refresh ignored');
        return;
      }

      await saveFCMToken(
        userId: userId,
        token: newToken,
        role: _lastRole,
      );

      debugPrint('🔄 Token updated in Firestore for user: $userId');
    } catch (e) {
      debugPrint('❌ Error updating token in Firestore: $e');
    }
  }

  /// Delete FCM token from Firestore (on logout)
  Future<void> deleteTokenFromFirestore(String userId) async {
    try {
      await FirebaseFirestore.instance
          .collection('fcm_tokens')
          .doc(userId)
          .delete();

      if (_lastUserId == userId) {
        _lastUserId = null;
        _lastRole = null;
      }

      debugPrint('🗑️ FCM token deleted for user: $userId');
    } catch (e) {
      debugPrint('❌ Error deleting FCM token: $e');
    }
  }

  /// Get device info
  Future<String> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      return '${androidInfo.brand} ${androidInfo.model}';
    } else if (Platform.isIOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return '${iosInfo.name} ${iosInfo.systemVersion}';
    }

    return 'Unknown Device';
  }

  /// Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
    debugPrint('✅ Subscribed to topic: $topic');
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
    debugPrint('🚫 Unsubscribed from topic: $topic');
  }

  /// Subscribe student to their teachers' topics
  /// Called after student login to ensure they receive notifications
  Future<void> subscribeStudentToTeachersTopics(String studentId) async {
    try {
      debugPrint('🔍 Finding teachers for student: $studentId');

      // Get all teacher-student links for this student
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .where('isActive', isEqualTo: true)
          .get();

      if (linksSnapshot.docs.isEmpty) {
        debugPrint('⚠️ No active teachers found for student: $studentId');
        return;
      }

      // Subscribe to "all_students" topic first
      await subscribeToTopic('all_students');
      debugPrint('✅ Subscribed to all_students topic');

      // Get unique teacher IDs
      final teacherIds = linksSnapshot.docs
          .map((doc) => doc.data()['teacherId'] as String?)
          .where((id) => id != null)
          .toSet();

      debugPrint('👥 Found ${teacherIds.length} unique teachers');

      // Subscribe to each teacher's topic
      for (final teacherId in teacherIds) {
        final topic = 'teacher_$teacherId';
        await subscribeToTopic(topic);
        debugPrint('✅ Subscribed to $topic');
      }

      debugPrint('🎉 Successfully subscribed to all teacher topics!');
    } catch (e) {
      debugPrint('❌ Error subscribing to teacher topics: $e');
      // Don't throw - FCM subscription failure shouldn't block login
    }
  }

  /// Subscribe a specific student to a specific teacher's topic
  /// Called when a new student is added to a teacher
  Future<void> subscribeStudentToTeacherTopic({
    required String studentId,
    required String teacherId,
  }) async {
    try {
      final topic = 'teacher_$teacherId';
      await subscribeToTopic(topic);
      debugPrint('✅ Student $studentId subscribed to $topic');
    } catch (e) {
      debugPrint('❌ Error subscribing student to teacher topic: $e');
    }
  }

  /// Unsubscribe student from all teacher topics
  /// Called on logout
  Future<void> unsubscribeStudentFromAllTopics(String studentId) async {
    try {
      debugPrint('🔍 Unsubscribing student from all topics: $studentId');

      // Get all teacher-student links
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: studentId)
          .get();

      // Unsubscribe from all_students
      await unsubscribeFromTopic('all_students');
      debugPrint('🚫 Unsubscribed from all_students');

      // Get unique teacher IDs
      final teacherIds = linksSnapshot.docs
          .map((doc) => doc.data()['teacherId'] as String?)
          .where((id) => id != null)
          .toSet();

      // Unsubscribe from each teacher's topic
      for (final teacherId in teacherIds) {
        final topic = 'teacher_$teacherId';
        await unsubscribeFromTopic(topic);
        debugPrint('🚫 Unsubscribed from $topic');
      }

      debugPrint('✅ Successfully unsubscribed from all topics');
    } catch (e) {
      debugPrint('❌ Error unsubscribing from topics: $e');
    }
  }
}

// Background message handler (must be top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 Background message: ${message.notification?.title}');
  // Handle background message if needed
}

void debugPrint(String message) {
  // ignore: avoid_print
  print('[FCM] $message');
}
