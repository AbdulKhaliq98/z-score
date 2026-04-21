import 'package:flutter/material.dart';
import 'package:abdul_khaliq/services/supabase_helper.dart';
import 'delete_screen.dart';

class AdminDashboard extends StatelessWidget {
  final String empId;
  final String name;
  final String mobile;

  const AdminDashboard({
    super.key,
    required this.empId,
    required this.name,
    required this.mobile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.redAccent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          Text("Welcome, $name 👑",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),

          const SizedBox(height: 20),

          _buildOption(context, "Attendance", "Attendance1"),
          _buildOption(context, "PMR", "PMR2"),
          _buildOption(context, "Sale", "Sale3"),
          _buildOption(context, "Daily Sales", "daily_sales"),
          _buildOption(context, "Employees", "employees"),
          _buildOption(context, "Notifications", "notifications"),
          _buildOption(context, "Quality Calls", "quality_calls"),
        ],
      ),
    );
  }

  Widget _buildOption(BuildContext context, String title, String table) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () => _showActionDialog(context, table, title),
      ),
    );
  }

  // 🔥 ASK UPDATE OR DELETE
  void _showActionDialog(BuildContext context, String table, String title) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: const Text("What do you want to do?"),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              if (table == "Attendance1") {
                await SupabaseHelper.pickAndUploadAttendance(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Update not implemented for this table")),
                );
              }
            },
            child: const Text("Update"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _openDeleteScreen(context, table, title);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  // 🔥 OPEN DELETE SCREEN
  void _openDeleteScreen(BuildContext context, String table, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DeleteScreen(table: table, title: title),
      ),
    );
  }
}