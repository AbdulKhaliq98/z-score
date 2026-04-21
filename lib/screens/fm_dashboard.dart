import 'package:flutter/material.dart';
import '../services/supabase_helper.dart';

class FMDashboard extends StatefulWidget {
  final String name;
  final String empId;
  final String mobile;

  const FMDashboard({
    super.key,
    required this.name,
    required this.empId,
    required this.mobile,
  });

  @override
  State<FMDashboard> createState() => _FMDashboardState();
}

class _FMDashboardState extends State<FMDashboard> {
  Map<String, Map<String, dynamic>> tlStats = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadFloorData();
  }

  /// 🔥 LIGHTWEIGHT TL SUMMARY (FAST)
  Future<void> loadFloorData() async {
    setState(() => loading = true);

    Map<String, Map<String, dynamic>> temp = {};

    final teamLeaders =
    await SupabaseHelper.getAttendanceForFM(widget.name);

    await Future.wait(teamLeaders.map((tlData) async {
      String tlName = tlData["team_leader"];

      final members =
      await SupabaseHelper.fetchTeamMembers(tlName);

      double totalSale = 0;

      /// ⚡ ONLY SALE (FAST CALL)
      await Future.wait(members.map((m) async {
        String empId = m["empid"];

        final sale =
        await SupabaseHelper.fetchSale3(empId);

        if (sale.isNotEmpty) {
          totalSale += double.tryParse(
              sale[0]["percentage"]
                  .toString()
                  .replaceAll("%", "")) ??
              0;
        }
      }));

      int count = members.length;

      temp[tlName] = {
        "sale": count > 0 ? totalSale / count : 0,
        "agents": count,
      };
    }));

    setState(() {
      tlStats = temp;
      loading = false;
    });
  }

  Widget buildTable() {
    List entries = tlStats.entries.toList();

    entries.sort((a, b) =>
        (b.value["sale"] as num).compareTo(a.value["sale"]));

    return Card(
      margin: const EdgeInsets.all(12),
      child: DataTable(
        columns: const [
          DataColumn(label: Text("Team Leader")),
          DataColumn(label: Text("Sales %")),
          DataColumn(label: Text("Agents")),
          DataColumn(label: Text("")),
        ],
        rows: entries.map<DataRow>((e) {
          return DataRow(cells: [
            DataCell(Text(e.key)),

            DataCell(Text(
                "${e.value["sale"].toStringAsFixed(1)}%")),

            DataCell(Text(e.value["agents"].toString())),

            DataCell(TextButton(
              child: const Text("View Details"),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AgentDetailsScreen(
                      tlName: e.key,
                    ),
                  ),
                );
              },
            )),
          ]);
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("FM Dashboard")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : buildTable(),
    );
  }
}

/// ================= AGENT DETAILS (FULL HEAVY LOGIC HERE) =================

class AgentDetailsScreen extends StatefulWidget {
  final String tlName;

  const AgentDetailsScreen({
    super.key,
    required this.tlName,
  });

  @override
  State<AgentDetailsScreen> createState() =>
      _AgentDetailsScreenState();
}

class _AgentDetailsScreenState
    extends State<AgentDetailsScreen> {
  List agents = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadAgents();
  }

  Future<void> loadAgents() async {
    final members =
    await SupabaseHelper.fetchTeamMembers(widget.tlName);

    List temp = [];

    double monthlyTarget =
    await SupabaseHelper.fetchAdminTarget();

    /// 🔥 BATCH PROCESSING (FASTER)
    for (int i = 0; i < members.length; i += 5) {
      final chunk = members.skip(i).take(5);

      await Future.wait(chunk.map((m) async {
        String empId = m["empid"];
        String name = m["name"];

        final results = await Future.wait([
          SupabaseHelper.fetchAttendance(empId),
          SupabaseHelper.fetchPMR2ByEmpId(empId),
          SupabaseHelper.fetchSale3(empId),
        ]);

        final attendance = results[0];
        final pmr = results[1];
        final sale = results[2];

        int calls = pmr.fold<int>(
            0,
                (sum, row) =>
            sum +
                (int.tryParse(
                    row['final_qc']?.toString() ?? "0") ??
                    0));

        int workingDays = 0;
        int alDays = 0;

        for (var row in attendance) {
          String shift =
              row['shift']?.toString().toLowerCase() ?? "";
          String remarks =
              row['remarks']?.toString().toLowerCase() ??
                  "";

          if (shift != "off" &&
              shift != "al" &&
              !remarks.contains("tc off")) {
            workingDays++;
          }

          if (shift == "al") alDays++;
        }

        double perDayTarget = monthlyTarget / 25;
        double adjustedMonthlyTarget =
            monthlyTarget - (perDayTarget * alDays);

        if (adjustedMonthlyTarget < 1)
          adjustedMonthlyTarget = 1;

        double targetTillDate =
            (adjustedMonthlyTarget / 25) *
                workingDays;

        double qc = targetTillDate > 0
            ? (calls / targetTillDate) * 100
            : 0;

        double salePercent = 0;
        if (sale.isNotEmpty) {
          salePercent = double.tryParse(
              sale[0]["percentage"]
                  .toString()
                  .replaceAll("%", "")) ??
              0;
        }

        temp.add({
          "name": name,
          "qc": qc,
          "sale": salePercent,
          "calls": calls,
        });
      }));
    }

    temp.sort((a, b) =>
        (b["sale"] as num).compareTo(a["sale"]));

    setState(() {
      agents = temp;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
      AppBar(title: Text(widget.tlName)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: agents.length,
        itemBuilder: (_, i) {
          final a = agents[i];

          return ListTile(
            leading:
            CircleAvatar(child: Text("${i + 1}")),
            title: Text(a["name"]),
            subtitle: Text(
                "QC: ${a["qc"].toStringAsFixed(1)}%"),
            trailing: Text(
                "${a["sale"].toStringAsFixed(1)}%"),
          );
        },
      ),
    );
  }
}