import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _messaging = FirebaseMessaging.instance;
  final _fln = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // إذن الإشعارات
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    if (Platform.isAndroid) {
      await _messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    }

    // Local notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _fln.initialize(const InitializationSettings(android: androidSettings, iOS: iosSettings));

    // توكن
    final token = await _messaging.getToken();
    await FirebaseService.instance.saveFcmToken(token);

    FirebaseMessaging.instance.onTokenRefresh.listen((t) {
      FirebaseService.instance.saveFcmToken(t);
    });

    // رسائل foreground
    FirebaseMessaging.onMessage.listen((msg) => _showLocal(msg));

    // رسائل background
    FirebaseMessaging.onBackgroundMessage(_bgHandler);
  }

  static Future<void> _bgHandler(RemoteMessage message) async {
    await Firebase.initializeApp();
    // مجرد تهيئة — العرض المحلي يتم في الواجهة.
  }

  Future<void> _showLocal(RemoteMessage msg) async {
    final n = msg.notification;
    const details = NotificationDetails(
      android: AndroidNotificationDetails('tabadul', 'Tabadul Notifications', importance: Importance.max, priority: Priority.high),
      iOS: DarwinNotificationDetails(),
    );
    await _fln.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      n?.title ?? 'إشعار',
      n?.body ?? '',
      details,
      payload: msg.data.toString(),
    );
  }
}
