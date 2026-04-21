import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import 'dart:io';
import 'package:flutter/material.dart';

class SupabaseHelper {

  static const String supabaseUrl = "https://jawcwttsecwejxbzvrwa.supabase.co";

  static const String supabaseApiKey =
      "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imphd2N3dHRzZWN3ZWp4Ynp2cndhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA5Njc1NzgsImV4cCI6MjA4NjU0MzU3OH0.XYmYmpsapFEf5XpBOEN-cIOkC9yL4QdEBOgdXGYfU4E";


  // =========================
  // GENERIC REQUEST FUNCTION
  // =========================

  static Future<List<dynamic>> executeArrayRequest(String url) async {
    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception(response.body);
    }
  }

  // =========================
  // FETCH FUNCTIONS
  // =========================

  static Future<List<Map<String, dynamic>>> fetchAttendance(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/Attendance1?empid=eq.$empId&select=date,attendance,remarks,shift&order=date.desc&limit=1000";

    final response = await executeArrayRequest(url);

    // Cast each item to Map<String, dynamic>
    return List<Map<String, dynamic>>.from(response.map((e) => e as Map<String, dynamic>));
  }

  static Future<List<dynamic>> fetchPMR(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/PMR2?empid=eq.$empId&select=*&order=date.desc&limit=1000";

    return await executeArrayRequest(url);
  }

  static Future<List<dynamic>> fetchSale(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/Sale3?empid=eq.$empId&select=*&order=date.desc&limit=1";

    return await executeArrayRequest(url);
  }

  static Future<List<dynamic>> fetchSale3(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/Sale3?empid=eq.${empId.trim()}&select=percentage,date&order=date.desc&limit=1";

    return await executeArrayRequest(url);
  }

  static Future<List<dynamic>> fetchQualityCalls(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/quality_calls?Appraisee=eq.$empId&select=*&limit=1000";

    return await executeArrayRequest(url);
  }

  // =========================
  // ADMIN TARGET
  // =========================

  static Future<double> fetchAdminTarget() async {

    String url =
        "$supabaseUrl/rest/v1/admin?select=target&limit=1";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        return (data[0]["target"] ?? 0).toDouble();
      }

      return 0;

    } else {
      throw Exception("Failed to load target");
    }
  }
  // =========================
  // DELETE BY DATES
  // =========================



  // =========================
  // CHECK USER LOGIN
  // =========================

  static Future<Map<String, dynamic>> checkUserAndGetDetails(
      String empId, String mobile) async {

    String url =
        "$supabaseUrl/rest/v1/employees?employee_id=eq.$empId&mobile=eq.$mobile&select=employee_id,access_code,role,name";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        return data[0];
      } else {
        throw Exception("User not found");
      }

    } else {
      throw Exception("Login failed");
    }
  }

  // =========================
  // TEAM LEADER SALE
  // =========================

  static Future<List<dynamic>> fetchSale3ForTL(
      String tlName, String member) async {

    String url = "$supabaseUrl/rest/v1/Sale3?team_leader=eq.$tlName";

    if (member != "All") {
      url += "&empid=eq.$member";
    }

    url += "&select=*&order=date.desc&limit=1";

    return await executeArrayRequest(url);
  }

  // =========================
  // FETCH ACTIVE SWAPS
  // =========================

  static Future<List<dynamic>> fetchActiveSwaps(String empId) async {

    String today = DateTime.now().toIso8601String().split("T")[0];

    String url =
        "$supabaseUrl/rest/v1/swap_requests?swap_date=gte.$today&status=eq.pending&select=*";

    return await executeArrayRequest(url);
  }

  // =========================
  // ADD SWAP REQUEST
  // =========================

  static Future<bool> addSwapRequest(
      String empId,
      String empName,
      Map myShift,
      List requiredShifts,
      String swapDate,
      String phoneNumber) async {

    String url = "$supabaseUrl/rest/v1/swap_requests";

    Map body = {
      "emp_id": empId,
      "emp_name": empName,
      "my_shift": myShift,
      "required_shifts": requiredShifts,
      "swap_date": swapDate,
      "phone_number": phoneNumber
    };

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );

    return response.statusCode == 201;
  }

  // =========================
  // ACCEPT SWAP
  // =========================

  static Future<bool> acceptSwapRequest(String requestId) async {

    String url =
        "$supabaseUrl/rest/v1/swap_requests?id=eq.$requestId";

    Map body = {
      "status": "accepted"
    };

    final response = await http.patch(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );

    return response.statusCode == 204 || response.statusCode == 200;
  }

  // =========================
  // FETCH NOTIFICATIONS
  // =========================

  static Future<List<dynamic>> getNotifications() async {

    String url =
        "$supabaseUrl/rest/v1/notifications?select=*&order=created_at.desc";

    return await executeArrayRequest(url);
  }

  // =========================
  // FETCH TEAM MEMBERS
  // =========================

  static Future<List<dynamic>> fetchTeamMembers(String teamLeader) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?select=empid,name&team_leader=eq.$teamLeader";

    List data = await executeArrayRequest(url);

    // remove duplicates
    final Map<String, dynamic> unique = {};

    for (var row in data) {
      unique[row["empid"]] = row;
    }

    return unique.values.toList();
  }

  // =========================
  // FETCH SALE BY EMPID
  // =========================

  static Future<List<dynamic>> fetchSaleByEmpId(String empId) async {

    String url =
        "$supabaseUrl/rest/v1/Sale3?empid=eq.$empId&select=percentage";

    return await executeArrayRequest(url);
  }
  // =========================
  // ADD DAILY SALE
  // =========================

  static Future<bool> addDailySale(
      String userId,
      String name,
      double sale,
      int noc,
      String saleDate) async {

    String url = "$supabaseUrl/rest/v1/daily_sales";

    Map body = {
      "user_id": userId,
      "name": name,
      "sale": sale,
      "noc": noc,
      "sale_date": saleDate
    };

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
        "Prefer": "return=minimal"
      },
      body: jsonEncode(body),
    );

    return response.statusCode == 201;
  }

  // =========================
  // EMPLOYEES BY TEAM LEADER
  // =========================

  static Future<List<dynamic>> getEmployeesByTeamLeader(String teamLeaderId) async {

    String url =
        "$supabaseUrl/rest/v1/employees?team_leader=eq.$teamLeaderId";

    return await executeArrayRequest(url);
  }

  // =========================
  // DAILY SALES BY USER + DATE
  // =========================



  // =========================
  // PMR2 DATA BY EMPID
  // =========================

  static Future<List<dynamic>> fetchPMR2ByEmpId(String empId) async {

    String url =
        "$supabaseUrl/rest/v1/PMR2?empid=eq.$empId&select=final_qc,session_adjust,offcall_adj,not_answered, date";

    return await executeArrayRequest(url);
  }

  // =========================
  // ATTENDANCE BY EMPID
  // =========================

  static Future<List<dynamic>> fetchAttendanceByEmpId(String empId) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?empid=eq.$empId&select=shift";

    return await executeArrayRequest(url);
  }

  // =========================
  // LATEST ATTENDANCE DATE
  // =========================

  static Future<String> fetchLatestAttendanceDate(String empId) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?empid=eq.$empId&select=date&order=date.desc&limit=1";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        return data[0]["date"] ?? "";
      }

      return "";

    } else {
      throw Exception("Failed to fetch date");
    }
  }

  // =========================
  // DAILY SALE FOR USER
  // =========================

  static Future<Map<String, dynamic>?> getDailySaleForUser(
      String userId, String date) async {

    String url =
        "$supabaseUrl/rest/v1/daily_sales?user_id=eq.$userId&sale_date=eq.$date";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        return data[0];
      }

      return null;

    } else {
      throw Exception("Error fetching daily sale");
    }
  }

  // =========================
  // UPDATE LOGIN TRACKING
  // =========================

  static Future<void> updateLoginTracking(String employeeId) async {

    String url =
        "$supabaseUrl/rest/v1/employees?employee_id=eq.$employeeId";

    String currentTime = DateTime.now().toIso8601String();

    Map body = {
      "last_login": currentTime,
      "login_count": 1
    };

    await http.patch(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
        "Prefer": "return=minimal"
      },
      body: jsonEncode(body),
    );
  }

  // =========================
  // ATTENDANCE FOR FM
  // =========================

  static Future<List<dynamic>> getAttendanceForFM(String fmName) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?fm=eq.$fmName";

    return await executeArrayRequest(url);
  }

  // =========================
  // DATES FOR FM
  // =========================

  static Future<List<dynamic>> getDatesForFM(String fmName) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?select=date&fm=eq.$fmName&order=date.asc";

    return await executeArrayRequest(url);
  }

  // =========================
  // PMR DATA FOR FM
  // =========================

  static Future<List<dynamic>> getPMRDataForFM(String fmName) async {

    String url =
        "$supabaseUrl/rest/v1/PMR2?fm=eq.$fmName";

    return await executeArrayRequest(url);
  }

  // =========================
  // ADMIN TARGET
  // =========================

  static Future<double> getAdminTarget() async {

    String url = "$supabaseUrl/rest/v1/admin";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json"
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      if (data.isNotEmpty) {
        return (data[0]["target"] ?? 0).toDouble();
      }

      return 0;

    } else {
      throw Exception("Failed to fetch admin target");
    }
  }
