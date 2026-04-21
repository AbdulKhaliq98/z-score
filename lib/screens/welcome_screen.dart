import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';
import 'user_dashboard.dart' as userDash;
import 'team_leader_dashboard.dart' as tlDash;
import 'fm_dashboard.dart' as fmDash;
import 'mo_dashboard.dart' as moDash;

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {

  late AnimationController _mainController;
  late AnimationController _rotateController;
  late AnimationController _rippleController;
  late AnimationController _glowController;
  late AnimationController _signalController;

  late Animation<double> fadeAnimation;
  late Animation<double> scaleAnimation;

  String displayText = "";
  final String fullText = "Z-Score Mobile System";

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    /// 📶 SIGNAL BAR ANIMATION
    _signalController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    fadeAnimation =
        CurvedAnimation(parent: _mainController, curve: Curves.easeIn);

    scaleAnimation =
        Tween<double>(begin: 0.75, end: 1).animate(
            CurvedAnimation(parent: _mainController, curve: Curves.easeOutBack));

    _mainController.forward();
    startTyping();

    Timer(const Duration(seconds: 3), checkLogin);
  }

  void startTyping() async {
    for (int i = 0; i < fullText.length; i++) {
      await Future.delayed(const Duration(milliseconds: 40));
      setState(() {
        displayText = fullText.substring(0, i + 1);
      });
    }
  }

  void checkLogin() async {
    final prefs = await SharedPreferences.getInstance();

    bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (!isLoggedIn) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    String role = (prefs.getString('role') ?? '').trim().toLowerCase();
    String empId = prefs.getString('empId') ?? '';
    String name = prefs.getString('name') ?? '';
    String mobile = prefs.getString('mobile') ?? '';

    Widget nextScreen;

    if (role == "user") {
      nextScreen = userDash.UserDashboard(empId: empId, name: name, mobile: mobile);
    } else if (role == "team_leader") {
      nextScreen = tlDash.TeamLeaderDashboard(empId: empId, name: name, mobile: mobile);
    } else if (role == "fm") {
      nextScreen = fmDash.FMDashboard(empId: empId, name: name, mobile: mobile);
    } else if (role == "mo") {
      nextScreen = moDash.MODashboard(empId: empId, name: name, mobile: mobile);
    } else {
      nextScreen = const LoginScreen();
    }

    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => nextScreen));
  }

  @override
  void dispose() {
    _mainController.dispose();
    _rotateController.dispose();
    _rippleController.dispose();
    _glowController.dispose();
    _signalController.dispose();
    super.dispose();
  }

  Widget signalBars() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        return AnimatedBuilder(
          animation: _signalController,
          builder: (_, __) {
            double height = (index + 1) * 6.0;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 4,
              height: height * _signalController.value,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [

          /// 🌌 PREMIUM GRADIENT
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF001F0F),
                  Color(0xFF007A33),
                  Color(0xFF00E676),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          /// 📡 SIGNAL WAVE EFFECT
          Center(
            child: AnimatedBuilder(
              animation: _rippleController,
              builder: (_, __) {
                return Container(
                  width: 300 + (_rippleController.value * 250),
                  height: 300 + (_rippleController.value * 250),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.greenAccent.withOpacity(
                        0.08 * (1 - _rippleController.value)),
                  ),
                );
              },
            ),
          ),

          /// MAIN CONTENT
          Center(
            child: FadeTransition(
              opacity: fadeAnimation,
              child: ScaleTransition(
                scale: scaleAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    /// 🔄 LOTTIE (if available)
                    Icon(
                      Icons.network_check,
                      color: Colors.white,
                      size: 60,
                    ),

                    const SizedBox(height: 10),

                    /// 🔄 ROTATING LOGO
                    RotationTransition(
                      turns: _rotateController,
                      child: Image.asset(
                        'assets/zong.jpeg',
                        width: 80,
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// 👤 PROFILE GLOW
                    AnimatedBuilder(
                      animation: _glowController,
                      builder: (_, __) {
                        return Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(
                                    0.2 + _glowController.value * 0.5),
                                blurRadius: 35,
                                spreadRadius: 5,
                              )
                            ],
                          ),
                          child: const CircleAvatar(
                            radius: 55,
                            backgroundImage:
                            AssetImage('assets/profile.jpg'),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    /// ⌨️ TEXT
                    Text(
                      displayText,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "Connecting to Zong Network...",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 15),

                    /// 📶 SIGNAL BARS
                    signalBars(),

                    const SizedBox(height: 25),

                    /// LOADER
                    const CircularProgressIndicator(color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}