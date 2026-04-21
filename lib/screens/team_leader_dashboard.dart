import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_helper.dart';
import 'user_dashboard.dart';
import 'upload_data_screen.dart';
import 'chat_list_screen.dart';
import 'login_screen.dart';
import 'package:intl/intl.dart';
import 'standing_screen.dart';
import 'standings_screen.dart';
import 'package:abdul_khaliq/disclaimer_ticker.dart';
import 'TLYearlyPerformanceScreen.dart';


const Color zongGreen = Color(0xFF00B140);
const Color zongDarkGreen = Color(0xFF007A33);
const Color zongLightGreen = Color(0xFF5BE37D);
const Color zongBg = Color(0xFF2E8B57);

class TeamLeaderDashboard extends StatefulWidget {
  final String name;
  final String empId;
  final String mobile;

  const TeamLeaderDashboard({
    super.key,
    required this.name,
    required this.empId,
    required this.mobile,
  });

  @override
  State<TeamLeaderDashboard> createState() => _TeamLeaderDashboardState();
}

class _TeamLeaderDashboardState extends State<TeamLeaderDashboard> {

  List members = [];
  List filteredMembers = [];
  List leaderboard = [];
  double teamSpotCheckCalls = 0;
  Map<String,dynamic> memberStats = {};
  Map<String,double> dailyCalls = {};
  Map<String,double> dailySales = {};
  Map<String,double> dailyQuality = {};
  Map<String,double> dailyQc = {};
  String callsDate = "";
  String qcDate = "";
  String qualityDate = "";
  String salesDate = "";
  String hvcDate = "";
  String unansweredDate = "";
  String uDate = "";
  bool isRefreshing = false;
  int selectedIndex = 0;
  double teamQuality = 0;
  double teamQc = 0;
  double teamSaleAvg = 0;
  double teamHvc = 0;
  String _latestDate = "";
  int teamCalls = 0;
  int teamUnanswered = 0;
  int teamU = 0;
  final formatter = NumberFormat('#,###');
  bool darkMode = false;


