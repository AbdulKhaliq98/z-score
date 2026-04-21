import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {

  static const String baseUrl = "https://jawcwttsecwejxbzvrwa.supabase.co";
  static const String apiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imphd2N3dHRzZWN3ZWp4Ynp2cndhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA5Njc1NzgsImV4cCI6MjA4NjU0MzU3OH0.XYmYmpsapFEf5XpBOEN-cIOkC9yL4QdEBOgdXGYfU4E";

  static Future<Map<String, dynamic>?> checkUser(
      String empId, String mobile) async {

    final url = Uri.parse(
        "$baseUrl/rest/v1/users?employee_id=eq.$empId&mobile=eq.$mobile");

    final response = await http.get(
      url,
      headers: {
        "apikey": apiKey,
        "Authorization": "Bearer $apiKey",
        "Content-Type": "application/json"
      },
    );

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);

      if (data.isEmpty) {
        return null;
      }

      return data[0];
    } else {
      throw Exception("Failed to load user");
    }
  }
}