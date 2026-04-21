import 'dart:ui';
import 'package:flutter/material.dart';
import 'user_dashboard.dart' as userDash;
import 'team_leader_dashboard.dart' as tlDash;
import 'fm_dashboard.dart' as fmDash;
import 'mo_dashboard.dart' as moDash;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:abdul_khaliq/services/supabase_helper.dart';
import 'ehd_dashboard.dart' as ehdDash;
import 'admin_dashboard.dart';
import 'ob_user_dashboard.dart' as obDash;

class OtpScreen extends StatefulWidget {
  final String empId;
  final String mobile;
  final String accessCode;
  final String role;
  final String name;

  const OtpScreen({
    super.key,
    required this.empId,
    required this.mobile,
    required this.accessCode,
    required this.role,
    required this.name,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController otpController = TextEditingController();
  bool isLoading = false;

  late AnimationController _controller;
  late Animation<double> fadeAnimation;
  late Animation<Offset> slideAnimation;
  late Animation<double> scaleAnimation;
  String? verificationId;
  ConfirmationResult? webConfirmationResult;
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
    otpController.dispose();
    _controller.dispose();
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

  Future<void> verifyOtp() async {
    String enteredOtp = otpController.text.trim();

    if (enteredOtp.length != 6) {
      showMessage("Enter 6-digit code");
      return;
    }

    setState(() => isLoading = true);

    if (enteredOtp == widget.accessCode) {

      // 🔥 Normalize role ONCE
      String role = widget.role.trim().toLowerCase();

      final prefs = await SharedPreferences.getInstance();

      // ✅ SAVE PROPERLY (FIXED)
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('role', role);
      await prefs.setString('empId', widget.empId);
      await prefs.setString('name', widget.name);
      await prefs.setString('mobile', widget.mobile);

      Widget dashboard;

      // ✅ CLEAN ROLE HANDLING
      if (role == "user") {
        dashboard = userDash.UserDashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      } else if (role == "team leader") {
        dashboard = tlDash.TeamLeaderDashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      } else if (role == "fm") {
        dashboard = fmDash.FMDashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      } else if (role == "mo") {
        dashboard = moDash.MODashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      } else if (role == "ehd") {
        dashboard = ehdDash.EHDDashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      } else if (role == "admin") {
        dashboard = AdminDashboard(
          empId: widget.empId,
          name: widget.name,
          mobile: widget.mobile,
        );

      }

     else if (role == "ob_user") {
      dashboard = obDash.OBUserDashboard(
        empId: widget.empId,
        name: widget.name,
        mobile: widget.mobile,
      );}

      else {
        showMessage("Unknown role");
        setState(() => isLoading = false);
        return;
      }

      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, animation, __) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: animation,
                child: dashboard,
              ),
            );
          },
        ),
      );

    } else {
      showMessage("Invalid access code");
    }

    setState(() => isLoading = false);
  }
  InputDecoration otpDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.95),
      prefixIcon: const Icon(Icons.lock_outline,
          color: Color(0xFF6A00F4)),
      labelText: "Access Code",
      counterText: "",
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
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
                                    Image.asset(
                                      "assets/zong.jpeg",
                                      height: 65,
                                    ),

                                    const SizedBox(height: 10),

                                    const Text(
                                      "Aisa Hai Future",
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                        letterSpacing: 1.2,
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    const Icon(
                                      Icons.verified_user_outlined,
                                      size: 60,
                                      color: Colors.white,
                                    ),

                                    const SizedBox(height: 12),

                                    const Text(
                                      "Access Verification",
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),

                                    const SizedBox(height: 8),

                                    Text(
                                      "Welcome ${widget.name}\nEnter your secure access code",
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 15,
                                      ),
                                    ),

                                    const SizedBox(height: 28),

                                    /// OTP FIELD
                                    TextField(
                                      controller: otpController,
                                      keyboardType: TextInputType.number,
                                      maxLength: 6,
                                      obscureText: true,
                                      textAlign: TextAlign.center,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly
                                      ],
                                      style: const TextStyle(
                                        fontSize: 22,
                                        letterSpacing: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      decoration: otpDecoration(),
                                    ),

                                    const SizedBox(height: 26),

                                    /// BUTTON
                                    SizedBox(
                                      width: double.infinity,
                                      height: 52,
                                      child: ElevatedButton(
                                        onPressed:
                                        isLoading ? null : verifyOtp,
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
                                            "Verify Access",
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight:
                                              FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),




                                        ),
                                      ),


                                    ),
                                    TextButton(
                                      onPressed: isLoading ? null : sendOtp,
                                      child: const Text(
                                        "Forgot Access Code?",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),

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

  Future<void> sendOtp() async {
    String phone = formatPhone(widget.mobile);

    if (kIsWeb) {
      try {
        webConfirmationResult =
        await FirebaseAuth.instance.signInWithPhoneNumber(phone);

        showOtpDialogSimple();

      } catch (e) {
        showMessage("Failed to send OTP (web)");
      }

    } else {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,

        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },

        verificationFailed: (FirebaseAuthException e) {
          showMessage(e.message ?? "OTP Failed");
        },

        codeSent: (String verId, int? resendToken) {
          verificationId = verId;
          showOtpDialogSimple();
        },

        codeAutoRetrievalTimeout: (String verId) {
          verificationId = verId;
        },
      );
    }
  }

  void showOtpDialogSimple() {
    TextEditingController otpController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF4A00E0), Color(0xFF00C853)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              const Icon(Icons.sms_rounded, size: 50, color: Colors.white),

              const SizedBox(height: 10),

              const Text(
                "OTP Verification",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                "Code sent to ${widget.mobile}",
                style: const TextStyle(color: Colors.white70),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  letterSpacing: 6,
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  counterText: "",
                  hintText: "------",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          if (kIsWeb) {
                            await webConfirmationResult!
                                .confirm(otpController.text);
                          } else {
                            PhoneAuthCredential credential =
                            PhoneAuthProvider.credential(
                              verificationId: verificationId!,
                              smsCode: otpController.text,
                            );

                            await FirebaseAuth.instance
                                .signInWithCredential(credential);
                          }

                          Navigator.pop(context);
                          showChangeAccessCodeDialog();

                        } catch (e) {
                          showMessage("Invalid OTP");
                        }
                      },
                      child: const Text("Verify"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showChangeAccessCodeDialog() {
    TextEditingController newCodeController = TextEditingController();
    TextEditingController confirmController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [Color(0xFF00C853), Color(0xFF007A33)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              const Icon(Icons.lock_reset, size: 50, color: Colors.white),

              const SizedBox(height: 10),

              const Text(
                "Set New Access Code",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: newCodeController,
                obscureText: true,
                maxLength: 6,
                keyboardType: TextInputType.number,
                decoration: _inputStyle("New Code"),
              ),

              TextField(
                controller: confirmController,
                obscureText: true,
                maxLength: 6,
                keyboardType: TextInputType.number,
                decoration: _inputStyle("Confirm Code"),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
    onPressed: () async {
    String newCode = newCodeController.text.trim();
    String confirm = confirmController.text.trim();

    if (newCode.length != 6 || confirm.length != 6) {
    showMessage("Enter 6-digit code");
    return;
    }

    if (newCode != confirm) {
    showMessage("Codes do not match");
    return;
    }

    bool success = await SupabaseHelper.updateAccessCode(
    widget.empId,
    newCode,
    );

    if (success) {
    Navigator.pop(context);

    // 🔥 Normalize role ONCE
    String role = widget.role.trim().toLowerCase();

    // 🔥 SAVE LOGIN PROPERLY
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('role', role);
    await prefs.setString('empId', widget.empId);
    await prefs.setString('name', widget.name);
    await prefs.setString('mobile', widget.mobile);

    Widget dashboard;

    // ✅ CLEAN ROLE HANDLING
    if (role == "user") {
    dashboard = userDash.UserDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );

    } else if (role == "team leader") {
    dashboard = tlDash.TeamLeaderDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );

    } else if (role == "fm") {
    dashboard = fmDash.FMDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );

    } else if (role == "ehd") {
    dashboard = ehdDash.EHDDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );

    } else if (role == "admin") {
    dashboard = AdminDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );

    }
    else if (role == "ob_user") {
    dashboard = obDash.OBUserDashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );}
    else {
    // fallback
    dashboard = moDash.MODashboard(
    empId: widget.empId,
    name: widget.name,
    mobile: widget.mobile,
    );
    }

    Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => dashboard),
    (route) => false,
    );

    } else {
    showMessage("Failed to update access code");
    }
    },      child: const Text("Update"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      counterText: "",
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }



  String formatPhone(String phone) {
    if (phone.startsWith('0')) {
      return '+92${phone.substring(1)}';
    }
    return phone;
  }
}