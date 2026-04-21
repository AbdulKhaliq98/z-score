import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import '../services/supabase_helper.dart';

class UploadDataScreen extends StatefulWidget {
  const UploadDataScreen({super.key});

  @override
  State<UploadDataScreen> createState() => _UploadDataScreenState();
}

class _UploadDataScreenState extends State<UploadDataScreen> {

  bool uploading = false;

  // =========================
  // SALE UPLOAD
  // =========================

  Future<void> uploadSaleFile() async {

    try {

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );

      if (result == null) return;

      Uint8List fileBytes = result.files.first.bytes!;
      String fileName = result.files.first.name;

      setState(() {
        uploading = true;
      });

      /// Extract Date
      String date = extractDateFromFilename(fileName);

      /// Prevent duplicate upload
      bool exists = await SupabaseHelper.checkSaleDateExists(date);

      if (exists) {

        setState(() {
          uploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Sale for $date already uploaded")),
        );

        return;
      }

      final excel = Excel.decodeBytes(fileBytes);
      final sheet = excel.tables.values.first;

      Map<String, int> col = {};

      for (int i = 0; i < sheet!.rows.first.length; i++) {

        String? header = sheet.rows.first[i]?.value?.toString().trim();

        if (header == null) continue;

        if (header == "Agent ID") col["empid"] = i;
        if (header == "Agent Name") col["name"] = i;
        if (header == "Batch") col["batch"] = i;
        if (header == "Team leader") col["team_leader"] = i;
        if (header == "Report To") col["fm"] = i;

        if (header.contains("Final")) col["final_sale"] = i;
        if (header.contains("Percentage")) col["percentage"] = i;
      }

      List<Map<String, dynamic>> rows = [];

      for (int i = 1; i < sheet.rows.length; i++) {

        var row = sheet.rows[i];

        var empid = row[col["empid"]!]?.value?.toString();

        if (empid == null || empid.trim().isEmpty) continue;

        /// Ignore summary rows
        if (empid.toLowerCase().contains("total")) continue;

        rows.add({
          "empid": empid,
          "name": row[col["name"]!]?.value?.toString(),
          "batch": row[col["batch"]!]?.value?.toString(),
          "team_leader": row[col["team_leader"]!]?.value?.toString(),
          "fm": row[col["fm"]!]?.value?.toString(),
          "final_sale": row[col["final_sale"]!]?.value,
          "percentage": row[col["percentage"]!]?.value,
          "date": date,
          "mo": null
        });
      }

      bool success = await SupabaseHelper.insertBulkSales(rows);

      setState(() {
        uploading = false;
      });

      if (success) {

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${rows.length} agents uploaded")),
        );

      } else {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Upload failed")),
        );

      }

    } catch (e) {

      setState(() {
        uploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );

    }
  }

  // =========================
  // ATTENDANCE UPLOAD
  // =========================

  Future<void> uploadAttendanceFile() async {

    try {

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );

      if (result == null) return;

      setState(() {
        uploading = true;
      });

      Uint8List fileBytes = result.files.first.bytes!;

      final excel = Excel.decodeBytes(fileBytes);

      final sheet = excel.tables["CSO"];

      if (sheet == null) {
        throw Exception("CSO sheet not found");
      }

      /// Extract date
      String date = "";

      for (var cell in sheet.rows[0]) {

        if (cell?.value is DateTime) {
          date = (cell!.value as DateTime).toIso8601String().split("T")[0];
          break;
        }

      }

      /// Prevent duplicate upload
      bool exists = await SupabaseHelper.checkAttendanceDateExists(date);

      if (exists) {

        setState(() {
          uploading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Attendance for $date already uploaded")),
        );

        return;
      }

      /// Header row
      List headers = sheet.rows[1];

      Map<String, int> col = {};

      for (int i = 0; i < headers.length; i++) {

        String? h = headers[i]?.value?.toString().trim();

        if (h == null) continue;

        if (h == "ID") col["empid"] = i;
        if (h == "Name") col["name"] = i;
        if (h == "Batch") col["batch"] = i;
        if (h == "Team Leader*") col["team_leader"] = i;
        if (h == "Report To") col["fm"] = i;
        if (h == "Manager Operation") col["mo"] = i;
        if (h == "Attendance") col["attendance"] = i;
        if (h == "Comments") col["remarks"] = i;

        if (["Mon","Tue","Wed","Thu","Fri","Sat","Sun"].contains(h)) {
          col["shift"] = i;
        }
      }

      List<Map<String,dynamic>> rows = [];

      for (int i = 2; i < sheet.rows.length; i++) {

        var row = sheet.rows[i];

        var empid = row[col["empid"]!]?.value?.toString();

        /// Ignore empty rows
        if (empid == null || empid.trim().isEmpty) continue;

        /// Ignore summary rows
        if (empid.toLowerCase().contains("total")) continue;

        rows.add({
          "empid": empid,
          "name": row[col["name"]!]?.value?.toString(),
          "team_leader": row[col["team_leader"]!]?.value?.toString(),
          "fm": row[col["fm"]!]?.value?.toString(),
          "batch": row[col["batch"]!]?.value?.toString(),
          "shift": row[col["shift"]!]?.value?.toString(),
          "attendance": row[col["attendance"]!]?.value?.toString(),
          "remarks": row[col["remarks"]!]?.value?.toString(),
          "date": date,
          "mo": row[col["mo"]!]?.value?.toString()
        });
      }

      bool success = await SupabaseHelper.insertBulkAttendance(rows);

      setState(() {
        uploading = false;
      });

      if(success){

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${rows.length} attendance uploaded")),
        );

      }

    } catch(e){

      setState(() {
        uploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );

    }

  }

  // =========================
  // DATE FROM SALE FILENAME
  // =========================

  String extractDateFromFilename(String filename) {

    final regex = RegExp(r'till\s(\d{2})\w*-(\w+)(\d{4})');

    final match = regex.firstMatch(filename);

    if (match == null) return "";

    final day = match.group(1);
    final monthName = match.group(2);
    final year = match.group(3);

    final months = {
      "January": "01",
      "February": "02",
      "March": "03",
      "April": "04",
      "May": "05",
      "June": "06",
      "July": "07",
      "August": "08",
      "September": "09",
      "October": "10",
      "November": "11",
      "December": "12"
    };

    final month = months[monthName] ?? "01";

    return "$year-$month-$day";
  }

  // =========================
  // UI
  // =========================

  Widget buildUploadButton({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.blue),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildGrid(List<Widget> children) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      childAspectRatio: 2.1,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text("Upload Data")),

      body: Stack(
        children: [

          Padding(
            padding: const EdgeInsets.all(14),
            child: buildGrid([
              buildUploadButton(
                title: "Sale",
                icon: Icons.trending_up,
                onTap: uploadSaleFile,
              ),
              buildUploadButton(
                title: "Attendance",
                icon: Icons.people,
                onTap: uploadAttendanceFile,
              ),
            ]),
          ),

          if (uploading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            )

        ],
      ),
    );
  }
}