  Map<String, Map<String, dynamic>> dailySalesMap = {};
  String? selectedSalesDate;
  bool isLoadingDailySales = false;        // show loading indicator while fetching
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    saveLogin();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadAllData();
      showQcNoteDialog();
    });
  }

  Future<void> saveLogin() async {

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool("isLoggedIn", true);
    await prefs.setString("role", "team_leader");
    await prefs.setString("empId", widget.empId);
    await prefs.setString("name", widget.name);
    await prefs.setString("mobile", widget.mobile);
  }

  /// ------------------------------
  /// UI
  /// ------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: zongBg,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: zongGreen,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });

          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StandingsScreen(
                  loggedInTL: widget.name,
                ),
              ),
            );
          }

          if (index == 2) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Coming Soon"),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.leaderboard),
            label: "Standings",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "Yearly Performance", // 🔥 NEW
          ),
        ],
      ),

      appBar: AppBar(
        elevation: 2,
        backgroundColor: zongGreen, // 🔥 lighter than bg
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                "assets/zong.jpeg",
                height: 26,
                width: 26,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              "Zong 5G TL Dashboard",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
                color: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              darkMode ? Icons.light_mode : Icons.dark_mode,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                darkMode = !darkMode;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: showLogoutDialog,
          )
        ],
      ),

        body: Column(
          children: [

            /// ✅ TICKER ON TOP
            const DisclaimerTicker(),

            /// ✅ MAIN CONTENT (IMPORTANT: Expanded)
            Expanded(
              child: Stack(
                children: [

                  RefreshIndicator(
                    color: zongGreen,
                    onRefresh: refreshDashboard,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(14),
                      children: [

                        buildHeader(),
                        const SizedBox(height: 20),

                        buildLeaderboard(),
                        const SizedBox(height: 20),

                        buildKpiSection(),
                        const SizedBox(height: 25),

                        buildTeamTrendChart(),
                        const SizedBox(height: 25),

                        buildDailyCallsChart(),
                        const SizedBox(height: 25),

                        buildSmartLeaderboard(),
                        const SizedBox(height: 25),

                        buildPredictiveKpi(),
                        const SizedBox(height: 25),

                        /// 🔥 CARD
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: zongDarkGreen.withOpacity(0.85),
                            boxShadow: [
                              BoxShadow(
                                color: zongGreen.withOpacity(0.2),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              DateTime? selectedDate = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );

                              if (selectedDate != null) {
                                String formattedDate =
                                    "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

                                await showDailySalesTable(formattedDate);
                              }
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(18),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_month, color: zongLightGreen),
                                      SizedBox(width: 10),
                                      Text(
                                        "Fetch Daily Sales",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Icon(Icons.arrow_forward_ios,
                                      color: Colors.white54, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 25),

                        buildSearchBox(),
                        const SizedBox(height: 15),

                        buildTeamMembers(),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),

                  /// ✅ LOADING OVERLAY (now works properly)
                  if (isRefreshing)
                    Container(
                      color: Colors.black.withOpacity(0.3),
                      child: const Center(
                        child: CircularProgressIndicator(color: zongGreen),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
    );
  }
  /// ------------------------------
  /// HEADER
  /// ------------------------------
  Widget buildHeader() {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: zongDarkGreen.withOpacity(0.9), // 🔥 slightly lighter feel
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: zongGreen.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [

          /// 🔥 Avatar with Zong fallback
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: zongLightGreen, width: 2),
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white,
              child: ClipOval(
                child: Image.asset(
                  "assets/zong.jpeg", // 🔥 fallback logo
                  fit: BoxFit.cover,
                  width: 40,
                  height: 40,
                ),
              ),
            ),
          ),

          const SizedBox(width: 14),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text(
                widget.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                "Employee ID: ${widget.empId}",
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
  /// ------------------------------
  /// MOBILE SAFE KPI SECTION
  /// ------------------------------

  Widget buildKpiSection() {
    List<Widget> widgets = [

      buildKpiCard(
        "Calls",
        teamCalls.toDouble(),
        Icons.call,
        color: zongLightGreen,
        trend: 0.12,
        subtitle: "Till : $callsDate",
      ),

      buildKpiCard(
        "QC %",
        teamQc,
        Icons.analytics,
        color: Colors.blueAccent,
        isPercent: true,
        trend: 0.05,
        subtitle: "Till : $qcDate",
      ),

      buildKpiCard(
        "Quality",
        teamQuality,
        Icons.star,
        color: Colors.orangeAccent,
        isPercent: true,
        trend: -0.03,
        subtitle: "Till : $qualityDate",
      ),

      buildKpiCard(
        "Sales",
        teamSaleAvg,
        Icons.attach_money,
        color: zongGreen,
        isPercent: true,
        trend: 0.18,
        subtitle: "Till : $salesDate",
      ),

      buildKpiCard(
        "HVC",
        teamHvc,
        Icons.verified,
        color: Colors.tealAccent,
        isPercent: true,
        trend: 0.08,
        subtitle: "Till : $hvcDate",
      ),

      buildKpiCard(
        "Unanswered",
        teamUnanswered.toDouble(),
        Icons.phone_missed,
        color: Colors.redAccent,
        trend: -0.10,
        subtitle: "Till : $unansweredDate",
      ),

      buildKpiCard(
        "Spot Check Calls",
        teamSpotCheckCalls,
        Icons.check_circle,
        color: Colors.purple,
        trend: 0.0,
        subtitle: "Till : $qualityDate",
      ),

      buildKpiCard(
        "U's",
        teamU.toDouble(),
        Icons.warning,
        color: Colors.amber,
        trend: 0.04,
        subtitle: "Till : $uDate",
      ),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: widgets,
    );
  }
  Widget buildKpiCard(
      String title,
      double value,
      IconData icon, {
        bool isPercent = false,
        required Color color,
        double trend = 0,
        String subtitle = "",
      }) {
    return SizedBox(
      width: MediaQuery.of(context).size.width / 2 - 20,

      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value),
        duration: const Duration(milliseconds: 800),

        builder: (context, animatedValue, child) {
          return GestureDetector(
            onTap: () => showKpiDetails(title),

            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),

              padding: const EdgeInsets.all(14),

              decoration: BoxDecoration(
                color: Colors.transparent, // 🔥 transparent card

                borderRadius: BorderRadius.circular(18),

                /// 🔥 ONLY GLOW BORDER
                border: Border.all(
                  color: color.withOpacity(0.7),
                  width: 1.2,
                ),

                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.35), // 🔥 glow effect
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// TOP ROW
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [

                      /// ICON
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, color: color, size: 20),
                      ),

                      /// TREND
                      Row(
                        children: [
                          Icon(
                            trend >= 0
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 14,
                            color: trend >= 0
                                ? zongLightGreen
                                : Colors.redAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${(trend * 100).abs().toStringAsFixed(0)}%",
                            style: TextStyle(
                              fontSize: 11,
                              color: trend >= 0
                                  ? zongLightGreen
                                  : Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  /// VALUE (ANIMATED)
                  Text(
                    isPercent
                        ? "${animatedValue.toStringAsFixed(1)}%"
                        : animatedValue.toStringAsFixed(0),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 4),

                  /// TITLE
                  Text(
                    title,

                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                  const SizedBox(height: 10),

                  /// MINI PROGRESS BAR
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (value % 100) / 100,
                      minHeight: 5,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  /// ------------------------------
  /// PROFESSIONAL KPI DIALOG
  /// ------------------------------
  void showKpiDetails(String type) {
    List list = [];

    memberStats.forEach((k, v) {
      double value = 0;

      switch (type) {
        case "Calls":
          value = v["calls"].toDouble();
          break;
        case "QC %":
          value = v["qc"];
          break;
        case "Quality":
          value = v["quality"];
          break;
        case "Sales":
          value = v["sale"];
          break;
        case "HVC":
          value = v["hvc"];
          break;
        case "Unanswered":
          value = v["unanswered"].toDouble();
          break;
        case "U's":
          value = v["u"].toDouble();
          break;
        case "Spot Check Calls":
          value = v["spotCheck"] ?? 0;

          List scores = v["spotCheckScores"] ?? [];
          String breakdown = scores.join("+");

          list.add({
            "name": v["name"],
            "value": value,
            "breakdown": breakdown, // 👈 ADD THIS
          });

          return; // 👈 IMPORTANT (skip normal add)
      }

      list.add({
        "name": v["name"],
        "value": value,
      });
    });

    list.sort((a, b) => b["value"].compareTo(a["value"]));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,

      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,

          decoration: BoxDecoration(
            color: zongDarkGreen,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),

            /// 🔥 subtle glow border
            boxShadow: [
              BoxShadow(
                color: zongGreen.withOpacity(0.25),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
          ),

          child: Column(
            children: [

              /// 🔥 drag handle
              const SizedBox(height: 12),
              Container(
                width: 60,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              const SizedBox(height: 16),

              /// 🔥 TITLE
              Text(
                "$type Performance",




                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),





              const SizedBox(height: 16),



              /// 🔥 BAR CHART
              SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    borderData: FlBorderData(show: false),

                    gridData: const FlGridData(show: false),

                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            int index = value.toInt();
                            if (index >= list.length) return const SizedBox();

                            return Text(
                              list[index]["name"]
                                  .toString()
                                  .split(" ")[0],
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    /// 🔥 Zong style bars
                    barGroups: List.generate(list.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: list[i]["value"],
                            width: 16,
                            borderRadius: BorderRadius.circular(6),
                            gradient: const LinearGradient(
                              colors: [
                                zongLightGreen,
                                zongGreen,
                              ],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                          )
                        ],
                      );
                    }),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              /// 🔥 LIST HEADER
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: const [
                    Text(
                      "Rank",
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      child: Text(
                        "Name",
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                    Text(
                      "Value",
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),

              const Divider(color: Colors.white12),

              /// 🔥 LIST
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    var data = list[index];

                    return Container(
                      margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),

                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),

                      decoration: BoxDecoration(
                        color: index == 0
                            ? zongGreen.withOpacity(0.15)
                            : Colors.white.withOpacity(0.05),

                        borderRadius: BorderRadius.circular(12),

                        border: Border.all(
                          color: index == 0
                              ? zongLightGreen
                              : Colors.white10,
                        ),
                      ),

                      child: Row(
                        children: [

                          /// 🔥 Rank badge
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: index == 0
                                ? zongGreen
                                : Colors.white12,
                            child: Text(
                              "${index + 1}",
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          /// NAME
                          Expanded(
                            child: Text(
                              data["name"],
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),

                          /// VALUE
                          Text(
                            type == "Spot Check Calls"
                                ? (data["breakdown"] ?? "")
                                : (type == "Sales" || type == "QC %")
                                ? "${data["value"].toStringAsFixed(1)}%"
                                : data["value"].toStringAsFixed(0),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: index == 0
                                  ? zongLightGreen
                                  : Colors.white,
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
  }
  /// ------------------------------
  /// SEARCH BOX
  /// ------------------------------
  Widget buildSearchBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),

        /// subtle shadow (professional)
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: TextField(
        controller: searchController,

        style: const TextStyle(
          fontSize: 14,
        ),

        decoration: InputDecoration(
          prefixIcon: Icon(
            Icons.search,
            color: zongGreen, // 🔥 subtle brand touch
          ),

          hintText: "Search team member",

          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 13,
          ),

          filled: true,
          fillColor: Colors.white,

          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 16,
          ),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
              color: zongGreen, // only on focus
              width: 1.2,
            ),
          ),
        ),

        onChanged: (value) {
          setState(() {
            filteredMembers = members.where((m) {
              String name = (m["name"] ?? "").toLowerCase();
              return name.contains(value.toLowerCase());
            }).toList();
          });
        },
      ),
    );
  }

  /// ------------------------------
  /// TEAM MEMBERS LIST
  /// ------------------------------
  Widget buildTeamMembers() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredMembers.length,

      itemBuilder: (context, index) {
        var m = filteredMembers[index];

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),

          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),

          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),

            leading: CircleAvatar(
              radius: 20,

              backgroundColor: Colors.grey.shade200,

              /// 🔥 fallback = Zong logo OR first letter
              child: m["avatar"] != null
                  ? ClipOval(
                child: Image.network(
                  m["avatar"],
                  fit: BoxFit.cover,
                  width: 40,
                  height: 40,
                ),
              )
                  : Image.asset(
                "assets/zong.jpeg", // 🔥 your logo fallback
                fit: BoxFit.cover,
              ),
            ),

            title: Text(
              m["name"] ?? "",
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),

            subtitle: Text(
              "ID: ${m["empid"]}",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),

            trailing: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: zongGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Colors.black54,
              ),
            ),

            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserDashboard(
                    empId: m["empid"].toString(),
                    name: m["name"] ?? "",
                    mobile: "",
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
  /// ------------------------------
  /// LEADERBOARD
  /// ------------------------------
  Future<void> loadLeaderboard() async {
    try {
      final result = await SupabaseHelper.fetchLeaderboard();
      // Extract the data list from the map
      leaderboard = result['data'] as List<dynamic>? ?? [];
      _latestDate = result['latestDate'] as String? ?? "";
    } catch (e) {
      debugPrint("Error loading leaderboard: $e");
      leaderboard = [];
      _latestDate = "";
    }

    if (mounted) setState(() {});
  }

  Widget buildLeaderboard() {
    if (leaderboard.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Center(
          child: Text(
            "No leaderboard data available",
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    final uniqueLeaderboard = {
      for (var e in leaderboard) e['empid']: e
    }.values.toList();

// Step 2: Take top 5 from unique list
    final topLeaderboard = uniqueLeaderboard.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// 🔥 HEADER
          Row(
            children: [
              Icon(Icons.emoji_events, color: zongGreen),
              const SizedBox(width: 8),
              const Text(
                "Top 5 Sellers",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),


          /// 🔥 LIST
          ...topLeaderboard.asMap().entries.map((entry) {
            int index = entry.key;
            var data = entry.value;

            /// Rank color (SUBTLE, not full background)
            Color rankAccent = index == 0
                ? Colors.amber
                : index == 1
                ? Colors.grey
                : index == 2
                ? Colors.orange
                : zongGreen;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),

              padding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 12,
              ),

              decoration: BoxDecoration(
                color: Colors.white,

                borderRadius: BorderRadius.circular(14),

                border: Border.all(
                  color: rankAccent.withOpacity(0.3),
                ),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),

              child: Row(
                children: [

                  /// 🔥 RANK BADGE
                  Container(
                    width: 32,
                    height: 32,

                    decoration: BoxDecoration(
                      color: rankAccent.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(color: rankAccent),
                    ),

                    child: Center(
                      child: Text(
                        "${index + 1}",
                        style: TextStyle(
                          color: rankAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  /// 🔥 NAME + TEAM LEADER
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data["name"] ?? "N/A",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 2),

                        Text(
                          "TL: ${data["team_leader"] ?? 'N/A'}",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// 🔥 PERFORMANCE
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 10,
                    ),

                    decoration: BoxDecoration(
                      color: zongGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),



                child: Text(
                "${formatter.format(data["final_sale"]?.toInt() ?? 0)} (${data["percentage"]?.toStringAsFixed(0) ?? 0}%)",
            style: TextStyle(
            color: zongGreen,
            fontWeight: FontWeight.bold,
            fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
  /// ------------------------------
  /// LOGOUT
  /// ------------------------------
  void showLogoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,

      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          child: Container(
            padding: const EdgeInsets.all(20),

            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),

              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                /// 🔥 ICON
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: zongGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.logout,
                    color: zongGreen,
                    size: 28,
                  ),
                ),

                const SizedBox(height: 16),

                /// 🔥 TITLE
                const Text(
                  "Logout",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                /// 🔥 MESSAGE
                Text(
                  "Are you sure you want to logout from your account?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 20),

                /// 🔥 BUTTONS
                Row(
                  children: [

                    /// CANCEL
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),

                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),

                          side: BorderSide(color: Colors.grey.shade300),
                        ),

                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: Colors.black87),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    /// LOGOUT
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final prefs =
                          await SharedPreferences.getInstance();

                          await prefs.clear();

                          /// Close dialog
                          Navigator.pop(context);

                          /// 🚀 IMPORTANT: Navigate to login screen
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                                (route) => false,
                          );
                        },

                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,

                          padding: const EdgeInsets.symmetric(vertical: 12),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),

                          elevation: 0,
                        ),

                        child: const Text(
                          "Logout",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  Widget buildTeamTrendChart(){

    Map<String,double> data = {};

    dailyQc.forEach((k,v){

      double value = double.parse(v.toStringAsFixed(2)); // limit decimals
      data[k] = value;

    });

    return buildBarTrendChart(
        "QC Trend",
        data,
        Colors.cyanAccent,
        isPercent: true
    );
  }

  Widget buildQualityTrendChart(){

    Map<String,double> data = {};

    dailyQuality.forEach((k,v){
      data[k] = v;
    });

    return buildBarTrendChart(
        "Quality Trend",
        data,
        Colors.orange,
        isPercent: true
    );
  }
  Widget buildDailyCallsChart(){

    Map<String,double> data = {};

    dailyCalls.forEach((k,v){
      data[k] = v;
    });

    return buildBarTrendChart(
        "Daily Calls Trend",
        data,
        Colors.blue,
        isPercent:false
    );
  }
  Widget buildSmartLeaderboard(){

    if(memberStats.isEmpty){
      return const SizedBox();
    }

    var list=memberStats.values.toList();

    list.sort((a,b)=>b["sale"].compareTo(a["sale"]));

    var top=list.first;
    var lowest=list.last;

    list.sort((a,b)=>b["qc"].compareTo(a["qc"]));

    var improved=list.first;

    return Container(

      padding:const EdgeInsets.all(12),

      decoration:BoxDecoration(
        gradient:const LinearGradient(
            colors:[Color(0xff11998e),Color(0xff38ef7d)]
        ),
        borderRadius:BorderRadius.circular(20),
      ),

      child:Column(

        crossAxisAlignment:CrossAxisAlignment.start,

        children:[

          const Text(
            "Smart Leaderboard",
            style:TextStyle(
                color:Colors.white,
                fontSize:15,
                fontWeight:FontWeight.bold
            ),
          ),

          const SizedBox(height:15),

          buildReasonBox(
              "Top Performer",
              top["name"],
              top["sale"],
              top["qc"],
              top["quality"]
          ),

          const SizedBox(height:10),

          buildReasonBox(
              "Lowest Performer",
              lowest["name"],
              lowest["sale"],
              lowest["qc"],
              lowest["quality"]
          ),

          const SizedBox(height:10),

          buildReasonBox(
              "Most Improved",
              improved["name"],
              improved["sale"],
              improved["qc"],
              improved["quality"]
          ),

        ],

      ),

    );

  }
  Widget buildPredictiveKpi() {
    DateTime cycleStart = getMonthStart(); // 26th
    DateTime cycleEnd = getMonthEnd();     // 25th next month
    int totalCycleDays = cycleEnd.difference(cycleStart).inDays + 1;

    // Fetch target per agent from Supabase, for now using placeholder
    double targetPerAgent = 4000; // replace with Supabase fetch

    double totalCallsTaken = 0;
    double totalTargetTillToday = 0;

    // Calculate total calls and target till today
    dailyCalls.forEach((date, calls) {
      totalCallsTaken += calls;
      // Target per day per agent
      totalTargetTillToday += members.length * targetPerAgent / totalCycleDays;
    });

    // Current QC% (can exceed 100 if overachieved)
    double currentQc = totalTargetTillToday > 0
        ? (totalCallsTaken / totalTargetTillToday) * 100
        : 0;

    // Predicted QC% by month-end using pace
    double predictedQc = totalCycleDays > 0
        ? (totalCallsTaken / totalTargetTillToday) * 100 // % of till-date target
        : 0;

    // If you want to scale to month-end target, you can do:
    predictedQc = totalTargetTillToday > 0
        ? (totalCallsTaken / totalTargetTillToday) * 100
        : 0;

    // No capping here: QC% can exceed 100
    // QC prediction = same as current pace, because we calculate based on till-date vs monthly target

    // Predicted Sales & Quality
    int daysWithCalls = dailyCalls.length;
    double predictedSales =
        teamSaleAvg * totalCycleDays / (daysWithCalls > 0 ? daysWithCalls : 1);
    double predictedQuality = ((teamQuality * (daysWithCalls > 0 ? daysWithCalls : 1)) +
        (teamQuality * (totalCycleDays - daysWithCalls))) /
        totalCycleDays;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xffee0979), Color(0xffff6a00)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Predicted Month-End KPI",
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Predicted QC: ${predictedQc.toStringAsFixed(2)}%",
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text(
                "",
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          Text("Predicted Sales: ${predictedSales.toStringAsFixed(1)}%", style: const TextStyle(color: Colors.white)),
          Text("Predicted Quality: ${predictedQuality.toStringAsFixed(1)}%", style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
  DateTime getMonthStart() {

    DateTime now = DateTime.now();

    if(now.day >= 26){
      return DateTime(now.year, now.month, 26);
    }else{
      return DateTime(now.year, now.month-1, 26);
    }

  }

  DateTime getMonthEnd() {

    DateTime now = DateTime.now();

    if(now.day >= 26){
      return DateTime(now.year, now.month+1, 25);
    }else{
      return DateTime(now.year, now.month, 25);
    }

  }

  Future<int> getRemainingWorkingDays(String empId) async {

    final attendance = await SupabaseHelper.fetchAttendance(empId);

    DateTime start = getMonthStart();
    DateTime end = getMonthEnd();

    int remaining = 0;

    for(var row in attendance){

      DateTime date = DateTime.parse(row["date"]);

      if(date.isAfter(DateTime.now()) && date.isBefore(end)){

        String shift=row['attendance']?.toLowerCase() ?? "";

        if(shift=="p"||shift=="u"){
          remaining++;
        }

      }

    }

    return remaining;

  }


  int extractNumber(dynamic value){
    if(value==null) return 0;

    String s=value.toString();

    RegExp r=RegExp(r'\d');

    var m=r.firstMatch(s);

    if(m!=null){
      return int.tryParse(m.group(0)!) ?? 0;
    }

    return 0;
  }

  Future<void> buildDailyTrends() async {

    /// GET TARGET
    double agentTarget = await SupabaseHelper.fetchAdminTarget();

    int agents = members.length;



    /// CLEAR OLD DATA
    dailyCalls.clear();
    dailySales.clear();
    dailyQuality.clear();
    dailyQc.clear();

    if (members.isEmpty) return;

    /// TEAM LEADER NAME
    String teamLeader = widget.name;

    /// FETCH DATA
    final pmrData =
    await SupabaseHelper.fetchPMR2ByTeamLeader(teamLeader);

    final saleData =
    await SupabaseHelper.fetchSalesByTeamLeader(teamLeader);

    final qualityData =
    await SupabaseHelper.fetchAllQualityCalls();

    /// =========================
    /// CALLS TREND
    /// =========================

    for (var row in pmrData) {

      String rawDate = row["date"]?.toString() ?? "";

      if (rawDate.isEmpty) continue;

      String date = rawDate.split(" ")[0];

      int calls =
          int.tryParse(row["final_qc"]?.toString() ?? "0") ?? 0;

      dailyCalls[date] = (dailyCalls[date] ?? 0) + calls;
    }

    /// =========================
    /// QC TREND
    /// =========================

    dailyCalls.forEach((date, calls) {

      double dailyTarget = agents * agentTarget;

      double qcPercent =
      dailyTarget > 0
          ? (calls / dailyTarget) * 100
          : 0;

      dailyQc[date] = qcPercent;

    });

    /// =========================
    /// SALES TREND
    /// =========================

    for (var row in saleData) {

      String date = row["date"]?.toString().split(" ")[0] ?? "";

      double percent = double.tryParse(
          row["percentage"].toString().replaceAll("%", "")) ?? 0;

      dailySales[date] = (dailySales[date] ?? 0) + percent;
    }

    /// =========================
    /// QUALITY TREND
    /// =========================

    Map<String, double> qslTotalPerDate = {};
    Map<String, int> qslCountPerDate = {};

    const String planBase = "26O_310 Appraisal 111824";
    const String planZeroOnly = "27A Staff Related 040221";

    List<String> restrictedWords = [
      "voc",
      "discard",
      "mnp",
      "8724",
      "satisf",
      "fcu"
    ];
    Set teamEmpIds =
    members.map((m) => m["empid"].toString()).toSet();
    for (var row in qualityData.cast<Map<String, dynamic>>()) {
      String empId = row["Appraisee"]?.toString() ?? "";
      if (!teamEmpIds.contains(empId)) continue;

      String date = row["Appraisal date"]?.toString().split("T")[0] ?? "";
      String plan = row["Plan name"]?.toString() ?? "";
      int score = int.tryParse(row["Score"]?.toString() ?? "0") ?? 0;
      String status = row["Status"]?.toString() ?? "";
      String comment = (row["Appraisal comment"]?.toString() ?? "").toLowerCase();

      // === Filter discarded / invalid calls exactly like Java ===
      if (status.toLowerCase() == "discarded") continue;
      if (comment.contains("discard") || comment.contains("fcu")) continue;

      // === Plan rules ===
      if (!(plan == planBase || (plan == planZeroOnly && score == 0))) continue;

      // === Count total per date ===
      qslTotalPerDate[date] = (qslTotalPerDate[date] ?? 0) + score;
      qslCountPerDate[date] = (qslCountPerDate[date] ?? 0) + 1;
    }

    /// CALCULATE DAILY QUALITY

    qslTotalPerDate.forEach((date, totalScore) {

      int count = qslCountPerDate[date] ?? 0;

      double quality =
      count > 0 ? totalScore / count : 0;

      dailyQuality[date] = quality;
    });
    if (mounted) {
      setState(() {});
    }
  }



  Widget buildTrendCard(
      String title,
      List<FlSpot> spots,
      Color color,
      List<String> dates, {
        bool isPercent = true,
        bool isCallsChart = false,
      }) {
    final cycleDates = generateCycleDates();
    return Container(

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: const Color(0xfff5f7fb),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 6)
        ],
      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Text(
            title,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(

            height: 220,

            child: LineChart(

              LineChartData(

                minY: isPercent ? 0 : null,
                maxY: isPercent ? 100 : null,

                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),

                titlesData: FlTitlesData(

                  /// X AXIS
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {

                        int index = value.toInt();

                        if (index < 0 || index >= dates.length) {
                          return const SizedBox();
                        }

                        String date = dates[index];
                        String day = date.substring(8,10);

                        if (!cycleDates.contains(day)) {
                          return const SizedBox();
                        }

                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            day,
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),

                  /// Y AXIS
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      interval: isPercent ? 25 : (isCallsChart ? 1000 : null),
                      getTitlesWidget: (value, meta) {

                        if (isPercent) {

                          if (value == 25 ||
                              value == 50 ||
                              value == 75 ||
                              value == 100) {

                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                value.toInt().toString(),
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }

                          return const SizedBox();
                        }

                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),

                  topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)
                  ),

                  rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false)
                  ),
                ),

                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 4,
                    color: color,
                    dotData: FlDotData(show: true),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
  Future<void> refreshDashboard() async {

    if (isRefreshing) return;

    setState(() {
      isRefreshing = true;
    });

    try {

      await  loadMembers();
      await buildTeamPerformance();
      await loadLeaderboard();
      await buildDailyTrends();

    } catch (e) {
      debugPrint("Refresh error: $e");
    }

    if (mounted) {
      setState(() {
        isRefreshing = false;
      });
    }
  }

  Future<void> loadAllData() async {
    setState(() { isRefreshing = true; });

    try {
      await loadMembers();             // load member list
      await buildTeamPerformance();    // calculate all KPI values
      await loadLeaderboard();         // load leaderboard
      await buildDailyTrends();        // prepare charts
    } catch (e) {
      debugPrint("Error loading dashboard: $e");
    }

    if (mounted) {
      setState(() { isRefreshing = false; });
    }
  }

  Future<void> loadMembers() async {

    try {
      // Fetch members safely
      members = await SupabaseHelper.fetchTeamMembers(widget.name) ?? [];

      debugPrint("Members fetched: ${members.length}");

      filteredMembers = members;

      if (members.isEmpty) {
        debugPrint("No members found for TL: ${widget.name}");
        return;
      }

    } catch (e) {
      debugPrint("Error fetching members: $e");
    }

  }

  Future<void> buildTeamPerformance() async {

    double totalSpotCheck = 0;
    callsDate = "";
    qcDate = "";
    salesDate = "";
    qualityDate = "";
    hvcDate = "";
    unansweredDate = "";
    uDate = "";

    double totalQuality = 0;
    double totalQc = 0;
    double totalSale = 0;
    double totalHvc = 0;

    int totalCalls = 0;
    int totalUnanswered = 0;
    int totalU = 0;

    memberStats.clear();

    await Future.wait(members.map((m) async {

      String empId = m["empid"].toString();
      String name = m["name"] ?? "";

      /// 🚀 FETCH ALL DATA IN PARALLEL
      final results = await Future.wait([
        SupabaseHelper.fetchAttendance(empId),
        SupabaseHelper.fetchPMR2ByEmpId(empId),
        SupabaseHelper.fetchSale3(empId),
        SupabaseHelper.fetchQualityCalls(empId),
      ]);

      final attendance = results[0];
      final pmr = results[1];
      final sale = results[2];
      final qualityCalls = results[3];


      double spotCheckTotal = 0;
      int spotCheckCount = 0;

      const String spotPlan = "36_310 Spot check Sheet";

      print("========== PMR DATA ==========");
      print("EMP: $empId");
      print("PMR LENGTH: ${pmr.length}");
      for (var row in pmr) {
        print("PMR ROW: $row");

        print("========== SALES DATA ==========");
        print("EMP: $empId");
        print("SALE DATA: $sale");

      }

      String latestCallDate = "";

      for (var row in pmr) {
        String date = row["date"]?.toString().split(" ")[0] ?? "";

        if (date.compareTo(latestCallDate) > 0) {
          latestCallDate = date;
        }
      }

      /// 🔥 SAVE SAME DATE FOR RELATED KPIs
      if (latestCallDate.isNotEmpty) {
        callsDate = latestCallDate;
        qcDate = latestCallDate;
        unansweredDate = latestCallDate;
        uDate = latestCallDate;
      }

      /// 🔥 SALES DATE
      if (sale.isNotEmpty) {
        String rawDate = sale[0]["date"]?.toString() ?? "";

        if (rawDate.isNotEmpty) {
          String d = rawDate.split("T")[0];

          salesDate = d; // ✅ DIRECT ASSIGN
        }
      }

      /// 🔥 QUALITY + HVC DATE
      String latestQualityDate = "";

      for (var row in qualityCalls) {
        String date = row["Appraisal date"]?.toString().split("T")[0] ?? "";

        if (date.compareTo(latestQualityDate) > 0) {
          latestQualityDate = date;
        }
      }

      if (latestQualityDate.compareTo(qualityDate) > 0) {
        qualityDate = latestQualityDate;
        hvcDate = latestQualityDate;
      }


      /// CALLS
      int calls = pmr.fold<int>(
        0,
            (sum, row) => sum + (int.tryParse(row['final_qc']?.toString() ?? "0") ?? 0),
      );

      /// UNANSWERED
      int unanswered = pmr.fold<int>(
        0,
            (sum, row) => sum + (int.tryParse(row['not_answered']?.toString() ?? "0") ?? 0),
      );

      /// ATTENDANCE / U
      int workingDays = 0;
      int uCount = 0;
      int alDays = 0; // ✅ NEW

      for (var row in attendance) {
        String shift = row['shift']?.toString().toLowerCase() ?? "";
        String att = row['attendance']?.toString().toLowerCase() ?? "";
        String remarks = row['remarks']?.toString().toLowerCase() ?? "";

        // ✅ COUNT AL SEPARATELY
        if (shift == "al") {
          alDays++;
        }

        // ✅ SAME WORKING DAYS LOGIC (NO CHANGE)
        if (shift != "off" && shift != "al" && !remarks.contains("tc off")) {
          workingDays++;
        }

        // ✅ SAME U LOGIC
        if (att == "u") {
          uCount++;
          totalU++;
        }
      }

      /// QC %
      double monthlyTarget = await SupabaseHelper.fetchAdminTarget();
      double perDayTarget = monthlyTarget / 25;

// ✅ ADJUST TARGET USING AL
      double adjustedMonthlyTarget = monthlyTarget - (perDayTarget * alDays);

// safety (important)
      if (adjustedMonthlyTarget < 1) adjustedMonthlyTarget = 1;

// ✅ NEW per day target after adjustment
      double adjustedPerDayTarget = adjustedMonthlyTarget / 25;

// ✅ SAME WORKING DAYS USED
      double targetTillDate = adjustedPerDayTarget * workingDays;

// ✅ QC SAME
      double qc = targetTillDate > 0 ? (calls / targetTillDate) * 100 : 0;

      /// SALE %
      double salePercent = 0;

      if (sale.isNotEmpty) {
        salePercent = double.tryParse(
          sale[0]["percentage"].toString().replaceAll("%", ""),
        ) ?? 0;
      }

      /// QUALITY + HVC
      double qslTotal = 0;
      int qslCount = 0;

      int hvcObtained = 0;
      int hvcTotal = 0;

      const String planBase = "26O_310 Appraisal 111824";
      const String planZeroOnly = "27A Staff Related 040221";
      List<int> spotCheckScores = [];
      for (var row in qualityCalls.cast<Map<String, dynamic>>()) {

        if (!isValidQualityCall(row)) continue;

        String plan = row["Plan name"]?.toString() ?? "";
        int score = int.tryParse(row["Score"]?.toString() ?? "0") ?? 0;

        if (plan == spotPlan) {
          spotCheckTotal += score;
          spotCheckCount++;

          spotCheckScores.add(score); // 👈 SAVE EACH SCORE
        }

        String status = row["Status"]?.toString() ?? "";
        String comment = (row["Appraisal comment"]?.toString() ?? "").toLowerCase();

        /// QUALITY
        if (plan == planBase) {
          qslTotal += score;
          qslCount++;
        } else if (plan == planZeroOnly && score == 0) {
          qslTotal += score;
          qslCount++;
        }

        /// HVC
        if (plan != planBase) continue;
        if (status.toLowerCase() == "discarded") continue;

        if (comment.contains("voc") ||
            comment.contains("mnp") ||
            comment.contains("8724") ||
            comment.contains("satisf")) continue;

        int c = extractNumber(row["Appraisal item40"]);
        int p = extractNumber(row["Appraisal item41"]);
        int pa = extractNumber(row["Appraisal item42"]);
        int a = extractNumber(row["Appraisal item46"]);

        hvcObtained += (c + p + pa + a);
        hvcTotal += 4;
      }

      double spotCheckCalls =
      spotCheckCount > 0 ? spotCheckTotal / spotCheckCount : 0;

      totalSpotCheck += spotCheckCalls;

      double quality = qslCount > 0 ? qslTotal / qslCount : 0;
      double hvcPercent = hvcTotal > 0 ? (hvcObtained * 100) / hvcTotal : 0;

      /// SAVE
      memberStats[empId] = {
        "name": name,
        "calls": calls,
        "qc": qc,
        "quality": quality,
        "sale": salePercent,
        "hvc": hvcPercent,
        "unanswered": unanswered,
        "spotCheck": spotCheckCalls,
        "spotCheckScores": spotCheckScores, // 👈 IMPORTANT
        "u": uCount,
        "dates": { // 🔥 add this
          "calls": callsDate,
          "qc": qcDate,
          "unanswered": unansweredDate,
          "u": uDate,
          "sale": salesDate,
          "quality": qualityDate,
          "hvc": hvcDate,

        }
      };

      totalCalls += calls;
      totalQc += qc;
      totalQuality += quality;
      totalSale += salePercent;
      totalHvc += hvcPercent;
      totalUnanswered += unanswered;

    }));

    print("========== FINAL DATES ==========");
    print("Calls Date: $callsDate");
    print("QC Date: $qcDate");
    print("Sales Date: $salesDate");
    print("Quality Date: $qualityDate");

    int count=members.length;

    if(count>0){

      teamCalls=totalCalls;
      teamQc=totalQc/count;
      teamQuality=totalQuality/count;
      teamSaleAvg=totalSale/count;
      teamHvc=totalHvc/count;
      teamUnanswered=totalUnanswered;
      teamU=totalU;
      teamSpotCheckCalls = totalSpotCheck / count;
    }
    /// 🔥 ADD HERE (outside the if block)
    print("Calls Date: $callsDate");
    print("QC Date: $qcDate");
    print("Sales Date: $salesDate");
    print("Quality Date: $qualityDate");
  }


  List<String> generateCycleDates() {

    DateTime start = getMonthStart();
    DateTime end = getMonthEnd();

    List<String> dates = [];

    DateTime current = start;

    while (!current.isAfter(end)) {

      String formatted =
          "${current.year}-${current.month.toString().padLeft(2,'0')}-${current.day.toString().padLeft(2,'0')}";

      dates.add(formatted);

      current = current.add(const Duration(days: 1));
    }

    return dates;
  }

  Widget buildBarTrendChart(
      String title,
      Map<String,double> data,
      Color color,
      {bool isPercent = true}
      ){

    List<String> cycleDates = generateCycleDates();

    List<BarChartGroupData> bars = [];

    for(int i=0;i<cycleDates.length;i++){

      String date = cycleDates[i];
      double value = data[date] ?? 0;

      if(value.isNaN || value.isInfinite){
        value = 0;
      }

      bars.add(

          BarChartGroupData(
            x: i,
            barRods: [

              BarChartRodData(
                toY: value,
                width: 18,
                color: color,
                borderRadius: BorderRadius.circular(4),
              )

            ],
          )

      );
    }

    return Container(

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: const Color(0xfff5f7fb),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Text(
            title,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold
            ),
          ),

          const SizedBox(height:20),

          SingleChildScrollView(

            scrollDirection: Axis.horizontal,

            child: SizedBox(

              width: cycleDates.length * 70,

              height: 220,

              child: BarChart(

                BarChartData(

                  minY:0,
                  maxY: isPercent ? 100 : 3500,

                  gridData: FlGridData(show:false),

                  borderData: FlBorderData(show:false),

                  barGroups: bars,

                  titlesData: FlTitlesData(

                    /// X AXIS
                    bottomTitles: AxisTitles(

                      sideTitles: SideTitles(

                        showTitles:true,

                        getTitlesWidget:(value,meta){

                          int index = value.toInt();

                          if(index < 0 || index >= cycleDates.length){
                            return const SizedBox();
                          }

                          String date = cycleDates[index];
                          String day = date.substring(8,10);

                          return SideTitleWidget(
                            axisSide: meta.axisSide,
                            child: Text(
                              day,
                              style: const TextStyle(fontSize:10),
                            ),

                          );
                        },

                      ),

                    ),

                    /// Y AXIS
                    leftTitles: AxisTitles(

                      sideTitles: SideTitles(

                        showTitles:true,

                        interval: isPercent ? 25 : 1000,

                        getTitlesWidget:(value,meta){

                          return SideTitleWidget(

                            axisSide: meta.axisSide,

                            child: Text(
                              value.toInt().toString(),
                              style: const TextStyle(fontSize:10),
                            ),

                          );

                        },

                      ),

                    ),

                    topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles:false)),

                    rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles:false)),

                  ),

                ),

              ),

            ),

          )

        ],

      ),

    );

  }

  Widget buildReasonBox(
      String title,
      String name,
      double sale,
      double qc,
      double quality){

    return Container(

      padding: const EdgeInsets.all(10),

      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            "$title: $name",
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold),
          ),

          const SizedBox(height:6),

          Row(
            children: [

              statChip("QC", qc),
              const SizedBox(width:6),

              statChip("Sale", sale),
              const SizedBox(width:6),

              statChip("Quality", quality),

            ],
          )

        ],
      ),
    );
  }

  Widget statChip(String title,double value){

    return Container(

      padding: const EdgeInsets.symmetric(horizontal:8,vertical:4),

      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.25),
        borderRadius: BorderRadius.circular(8),
      ),

      child: Text(
        "$title ${value.toStringAsFixed(1)}%",
        style: const TextStyle(
            color: Colors.white,
            fontSize:11
        ),
      ),
    );
  }

  bool isValidQualityCall(Map<String, dynamic> row) {

    String status = row["Status"]?.toString() ?? "";
    String comment = (row["Appraisal comment"]?.toString() ?? "").toLowerCase();

    // Remove discarded calls
    if (status.toLowerCase() == "discarded") return false;

    // Remove invalid comments
    if (comment.contains("discard") || comment.contains("fcu")) return false;

    return true;
  }

  Future<void> fetchDailySalesForTeam(String saleDate) async {
    Map<String, Map<String, dynamic>> dailySales = {};

    for (var member in members) {
      String userId = member["employee_id"];
      try {
        Map<String, dynamic>? sale =
        await SupabaseHelper.getDailySalesByUserAndDate(userId, saleDate);
        dailySales[userId] = sale ?? {"noc": 0, "sale": 0, "sale_date": saleDate};
      } catch (e) {
        dailySales[userId] = {"noc": 0, "sale": 0, "sale_date": saleDate};
        print("Error fetching sales for $userId: $e");
      }
    }

    // 4️⃣ Now you can update your UI using setState
    setState(() {
      this.dailySalesMap = dailySales; // store in a state variable
      this.selectedSalesDate = saleDate;
    });
  }

  Widget buildDailySalesTable() {
    int totalNOC = 0;
    int totalSale = 0;

    if (dailySalesMap == null) return const SizedBox();

    return DataTable(
      columns: const [
        DataColumn(label: Text("Date")),
        DataColumn(label: Text("ID")),
        DataColumn(label: Text("Name")),
        DataColumn(label: Text("NOC")),
        DataColumn(label: Text("Sale")),
      ],
      rows: [
        ...members.map((member) {
          var sale = dailySalesMap[member["employee_id"]];
          totalNOC += ((sale?["noc"] ?? 0) as num).round();
          totalSale += ((sale?["sale"] ?? 0) as num).round();
          return DataRow(cells: [
            DataCell(Text(sale?["sale_date"] ?? "-")),
            DataCell(Text(member["employee_id"])),
            DataCell(Text(member["name"] ?? "")),
            DataCell(Text("${sale?["noc"] ?? 0}")),
            DataCell(Text("${sale?["sale"] ?? 0}")),
          ]);
        }),
        // Total row
        DataRow(cells: [
          const DataCell(Text("")),
          const DataCell(Text("")),
          const DataCell(Text("Total")),
          DataCell(Text("$totalNOC")),
          DataCell(Text("$totalSale")),
        ]),
      ],
    );
  }

  Future<void> showDailySalesTable(String formattedDate) async {
    if (members.isEmpty) return; // no team members

    Map<String, Map<String, dynamic>> salesData = {};
    int totalNOC = 0;
    double totalSale = 0;

    // Fetch sales for all members in parallel
    await Future.wait(members.map((m) async {
      String empId = m["empid"].toString();
      String name = m["name"] ?? "";

      Map<String, dynamic> sale =
      await SupabaseHelper.fetchDailySalesByUserAndDate(empId, formattedDate);

      salesData[empId] = {
        "id": empId,
        "name": name,
        "noc": sale["noc"] ?? 0,
        "sale": sale["sale"] ?? 0,
      };

      totalNOC += (sale["noc"] ?? 0) as int;
      totalSale += (sale["sale"] ?? 0) as double;
    }));

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(8),
        child: Container(
          width: double.maxFinite,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Daily Sales for $formattedDate",
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Center(  // <-- CENTER the table horizontally
                    child: SingleChildScrollView(
                      child: DataTable(
                        columnSpacing: 20,
                        headingRowColor:
                        MaterialStateProperty.all(Colors.grey.shade200),
                        columns: const [
                          DataColumn(label: Text("ID")),
                          DataColumn(label: Text("Name")),
                          DataColumn(label: Text("NOC", textAlign: TextAlign.right)),
                          DataColumn(label: Text("Sale", textAlign: TextAlign.right)),
                        ],
                        rows: [
                          ...salesData.values.map((e) {
                            return DataRow(cells: [
                              DataCell(Text(e["id"])),
                              DataCell(
                                SizedBox(
                                  width: 150,
                                  child: Text(
                                    e["name"],
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataCell(Text(
                                "${e["noc"]}",
                                textAlign: TextAlign.right,
                              )),
                              DataCell(Text(
                                "${(e["sale"] as num).toStringAsFixed(1)}",
                                textAlign: TextAlign.right,
                              )),
                            ]);
                          }).toList(),
                          // Total row
                          DataRow(
                            color: MaterialStateProperty.all(Colors.grey.shade300),
                            cells: [
                              const DataCell(Text("")),
                              const DataCell(
                                Text("Total",
                                    style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                              DataCell(Text(
                                "$totalNOC",
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.right,
                              )),
                              DataCell(Text(
                                totalSale.toStringAsFixed(1),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.right,
                              )),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  String formatDate(String date) {
    if (date.isEmpty) return "";

    DateTime d = DateTime.parse(date);

    List months = [
      "Jan","Feb","Mar","Apr","May","Jun",
      "Jul","Aug","Sep","Oct","Nov","Dec"
    ];

    return "${d.day}-${months[d.month - 1]}";
  }

  void showQcNoteDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.white,
          child: SizedBox( // 👈 controls overall size
            width: MediaQuery.of(context).size.width * 0.8,
            child: Padding(
              padding: const EdgeInsets.all(16), // slightly reduced
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  /// 🔥 ICON
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.info_outline,
                      color: Colors.orange,
                      size: 28,
                    ),
                  ),

                  const SizedBox(height: 16),

                  /// 🔥 TITLE
                  const Text(
                    "Important Notice",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// 🔥 MESSAGE
                  const Text(
                    "QC% is calculated with adjustment applied only for Annual Leave (AL).",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// 🔥 BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: zongGreen,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Got it",
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

}