// =========================
// CHECK USER LOGIN & FETCH ACCESS CODE + ROLE
// =========================
  static Future<Map<String, dynamic>> checkUserAndGetAccessCode(
      String empId, String mobile) async {

    String url =
        "$supabaseUrl/rest/v1/employees?employee_id=eq.$empId&mobile=eq.$mobile&select=employee_id,access_code,role";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      if (data.isNotEmpty) {
        return data[0]; // returns {employee_id: ..., access_code: ..., role: ...}
      } else {
        throw Exception("User not found");
      }
    } else {
      throw Exception("Failed to fetch user");
    }
  }

// Fetch last 30 days of performance history for an employee
  static Future<List<Map<String, dynamic>>> fetchPerformanceHistory(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/performance_history?empid=eq.${empId.trim()}&select=*&order=date.asc&limit=30";

    // Use your existing helper function to get the array and convert to List<Map>
    List<dynamic> rawData = await executeArrayRequest(url);

    return List<Map<String, dynamic>>.from(rawData);
  }

  static Future<void> saveDailyPerformance({
    required String empId,
    required double quality,
    required double qc,
    required double sale,
    required double pmr,
    required int calls,
  }) async {
    try {
      final dateToday = DateTime.now().toIso8601String().split('T')[0]; // YYYY-MM-DD

      // 1️⃣ Check if today's data already exists
      String checkUrl =
          "$supabaseUrl/rest/v1/performance_history?empid=eq.$empId&date=eq.$dateToday&select=id";

      List<dynamic> existing = await executeArrayRequest(checkUrl);

      if (existing.isNotEmpty) {
        print("Performance for today already exists. Skipping insert.");
        return; // exit function — don't insert duplicate
      }

      // 2️⃣ If not exists, insert new record
      String url = "$supabaseUrl/rest/v1/performance_history";

      Map<String, dynamic> body = {
        "empid": empId,
        "date": dateToday,
        "quality": quality,
        "qc": qc,
        "sale": sale,
        "pmr": pmr,
        "calls": calls,
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {
          "apikey": supabaseApiKey,
          "Authorization": "Bearer $supabaseApiKey",
          "Content-Type": "application/json",
          "Prefer": "return=minimal", // don't return inserted rows
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 201) {
        print("Daily performance saved successfully!");
      } else {
        print(
            "Error saving daily performance: ${response.statusCode} ${response.body}");
      }
    } catch (e) {
      print("Exception while saving daily performance: $e");
    }
  }

  static Future<Map<String, dynamic>> fetchLeaderboard() async {
    String saleUrl = "$supabaseUrl/rest/v1/Sale3?select=empid,name,percentage,team_leader,final_sale,date&date=not.is.null&order=date.desc&limit=500";

    final saleData = await executeArrayRequest(saleUrl);

    if (saleData.isEmpty) return {"latestDate": null, "data": []};

    List filteredData = saleData
        .where((s) => s["team_leader"] != "Javaria Abbasi - 3101")
        .toList();

    List<Map<String, dynamic>> datedData = [];
    for (var s in filteredData) {
      if (s['date'] == null) continue;
      String dateStr = s['date'].toString().trim(); // remove hidden spaces
      if (dateStr.isEmpty) continue;

      try {
        DateTime dt = DateTime.parse(dateStr); // parse the date safely
        datedData.add({...s, 'parsedDate': dt});
      } catch (e) {
        print("Skipping invalid date: $dateStr");
      }
    }

    if (datedData.isEmpty) return {"latestDate": null, "data": []};

    // Latest date
    DateTime latestDate = datedData
        .map((e) => e['parsedDate'] as DateTime)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    List latestData = datedData.where((e) {
      DateTime d = e['parsedDate'] as DateTime;
      return d.year == latestDate.year &&
          d.month == latestDate.month &&
          d.day == latestDate.day;
    }).toList();

    if (latestData.isEmpty) return {"latestDate": null, "data": []};

    latestData.sort((a, b) {
      double saleB = double.tryParse(
          b["final_sale"].toString().replaceAll(",", "").replaceAll("Rs", "").trim()) ??
          0;
      double saleA = double.tryParse(
          a["final_sale"].toString().replaceAll(",", "").replaceAll("Rs", "").trim()) ??
          0;
      return saleB.compareTo(saleA);
    });

    List top5 = latestData.take(5).toList();

    List result = top5.map((s) => {
      "empid": s["empid"],
      "name": s["name"],
      "percentage": double.tryParse(
          s["percentage"].toString().replaceAll('%', '')) ??
          0.0,
      "team_leader": s["team_leader"],
      "final_sale": double.tryParse(
          s["final_sale"].toString().replaceAll(",", "").replaceAll("Rs", "").trim()) ??
          0.0,
    }).toList();

    return {
      "latestDate": latestDate.toIso8601String().split('T')[0],
      "data": result,
    };
  }

  static Future<List<dynamic>> fetchYearlyPerformance() async {

    String saleUrl = "$supabaseUrl/rest/v1/Sale3?select=empid,name,percentage,team_leader";

    final saleData = await executeArrayRequest(saleUrl);

    print("Raw saleData: $saleData");

    List filteredData = saleData
        .where((s) => s["team_leader"] != "Javaria Abbasi - 3101")
        .toList();

    filteredData.sort((a, b) {
      double pb = double.tryParse(b["percentage"].toString().replaceAll('%', '')) ?? 0;
      double pa = double.tryParse(a["percentage"].toString().replaceAll('%', '')) ?? 0;
      return pb.compareTo(pa);
    });

    List top5 = filteredData.take(5).toList();

    List result = [];

    for (var s in top5) {
      result.add({
        "empid": s["empid"],
        "name": s["name"],
        "percentage": double.tryParse(
            s["percentage"].toString().replaceAll('%', '')) ??
            0.0,
        "team_leader": s["team_leader"],
      });
    }

    print("Final leaderboard result: $result");

    return result;
  }

  static Future<List<dynamic>> fetchTeamSales(String tlName) async {

    String url =
        "$supabaseUrl/rest/v1/Sale3?team_leader=eq.$tlName&select=*";

    return await executeArrayRequest(url);

  }

  static Future<void> saveTeamLeaderSnapshot({

    required String tlEmpId,
    required String tlName,
    required int calls,
    required double qc,
    required double quality,
    required double sale,
    required double hvc,
    required int unanswered,
    required int uCount,

  }) async {

    final dateToday = DateTime.now().toIso8601String().split("T")[0];

    /// Check existing record

    String checkUrl =
        "$supabaseUrl/rest/v1/team_leader_history?tl_empid=eq.$tlEmpId&date=eq.$dateToday&select=id";

    List existing = await executeArrayRequest(checkUrl);

    Map body = {

      "tl_empid": tlEmpId,
      "tl_name": tlName,
      "date": dateToday,

      "calls": calls,
      "qc_percent": qc,
      "quality": quality,
      "sales_percent": sale,
      "hvc": hvc,

      "unanswered": unanswered,
      "u_count": uCount

    };

    if(existing.isEmpty){

      /// INSERT

      String url="$supabaseUrl/rest/v1/team_leader_history";

      await http.post(
          Uri.parse(url),
          headers:{
            "apikey":supabaseApiKey,
            "Authorization":"Bearer $supabaseApiKey",
            "Content-Type":"application/json"
          },
          body:jsonEncode(body)
      );

    }else{

      /// UPDATE

      String id=existing[0]["id"];

      String url="$supabaseUrl/rest/v1/team_leader_history?id=eq.$id";

      await http.patch(
          Uri.parse(url),
          headers:{
            "apikey":supabaseApiKey,
            "Authorization":"Bearer $supabaseApiKey",
            "Content-Type":"application/json"
          },
          body:jsonEncode(body)
      );
    }
  }

  static Future<List<Map<String,dynamic>>> fetchTLHistory(String tlEmpId) async {

    String url=
        "$supabaseUrl/rest/v1/team_leader_history?tl_empid=eq.$tlEmpId&select=*&order=date.asc&limit=30";

    List data=await executeArrayRequest(url);

    return List<Map<String,dynamic>>.from(data);
  }

  // =========================
// BULK INSERT SALES (UPLOAD EXCEL)
// =========================

  static Future<bool> insertBulkSales(List<Map<String, dynamic>> salesData) async {

    String url = "$supabaseUrl/rest/v1/Sale3";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
        "Prefer": "return=minimal"
      },
      body: jsonEncode(salesData),
    );

    return response.statusCode == 201;
  }

  // =========================
