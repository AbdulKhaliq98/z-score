import 'package:flutter/material.dart';

class MODashboard extends StatelessWidget {
  final String empId;
  final String name;
  final String mobile;

  const MODashboard({
    super.key,
    required this.empId,
    required this.name,
    required this.mobile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("User Dashboard")),
      body: Center(
        child: Text(
            "Welcome $name!\nID: $empId\nMobile: $mobile", textAlign: TextAlign.center),
      ),
    );
  }
}