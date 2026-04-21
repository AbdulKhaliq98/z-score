import 'package:flutter/material.dart';
import '../services/supabase_helper.dart';
import 'dart:convert';
import 'package:abdul_khaliq/utils/download_helper.dart';
import 'package:csv/csv.dart';

// Team leader colors
const Color zongGreen = Color(0xFF00B140);
const Color zongDarkGreen = Color(0xFF007A33);
const Color tableHeaderBg = Color(0xFFE8F5E9);
const Color tableRowAlt = Color(0xFFF7F9FC);

class StandingsScreen extends StatefulWidget {
  final String loggedInTL;




  const StandingsScreen({super.key, required this.loggedInTL});

  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> with SingleTickerProviderStateMixin {
  Map<String, Map<String, dynamic>> tlStats = {};
  bool loading = true;
  late AnimationController _crownController;
  bool downloading = false;
  double downloadProgress = 0;


  @override
  void initState() {
    super.initState();
    _crownController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    loadFloorData();
  }

  @override
  void dispose() {
    _crownController.dispose();
    super.dispose();
  }

  Future<void> loadFloorData() async {
    setState(() {
      loading = true;
    });

    Map<String, Map<String, dynamic>> temp = {};
    final teamLeaders = await SupabaseHelper.fetchAllTeamLeaders();

    final filteredTeamLeaders = teamLeaders.where((tl) {
      String name = tl["name"]?.toString() ?? "";
      return name != "Javaria Abbasi" && name != "Rozy Sehar";
    }).toList();

    double monthlyTarget = await SupabaseHelper.fetchAdminTarget();

    await Future.wait(filteredTeamLeaders.map((tl) async {
      String tlName = tl["name"];
      final members = await SupabaseHelper.fetchTeamMembers(tlName);

      double totalQc = 0, totalQuality = 0, totalSale = 0, totalHvc = 0;
      int totalCalls = 0, totalUnanswered = 0, totalU = 0;

      await Future.wait(members.map((m) async {
        String empId = m["empid"];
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

        int calls = pmr.fold<int>(0, (sum, row) => sum + (int.tryParse(row['final_qc']?.toString() ?? "0") ?? 0));
        int unanswered = pmr.fold<int>(0, (sum, row) => sum + (int.tryParse(row['not_answered']?.toString() ?? "0") ?? 0));

        int uCount = 0;
        int workingDays = 0;

        for (var row in attendance) {
          String shift = row['shift']?.toString().toLowerCase() ?? "";
          String att = row['attendance']?.toString().toLowerCase() ?? "";
          String remarks = row['remarks']?.toString().toLowerCase() ?? "";

          if (shift != "off" && shift != "al" && !remarks.contains("tc off")) {
            workingDays++;
          }

          if (att == "u") {
            uCount++;
          }
        }

        double perDayTarget = monthlyTarget / 25;

// ✅ Count AL days separately
        int alDays = 0;
        for (var row in attendance) {
          String shift = row['shift']?.toString().toLowerCase() ?? "";
          if (shift == "al") {
            alDays++;
          }
        }

// ✅ Adjust monthly target
        double adjustedMonthlyTarget = monthlyTarget - (perDayTarget * alDays);

// safety
        if (adjustedMonthlyTarget < 1) adjustedMonthlyTarget = 1;

// ✅ Now calculate target till date using workingDays
        double adjustedPerDayTarget = adjustedMonthlyTarget / 25;
        double targetTillDate = adjustedPerDayTarget * workingDays;

// ✅ QC stays same
        double qc = targetTillDate > 0 ? (calls / targetTillDate) * 100 : 0;

        double salePercent = 0;
        if (sale.isNotEmpty) {
          salePercent = double.tryParse(sale[0]["percentage"].toString().replaceAll("%", "")) ?? 0;
        }

        double qslTotal = 0;
        int qslCount = 0;

        int hvcObtained = 0;
        int hvcTotal = 0;

        const String planBase = "26O_310 Appraisal 111824";
        const String planZeroOnly = "27A Staff Related 040221";

        List<String> restrictedWords = ["voc", "discard", "mnp", "8724", "satisf", "fcu"];

        for (var row in qualityCalls) {
          String plan = row["Plan name"]?.toString() ?? "";
          String status = row["Status"]?.toString().toLowerCase() ?? "";
          String comment = (row["Appraisal comment"]?.toString() ?? "").toLowerCase();

          int score = int.tryParse(row["Score"]?.toString() ?? "") ?? 0;

          if (status == "discarded") continue;
          if (comment.contains("fcu")) continue;
          if (comment.contains("discard")) continue;

          if (plan == planBase) {
            qslTotal += score;
            qslCount++;
          } else if (plan == planZeroOnly && score == 0) {
            qslTotal += score;
            qslCount++;
          }

          if (plan != planBase) continue;

          bool restricted = restrictedWords.any((w) => comment.contains(w));
          if (restricted) continue;

          int c = extractNumber(row["Appraisal item40"] ?? "");
          int p = extractNumber(row["Appraisal item41"] ?? "");
          int pa = extractNumber(row["Appraisal item42"] ?? "");
          int a = extractNumber(row["Appraisal item46"] ?? "");

          hvcObtained += (c + p + pa + a);
          hvcTotal += 4;
        }

        double quality = qslCount > 0 ? qslTotal / qslCount : 0;
        double hvc = hvcTotal > 0 ? (hvcObtained * 100.0) / hvcTotal : 0;

        totalCalls += calls;
        totalUnanswered += unanswered;
        totalU += uCount;

        totalQc += qc;
        totalQuality += quality;
        totalSale += salePercent;
        totalHvc += hvc;
      }).toList());

      int count = members.length;

      temp[tlName] = {
        "calls": totalCalls,
        "qc": count > 0 ? totalQc / count : 0,
        "quality": count > 0 ? totalQuality / count : 0,
        "sale": count > 0 ? totalSale / count : 0,
        "hvc": count > 0 ? totalHvc / count : 0,
        "unanswered": totalUnanswered,
        "u": totalU,
        "agents": count, // ✅ NEW FIELD
      };
    }).toList());

    setState(() {
      tlStats = temp;
      loading = false;
    });
  }

  Color getMetricColor(String key, num value) {
    switch (key) {
      case "qc":
      case "quality":
      case "sale":
      case "hvc":
        if (value >= 90) return Colors.green;
        if (value >= 70) return Colors.orange;
        return Colors.red;
      case "u":
      case "unanswered":
        if (value == 0) return Colors.green;
        if (value <= 3) return Colors.orange;
        return Colors.red;
      default:
        return Colors.grey[800]!;
    }
  }

  Widget buildTable(String title, String key, {bool isPercent = false}) {
    List entries = tlStats.entries.toList();

    entries.sort((a, b) {
      if (key == "u" || key == "unanswered") {
        return (a.value[key] as num).compareTo(b.value[key] as num);
      } else {
        return (b.value[key] as num).compareTo(a.value[key] as num);
      }
    });

    num bestValue = entries.first.value[key];

    // ✅ COLUMN NAME LOGIC
    String valueColumnName = key == "calls" ? "Calls" : title;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: zongDarkGreen,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 32,
              dataRowHeight: 40,
              columnSpacing: 16,
              headingRowColor: MaterialStateProperty.all(tableHeaderBg),
              columns: [
                const DataColumn(
                    label: Text("Team Leader",
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                DataColumn(
                    label: Text(valueColumnName,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                const DataColumn(
                    label: Text("Agents",
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
              ],
              rows: entries.map<DataRow>((e) {
                bool isMe = e.key == widget.loggedInTL;
                num value = e.value[key] as num;
                int agents = e.value["agents"] ?? 0;

                return DataRow(
                  color: MaterialStateProperty.all(
                    isMe ? zongGreen.withOpacity(0.15) : tableRowAlt,
                  ),
                  cells: [
                    DataCell(Row(
                      children: [
                        Text(
                          e.key,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                        if (value == bestValue)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.emoji_events, color: Colors.amber, size: 16),
                          ),
                      ],
                    )),
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPercent ? "${value.toStringAsFixed(1)}%" : "$value",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: getMetricColor(key, value),
                          ),
                        ),
                        if (isPercent)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: LinearProgressIndicator(
                              value: (value / 100).clamp(0, 1),
                              color: getMetricColor(key, value),
                              backgroundColor: Colors.grey[300],
                              minHeight: 6,
                            ),
                          ),
                      ],
                    )),
                    DataCell(Text(
                      agents.toString(),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    )),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fb),
      appBar: AppBar(
        title: const Text(
          "Your Standings",
          style: TextStyle(letterSpacing: 0.5, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: "Download CSV",
            onPressed: downloadCSV,
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [zongGreen, zongDarkGreen],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 4,
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator(color: zongGreen))
          : Stack(
        children: [
          RefreshIndicator(
            onRefresh: loadFloorData,
            color: zongGreen,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: buildTable("Calls", "calls")),
                      const SizedBox(width: 12),
                      Expanded(child: buildTable("QC %", "qc", isPercent: true)),
                      const SizedBox(width: 12),
                      Expanded(child: buildTable("Quality", "quality", isPercent: true)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: buildTable("Sales", "sale", isPercent: true)),
                      const SizedBox(width: 12),
                      Expanded(child: buildTable("HVC", "hvc", isPercent: true)),
                      const SizedBox(width: 12),
                      Expanded(child: buildTable("Unanswered", "unanswered")),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: buildTable("U's", "u")),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 🔻 DOWNLOAD OVERLAY
          if (downloading)
            Container(
              color: Colors.black.withOpacity(0.4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Downloading...",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: downloadProgress),
                      const SizedBox(height: 8),
                      Text("${(downloadProgress * 100).toInt()}%"),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  int extractNumber(dynamic value) {
    if (value == null) return 0;
    final match = RegExp(r'\d+').firstMatch(value.toString());
    return match != null ? int.parse(match.group(0)!) : 0;
  }

  void downloadCSV() async {
    if (tlStats.isEmpty) return;

    setState(() {
      downloading = true;
      downloadProgress = 0;
    });

    List<List<String>> csvData = [
      ["Z-Score"],
      ["A Project by Abdul Khaliq"],
      [],
      [
        "Team Leader",
        "Calls",
        "QC%",
        "Quality",
        "Sales",
        "HVC",
        "Unanswered Calls",
        "U's"
      ]
    ];

    tlStats.forEach((tl, data) {
      csvData.add([
        tl,
        data["calls"].toString(),
        data["qc"].toStringAsFixed(1),
        data["quality"].toStringAsFixed(1),
        data["sale"].toStringAsFixed(1),
        data["hvc"].toStringAsFixed(1),
        data["unanswered"].toString(),
        data["u"].toString(),
      ]);
    });

    String csv = const ListToCsvConverter().convert(csvData);
    final bytes = utf8.encode(csv);

    // ✅ ONE LINE HANDLE ALL PLATFORMS
    downloadFile(bytes, "Z-Score Standings.csv");

    setState(() {
      downloading = false;
    });
  }
}