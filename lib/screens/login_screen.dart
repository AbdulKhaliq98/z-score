import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/supabase_helper.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController empIdController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();

  bool isLoading = false;

  late AnimationController _controller;
  late Animation<double> fadeAnimation;
  late Animation<Offset> slideAnimation;
  late Animation<double> scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    empIdController.dispose();
    mobileController.dispose();
    super.dispose();
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black87,
      ),
    );
  }

  void validateUser() async {
    String empId = empIdController.text.trim();
    String mobile = mobileController.text.trim();

    if (empId.isEmpty || empId.length < 3) {
      showMessage("Enter a valid Employee ID");
      return;
    }

    RegExp mobileRegex = RegExp(r'^03[0-9]{9}$');
    if (!mobileRegex.hasMatch(mobile)) {
      showMessage("Enter valid 11-digit mobile number starting with 03");
      return;
    }

    String formattedMobile =
    mobile.startsWith('0') ? mobile.substring(1) : mobile;

    setState(() => isLoading = true);

    try {
      final userData =
      await SupabaseHelper.checkUserAndGetDetails(empId, formattedMobile);

      String accessCode = userData["access_code"] ?? "";
      String role = userData["role"] ?? "";
      String name = userData["name"] ?? "";

      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, animation, __) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: animation,
                child: OtpScreen(
                  empId: empId,
                  mobile: mobile,
                  accessCode: accessCode,
                  role: role,
                  name: name,
                ),
              ),
            );
          },
        ),
      );
    } catch (e) {
      showMessage("Something went wrong");
    } finally {
      setState(() => isLoading = false);
    }
  }

  InputDecoration inputDecoration(String label, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.92),
      prefixIcon: Icon(icon, color: const Color(0xFF6A00F4)),
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black54),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF00C853), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(seconds: 6),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF4A00E0),
                Color(0xFF00C853),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  child: FadeTransition(
                    opacity: fadeAnimation,
                    child: SlideTransition(
                      position: slideAnimation,
                      child: ScaleTransition(
                        scale: scaleAnimation,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                  sigmaX: 15, sigmaY: 15),
                              child: Container(
                                padding: const EdgeInsets.all(26),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.25),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [

                                    /// LOGO
                                    Hero(
                                      tag: "logo",
                                      child: Image.asset(
                                        "assets/zong.jpeg",
                                        height: 70,
                                      ),
                                    ),

                                    const SizedBox(height: 12),

                                    const Text(
                                      "Zong Employee Login",
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    const Text(
                                      "Aisa Hai Future",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                        letterSpacing: 1.1,
                                      ),
                                    ),

                                    const SizedBox(height: 30),

                                    /// EMP ID
                                    TextField(
                                      controller: empIdController,
                                      keyboardType: TextInputType.number,
                                      decoration: inputDecoration(
                                        "Employee ID",
                                        Icons.badge,
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    /// MOBILE
                                    TextField(
                                      controller: mobileController,
                                      keyboardType: TextInputType.number,
                                      decoration: inputDecoration(
                                        "Mobile Number",
                                        Icons.phone,
                                      ),
                                    ),

                                    const SizedBox(height: 28),

                                    /// BUTTON
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        onPressed:
                                        isLoading ? null : validateUser,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                          const Color(0xFF00C853),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: AnimatedSwitcher(
                                          duration:
                                          const Duration(milliseconds: 300),
                                          child: isLoading
                                              ? const SizedBox(
                                            height: 22,
                                            width: 22,
                                            child:
                                            CircularProgressIndicator(
                                              strokeWidth: 3,
                                              color: Colors.white,
                                            ),
                                          )
                                              : const Text(
                                            "Continue",
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    const Text(
                                      "© 2026 Zong 5G",
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}