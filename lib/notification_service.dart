import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future init() async {
    if (kIsWeb) return;  // skip Firebase Messaging on web
    await _firebaseMessaging.requestPermission();

    String? token = await _firebaseMessaging.getToken();

    print("FCM TOKEN: $token");
  }
}