// CHECK SALE DATE EXISTS
// =========================

  static Future<bool> checkSaleDateExists(String date) async {

    String url =
        "$supabaseUrl/rest/v1/Sale3?date=eq.$date&select=id&limit=1";

    List data = await executeArrayRequest(url);

    return data.isNotEmpty;
  }

  // =========================
// BULK INSERT ATTENDANCE
// =========================

  static Future<bool> insertBulkAttendance(List<Map<String, dynamic>> data) async {

    String url = "$supabaseUrl/rest/v1/Attendance1";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
        "Prefer": "return=minimal"
      },
      body: jsonEncode(data),
    );

    return response.statusCode == 201;
  }
  static Future<bool> checkAttendanceDateExists(String date) async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1?date=eq.$date&select=id&limit=1";

    List data = await executeArrayRequest(url);

    return data.isNotEmpty;
  }
// =========================
// PMR2 BY TEAM LEADER (CALL TREND)
// =========================

  static Future<List<dynamic>> fetchPMR2ByTeamLeader(String teamLeader) async {

    String url =
        "$supabaseUrl/rest/v1/PMR2?team_leader=eq.$teamLeader&select=date,final_qc&limit=5000";

    return await executeArrayRequest(url);
  }

  static Future<List<dynamic>> fetchSalesByTeamLeader(String teamLeader) async {

    String url =
        "$supabaseUrl/rest/v1/Sale3?team_leader=eq.$teamLeader&select=date,percentage&limit=5000";

    return await executeArrayRequest(url);
  }

  static Future<List<dynamic>> fetchAllQualityCalls() async {

    String url =
        "$supabaseUrl/rest/v1/quality_calls?select=*&limit=5000";

    return await executeArrayRequest(url);
  }
  static Future<Map<String, dynamic>?> getDailySalesByUserAndDate(
      String userId, String saleDate) async {
    String url =
        "$supabaseUrl/rest/v1/daily_sales?user_id=eq.$userId&sale_date=eq.$saleDate";

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
      "Content-Type": "application/json",
    });

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      if (data.isNotEmpty) {
        return Map<String, dynamic>.from(data.first);
      } else {
        return null; // no data for this date
      }
    } else {
      throw Exception("Failed to fetch daily sales: ${response.statusCode}");
    }
  }

  // Supabase helper
  static Future<Map<String, dynamic>> fetchDailySalesByUserAndDate(
      String userId, String saleDate) async {
    String url = "$supabaseUrl/rest/v1/daily_sales?user_id=eq.$userId&sale_date=eq.$saleDate";

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
      "Content-Type": "application/json",
    });

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      if (data.isNotEmpty) {
        return {
          "noc": data[0]["noc"] ?? 0,
          "sale": data[0]["sale"] ?? 0,
        };
      }
    }
    return {"noc": 0, "sale": 0}; // default if no data
  }
  static Future<bool> updateAccessCode(
      String empId, String newCode) async {

    try {
      String url =
          "$supabaseUrl/rest/v1/employees?employee_id=eq.$empId";

      final response = await http.patch(
        Uri.parse(url),
        headers: {
          "apikey": supabaseApiKey,
          "Authorization": "Bearer $supabaseApiKey",
          "Content-Type": "application/json",
          "Prefer": "return=minimal",
        },
        body: jsonEncode({
          "access_code": newCode,
        }),
      );

      if (response.statusCode == 204) {
        return true; // ✅ success
      } else {
        return false; // ❌ failed
      }

    } catch (e) {
      return false; // ❌ error
    }
  }
  static Future<List<dynamic>> fetchPMR2(String empId) async {
    String url =
        "$supabaseUrl/rest/v1/PMR2?empid=eq.$empId&select=not_answered,date&order=date";

    return await executeArrayRequest(url);
  }

  static Future<List<Map<String, dynamic>>> fetchQuestions() async {
    String url =
        "$supabaseUrl/rest/v1/questions?select=*&order=id.asc";

    final response = await executeArrayRequest(url);

    return List<Map<String, dynamic>>.from(
        response.map((e) => e as Map<String, dynamic>));
  }

  static Future<List<Map<String, dynamic>>> fetchOptions() async {
    String url =
        "$supabaseUrl/rest/v1/options?select=*";

    final response = await executeArrayRequest(url);

    return List<Map<String, dynamic>>.from(
        response.map((e) => e as Map<String, dynamic>));
  }
  static Future<List<Map<String, dynamic>>> fetchNotifications() async {
    String url =
        "$supabaseUrl/rest/v1/notifications?select=title,body,created_at&order=created_at.desc";

    final response = await executeArrayRequest(url);

    return List<Map<String, dynamic>>.from(
      response.map((e) => e as Map<String, dynamic>),
    );
  }

  static Future<List<String>> fetchAvailableDates(String table) async {
    String column = "date";

    if (table == "daily_sales") column = "sale_date";

    String url =
        "$supabaseUrl/rest/v1/$table?select=$column&order=$column.desc&limit=10000";

    final response = await executeArrayRequest(url);

    List<String> dates = [];

    for (var item in response) {
      if (item[column] != null) {
        dates.add(item[column].toString());
      }
    }

    // 🔥 Unique + sorted
    final uniqueDates = dates.toSet().toList();
    uniqueDates.sort((a, b) => b.compareTo(a));

    return uniqueDates;
  }

  static Future<bool> deleteByDates(
      String table, List<String> dates) async {

    String column = "date";

    if (table == "daily_sales") column = "sale_date";

    for (String date in dates) {
      String url =
          "$supabaseUrl/rest/v1/$table?$column=eq.$date";

      final response = await http.delete(
        Uri.parse(url),
        headers: {
          "apikey": supabaseApiKey,
          "Authorization": "Bearer $supabaseApiKey",
        },
      );

      if (response.statusCode != 204) {
        return false;
      }
    }

    return true;
  }

  static Future<void> pickAndUploadAttendance(BuildContext context) async {
    try {
      // 📁 Pick file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result == null) return;

      File file = File(result.files.single.path!);

      // 📅 Extract date from file name
      String fileName = result.files.single.name;

      // Example: NW - Day End Attendance Sheet 24th Mar 2026
      RegExp regex = RegExp(r'(\d{1,2}\w{2} \w+ \d{4})');
      Match? match = regex.firstMatch(fileName);

      if (match == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid file name format")),
        );
        return;
      }

      String extractedDate = match.group(0)!;

      // 🔁 Check if already exists in DB
      String checkUrl =
          "$supabaseUrl/rest/v1/Attendance1?date=eq.$extractedDate&select=id";

      final existing = await executeArrayRequest(checkUrl);

      if (existing.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Data already exists for $extractedDate")),
        );
        return;
      }

      // 📊 Read Excel
      var bytes = file.readAsBytesSync();
      var excel = Excel.decodeBytes(bytes);

      var sheet = excel.tables.values.first;

      // 🧠 Get headers from 2nd row
      var headers = sheet.rows[1];

      Map<String, int> columnIndex = {};

      for (int i = 0; i < headers.length; i++) {
        String header = headers[i]?.value.toString().trim() ?? "";

        columnIndex[header] = i;
      }

      // 🔁 Loop rows (start from 3rd row)
      List<Map<String, dynamic>> uploadData = [];

      for (int i = 2; i < sheet.rows.length; i++) {
        var row = sheet.rows[i];

        if (row.isEmpty) continue;

        String day = DateTime.now().weekday.toString(); // simple

        String shiftHeader = "";

        // Match day column
        List<String> days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
        shiftHeader = days[DateTime.now().weekday - 1];

        uploadData.add({
          "empid": row[columnIndex["ID"]!]?.value.toString(),
          "name": row[columnIndex["Name"]!]?.value.toString(),
          "team_leader": row[columnIndex["Team Leader*"]!]?.value.toString(),
          "fm": row[columnIndex["Report To"]!]?.value.toString(),
          "batch": row[columnIndex["Batch"]!]?.value.toString(),
          "mo": row[columnIndex["Manager Operation"]!]?.value.toString(),
          "shift": row[columnIndex[shiftHeader]!]?.value.toString(),
          "attendance": row[columnIndex["Attendance"]!]?.value.toString(),
          "remarks": row[columnIndex["Comments"]!]?.value.toString(),
          "date": extractedDate,
        });
      }

      // 🚀 Upload to Supabase
      String insertUrl = "$supabaseUrl/rest/v1/Attendance1";

      await executePostRequest(insertUrl, uploadData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Data uploaded successfully")),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  static Future<void> executePostRequest(
      String url, List<Map<String, dynamic>> data) async {

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
        "Prefer": "return=minimal",
      },
      body: jsonEncode(data),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception("Upload failed: ${response.body}");
    }
  }

  static Future<List<Map<String, dynamic>>> fetchMonthlySales(String agentId) async {
    String url =
        "$supabaseUrl/rest/v1/Monthly%20Sale?Agent%20ID=eq.$agentId&order=Month.asc";

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
      "Content-Type": "application/json",
    });

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);

      return data.map<Map<String, dynamic>>((e) {
        return {
          "month": e["Month"], // ✅ THIS IS IMPORTANT
          "revenue": e["Final Revenue"] ?? 0,
          "percentage": e["Percentage Achieved"] ?? 0,
        };
      }).toList();
    }

    return [];
  }




  static Future<Map<String, dynamic>> getSaleStandings({
    required String empId,
    required String type,
  }) async {
    String url =
        "$supabaseUrl/rest/v1/rpc/get_sale_standings";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "p_empid": empId,
        "p_type": type,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to fetch standings: ${response.body}");
    }
  }
  static Future<List<Map<String, dynamic>>> getQualityStandings({
    required int empId,  // Dart int → bigint in Postgres
    required String type,
  }) async {
    String url = "$supabaseUrl/rest/v1/rpc/get_quality_standings";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "p_empid": empId, // ⚠ send as int
        "p_type": type,   // text
      }),
    );

    if (response.statusCode == 200) {
      // Your function returns a TABLE → decode as List
      List data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data);
    } else {
      throw Exception(
          "Failed to fetch quality standings: ${response.statusCode} ${response.body}");
    }
  }

  static Future<List<Map<String, dynamic>>> getCallsStandings({
    required String empId,
    required String type,
  }) async {
    String url = "$supabaseUrl/rest/v1/rpc/get_calls_standings";

    final response = await http.post(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "p_empid": empId,
        "p_type": type,
      }),
    );

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data);
    } else {
      throw Exception("Error: ${response.body}");
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAllTeamLeaders() async {

    String url =
        "$supabaseUrl/rest/v1/Attendance1"
        "?select=team_leader,fm"
        "&fm=in.(Nosheena Khan,Ahmed Farooq Ghumman,Khurram Shahzad,Muhammad Ayub Ahmad)";

    final response = await http.get(
      Uri.parse(url),
      headers: {
        "apikey": supabaseApiKey,
        "Authorization": "Bearer $supabaseApiKey",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      /// 🔥 REMOVE DUPLICATES (VERY IMPORTANT)
      final unique = {
        for (var e in data) e["team_leader"]: e
      }.values.toList();

      /// 🔥 RETURN CLEAN FORMAT
      return unique.map<Map<String, dynamic>>((e) {
        return {
          "name": e["team_leader"],
        };
      }).toList();
    }

    return [];
  }
}

