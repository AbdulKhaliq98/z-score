import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';

import 'screens/login_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/welcome_screen.dart';

import 'notification_service.dart';

import 'services/sync_users.dart';
import 'services/create_groups.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBjIuqrAFGmPcFwdb1xduRIXSIFNFdTE9o",
        authDomain: "z-score-pro.firebaseapp.com",
        projectId: "z-score-pro",
        storageBucket: "z-score-pro.appspot.com",
        messagingSenderId: "601436211260",
        appId: "1:601436211260:web:1f951d77c893af7ce61b39",

      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  @override
  void initState() {
    super.initState();

    if (!kIsWeb) {
      NotificationService().init();

      // Run background setup without blocking app start
      setupChatSystem();
    }
  }

  Future<void> setupChatSystem() async {
    try {
      await syncUsersFromSupabase();
      await createDefaultGroups();
    } catch (e) {
      print("Startup error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Z-Score',

      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),

      home: const WelcomeScreen(),

      routes: {
        '/otp': (context) => const OtpScreen(
          empId: '',
          mobile: '',
          accessCode: '',
          role: '',
          name: '',
        ),
      },
    );
  }
}