import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'dart:convert';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Initialize notifications, request permissions & setup foreground listener
  Future<void> initialize() async {
    try {
      // 1. Request user permission
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('User granted notification permission');
      }

      // 2. Initialize Local Notifications (for Foreground Notifications)
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await _localNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          // Handle clicking local notifications in foreground
        },
      );

      // 3. Listen to Foreground Messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('Received a foreground message: ${message.messageId}');
        RemoteNotification? notification = message.notification;

        if (notification != null) {
          showLocalNotification(
            title: notification.title ?? 'Thông báo mới',
            body: notification.body ?? '',
          );
        }
      });
    } catch (e) {
      print('Error initializing notifications: $e');
    }
  }

  // Show local notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'mingle_channel_id',
      'Mingle Notifications',
      channelDescription: 'Channel for Mingle notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      platformChannelSpecifics,
    );
  }

  // Get and Save FCM Token to Firestore user document
  Future<void> getAndSaveToken(String userId) async {
    try {
      String? token = await _messaging.getToken();
      if (token != null) {
        print('FCM Token: $token');
        await _db.collection('users').doc(userId).update({
          'fcmToken': token,
        });
      }

      // Listen to token refresh
      _messaging.onTokenRefresh.listen((newToken) async {
        await _db.collection('users').doc(userId).update({
          'fcmToken': newToken,
        });
      });
    } catch (e) {
      print('Error getting/saving FCM token: $e');
    }
  }

  // Trigger push notification from client
  Future<void> sendFcmPushNotification({
    required String toUserId,
    required String title,
    required String body,
  }) async {
    try {
      // 1. Get recipient token from Firestore
      final userSnap = await _db.collection('users').doc(toUserId).get();
      if (!userSnap.exists) return;

      final userData = userSnap.data();
      if (userData == null || !userData.containsKey('fcmToken')) return;

      final String? recipientToken = userData['fcmToken'];
      if (recipientToken == null || recipientToken.isEmpty) return;

      // 2. Load configurations from .env
      final String projectId = dotenv.env['FIREBASE_PROJECT_ID'] ?? '';
      final String clientEmail = dotenv.env['FIREBASE_CLIENT_EMAIL'] ?? '';
      final String rawPrivateKey = dotenv.env['FIREBASE_PRIVATE_KEY'] ?? '';
      final String privateKey = rawPrivateKey.replaceAll(r'\n', '\n');

      if (projectId.isEmpty || clientEmail.isEmpty || privateKey.isEmpty) {
        print('FCM HTTP v1 error: Missing credentials in .env');
        return;
      }

      // 3. Authenticate using Service Account to get OAuth2 client
      final serviceAccountCredentials = auth.ServiceAccountCredentials.fromJson({
        "private_key": privateKey,
        "client_email": clientEmail,
      });

      final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
      final authClient = await auth.clientViaServiceAccount(serviceAccountCredentials, scopes);

      // 4. Send FCM HTTP v1 request
      final url = 'https://fcm.googleapis.com/v1/projects/$projectId/messages:send';
      final response = await authClient.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': {
            'token': recipientToken,
            'notification': {
              'title': title,
              'body': body,
            },
            'data': {
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              'screen': 'chat',
            },
          }
        }),
      );

      authClient.close();

      if (response.statusCode == 200) {
        print('Gửi FCM HTTP v1 thành công!');
      } else {
        print('Gửi FCM HTTP v1 thất bại: ${response.body}');
      }
    } catch (e) {
      print('Lỗi gửi FCM HTTP v1: $e');
    }
  }

  Future<void> sendNotification({
    required String toUserId,
    required String fromUserId,
    required String fromUsername,
    required String fromUserPhotoUrl,
    required String type, // 'like', 'comment', 'follow'
    String? postId,
    String? postMediaUrl,
    String? commentText,
  }) async {
    // Không tự thông báo cho chính mình
    if (toUserId == fromUserId) return;

    final id = _uuid.v4();
    final notification = NotificationModel(
      id: id,
      toUserId: toUserId,
      fromUserId: fromUserId,
      fromUsername: fromUsername,
      fromUserPhotoUrl: fromUserPhotoUrl,
      type: type,
      postId: postId,
      postMediaUrl: postMediaUrl,
      commentText: commentText,
      timestamp: Timestamp.now(),
    );

    await _db
        .collection('users')
        .doc(toUserId)
        .collection('notifications')
        .doc(id)
        .set(notification.toMap());

    // Trigger FCM push notification
    String pushBody = '';
    if (type == 'like') {
      pushBody = 'đã thích bài viết của bạn';
    } else if (type == 'comment') {
      pushBody = 'đã bình luận: "${commentText ?? ''}"';
    } else if (type == 'follow') {
      pushBody = 'đã bắt đầu theo dõi bạn';
    }

    if (pushBody.isNotEmpty) {
      await sendFcmPushNotification(
        toUserId: toUserId,
        title: fromUsername,
        body: pushBody,
      );
    }
  }

  Stream<List<NotificationModel>> getNotifications(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) => snap.docs.map(NotificationModel.fromDoc).toList());
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      final querySnapshot = await _db
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();

      if (querySnapshot.docs.isEmpty) return;

      final batch = _db.batch();
      for (var doc in querySnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      print('Error marking all notifications as read: $e');
    }
  }
}
