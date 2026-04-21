import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/supabase_helper.dart';
import 'login_screen.dart';
import 'chat_screen.dart';
import 'chat_list.dart';
import 'chat_list_screen.dart';
import 'package:abdul_khaliq/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:abdul_khaliq/recaptcha.dart';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'performance_dashboard.dart';
import 'standing_screen.dart';
import 'package:abdul_khaliq/disclaimer_ticker.dart';

const Color zongGreen = Color(0xFF00B140);
const Color zongDarkGreen = Color(0xFF007A33);
const Color zongLightGreen = Color(0xFF5BE37D);
late AnimationController _controller;
late Animation<double> _fadeAnimation;


class UserDashboard extends StatefulWidget {
  final String empId;
  final String name;
  final String mobile;
  final bool isAdmin;



  const UserDashboard({
    super.key,
    required this.empId,
    required this.name,
    required this.mobile,
    this.isAdmin = false,
  });



  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard>
    with SingleTickerProviderStateMixin {


  Future<void> refreshDashboard() async {

    await fetchAttendance();
    await fetchPMR();
    fetchAndCalculateKPI();
    await fetchQuality();
    await fetchSale();
    await loadPerformanceHistory();
    loadLeaderboard();

    setState(() {
      lastUpdated = DateTime.now();
    });

  }


  bool loading = false;
  List<Map<String, dynamic>> attendanceDataRaw = [];
  List<Map<String, dynamic>> pmrDataRaw = [];

  double hvcPercent = 0;
  double qcPercent = 0;
  List<Map<String, dynamic>> tableData = [];
  List<String> tableHeaders = [];
  int tcOffCallsCount = 0;
  int uCount = 0;
  List<Map<String, dynamic>> performanceHistory = [];
  int totalCallsTaken = 0;
  double salesTarget = 0;
  int unansweredCalls = 0;
  String? verificationId;
  List<Map<String, dynamic>> tcOffList = [];
  ConfirmationResult? webConfirmationResult;
  double latestFinalSale = 0;
  int unseenCount = 0;
  List<Map<String, dynamic>> unansweredRecords = [];
  String unansweredTillDate = "";
  String _latestDate = "";
  List<Map<String, dynamic>> notifications = [];
  int selectedIndex = 0;
  List leaderboard = [];
  bool isLoading = false;
  DateTime? lastUpdated;
  double salePercentage = 0;
  List<Map<String, dynamic>> saleRecords = [];
  bool saleLoading = false;
  List<Map<String, dynamic>> yearlyHistory = [];
  double globalQslAverage = 0;
  double globalSpotAverage = 0;
  String globalHvcStatus = "N/A";

  // ================= EVALUATION TRACKER =================

  Map<String, int> evaluationCounts = {
    "complaint": 0,
    "info": 0,
    "vocInfo": 0,
    "vocComplaint": 0,
    "postpaid": 0,
    "mnp": 0,
  };



  int get totalEvaluatedCalls =>
      evaluationCounts.values.fold(0, (sum, v) => sum + v);

  List<Map<String, dynamic>> qslCalls = [];
  List<Map<String, dynamic>> hvcCalls = [];

  Map<String, List<Map<String, dynamic>>> categoryCalls = {
    "complaint": [],
    "info": [],
    "vocInfo": [],
    "vocComplaint": [],
    "postpaid": [],
    "mnp": [],
  };
  double pmrScore = 0;

  List<Map<String, dynamic>> globalHvcCalls = [];
  List<int> globalSpotCalls = [];

  double initialTarget = 0.0;
  double alAdjustment = 0.0;
  double sessionAdjustment = 0.0;
  double offCallAdjustment = 0.0;
  double finalTarget = 0.0;

  double targetTillDate = 0.0;
  int workingDaysCount = 0;

  List<String> tcOffDates = [];
  List<String> uDates = [];
  String callsTillDate = "";
  String qcTillDate = "";
  String saleTillDate = "";
  String qslTillDate = "";
  String hvcTillDate = "";
  String tcOffTillDate = "";
  String uTillDate = "";

  File? profileImage;

  TextEditingController searchController = TextEditingController();



  @override
  void initState() {
    super.initState();


    if (kIsWeb) {
      registerRecaptcha(); // this works only on Web
    }


    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadDashboard();
    });
    loadPerformanceHistory();
     loadLeaderboard();
    loadYearlyHistory();
    loadNotifications();



    setState(() {
      lastUpdated = DateTime.now();
    });

    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

    _fadeAnimation =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void showLoading(bool v) {
    setState(() {
      loading = v;
    });
  }

  void buildTable(List<String> headers, List<Map<String, dynamic>> data) {
    setState(() {
      tableHeaders = headers;
      tableData = data;
    });
  }

  List<Map<String, dynamic>> get filteredTable {
    if (searchController.text.isEmpty) return tableData;

    return tableData.where((row) {
      return row.values
          .join(" ")
          .toLowerCase()
          .contains(searchController.text.toLowerCase());
    }).toList();
  }

  Future pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        profileImage = File(image.path);
      });
    }
  }

  Widget buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            zongGreen,
            zongDarkGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),

        boxShadow: [
          BoxShadow(
            color: zongGreen.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔥 LOGO + TITLE ROW
          Row(
            children: [
              Image.asset(
                "assets/zong.jpeg",
                height: 40,
              ),

              const SizedBox(width: 12),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "Zong 5G",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "Aisa Hai Future",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          /// 👤 USER INFO
          Text(
            "Welcome,",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            widget.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            "Employee ID: ${widget.empId}",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
  Widget buildKpiCard(
      String title,
      String value,
      IconData icon,
      Color color, {
        String? subtitle,
        VoidCallback? onTap,
      }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 130,
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white,
                Colors.green.shade50,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: zongGreen.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 5),
              )
            ],
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withOpacity(0.1),
                child: Icon(icon, color: color, size: 26),
              ),

              const SizedBox(height: 10),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),

              // ✅ Subtitle (Till Date / Count)
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],

              const SizedBox(height: 6),

              if (onTap != null)
                Icon(
                  Icons.arrow_forward_ios,
                  size: 12,
                  color: Colors.grey.shade400,
                ),
            ],
          ),
        ),
      ),
    );
  }
  Widget buildKpiSection() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [

        // CALLS
        buildKpiCard(
          "Calls",
          "$totalCallsTaken",
          Icons.call,
          Colors.blue,
          subtitle: "Till $callsTillDate",
        ),

        // QC %
        buildKpiCard(
          "QC %",
          qcPercent.isNaN ? "0%" : "${qcPercent.toStringAsFixed(1)}%",
          Icons.bar_chart,
          Colors.green,
          subtitle: "Till $qcTillDate",
          onTap: () {
            showQCDetailsDialog(
              totalCallsTaken: totalCallsTaken,
              initialTarget: initialTarget,
              alAdjustment: alAdjustment,
              sessionAdjustment: sessionAdjustment,
              offCallAdjustment: offCallAdjustment,
              finalTarget: finalTarget,
            );
          },
        ),

        // QSL
        buildKpiCard(
          "QSL",
          "${globalQslAverage.toStringAsFixed(1)}%",
          Icons.star,
          Colors.orange,
          subtitle: "${qslCalls.length} calls • Till $qslTillDate",
          onTap: () {
            showDetailsDialog(context, "QSL Details", qslCalls);
          },
        ),

        // HVC
        buildKpiCard(
          "HVC",
          globalHvcStatus,
          Icons.verified,
          Colors.teal,
          subtitle: "${globalHvcCalls.length} calls • Till $hvcTillDate",
          onTap: () {
            showHvcDetailsDialog(globalHvcCalls);
          },
        ),

        // SALE
        buildKpiCard(
          "Sale",
          "${salePercentage.toStringAsFixed(2)}%",
          Icons.shopping_cart,
          Colors.purple,
          subtitle: "Rs ${latestFinalSale.toStringAsFixed(0)} • Till $saleTillDate",
          onTap: () {
            showSaleDetailsDialog();
          },
        ),

        // TC OFF (✅ FIXED BUG HERE)
        buildKpiCard(
          "TC Off",
          "$tcOffCallsCount",
          Icons.pause_circle_filled,
          Colors.red,
          subtitle: "Till $tcOffTillDate",
          onTap: () {
            showAttendanceDetailsDialog(
                "TC Off Calls Details",
                tcOffList, //
            );
          },
        ),

        buildKpiCard(
          "Unanswered",
          "$unansweredCalls",
          Icons.call_missed,
          Colors.deepOrange,
          subtitle: "Till $unansweredTillDate",
          onTap: () {
            showUnansweredDetailsDialog();
          },
        ),



        // U
        buildKpiCard(
          "U",
          "$uCount",
          Icons.warning,
          Colors.brown,
          subtitle: "Till $uTillDate",
          onTap: () {
            List<Map<String, dynamic>> filtered = tableData.where((row) {
              String attendance = row['Attendance'] ?? "";
              return attendance.toLowerCase() == "u";
            }).toList();

            showAttendanceDetailsDialog("U Attendance Details", filtered);
          },
        ),
      ],
    );
  }
