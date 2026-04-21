import 'package:flutter/material.dart';
import 'team_performance_dashboard.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TLYearlyPerformanceScreen extends StatefulWidget {
  final String tlName;

  const TLYearlyPerformanceScreen({Key? key, required this.tlName})
      : super(key: key);

  @override
  State<TLYearlyPerformanceScreen> createState() =>
      _TLYearlyPerformanceScreenState();
}

class _TLYearlyPerformanceScreenState
    extends State<TLYearlyPerformanceScreen> {

  bool isTeamMode = true;

  List<String> allAgents = [];
  List<String> selectedAgents = [];

  @override
  void initState() {
    super.initState();
    fetchAgents();
  }

  Future<void> fetchAgents() async {

    String url =
        "$supabaseUrl/rest/v1/Monthly%20Sale?select=Agent%20ID";

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
    });

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      allAgents = data
          .map((e) => e["Agent ID"].toString())
          .toSet()
          .toList(); // UNIQUE IDS ONLY
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Yearly Performance"),
        backgroundColor: Colors.green,
      ),
      body: Column(
        children: [

          /// 🔥 MODE SWITCH
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      isTeamMode ? Colors.green : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        isTeamMode = true;
                        selectedAgents.clear();
                      });
                    },
                    child: const Text("My Team"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      !isTeamMode ? Colors.green : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        isTeamMode = false;
                        selectedAgents.clear();
                      });
                    },
                    child: const Text("Floor"),
                  ),
                ),
              ],
            ),
          ),

          /// 🔥 MULTI SELECT (ONLY FLOOR)
          Expanded(
            child: isTeamMode
                ? const Center(
              child: Text(
                "Showing full team data",
                style: TextStyle(fontSize: 16),
              ),
            )
                : ListView(
              children: allAgents.map((id) {
                return CheckboxListTile(
                  title: Text("Agent $id"),
                  value: selectedAgents.contains(id),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        if (!selectedAgents.contains(id)) {
                          selectedAgents.add(id);
                        }
                      } else {
                        selectedAgents.remove(id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),

          /// 🔥 VIEW BUTTON
          Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton(
              onPressed: () {

                List<String> idsToShow;

                if (isTeamMode) {
                  idsToShow = allAgents;
                } else {
                  idsToShow = selectedAgents;
                }

                if (idsToShow.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Select at least one agent")),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TeamPerformanceDashboard(
                      tlName: widget.tlName,
                      agentIds: isTeamMode ? null : idsToShow,
                    ),
                  ),
                );
              },
              child: const Text("View Performance"),
            ),
          )
        ],
      ),
    );
  }
}