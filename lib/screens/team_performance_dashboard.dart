import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// 🔷 SAME CONFIG
const String supabaseUrl = "https://jawcwttsecwejxbzvrwa.supabase.co";
const String supabaseApiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imphd2N3dHRzZWN3ZWp4Ynp2cndhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA5Njc1NzgsImV4cCI6MjA4NjU0MzU3OH0.XYmYmpsapFEf5XpBOEN-cIOkC9yL4QdEBOgdXGYfU4E";

final List<String> months = [
  "Jan","Feb","Mar","Apr","May","Jun",
  "Jul","Aug","Sep","Oct","Nov","Dec"
];

class TeamPerformanceDashboard extends StatefulWidget {
  final String? tlName;
  final List<String>? agentIds;

  const TeamPerformanceDashboard({
    Key? key,
    this.tlName,
    this.agentIds,
  }) : super(key: key);

  @override
  State<TeamPerformanceDashboard> createState() =>
      _TeamPerformanceDashboardState();
}

class _TeamPerformanceDashboardState
    extends State<TeamPerformanceDashboard> {

  List<Map<String, dynamic>> salesData = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    await fetchMonthlySales();
    await fetchYearlyScores();

    salesData.sort((a, b) =>
        months.indexOf(a["month"])
            .compareTo(months.indexOf(b["month"]))
    );

    setState(() {
      isLoading = false;
    });
  }

  /// 🔥 FETCH MONTHLY (MULTI AGENT)
  Future<void> fetchMonthlySales() async {

    String url;

    if (widget.agentIds == null) {
      // 🟢 TEAM LEADER MODE
      url =
      "$supabaseUrl/rest/v1/Monthly%20Sale?Team%20Leader=eq.${Uri.encodeComponent(widget.tlName!)}";
    } else {
      // 🟠 FLOOR / SELECTED IDS MODE
      String ids = widget.agentIds!.map((e) => '"$e"').join(",");
      url =
      "$supabaseUrl/rest/v1/Monthly%20Sale?Agent%20ID=in.($ids)";
    }

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
    });

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);

      salesData = data.map<Map<String, dynamic>>((e) {
        return {
          "agent": e["Agent ID"],
          "month": e["Month"],
          "revenue": double.tryParse(e["Final Revenue"].toString()) ?? 0,
          "percentage": double.tryParse(
              e["Percentage Achieved"].toString().replaceAll("%", "")
          ) ?? 0,
        };
      }).toList();
    }
  }
  /// 🔥 FETCH YEARLY (MULTI AGENT MERGE)
  Future<void> fetchYearlyScores() async {

    String url;

    if (widget.agentIds == null) {
      url =
      "$supabaseUrl/rest/v1/yearlyscores?Team%20Leader=eq.${Uri.encodeComponent(widget.tlName!)}";
    } else {
      String ids = widget.agentIds!.map((e) => '"$e"').join(",");
      url =
      "$supabaseUrl/rest/v1/yearlyscores?Agent%20ID=in.($ids)";
    }

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
    });

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      for (var e in data) {
        salesData.add({
          "agent": e["Agent ID"],
          "month": e["Month"],
          "qc": double.tryParse(e["QC Productivity Initial %"].toString()) ?? 0,
          "qa": double.tryParse(e["QA Stats"].toString()) ?? 0,
          "rudeness": double.tryParse(e["Rudeness/Hang up Count"].toString()) ?? 0,
          "kpi": double.tryParse(e["Final KPI"].toString()) ?? 0,
          "commission": double.tryParse(e["Final Service Commission (Rs.) Over Number of Working Days"].toString()) ?? 0,
          "final_commission": double.tryParse(e["Final Service Commission (Rs.) Over Adherence Check"].toString()) ?? 0,
        });
      }
    }
  }
  List<String> getMonths() {
    final m = salesData.map((e) => e["month"].toString()).toSet().toList();
    m.sort((a, b) => months.indexOf(a).compareTo(months.indexOf(b)));
    return m;
  }

  double getVal(String m, String key) {
    final row = salesData.where((e) => e["month"] == m);

    if (row.isEmpty) return 0.0;

    final value = row.first[key];

    if (value == null) return 0.0;

    if (value is double) return value;
    if (value is int) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final m = getMonths();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Team Performance"),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(

          columns: const [
            DataColumn(label: Text("Month")),
            DataColumn(label: Text("Sale Amt")),
            DataColumn(label: Text("Sale %")),
            DataColumn(label: Text("QC %")),
            DataColumn(label: Text("QA %")),
            DataColumn(label: Text("Rude")),
            DataColumn(label: Text("KPI")),
            DataColumn(label: Text("Comm")),
            DataColumn(label: Text("Final Comm")),
          ],

          rows: salesData.map((row) {
            return DataRow(cells: [
              DataCell(Text("${row["agent"]}")),
              DataCell(Text("${row["month"]}")),

              DataCell(Text(row["revenue"].toStringAsFixed(0))),
              DataCell(Text("${row["percentage"].toStringAsFixed(0)}%")),
              DataCell(Text("${row["qc"] ?? 0}%")),
              DataCell(Text("${row["qa"] ?? 0}%")),
              DataCell(Text("${row["rudeness"] ?? 0}")),
              DataCell(Text("${row["kpi"] ?? 0}")),
              DataCell(Text("${row["commission"] ?? 0}")),
              DataCell(Text("${row["final_commission"] ?? 0}")),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}