// Use this helper for fixed-size square cards
  Widget buildKpiCardWithFixedSize(
      String title, String value, IconData icon, Color color, double width,
      {VoidCallback? onTap}) {
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 1,
        child: buildKpiCard(title, value, icon, color, onTap: onTap),
      ),
    );
  }
  Widget buildPerformance() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00B140), // Zong Green
            Color(0xFF007A33), // Dark Green
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: zongGreen.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔥 TITLE
          const Text(
            "Monthly Performance",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 16),

          /// 📊 PMR
          buildProgressRow(
            "PMR",
            pmrScore,
            Colors.lightGreenAccent,
          ),

          const SizedBox(height: 14),

          /// 📊 QUALITY
          buildProgressRow(
            "Quality",
            globalQslAverage,
            Colors.cyanAccent,
          ),

          const SizedBox(height: 14),

          /// 📊 QC
          buildProgressRow(
            "QC",
            qcPercent,
            Colors.orangeAccent,
          ),

          const SizedBox(height: 14),

          /// 📊 SALE
          buildProgressRow(
            "Sale",
            salePercentage,
            Colors.pinkAccent,
          ),
        ],
      ),
    );
  }

  Widget buildPerformanceChart(List<Map<String, dynamic>> history) {
    if (history.isEmpty) {
      return const Center(child: Text("No historical data to display"));
    }

    List<FlSpot> pmrSpots = [];
    List<FlSpot> qualitySpots = [];
    List<FlSpot> qcSpots = [];
    List<FlSpot> saleSpots = [];

    double maxValue = 100;

    for (int i = 0; i < history.length; i++) {
      final row = history[i];

      double pmr = (row['pmr'] ?? 0).toDouble();
      double quality = (row['quality'] ?? 0).toDouble();
      double qc = (row['qc'] ?? 0).toDouble();
      double sale = (row['sale'] ?? 0).toDouble();

      pmrSpots.add(FlSpot(i.toDouble(), pmr));
      qualitySpots.add(FlSpot(i.toDouble(), quality));
      qcSpots.add(FlSpot(i.toDouble(), qc));
      saleSpots.add(FlSpot(i.toDouble(), sale));

      // 🔥 Find max value dynamically
      maxValue = [
        maxValue,
        pmr,
        quality,
        qc,
        sale
      ].reduce((a, b) => a > b ? a : b);
    }

    // 🔥 Add top padding so lines don't touch top
    maxValue += 10;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0A2F1F),
            Color(0xFF0F5132),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔥 HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                "Performance Trend",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Icon(Icons.show_chart, color: Colors.white70),
            ],
          ),

          const SizedBox(height: 20),

          /// 📊 CHART
          SizedBox(
            height: 260,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxValue,

                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.white.withOpacity(0.1),
                      strokeWidth: 1,
                    );
                  },
                ),

                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),

                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= history.length) {
                          return const SizedBox();
                        }

                        return Text(
                          history[index]['date']
                              .toString()
                              .substring(5),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),

                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),

                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),

                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.white24),
                ),

                lineBarsData: [

                  /// 🔵 PMR
                  LineChartBarData(
                    spots: pmrSpots,
                    isCurved: true,
                    color: Colors.lightBlueAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),

                  /// 🟢 QUALITY
                  LineChartBarData(
                    spots: qualitySpots,
                    isCurved: true,
                    color: Colors.greenAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),

                  /// 🟠 QC
                  LineChartBarData(
                    spots: qcSpots,
                    isCurved: true,
                    color: Colors.orangeAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),

                  /// 🟣 SALE
                  LineChartBarData(
                    spots: saleSpots,
                    isCurved: true,
                    color: Colors.purpleAccent,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          /// 📌 LEGEND
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _legend("PMR", Colors.lightBlueAccent),
              _legend("Quality", Colors.greenAccent),
              _legend("QC", Colors.orangeAccent),
              _legend("Sale", Colors.purpleAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        )
      ],
    );
  }


  Widget buildYearlyChart(List<Map<String, dynamic>> history) {

    if (history.isEmpty) {
      return const Center(child: Text("No yearly data"));
    }

    List<FlSpot> spots = [];

    for (int i = 0; i < history.length; i++) {
      final row = history[i];
      spots.add(
          FlSpot(i.toDouble(), (row['pmr'] ?? 0).toDouble())
      );
    }

    return SizedBox(
      height: 250,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true),

          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {

                  int index = value.toInt();

                  if (index >= history.length) return Container();

                  return Text(history[index]['month']);
                },
              ),
            ),
          ),

          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Colors.blue,
              barWidth: 3,
            )
          ],
        ),
      ),
    );
  }

  Widget buildDashboardButton(
      String title, IconData icon, Color color, VoidCallback onTap) {

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(vertical: 22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.9), color],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 8),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold))
            ],
          ),
        ),
      ),
    );
  }

  Widget buildDataTable() {
    if (tableHeaders.isEmpty) return const SizedBox();

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: "Search table...",
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (v) => setState(() {}),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(Colors.blue.shade50),
              headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.black87),
              columns: tableHeaders
                  .map((h) => DataColumn(label: Text(h)))
                  .toList(),
              rows: filteredTable.asMap().entries.map((entry) {
                int index = entry.key;
                Map<String, dynamic> row = entry.value;

                return DataRow(
                  color: MaterialStateProperty.all(
                      index % 2 == 0 ? Colors.grey.shade50 : Colors.white),
                  cells: tableHeaders.map((h) {
                    String value = row[h]?.toString() ?? "NA";
                    Color textColor = Colors.black;

                    if (value.toLowerCase() == "present") textColor = Colors.green;
                    if (value.toLowerCase() == "absent") textColor = Colors.red;
                    if (value.toLowerCase() == "al") textColor = Colors.orange;
                    if (value.contains("%")) textColor = Colors.blue;

                    return DataCell(
                      Text(value,
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: textColor)),
                    );
                  }).toList(),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
  Future fetchAttendance() async {
    showLoading(true);

    try {
      final data = await SupabaseHelper.fetchAttendance(widget.empId);

      List<Map<String, dynamic>> table = [];

      tcOffCallsCount = 0;
      uCount = 0;
      tcOffDates.clear();
      uDates.clear();
      tcOffList.clear(); // ✅ ADD THIS LINE

      if (data.isEmpty) {
        showLoading(false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("No Attendance Data Found"),
            backgroundColor: Colors.orange.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );

        return;
      }
      int alCount = 0;
      for (var row in data) {
        String attendance = row['attendance']?.toString() ?? "";
        String remarks = row['remarks']?.toString() ?? "";
        String shift = row['shift']?.toString() ?? "";



        if (shift.toLowerCase() == "al") {
          alCount++;
        }

        /// 🔥 TC OFF DETECTION
        if (remarks.toLowerCase().contains("tc off")) {
          tcOffCallsCount++;
          tcOffList.add({
            "Date": row['date'],
            "Attendance": attendance,
            "Remarks": remarks,
          });
        }

        /// 🔥 U COUNT
        if (attendance.toLowerCase() == "u") {
          uCount++;
          uDates.add(row['date']);
        }

        table.add({
          "Date": row['date'] ?? "",
          "ID": widget.empId,
          "Name": widget.name,
          "Shift": shift, // ✅ ADD THIS
          "Attendance": attendance,
          "Remarks": remarks,
        });

        buildTable(
          ["Date", "ID", "Name", "Shift", "Attendance", "Remarks"],
          tableData,
        );
      }

      setState(() {
        tableData = table; // ✅ THIS FIXES EVERYTHING
      });

      /// ✅ SUCCESS FEEDBACK (ZONG STYLE)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Attendance Loaded • TC Off: $tcOffCallsCount • U: $uCount",
          ),
          backgroundColor: const Color(0xFF00A651), // Zong green
          behavior: SnackBarBehavior.floating,
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Attendance Error: $e"),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    showLoading(false);
  }
  Future<void> fetchSale() async {
    try {
      setState(() => saleLoading = true);

      /// KPI PERCENT
      final latest = await SupabaseHelper.fetchSale3(widget.empId);
      if (latest.isNotEmpty) {
        String raw = latest[0]['percentage']?.toString() ?? "0";
        raw = raw.replaceAll('%', '').trim();
        salePercentage = double.tryParse(raw) ?? 0.0;
      } else {
        salePercentage = 0.0;
      }

      /// FETCH DATA
      String url =
          "${SupabaseHelper.supabaseUrl}/rest/v1/Sale3?empid=eq.${widget.empId.trim()}&select=final_sale,date&order=date.asc";

      final allData = await SupabaseHelper.executeArrayRequest(url);

      /// EMPTY CHECK
      if (allData.isEmpty) {
        saleRecords = [];
        setState(() {});
        return;
      }

      /// LATEST DATE
      DateTime latestDate = DateTime(2000);
      for (var row in allData) {
        String d = row['date']?.toString() ?? "";
        DateTime parsed = DateTime.tryParse(d) ?? DateTime(2000);
        if (parsed.isAfter(latestDate)) latestDate = parsed;
      }
      saleTillDate = latestDate.toIso8601String().split("T")[0];

      /// SORT ASCENDING (IMPORTANT)
      allData.sort((a, b) {
        String daStr = a['date']?.toString() ?? "";
        String dbStr = b['date']?.toString() ?? "";

        DateTime da = DateTime.tryParse(daStr) ?? DateTime(2000);
        DateTime db = DateTime.tryParse(dbStr) ?? DateTime(2000);

        return da.compareTo(db);
      });

      /// BUILD RECORDS
      saleRecords = [];
      double? previousSale;

      for (var row in allData) {
        /// ✅ SAFE SALE PARSING (handles int/double/string)
        double currentSale = 0.0;

        var raw = row['final_sale'];



        if (raw != null) {
          String cleaned = raw.toString()
              .replaceAll('%', '')
              .replaceAll(',', '')
              .trim();

          currentSale = double.tryParse(cleaned) ?? 0.0;
        }

        /// DIFFERENCE
        double difference = previousSale != null
            ? currentSale - previousSale!
            : 0.0;

        saleRecords.add({
          "Final Sale": currentSale,
          "Date": row['date']?.toString() ?? "",
          "Difference": difference,
        });


        previousSale = currentSale;
      }

      // 👇 ADD THIS HERE
      if (saleRecords.isNotEmpty) {
        final latest = saleRecords.last;

        latestFinalSale = double.tryParse(
            latest['Final Sale'].toString().replaceAll(",", "")
        ) ?? 0;

        // 👇 ADD THIS HERE (VERY IMPORTANT)
        if (salePercentage > 0) {
          salesTarget = latestFinalSale / (salePercentage / 100);
        } else {
          salesTarget = 0;
        }
      }

      setState(() {});
    } catch (e, st) {
      print("ERROR fetchSale: $e");
      print(st);
    } finally {
      setState(() => saleLoading = false);
    }
  }

  void showSaleDetailsDialog() {


    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            width: double.maxFinite,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  "Sale Records",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: const [
                      Expanded(child: Text("Date", style: TextStyle(fontWeight: FontWeight.bold))),
                      Expanded(child: Text("Final Sale", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))),
                      Expanded(child: Text("Difference", textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: saleRecords.isEmpty
                      ? Center(child: Text("No Sale Data Found", style: TextStyle(color: Colors.grey.shade600)))
                      : ListView.builder(
                    itemCount: saleRecords.length,
                    itemBuilder: (context, index) {
                      final record = saleRecords[saleRecords.length - 1 - index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                          child: Row(
                            children: [
                              Expanded(child: Text("${record['Date']}", style: const TextStyle(fontWeight: FontWeight.bold))),
                              Expanded(child: Text("${NumberFormat('#,###').format(record['Final Sale'])}", textAlign: TextAlign.center)), // ✅ now shows
                              Expanded(
                                child: Text(
                                  "${record['Difference'] >= 0 ? '+' : ''}${record['Difference'].toStringAsFixed(2)}",
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    color: record['Difference'] >= 0 ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    child: const Text("Close", style: TextStyle(fontSize: 16)),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future fetchPMR() async {
    String empId = widget.empId;

    if (empId.isEmpty) return;

    showLoading(true);

    try {
      final data = await SupabaseHelper.fetchPMR(empId);

      /// ❌ NO DATA
      if (data.isEmpty) {
        showLoading(false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("No PMR Data Found"),
            backgroundColor: Colors.orange.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );

        tcOffTillDate = qcTillDate;
        uTillDate = qcTillDate;

        return;
      }

      /// 🔥 FIND LATEST DATE
      DateTime latestDate = DateTime(2000);

      for (var row in data) {
        String d = row['date']?.toString() ?? "";
        DateTime parsed = DateTime.tryParse(d) ?? DateTime(2000);

        if (parsed.isAfter(latestDate)) {
          latestDate = parsed;
        }
      }

      String formatted = latestDate.toIso8601String().split("T")[0];

      callsTillDate = formatted;
      qcTillDate = formatted;
      saleTillDate = formatted;

      /// 🔥 BUILD TABLE (NO CHANGE IN LOGIC)
      buildTable(
        [
          "Date",
          "ID",
          "Name",
          "Not Answered",
          "Final QC",
          "Session Adj",
          "Availability",
          "Breaks",
          "ACW"
        ],
        data.map((row) {
          return {
            "Date": row['date'],
            "ID": row['empid'],
            "Name": row['name'],
            "Not Answered": row['not_answered'],
            "Final QC": row['final_qc'],
            "Session Adj": row['session_adjust'],
            "Availability": row['availability'],
            "Breaks": row['breaks'],
            "ACW": row['acw'],
          };
        }).toList(),
      );

      /// ✅ SUCCESS FEEDBACK (PRO LOOK)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("PMR Loaded • Updated till $formatted"),
          backgroundColor: const Color(0xFF00A651), // Zong green
          behavior: SnackBarBehavior.floating,
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("PMR Error: $e"),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    showLoading(false);
  }


  Future<void> fetchQuality() async {




    DateTime latestQualityDate = DateTime(2000);
    try {

      qslCalls.clear();
      globalHvcCalls.clear();

// Reset evaluation counts
      evaluationCounts.updateAll((key, value) => 0);

      categoryCalls.forEach((key, value) => value.clear());

      print("DEBUG: Starting fetchQuality for empId=${widget.empId}");

      final data = await SupabaseHelper.fetchQualityCalls(widget.empId);
      print("DEBUG: Raw QUALITY DATA fetched (${data.length} records)");

      if (data.isEmpty) {
        print("DEBUG: No quality data found");
        return;
      }

      // ---------------------------
      // QSL Variables
      // ---------------------------
      double qslTotal = 0;
      int qslCount = 0;
      const String planBase = "26O_310 Appraisal 111824";
      const String planZeroOnly = "27A Staff Related 040221";

      // ---------------------------
      // Spot Check Variables
      // ---------------------------
      List<int> spotScores = [];

      // ---------------------------
      // HVC Variables
      // ---------------------------
      int hvcObtained = 0;
      int hvcTotal = 0;
      List<Map<String, dynamic>> hvcCalls = [];
      List<String> restrictedWords = ["voc", "discard", "mnp", "8724", "satisf", "fcu"];

      // ---------------------------
      // Iterate over all calls
      // ---------------------------
      for (var row in data.cast<Map<String, dynamic>>()) {
        print("DEBUG: Processing call | Row keys: ${row.keys}");
        String plan = row["Plan name"]?.toString() ?? "";
        int score = int.tryParse(row["Score"]?.toString() ?? "0") ?? 0;
        String status = row["Status"]?.toString() ?? "";
        String comment = (row["Appraisal comment"]?.toString() ?? "").toLowerCase();


        // ✅ ONLY INCLUDE MAIN PLAN FOR EVALUATION


        // ❌ EXCLUDE FROM EVALUATION
        if (status.toLowerCase() == "discarded") {
          continue;
        }



        String dateStr = row["Appraisal date"]?.toString() ?? "";
        DateTime parsedDate = DateTime.tryParse(dateStr) ?? DateTime(2000);

        if (parsedDate.isAfter(latestQualityDate)) {
          latestQualityDate = parsedDate;
        }

        print("DEBUG: Plan: $plan, Score: $score, Status: $status, Comment: $comment");


        // ---------------------------
        // FCU Check - Skip calls if comment contains any combination of "FCU"
        // ---------------------------
        if (comment.contains("fcu")) {
          print("DEBUG: Skipping call due to FCU in comment: $comment");
          continue;  // Skip to next iteration
        }

// ❗ DISCARD FILTER
        if (comment.contains("discard")) {
          continue;
        }

        // ❌ FCU
        if (comment.contains("fcu")) continue;

// ❌ DISCARD WORD
        if (comment.contains("discard")) continue;

// ✅ NEW FILTERS (PASTE HERE)
        if (status.toLowerCase() == "discarded") continue;

        /// ✅ STRICT FILTER FOR EVALUATION
        if (plan == planBase &&
            !comment.contains("fcu") &&
            !comment.contains("discard")) {
// ================= EVALUATION CLASSIFICATION =================
        String serviceType =
        (row["Service request type"]?.toString() ?? "").toLowerCase();
        String cm = comment.toLowerCase();

        bool isAssigned = false;

// 📦 Make call object (this goes to dialog)
        Map<String, dynamic> callData = {
          "id": row["Call ID"] ?? "N/A",
          "date": row["Appraisal date"] ?? "N/A",
          "duration": row["Call duration"] ?? "N/A",
          "qc": "${row["Score"] ?? "0"}%",
          "comment": row["Appraisal comment"] ?? "",
          "serviceType": row["Service request type"] ?? "",
        };

// 1. MNP
        if (!isAssigned && (cm.contains("mnp") || cm.contains("8724"))) {
          if (evaluationCounts["mnp"]! < 1) {
            evaluationCounts["mnp"] = evaluationCounts["mnp"]! + 1;
            categoryCalls["mnp"]!.add(callData);
            isAssigned = true;
          }
        }

// 2. Postpaid
        else if (!isAssigned && (cm.contains("ppg") || cm.contains("postpaid"))) {
          if (evaluationCounts["postpaid"]! < 1) {
            evaluationCounts["postpaid"] =
                evaluationCounts["postpaid"]! + 1;
            categoryCalls["postpaid"]!.add(callData);
            isAssigned = true;
          }
        }

// 3. VOC Complaint
        else if (!isAssigned &&
            cm.contains("voc") &&
            (serviceType.contains("complaint") ||
                serviceType.contains("request") ||
                serviceType.contains("tt"))) {

          if (evaluationCounts["vocComplaint"]! < 2) {
            evaluationCounts["vocComplaint"] =
                evaluationCounts["vocComplaint"]! + 1;
            categoryCalls["vocComplaint"]!.add(callData);
            isAssigned = true;
          }
        }

// 4. VOC Info
        else if (!isAssigned &&
            cm.contains("voc") &&
            (serviceType.contains("activa") ||
                serviceType.contains("info"))) {

          if (evaluationCounts["vocInfo"]! < 2) {
            evaluationCounts["vocInfo"] =
                evaluationCounts["vocInfo"]! + 1;
            categoryCalls["vocInfo"]!.add(callData);
            isAssigned = true;
          }
        }

// 5. Complaint
        else if (!isAssigned &&
            !cm.contains("voc") &&
            (serviceType.contains("complaint") ||
                serviceType.contains("request") ||
                serviceType.contains("refresh") ||
                serviceType.contains("tt"))) {

          if (evaluationCounts["complaint"]! < 3) {
            evaluationCounts["complaint"] =
                evaluationCounts["complaint"]! + 1;
            categoryCalls["complaint"]!.add(callData);
            isAssigned = true;
          }
        }

// 6. Info
        else if (!isAssigned && !cm.contains("voc")) {
          if (evaluationCounts["info"]! < 3) {
            evaluationCounts["info"] =
                evaluationCounts["info"]! + 1;
            categoryCalls["info"]!.add(callData);
            isAssigned = true;
          }
        }}
        // ---------------------------
        // QSL Calculation
        // ---------------------------
        if (plan == planBase) {
          qslTotal += score;
          qslCount++;
          qslCalls.add(row);
        } else if (plan == planZeroOnly && score == 0) {
          qslTotal += score;
          qslCount++;
          qslCalls.add(row);
        }

        // ---------------------------
        // Spot Check
        // ---------------------------
        if (plan == "36_310 Spot check Sheet") {
          spotScores.add(score);
        }

        // ---------------------------
        // HVC Calculation
        // ---------------------------
        if (plan != planBase) continue;
        if (status.toLowerCase() == "discarded") continue;
        bool restricted = restrictedWords.any((w) => comment.contains(w));
        if (restricted) continue;

        int c = extractNumber(row["Appraisal item40"] ?? "");
        int p = extractNumber(row["Appraisal item41"] ?? "");
        int pa = extractNumber(row["Appraisal item42"] ?? "");
        int a = extractNumber(row["Appraisal item46"] ?? "");

        hvcObtained += (c + p + pa + a);
        hvcTotal += 4;

        hvcCalls.add({
          "Appraiser": row["Appraiser"],
          "Appraisee": row["Appraisee"],
          "Appraisal date": row["Appraisal date"],
          "Appraisal comment": row["Appraisal comment"],
          "Courtesy": c,
          "Personalization": p,
          "Positive Attitude": pa,
          "Acknowledgement": a
        });

        print("DEBUG: HVC Call added | c:$c, p:$p, pa:$pa, a:$a");
      }

      // ---------------------------
      // QSL Average
      // ---------------------------
      double qslAverage = qslCount > 0 ? qslTotal / qslCount : 0;
      print("DEBUG: QSL Total=$qslTotal, Count=$qslCount, Average=$qslAverage");

      // ---------------------------
      // Spot Check Average
      // ---------------------------
      double spotAverage = spotScores.isNotEmpty
          ? spotScores.reduce((a, b) => a + b) / spotScores.length
          : 0;
      print("DEBUG: Spot Check Count=${spotScores.length}, Average=$spotAverage");

      // ---------------------------
      // HVC Status
      // ---------------------------
      double hvcPercent = hvcTotal > 0 ? (hvcObtained * 100.0) / hvcTotal : 0;
      String hvcStatus = "N/A";

      if (hvcPercent >= 95) {
        hvcStatus = "A+";
      } else if (hvcPercent >= 92) {
        hvcStatus = "A";
      } else if (hvcTotal > 0) {
        hvcStatus = "B";
      }

      print(
          "DEBUG: HVC Obtained=$hvcObtained, Total=$hvcTotal, Percent=$hvcPercent, Status=$hvcStatus");


      if (data.isNotEmpty) {
        qslTillDate = data.last['Appraisal date']?.toString() ?? "";
        hvcTillDate = qslTillDate;
      }

      print("CATEGORY CALLS DEBUG:");
      categoryCalls.forEach((key, value) {
        print("$key -> ${value.length}");
      });

      // ---------------------------
      // Update global variables / UI
      // ---------------------------
      setState(() {
        globalQslAverage = qslAverage;
        globalSpotAverage = spotAverage;
        globalHvcStatus = hvcStatus;
        globalHvcCalls = hvcCalls;
        globalSpotCalls = spotScores;
        qslTillDate = latestQualityDate.toIso8601String().split("T")[0];
        hvcTillDate = qslTillDate;
        calculatePMR();
        this.hvcPercent = hvcPercent;
      });
    } catch (e, st) {
      print("ERROR: fetchQuality failed -> $e");
      print(st);
    }
  }

  /// Helper to extract number from string (same as Java extractNumber)
  int extractNumber(String str) {
    try {
      final regex = RegExp(r'(\d+)$');
      final match = regex.firstMatch(str.trim());
      if (match != null) return int.parse(match.group(1)!);
    } catch (e) {
      print("ERROR: extractNumber failed for '$str' -> $e");
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {

    return WillPopScope(
        onWillPop: () async {
          bool? exit = await showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text("Exit App"),
                content: const Text("Do you want to close the app?"),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text("No"),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text("Yes"),
                  ),
                ],
              );
            },
          );

          return exit ?? false;
        },
      child: Scaffold(

        appBar: AppBar(
          backgroundColor: zongGreen,
          elevation: 0,
          title: Row(
            children: [
              Image.asset(
                "assets/zong.jpeg", // ✅ YOUR LOGO
                height: 32,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text("Zong 5G",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text("Aisa Hai Future",
                      style: TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
          actions: [

            /// 🔔 NOTIFICATION ICON (NEW)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                alignment: Alignment.center,
                children: [

                  IconButton(
                    icon: Icon(
                      Icons.notifications,
                      size: 26,
                      color: Colors.white, // force color (important for web)
                    ),
                    onPressed: showNotificationsSheet, // ✅ you will define this
                  ),

                  /// 🔴 BADGE
                  if (unseenCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.redAccent.withOpacity(0.6),
                              blurRadius: 6,
                            )
                          ],
                        ),
                        child: Text(
                          unseenCount > 9 ? "9+" : "$unseenCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            /// 🚪 LOGOUT (UNCHANGED)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text("Logout"),
                      content: const Text("Do you want to logout?"),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Cancel"),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);

                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                                  (route) => false,
                            );
                          },
                          child: const Text("Logout"),
                        )
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),


        floatingActionButton: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // 🔵 CHAT BUTTON
            FloatingActionButton(
              heroTag: "chatButton",
              backgroundColor: Colors.blue,
              child: const Icon(Icons.chat),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatListScreen(
                      currentUserId: widget.empId,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            // 🟢 ADD SALE BUTTON
            FloatingActionButton(
              heroTag: "saleButton",
              backgroundColor: const Color(0xFF00A651), // Zong Green
              elevation: 8,
              child: const Icon(Icons.add, size: 28),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) {

                    TextEditingController saleController = TextEditingController();
                    TextEditingController nocController = TextEditingController();

                    DateTime today = DateTime.now();
                    DateTime yesterday = today.subtract(const Duration(days: 1));
                    DateTime selectedDate = today;

                    String formatDate(DateTime date) {
                      return "${date.day.toString().padLeft(2,'0')}-${date.month.toString().padLeft(2,'0')}-${date.year}";
                    }

                    return StatefulBuilder(
                      builder: (context, setState) {

                        return Dialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          backgroundColor: const Color(0xFF0B2E13), // Dark green bg
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF0B2E13),
                                  Color(0xFF014421),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),

                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [

                                /// Title
                                const Text(
                                  "Add Daily Sale",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                /// Date Selector
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [

                                    _dateChip(
                                      label: "Today",
                                      date: today,
                                      selectedDate: selectedDate,
                                      onTap: () => setState(() => selectedDate = today),
                                      formatDate: formatDate,
                                    ),

                                    _dateChip(
                                      label: "Yesterday",
                                      date: yesterday,
                                      selectedDate: selectedDate,
                                      onTap: () => setState(() => selectedDate = yesterday),
                                      formatDate: formatDate,
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 20),

                                /// NOC Field
                                _inputField(
                                  controller: nocController,
                                  label: "Number of Calls",
                                  icon: Icons.call,
                                ),

                                const SizedBox(height: 16),

                                /// Sale Field
                                _inputField(
                                  controller: saleController,
                                  label: "Sale Amount",
                                  icon: Icons.attach_money,
                                ),

                                const SizedBox(height: 24),

                                /// Buttons
                                Row(
                                  children: [

                                    /// Cancel
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white70,
                                          side: const BorderSide(color: Colors.white24),
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text("Cancel"),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    /// Submit
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          backgroundColor: const Color(0xFF00A651),
                                          elevation: 6,
                                        ),
                                        onPressed: () async {

                                          double sale =
                                              double.tryParse(saleController.text) ?? 0;

                                          int noc =
                                              int.tryParse(nocController.text) ?? 0;

                                          bool success =
                                          await SupabaseHelper.addDailySale(
                                            widget.empId,
                                            widget.name,
                                            sale,
                                            noc,
                                            selectedDate.toIso8601String(),
                                          );

                                          Navigator.pop(context);

                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              backgroundColor: success
                                                  ? Colors.green
                                                  : Colors.red,
                                              content: Text(
                                                success
                                                    ? "Sale added successfully"
                                                    : "Failed to add sale",
                                              ),
                                            ),
                                          );
                                        },
                                        child: const Text(
                                          "Submit",
                                          style: TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: selectedIndex,
          type: BottomNavigationBarType.fixed, // ✅ THIS LINE FIXES EVERYTHING

          selectedItemColor: const Color(0xFF00A651),
          unselectedItemColor: Colors.grey.shade700,

          selectedIconTheme: const IconThemeData(size: 28),
          unselectedIconTheme: const IconThemeData(size: 26),

          onTap: (index) {
            setState(() {
              selectedIndex = index;
            });
          },

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: "Dashboard",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: "Performance",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.leaderboard),
              label: "Standings",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: "Profile",
            ),
          ],
        ),

        body: selectedIndex == 0
            ? Column(
          children: [

            /// ✅ 🔥 ADD TICKER HERE (TOP FIXED)
            const DisclaimerTicker(),

            /// ✅ REST OF SCREEN
            Expanded(
              child: Stack(
                children: [

                  // Background gradient
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFE8F5E9),
                          Color(0xFFF8FAFF),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),

                  // Dashboard content
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: RefreshIndicator(
                      onRefresh: refreshDashboard,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            buildHeaderCard(),
                            const SizedBox(height: 16),

                            if (lastUpdated != null)
                              Text(
                                "Last updated: ${lastUpdated!.day}-${lastUpdated!.month}-${lastUpdated!.year} ${lastUpdated!.hour}:${lastUpdated!.minute}",
                                style: const TextStyle(color: Colors.grey),
                              ),

                            buildLeaderboard(leaderboard, _latestDate),

                            const SizedBox(height: 16),

                            buildKpiSection(),

                            const SizedBox(height: 16),

                            buildPerformance(),
                            buildEvaluationCard(),
                            buildPerformanceChart(performanceHistory),

                            Row(
                              children: [
                                buildDashboardButton(
                                  "Attendance",
                                  Icons.calendar_today,
                                  Colors.blue,
                                  fetchAttendance,
                                ),
                                buildDashboardButton(
                                  "PMR",
                                  Icons.call,
                                  Colors.orange,
                                  fetchPMR,
                                ),
                              ],
                            ),

                            buildDataTable(),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Loading overlay
                  if (loading)
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 5),
                      ),
                    ),

                ],
              ),
            ),
          ],
        )
            : selectedIndex == 1
            ? buildPerformancePage()
            : selectedIndex == 2
            ? StandingScreen(empId: widget.empId) // ✅ New Standings screen
            : buildProfilePage(),
        ),
    );
  }
  void showAttendanceDetailsDialog(
      String title, List<Map<String, dynamic>> filteredData) {

    showDialog(
      context: context,
      builder: (BuildContext context) {

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),

          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0A2F1F), // Zong dark green
                  Color(0xFF0F5132),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),

            child: Column(
              children: [

                /// 🔥 HEADER
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [

                      /// ICON
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.calendar_month,
                          color: Colors.greenAccent,
                        ),
                      ),

                      const SizedBox(width: 12),

                      /// TITLE
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),

                      /// CLOSE BUTTON
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                ),

                /// 📊 CONTENT
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),

                    child: filteredData.isEmpty
                        ? const Center(
                      child: Text(
                        "No attendance data found",
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(16),

                      child: Container(
                        color: Colors.white,

                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,

                            child: DataTable(

                              columnSpacing: 24,
                              headingRowHeight: 50,
                              dataRowHeight: 48,

                              headingRowColor:
                              MaterialStateProperty.all(
                                  const Color(0xFF00A651)), // Zong green

                              headingTextStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),

                              columns: const [
                                DataColumn(label: Text("Date")),
                                DataColumn(label: Text("Attendance")),
                                DataColumn(label: Text("Remarks")),
                              ],

                              rows: filteredData.map((row) {

                                Color badgeColor;

                                String attendance =
                                    row['Attendance']?.toString().toLowerCase() ?? "";

                                if (attendance == "p") {
                                  badgeColor = Colors.green;
                                } else if (attendance == "u") {
                                  badgeColor = Colors.orange;
                                } else {
                                  badgeColor = Colors.grey;
                                }

                                return DataRow(
                                  cells: [

                                    /// DATE
                                    DataCell(
                                      Text(
                                        row['Date'] ?? "",
                                        style: const TextStyle(fontWeight: FontWeight.w500),
                                      ),
                                    ),

                                    /// ATTENDANCE BADGE
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: badgeColor.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          row['Attendance'] ?? "",
                                          style: TextStyle(
                                            color: badgeColor,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),

                                    /// REMARKS
                                    DataCell(
                                      Text(
                                        row['Remarks'] ?? "",
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                /// 🔘 FOOTER BUTTON
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),

                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A651),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),

                    child: const Text(
                      "Close",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }
  Future<double> fetchInitialTarget() async {
    try {
      final response = await SupabaseHelper.fetchAdminTarget();
      if (response != 0) {
        return response;
      } else {
        return 0;
      }
    } catch (e) {
      return 0;  // Error handling in case the fetch fails
    }
  }

  Future<double> calculateALAdjustment(List<Map<String, dynamic>> attendanceData, double monthlyTarget) async {

    int alCount = 0;

    double perDayTarget = monthlyTarget / 25;

    for (var row in attendanceData) {

      // Get shift safely
      String shift = row['shift']?.toString().trim().toLowerCase() ?? "";

      // Check AL (handles AL / al / Al / aL)
      if (shift == "al") {
        alCount++;
      }
    }

    double alAdjustment = alCount * perDayTarget;

    print("AL Count: $alCount");
    print("Per Day Target: $perDayTarget");
    print("AL Adjustment: $alAdjustment");

    return alAdjustment;
  }

  Future<double> calculateSessionAdjustment(List<Map<String, dynamic>> pmrData, double totalTarget) async {
    double sessionAdjustmentMinutes = 0;

    for (var row in pmrData) {
      print("PMR Row: $row");
      print("final_qc value: ${row['final_qc']}");
      sessionAdjustmentMinutes +=
          double.tryParse(row['session_adjust']?.toString() ?? "0") ?? 0;
    }

    // Session Adjustment Calculation
    double sessionAdjustment = (totalTarget / 12000) * sessionAdjustmentMinutes;
    return sessionAdjustment;
  }

  Future<double> calculateOffCallAdjustment(List<Map<String, dynamic>> pmrData, double totalTarget) async {
    double offCallAdjustmentMinutes = 0;

    for (var row in pmrData) {
      offCallAdjustmentMinutes +=
          double.tryParse(row['offcall_adj']?.toString() ?? "0") ?? 0;
    }

    // Off Call Adjustment Calculation
    double offCallAdjustment = (totalTarget / 12000) * offCallAdjustmentMinutes;
    return offCallAdjustment;
  }

  Future<double> calculateFinalTarget({
    required double initialTarget,
    required double alAdjustment,
    required double sessionAdjustment,
    required double offCallAdjustment,
  }) async {
    // Subtract all adjustments from the initial target
    double finalTarget = initialTarget - alAdjustment - sessionAdjustment - offCallAdjustment;
    return finalTarget;
  }

  Future<void> fetchAndCalculateKPI() async {



    showLoading(true);
    print("KPI FUNCTION STARTED");
    // 1️⃣ Fetch data
    attendanceDataRaw =
    List<Map<String, dynamic>>.from(
      await SupabaseHelper.fetchAttendance(widget.empId),
    );

    pmrDataRaw =
    List<Map<String, dynamic>>.from(
      await SupabaseHelper.fetchPMR(widget.empId),
    );
    print("RAW PMR DATA: $pmrDataRaw");   // Log the raw data from Supabase
    // 2️⃣ Convert to proper type
    final List<Map<String, dynamic>> attendanceData = List<Map<String, dynamic>>.from(attendanceDataRaw);
    final List<Map<String, dynamic>> pmrData = List<Map<String, dynamic>>.from(pmrDataRaw);
    print("FIRST PMR ROW: ${pmrData.isNotEmpty ? pmrData[0] : "PMR DATA EMPTY"}");
    // 3️⃣ Fetch initial target
    initialTarget = await fetchInitialTarget() ?? 0;
    print("Initial Target: $initialTarget");

    // 4️⃣ Calculate adjustments
    alAdjustment = await calculateALAdjustment(attendanceData, initialTarget);
    sessionAdjustment = await calculateSessionAdjustment(pmrData, initialTarget);
    offCallAdjustment = await calculateOffCallAdjustment(pmrData, initialTarget);

    // 5️⃣ Calculate final target
    finalTarget = await calculateFinalTarget(
      initialTarget: initialTarget,
      alAdjustment: alAdjustment,
      sessionAdjustment: sessionAdjustment,
      offCallAdjustment: offCallAdjustment,
    );

    // 5.1️⃣ Count working days (P / U)
    // 5.1️⃣ Count working days (P / U)
    workingDaysCount = 0;
    int tcOffDays = 0;

    for (var row in attendanceData) {

      String shift = row['shift']?.toString().toLowerCase() ?? "";
      String remarks = row['remarks']?.toString().toLowerCase() ?? "";

      // ✅ Skip if shift is "off" or "al"
      if (shift == "off" || shift == "al") continue;

      // ✅ Skip if remarks contain "tc off"
      if (remarks.contains("tc off")) continue;

      // ✅ Otherwise, count this as a working day
      workingDaysCount++;
    }

// Final Working Days
    workingDaysCount = workingDaysCount - tcOffDays;

    if (workingDaysCount < 0) {
      workingDaysCount = 0;
    }

// 5.2️⃣ Calculate per day target
    double perDayTarget = finalTarget / 25;

// 5.3️⃣ Target till date
    targetTillDate = perDayTarget * workingDaysCount;


    print("PMR final_qc values:");
    pmrData.forEach((row) => print(row['final_qc']));
    // 6️⃣ Calculate total calls taken (sum of final_qc)
    pmrData.forEach((row) => print(row['final_qc']));
    print("PMR DATA COUNT: ${pmrData.length}");
    print("FIRST ROW: ${pmrData.isNotEmpty ? pmrData[0] : "EMPTY"}");
    totalCallsTaken = pmrData.fold<int>(
      0,
          (sum, row) {
        final value = row['final_qc']?.toString().trim() ?? "0";
        return sum + (int.tryParse(value) ?? 0);
      },
    );

// ✅ FETCH FROM PMR2 (CORRECT TABLE)
    final pmr2Data = await SupabaseHelper.fetchPMR2(widget.empId);

    unansweredCalls = 0;
    unansweredRecords.clear();

    DateTime latestUnansweredDate = DateTime(2000);

    for (var row in pmr2Data) {

      int value = int.tryParse(row['not_answered']?.toString() ?? "0") ?? 0;

      unansweredCalls += value;

      String date = row['date']?.toString() ?? "";

      DateTime parsed = DateTime.tryParse(date) ?? DateTime(2000);

      if (parsed.isAfter(latestUnansweredDate)) {
        latestUnansweredDate = parsed;
      }

      unansweredRecords.add({
        "Date": date,
        "Not Answered": value,
      });
    }

    unansweredTillDate =
    latestUnansweredDate.toIso8601String().split("T")[0];

    // 8️⃣ Calculate QC %


    qcPercent = (targetTillDate > 0)
        ? (totalCallsTaken / targetTillDate) * 100
        : 0;

    calculatePMR();

    await SupabaseHelper.saveDailyPerformance(
      empId: widget.empId,
      quality: globalQslAverage, // your calculated Quality %
      qc: qcPercent,             // your calculated QC %
      sale: salePercentage,      // your calculated Sale %
      pmr: pmrScore,             // your calculated PMR %
      calls: totalCallsTaken,    // total calls taken
    );

    setState(() {});

    showLoading(false);
  }

  void showQCDetailsDialog({
    required int totalCallsTaken,
    required double initialTarget,
    required double alAdjustment,
    required double sessionAdjustment,
    required double offCallAdjustment,
    required double finalTarget,
  }) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0B3D2E), // Dark Zong green
                  Color(0xFF0F6D4F), // Medium green
                  Color(0xFF1EB980), // Bright Zong 5G green
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.greenAccent.withOpacity(0.3),
                  blurRadius: 25,
                  spreadRadius: 2,
                )
              ],
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                /// 🔥 HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "QC Insights",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),

                const SizedBox(height: 12),

                /// 🔹 KPI BOXES
                _buildQcRow("Total Calls", "$totalCallsTaken"),
                _buildQcRow("Initial Target", initialTarget.toStringAsFixed(2)),

                const Divider(color: Colors.white24),

                _buildQcRow("AL Adjustment", "-${alAdjustment.toStringAsFixed(2)}"),
                _buildQcRow("Session Adjustment", "-${sessionAdjustment.toStringAsFixed(2)}"),
                _buildQcRow("Off-Call Adjustment", "-${offCallAdjustment.toStringAsFixed(2)}"),

                const Divider(color: Colors.white24),

                _buildQcRow(
                  "Final Target",
                  finalTarget.toStringAsFixed(2),
                  highlight: true,
                ),

                const SizedBox(height: 10),

                _buildQcRow("Working Days", "$workingDaysCount"),
                _buildQcRow(
                  "Target Till Date",
                  targetTillDate.toStringAsFixed(2),
                ),

                const SizedBox(height: 20),

                /// 🔘 CLOSE BUTTON
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0F6D4F),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 5,
                    ),
                    child: const Text(
                      "Close",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  void showDetailsDialog(BuildContext context, String title, List<Map<String, dynamic>> calls) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0B3D2E),
                  Color(0xFF0F6D4F),
                  Color(0xFF1EB980),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.greenAccent.withOpacity(0.3),
                  blurRadius: 20,
                )
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// 🔥 HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),

                const Divider(color: Colors.white24),

                /// 📞 CALL LIST
                Expanded(
                  child: calls.isEmpty
                      ? const Center(
                    child: Text(
                      "No data available",
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                      : ListView.builder(
                    itemCount: calls.length,
                    itemBuilder: (context, index) {
                      final call = calls[index];

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            _buildDetailRow("Appraiser", call['Appraiser']),
                            _buildDetailRow("Appraisee", call['Appraisee']),
                            _buildDetailRow("Score", call['Score']),
                            _buildDetailRow("Date", call['Appraisal date']),
                            _buildDetailRow("Comment", call['Appraisal comment']),

                            if (call.containsKey('Service request type'))
                              _buildDetailRow(
                                  "Request Type",
                                  call['Service request type']),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  void showHvcDetailsDialog(List<Map<String, dynamic>> calls) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(18),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0B3D2E),
                  Color(0xFF0F6D4F),
                  Color(0xFF1EB980),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.greenAccent.withOpacity(0.3),
                  blurRadius: 20,
                )
              ],
            ),

            child: Column(
              children: [

                /// 🔥 HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "HVC Call Insights",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),

                const Divider(color: Colors.white24),

                /// 📊 LIST
                Expanded(
                  child: calls.isEmpty
                      ? const Center(
                    child: Text(
                      "No HVC calls available",
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                      : ListView.builder(
                    itemCount: calls.length,
                    itemBuilder: (context, index) {
                      var call = calls[index];

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            _buildDetailRow("Appraiser", call['Appraiser']),
                            _buildDetailRow("Appraisee", call['Appraisee']),
                            _buildDetailRow("Date", call['Appraisal date']),
                            _buildDetailRow("Comment", call['Appraisal comment']),
                            _buildDetailRow("Service", call['Service request type']),

                            const SizedBox(height: 10),

                            /// 🔹 SCORES ROW
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                _scoreChip("Courtesy", call['Courtesy']),
                                _scoreChip("Personalization", call['Personalization']),
                                _scoreChip("Attitude", call['Positive Attitude']),
                                _scoreChip("Acknowledgement", call['Acknowledgement']),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String title, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            "$title: ",
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? "N/A",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreChip(String title, dynamic value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        "$title: ${value ?? '0'}",
        style: const TextStyle(
          color: Colors.greenAccent,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
  Widget _buildQcRow(String title, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? Colors.greenAccent : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: highlight ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }



  void calculatePMR() {
    double quality = globalQslAverage;
    double qc = qcPercent;

    double qualityScore = 0;
    double qcScore = 0;

    // QUALITY SCORING
    if (quality < 83) {
      qualityScore = 0;
    } else if (quality < 87) {
      qualityScore = 50;
    } else if (quality <= 93) {
      qualityScore = quality;
    } else {
      qualityScore = 100;
    }

    // QC SCORING
    if (qc < 80) {
      qcScore = 0;
    } else if (qc < 93) {
      qcScore = qc;
    } else {
      qcScore = 100;
    }

    pmrScore = (qualityScore * 0.5) + (qcScore * 0.5);
  }

  double safeProgress(double value) {
    if (value <= 0) return 0;
    if (value >= 100) return 1;
    return value / 100;
  }



  Future<void> loadPerformanceHistory() async {
    performanceHistory = await SupabaseHelper.fetchPerformanceHistory(widget.empId);
    setState(() {}); // Refresh UI to show chart
  }

  Future<void> loadYearlyHistory() async {

    yearlyHistory = [
      {"month": "Jan", "pmr": 70},
      {"month": "Feb", "pmr": 75},
      {"month": "Mar", "pmr": 80},
      {"month": "Apr", "pmr": 85},
      {"month": "May", "pmr": 78},
      {"month": "Jun", "pmr": 88},
    ];

    setState(() {});

  }

  Widget buildLeaderboard(List data, String latestDate) {
    if (data.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text("No leaderboard data available"),
        ),
      );
    }

    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          children: [
            const Text(
              "🏆 Top Sales Performers",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            if (latestDate.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                "Till: $latestDate",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
            ],
            const SizedBox(height: 8), // smaller spacing

            for (int i = 0; i < data.length; i++)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4), // smaller margin
                padding: const EdgeInsets.all(8), // smaller padding
                decoration: BoxDecoration(
                  color: i == 0
                      ? Colors.amber.shade100
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 600),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: Container(
                        key: ValueKey<int>(i),
                        width: i == 0 ? 36 : 30,
                        height: i == 0 ? 36 : 30,
                        decoration: BoxDecoration(
                          color: i == 0
                              ? Colors.amber
                              : i == 1
                              ? Colors.grey
                              : i == 2
                              ? Colors.orange
                              : Colors.blue,
                          shape: BoxShape.circle,
                          boxShadow: i == 0
                              ? [BoxShadow(color: Colors.amber.withOpacity(0.7), blurRadius: 8, spreadRadius: 2)]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "${i + 1}",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: i == 0 ? 18 : 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${data[i]["name"] ?? "Employee ${data[i]["empid"] ?? "Unknown"}"}",
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Team Leader: ${data[i]["team_leader"] ?? "N/A"}",
                            style: const TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ✅ RIGHT SIDE (Amount + Percentage)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "Rs ${(data[i]["final_sale"] ?? 0).toStringAsFixed(0)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          "(${(data[i]["percentage"] ?? 0).toStringAsFixed(2)}%)",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  void loadLeaderboard() async {
    final result = await SupabaseHelper.fetchLeaderboard();

    List data = result["data"] ?? [];
    String latestDateStr = result["latestDate"] ?? "";

    setState(() {
      leaderboard = data;
      _latestDate = latestDateStr;
    });
  }

  Widget buildDashboardPage() {
    return Stack(
      children: [

        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFE8F5E9),
                Color(0xFFF8FAFF),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                buildHeaderCard(),






                const SizedBox(height: 16),




                /// SUMMARY LEADERBOARD
                buildLeaderboard(leaderboard, _latestDate),

                const SizedBox(height: 16),

                buildKpiSection(),

                const SizedBox(height: 16),

                /// SUMMARY PERFORMANCE
                buildPerformance(),

                const SizedBox(height: 16),

                buildPerformanceChart(performanceHistory),

                Row(
                  children: [
                    buildDashboardButton(
                        "Attendance",
                        Icons.calendar_today,
                        Colors.blue,
                        fetchAttendance),

                    buildDashboardButton(
                        "PMR",
                        Icons.call,
                        Colors.orange,
                        fetchPMR),
                  ],
                ),

                buildDataTable(),

              ],
            ),
          ),
        ),

        if (loading)
          Container(
            color: Colors.black26,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 5),
            ),
          )
      ],
    );
  }

  Widget buildPerformancePage() {
    final String empId;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children:  [

          Text(
            "Yearly Performance Analytics",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          SizedBox(height: 20),

          /// ✅ THIS IS YOUR NEW FULL DASHBOARD
          PerformanceDashboard(empId: widget.empId),

        ],
      ),
    );
  }

  Widget buildProfilePage() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [

          const SizedBox(height: 20),

          // ✅ PROFILE IMAGE UPDATED
          CircleAvatar(
            radius: 60,
            backgroundImage: profileImage != null
                ? FileImage(profileImage!)
                : const AssetImage("assets/zong.jpeg") as ImageProvider,
          ),

          const SizedBox(height: 10),

          ElevatedButton(
            onPressed: pickImage,
            child: const Text("Change Photo"),
          ),

          const SizedBox(height: 30),

          ListTile(
            leading: const Icon(Icons.badge),
            title: const Text("Employee ID"),
            subtitle: Text(widget.empId),
          ),

          ListTile(
            leading: const Icon(Icons.person),
            title: const Text("Name"),
            subtitle: Text(widget.name),
          ),

          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text("Mobile"),
            subtitle: Text(widget.mobile),
          ),

          const SizedBox(height: 20),

          if (kIsWeb)
            Container(
              alignment: Alignment.center,
              child: const SizedBox(
                width: 300,
                height: 100,
                child: HtmlElementView(viewType: 'recaptcha'),
              ),
            ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            icon: const Icon(Icons.lock_reset),
            label: const Text("Change Access Code"),
            onPressed: () async {
              await sendOtp();
            },
          ),

        ],
      ),
    );
  }
  Widget buildEvaluationCard() {

    Widget buildRow(String title, String key, int count, int max) {

      double progress = max > 0 ? count / max : 0;

      return InkWell(
        onTap: () => showCategoryDetails(title, key),
        borderRadius: BorderRadius.circular(14),

        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),

          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// 🔹 TITLE + COUNT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Text(
                    "$count / $max",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              /// 🔹 PROGRESS BAR
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation(
                    progress >= 1
                        ? Colors.lightGreenAccent
                        : Colors.orangeAccent,
                  ),
                ),
              ),

              const SizedBox(height: 6),

              /// 🔹 ICON STATUS (SMALL)
              Row(
                children: List.generate(max, (index) {
                  bool done = index < count;

                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      done ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: done
                          ? Colors.lightGreenAccent
                          : Colors.white30,
                      size: 16,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00B140), // Zong Green
            Color(0xFF007A33), // Dark Green
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: zongGreen.withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔥 HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              /// LEFT SIDE (TITLE + SUBTITLE)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "Evaluations",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 2),

                  Text(
                    "Call Quality Breakdown",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),

              /// RIGHT SIDE (TOTAL)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),

                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),

                child: Text(
                  "$totalEvaluatedCalls / 12",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          /// 🔹 ROWS
          buildRow("Complaint", "complaint", evaluationCounts["complaint"]!, 3),
          buildRow("Info/Request", "info", evaluationCounts["info"]!, 3),
          buildRow("VOC Info", "vocInfo", evaluationCounts["vocInfo"]!, 2),
          buildRow("VOC Complaint", "vocComplaint", evaluationCounts["vocComplaint"]!, 2),
          buildRow("Postpaid", "postpaid", evaluationCounts["postpaid"]!, 1),
          buildRow("MNP", "mnp", evaluationCounts["mnp"]!, 1),
        ],
      ),
    );
  }
  Future<void> startPhoneVerification() async {
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: widget.mobile, // must include +92 etc
      verificationCompleted: (PhoneAuthCredential credential) async {
        await FirebaseAuth.instance.signInWithCredential(credential);
        showChangeAccessCodeDialog();
      },
      verificationFailed: (FirebaseAuthException e) {
        print("Verification failed: ${e.message}");
      },
      codeSent: (String verificationId, int? resendToken) {
        showOtpDialog(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  void showOtpDialog(String verificationId) {
    TextEditingController otpController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Enter OTP"),
        content: TextField(controller: otpController),
        actions: [
          TextButton(
            onPressed: () async {
              PhoneAuthCredential credential =
              PhoneAuthProvider.credential(
                verificationId: verificationId,
                smsCode: otpController.text,
              );

              await FirebaseAuth.instance
                  .signInWithCredential(credential);

              Navigator.pop(context);
              showChangeAccessCodeDialog();
            },
            child: const Text("Verify"),
          )
        ],
      ),
    );
  }

  void showChangeAccessCodeDialog() {
    TextEditingController codeController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("New Access Code"),
        content: TextField(
          controller: codeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(
            hintText: "Enter 6-digit code",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              String code = codeController.text;

              if (code.length != 6 || int.tryParse(code) == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Enter valid 6-digit code"),
                  ),
                );
                return;
              }

              try {
                await SupabaseHelper.updateAccessCode(
                  widget.empId,
                  code,
                );

                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Access Code Updated"),
                  ),
                );

              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Update failed"),
                  ),
                );
              }
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }


  void showUnansweredDetailsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          elevation: 12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Colors.white,
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                /// 🔷 HEADER
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [Color(0xff4facfe), Color(0xff00f2fe)],
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      "Unanswered Calls",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                /// 🔷 SUMMARY
                if (unansweredRecords.isNotEmpty)
                  _buildSummary(),

                const SizedBox(height: 10),

                /// 🔷 CHART
                if (unansweredRecords.isNotEmpty)
                  SizedBox(
                    height: 180,
                    child: _buildChart(),
                  ),

                const SizedBox(height: 10),

                /// 🔷 LIST
                if (unansweredRecords.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      "No Data Available",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ),

                if (unansweredRecords.isNotEmpty)
                  SizedBox(
                    height: 250,
                    child: ListView.separated(
                      itemCount: unansweredRecords.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final row = unansweredRecords[index];

                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.grey.shade50,
                          ),
                          child: Row(
                            children: [

                              /// ICON
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.blue.shade100,
                                ),
                                child: const Icon(
                                  Icons.calendar_today,
                                  size: 18,
                                  color: Colors.blue,
                                ),
                              ),

                              const SizedBox(width: 10),

                              /// DATE
                              Expanded(
                                child: Text(
                                  "${row['Date']}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),

                              /// VALUE
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: Colors.red.shade50,
                                ),
                                child: Text(
                                  "${row['Not Answered']}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 12),

                /// 🔷 FOOTER DATE
                Text(
                  "Till $unansweredTillDate",
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 14),

                /// 🔷 BUTTON
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      backgroundColor: Colors.black87,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "Close",
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  /// 🔷 SUMMARY WIDGET
  Widget _buildSummary() {
    int total = 0;

    for (var row in unansweredRecords) {
      total += int.tryParse(row['Not Answered'].toString()) ?? 0;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.blue.shade50,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Total Unanswered",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            "$total",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  /// 🔷 CHART WIDGET
  Widget _buildChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index >= unansweredRecords.length) return const SizedBox();

                return Text(
                  unansweredRecords[index]['Date']
                      .toString()
                      .substring(5), // short date
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(unansweredRecords.length, (index) {
          final value = double.tryParse(
              unansweredRecords[index]['Not Answered'].toString()) ??
              0;

          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: value,
                width: 14,
                borderRadius: BorderRadius.circular(6),
                gradient: const LinearGradient(
                  colors: [Color(0xff4facfe), Color(0xff00f2fe)],
                ),
              )
            ],
          );
        }),
      ),
    );
  }
  void showOtpDialogSimple() {
    TextEditingController otpController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Verify Phone"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("OTP sent to ${widget.mobile}"),
            const SizedBox(height: 10),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: "Enter OTP",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                try {
                  if (kIsWeb) {
                    // 🌐 WEB VERIFY
                    await webConfirmationResult!
                        .confirm(otpController.text);
                  } else {
                    // 📱 MOBILE VERIFY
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Invalid OTP")),
                  );
                }

                Navigator.pop(context);

                // 👉 next step
                showChangeAccessCodeDialog();

              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Invalid OTP")),
                );
              }
            },
            child: const Text("Verify"),
          )
        ],
      ),
    );
  }

  String formatPhone(String phone) {
    if (phone.startsWith('0')) {
      return '+92${phone.substring(1)}';
    }
    return phone;
  }

  Future<void> sendOtp() async {
    String phone = formatPhone(widget.mobile);

    if (kIsWeb) {
      // 🌐 WEB FLOW
      try {
        webConfirmationResult =
        await FirebaseAuth.instance.signInWithPhoneNumber(phone);

        // 👉 show dialog
        showOtpDialogSimple();

      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to send OTP (web)")),
        );
      }

    } else {
      // 📱 MOBILE FLOW
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,

        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },

        verificationFailed: (FirebaseAuthException e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? "OTP Failed")),
          );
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

  void showCategoryDetails(String title, String key) {




    List<Map<String, dynamic>> calls = categoryCalls[key] ?? [];

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          child: Container(
            padding: const EdgeInsets.all(16),

            constraints: const BoxConstraints(
              maxHeight: 400,
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                /// 🔥 HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),

                const Divider(),

                /// 🔥 CONTENT
                Expanded(
                  child: calls.isEmpty
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.info_outline,
                          size: 40, color: Colors.grey),
                      SizedBox(height: 10),
                      Text(
                        "No calls found",
                        style: TextStyle(color: Colors.grey),
                      )
                    ],
                  )
                      : ListView.builder(
                    itemCount: calls.length,
                    itemBuilder: (context, index) {

                      final call = calls[index];

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),

                        padding: const EdgeInsets.all(12),

                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: Row(
                          children: [

                            /// 📞 ICON
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.call,
                                  color: Colors.blue),
                            ),

                            const SizedBox(width: 12),

                            /// 📊 CALL DETAILS
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [

                                  Text(
                                    "Type: ${call["serviceType"]}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),

                                  const SizedBox(height: 4),

                                  Text(
                                    "Date: ${call["date"]}",
                                    style: const TextStyle(fontSize: 12),
                                  ),

                                  Text(
                                    "Comment: ${call["comment"]}",
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),

                            /// ✅ QC %
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),

                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),

                              child: Text(
                                call["qc"],
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildProgressRow(String title, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        /// 🔹 LABEL + %
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              "${value.toStringAsFixed(1)}%",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        /// 🔹 PROGRESS BAR
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: safeProgress(value),
            minHeight: 8,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.greenAccent),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _dateChip({
    required String label,
    required DateTime date,
    required DateTime selectedDate,
    required VoidCallback onTap,
    required String Function(DateTime) formatDate,
  }) {
    bool isSelected = selectedDate == date;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isSelected
                ? const Color(0xFF00A651)
                : Colors.white.withOpacity(0.05),
            border: Border.all(
              color: isSelected
                  ? Colors.greenAccent
                  : Colors.white24,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatDate(date),
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> loadNotifications() async {
    try {
      final data = await SupabaseHelper.fetchNotifications();

      notifications = data;

      // 👉 For now assume all are unseen (you can later store seen state)
      unseenCount = notifications.length;

    } catch (e) {
      debugPrint("Notification error: $e");
    }

    if (mounted) setState(() {});
  }

  void showNotificationsSheet() {

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),

          child: Column(
            children: [

              /// HANDLE BAR
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              /// HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Notifications",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    "$unseenCount new",
                    style: const TextStyle(color: Colors.white70),
                  )
                ],
              ),

              const SizedBox(height: 12),

              /// LIST
              Expanded(
                child: notifications.isEmpty
                    ? const Center(
                  child: Text(
                    "No notifications",
                    style: TextStyle(color: Colors.white70),
                  ),
                )
                    : ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {

                    final n = notifications[index];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),

                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.08),
                        ),
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          /// TITLE
                          Text(
                            n["title"] ?? "",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          /// BODY
                          Text(
                            n["body"] ?? "",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(height: 6),

                          /// DATE
                          Text(
                            formatDate(n["created_at"]),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    /// 👉 mark as seen
    setState(() {
      unseenCount = 0;
    });
  }

  String formatDate(String? date) {
    if (date == null) return "";

    DateTime dt = DateTime.tryParse(date) ?? DateTime.now();

    return "${dt.day}/${dt.month}/${dt.year}  ${dt.hour}:${dt.minute}";
  }

  Widget buildDashboardBody() {
    return Stack(
      children: [

        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFE8F5E9),
                Color(0xFFF8FAFF),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        FadeTransition(
          opacity: _fadeAnimation,
          child: RefreshIndicator(
            onRefresh: refreshDashboard,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  buildHeaderCard(),
                  const SizedBox(height: 16),

                  if (lastUpdated != null)
                    Text(
                      "Last updated: ${lastUpdated!.day}-${lastUpdated!.month}-${lastUpdated!.year} ${lastUpdated!.hour}:${lastUpdated!.minute}",
                      style: const TextStyle(color: Colors.grey),
                    ),

                  buildLeaderboard(leaderboard, _latestDate),

                  const SizedBox(height: 16),

                  buildKpiSection(),

                  const SizedBox(height: 16),

                  buildPerformance(),
                  buildEvaluationCard(),
                  buildPerformanceChart(performanceHistory),

                  Row(
                    children: [
                      buildDashboardButton(
                        "Attendance",
                        Icons.calendar_today,
                        Colors.blue,
                        fetchAttendance,
                      ),
                      buildDashboardButton(
                        "PMR",
                        Icons.call,
                        Colors.orange,
                        fetchPMR,
                      ),
                    ],
                  ),

                  buildDataTable(),
                ],
              ),
            ),
          ),
        ),

        if (loading)
          Container(
            color: Colors.black26,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 5),
            ),
          ),
      ],
    );
  }



  String _monthName(int month) {
    const months = [
      "", "January", "February", "March", "April", "May", "June",
      "July", "August", "September", "October", "November", "December"
    ];
    return months[month];
  }

  void showKpiSummaryDialog() {

    int localUCount = 0;

    for (var row in attendanceDataRaw) {
      String attendance = row['attendance']?.toString().toLowerCase() ?? "";

      if (attendance == "u") {
        localUCount++;
      }
    }

    double uDeduction = localUCount * 600;

    // 🔹 QC / Quality / HVC checks
    bool qcOk = qcPercent > 90;
    bool qualityOk = globalQslAverage > 95;
    bool hvcOk = hvcPercent > 95;

    // 🔹 Sales cycle (26 → 25 logic)
    DateTime now = DateTime.now();
    int today = now.day;

    int workingDaysLeft;

    if (today >= 26) {
      workingDaysLeft = (30 - today) + 25;
    } else {
      workingDaysLeft = 25 - today;
    }
    if (workingDaysLeft < 1) workingDaysLeft = 1;

    double remainingTarget = (salesTarget - latestFinalSale).clamp(0, double.infinity);
    if (remainingTarget < 0) remainingTarget = 0;

    double dailyNeeded = remainingTarget / workingDaysLeft;

    double progress = salesTarget > 0
        ? (latestFinalSale / salesTarget).clamp(0.0, 1.0)
        : 0.0;

    // 🔹 Unanswered call check
    double avgUnanswered =
        unansweredCalls / (workingDaysCount == 0 ? 1 : workingDaysCount);

    bool unansweredOk = avgUnanswered <= 5;

    List<String> alerts = [];

    /// QC alert
    if (qcPercent < 90) {
      alerts.add("⚠ QC falling below 90%");
    }

    /// Quality alert
    if (globalQslAverage < 95) {
      alerts.add("⚠ Quality below 95%");
    }

    /// HVC alert
    if (hvcPercent < 95) {
      alerts.add("⚠ HVC performance is low");
    }

    /// Unanswered calls alert
    if (avgUnanswered > 5) {
      alerts.add("⚠ Too many unanswered calls");
    }

    /// Sales alert
    if (dailyNeeded > (finalTarget / 25)) {
      alerts.add("⚠ You will miss your sales target");
    }

    if (latestFinalSale < targetTillDate) {
      alerts.add("⚠ You are behind your sales target");
    }

    if (latestFinalSale < targetTillDate * 0.8) {
      alerts.add("⚠ High risk of missing monthly target");
    }

    double dailySalesNeeded = remainingTarget / workingDaysLeft;

    double currentDailyCalls =
        totalCallsTaken / (workingDaysCount == 0 ? 1 : workingDaysCount);
// 🔹 QC daily calls needed (example logic)
    // ✅ EXTRA calls needed
    // ✅ Remaining calls to hit 95% and 100%
    double qcTarget95 = finalTarget * 0.95;
    double qcTarget100 = finalTarget * 1.0;

    double qcRemaining95 = (qcTarget95 - totalCallsTaken).clamp(0, double.infinity);
    double qcRemaining100 = (qcTarget100 - totalCallsTaken).clamp(0, double.infinity);

// ✅ Required per day
    double qcPerDay95 = qcRemaining95 / workingDaysLeft;
    double qcPerDay100 = qcRemaining100 / workingDaysLeft;

// 🔹 Sales targets
    double sales90Target = salesTarget * 0.9;
    double sales100Target = salesTarget * 1.0;

    double sales90Remaining = (sales90Target - latestFinalSale).clamp(0, double.infinity);
    double sales100Remaining = (sales100Target - latestFinalSale).clamp(0, double.infinity);

    double salesDaily90 = sales90Remaining / workingDaysLeft;
    double salesDaily100 = sales100Remaining / workingDaysLeft;

// ✅ CURRENT daily calls (VERY IMPORTANT)


    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.8, // 👈 smaller width
              child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0B3D2E),
                  Color(0xFF0F6D4F),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  const Text(
                    "📊 KPI Summary",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  _kpiRow(
                    title: "QC %",
                    value: qcPercent,
                    min: 90,
                    mid: 100,
                    max: 120,
                    messageLow:
                    "⚠ 95%: ${qcPerDay95.toStringAsFixed(0)}/day | 100%: ${qcPerDay100.toStringAsFixed(0)}/day",
                    messageMid:
                    "⚠ 100%: ${qcPerDay100.toStringAsFixed(0)}/day",
                    messageHigh: "✅ Excellent QC",
                  ),

                  _kpiRow(
                    title: "Quality",
                    value: globalQslAverage,
                    min: 95,
                    mid: 100,
                    max: 110,
                    messageLow: "⚠ Improve quality",
                    messageMid: "⚠ Close to target",
                    messageHigh: "✅ Great quality",
                  ),

                  _kpiRow(
                    title: "HVC",
                    value: hvcPercent,
                    min: 95,
                    mid: 100,
                    max: 110,
                    messageLow: "⚠ Improve HVC",
                    messageMid: "⚠ Almost there",
                    messageHigh: "✅ Strong HVC",
                  ),

                  _kpiRow(
                    title: "Sales",
                    value: progress * 100,
                    min: 70,
                    mid: 90,
                    max: 100,
                    messageLow:
                    "⚠ 90%: ${salesDaily90.toStringAsFixed(0)}/day | 100%: ${salesDaily100.toStringAsFixed(0)}/day",
                    messageMid:
                    "⚠ 100%: ${salesDaily100.toStringAsFixed(0)}/day",
                    messageHigh: "✅ On track",
                  ),

                  _kpiRow(
                    title: "Unanswered (/day)",
                    value: avgUnanswered,
                    min: 0,
                    mid: 3,
                    max: 5,
                    messageLow: "✅ Good (below 3/day)",
                    messageMid: "⚠ Be careful (3-5/day)",
                    messageHigh: "❌ Too many unanswered calls (>5/day)",
                  ),

                  _kpiRow(
                    title: "U's KPI Deduction",
                    value: uDeduction,
                    min: 0,
                    mid: 600,
                    max: 1800,
                    messageLow: "✅ No deduction",
                    messageMid: "⚠ ₹600 deduction (1 U)",
                    messageHigh: "⚠ High deduction",
                  ),

                  const SizedBox(height: 10),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Got it"),
                  ),

                ],
              ),
            ),
          ),
            ),
        );
      },
    );
  }



  Widget _kpiRow({
    required String title,
    required double value,
    required double min,
    required double mid,
    required double max,
    required String messageLow,
    required String messageMid,
    required String messageHigh,
  }) {
    Color color;
    String message;

    if (value < min) {
      color = Colors.red;
      message = messageLow;
    } else if (value < mid) {
      color = Colors.orange;
      message = messageMid;
    } else {
      color = Colors.green;
      message = messageHigh;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// TITLE + VALUE
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(color: Colors.white)),
            Text(
              title == "Unanswered (/day)" || title == "U's KPI Deduction"
                  ? value.toStringAsFixed(0)
                  : "${value.toStringAsFixed(1)}%",
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),

        const SizedBox(height: 4),

        /// PROGRESS BAR
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (value / max).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),

        const SizedBox(height: 4),

        /// MESSAGE
        Text(
          message,
          style: TextStyle(color: color, fontSize: 10),
        ),

        const SizedBox(height: 6),
      ],
    );
  }
  Future<void> loadDashboard() async {
    await fetchAttendance();
    await fetchPMR();
    await fetchAndCalculateKPI();
    await fetchQuality();
    await fetchSale();

    showKpiSummaryDialog();
  }
}