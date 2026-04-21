import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

const Color zongGreen = Color(0xFF00B140);
const Color zongDarkGreen = Color(0xFF007A33);
const Color zongLightGreen = Color(0xFF5BE37D);

class EHDDashboard extends StatefulWidget {
  final String empId;
  final String name;
  final String mobile;
  final bool isAdmin;

  const EHDDashboard({
    super.key,
    required this.empId,
    required this.name,
    required this.mobile,
    this.isAdmin = false,
  });

  @override
  State<EHDDashboard> createState() => _EHDDashboardState();
}

class _EHDDashboardState extends State<EHDDashboard> {
  int _selectedIndex = 0;

  // Dummy data placeholders
  double qcPercent = 88.5;
  double globalQslAverage = 92.0;
  double salePercentage = 75.3;
  double pmrScore = 80.0;
  int totalCallsTaken = 1250;
  int unansweredCalls = 20;
  int tcOffCallsCount = 15;
  int uCount = 5;
  String callsTillDate = "26 Mar 2026";
  String qcTillDate = "26 Mar 2026";
  String saleTillDate = "26 Mar 2026";
  String qslTillDate = "26 Mar 2026";
  String tcOffTillDate = "26 Mar 2026";
  String uTillDate = "26 Mar 2026";
  String globalHvcStatus = "N/A";

  // Placeholder lists
  List<Map<String, dynamic>> qslCalls = [];
  List<Map<String, dynamic>> globalHvcCalls = [];
  List<Map<String, dynamic>> saleRecords = [];
  List<Map<String, dynamic>> tcOffList = [];
  List<Map<String, dynamic>> tableData = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeader(),
              const SizedBox(height: 20),
              buildWelcomeCard(),
              const SizedBox(height: 20),
              buildTopAgents(),
              const SizedBox(height: 20),
              buildKpiSection(),
              const SizedBox(height: 20),
              buildPerformanceCard(),
              const SizedBox(height: 20),
              buildDailyAttendanceButton(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1C1C1C),
        selectedItemColor: zongGreen,
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.show_chart),
            label: 'Performance',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // =================== HEADER ===================
  Widget buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Image.asset("assets/zong.jpeg", height: 40),
            const SizedBox(width: 10),
            const Text(
              "Zong 5G EHD Dashboard",
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications, color: Colors.white),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.logout, color: Colors.white),
            ),
          ],
        ),
      ],
    );
  }

  // =================== WELCOME CARD ===================
  Widget buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [zongGreen, zongDarkGreen],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: zongGreen.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Welcome,", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          Text(widget.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text("Employee ID: ${widget.empId}", style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }

  // =================== TOP AGENTS ===================
  Widget buildTopAgents() {
    final agents = [
      {"name": "Ali Khan", "score": "98%"},
      {"name": "Sara Ahmed", "score": "95%"},
      {"name": "Omar Farooq", "score": "92%"},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Top 3 Agents in EHD", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: agents.map((agent) {
            return Expanded(
              child: Card(
                color: Colors.white.withOpacity(0.15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      Text(agent["name"]!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(agent["score"]!, style: const TextStyle(color: zongLightGreen, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // =================== KPI CARDS ===================
  Widget buildKpiSection() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        buildKpiCard("Calls", "$totalCallsTaken", Icons.call, Colors.blue, subtitle: "Till $callsTillDate"),
        buildKpiCard("QC %", "${qcPercent.toStringAsFixed(1)}%", Icons.bar_chart, Colors.green, subtitle: "Till $qcTillDate"),
        buildKpiCard("QSL", "${globalQslAverage.toStringAsFixed(1)}%", Icons.star, Colors.orange, subtitle: "Till $qslTillDate"),
        buildKpiCard("HVC", globalHvcStatus, Icons.verified, Colors.teal, subtitle: "Till $qslTillDate"),
        buildKpiCard("Sale", "${salePercentage.toStringAsFixed(1)}%", Icons.shopping_cart, Colors.purple, subtitle: "Till $saleTillDate"),
        buildKpiCard("TC Off", "$tcOffCallsCount", Icons.pause_circle_filled, Colors.red, subtitle: "Till $tcOffTillDate"),
        buildKpiCard("Unanswered", "$unansweredCalls", Icons.call_missed, Colors.deepOrange, subtitle: "Till $qcTillDate"),
        buildKpiCard("U", "$uCount", Icons.warning, Colors.brown, subtitle: "Till $uTillDate"),
      ],
    );
  }

  Widget buildKpiCard(String title, String value, IconData icon, Color color, {String? subtitle}) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.white, Colors.white.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(radius: 26, backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color, size: 26)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          if (subtitle != null) Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }

  // =================== PERFORMANCE CARD ===================
  Widget buildPerformanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [zongGreen, zongDarkGreen], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Monthly Performance", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          buildProgressRow("PMR", pmrScore, Colors.lightGreenAccent),
          buildProgressRow("Quality", globalQslAverage, Colors.cyanAccent),
          buildProgressRow("QC", qcPercent, Colors.orangeAccent),
          buildProgressRow("Sale", salePercentage, Colors.pinkAccent),
        ],
      ),
    );
  }

  Widget buildProgressRow(String title, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("$title (${value.toStringAsFixed(1)}%)", style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: value / 100,
          color: color,
          backgroundColor: Colors.white12,
          minHeight: 8,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  // =================== DAILY ATTENDANCE ===================
  Widget buildDailyAttendanceButton() {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: zongGreen,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () {},
      child: const Text("Daily Attendance", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}