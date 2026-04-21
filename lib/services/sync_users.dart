import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const String supabaseUrl = "https://jawcwttsecwejxbzvrwa.supabase.co";

 const String supabaseApiKey =
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imphd2N3dHRzZWN3ZWp4Ynp2cndhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA5Njc1NzgsImV4cCI6MjA4NjU0MzU3OH0.XYmYmpsapFEf5XpBOEN-cIOkC9yL4QdEBOgdXGYfU4E";

Future<void> syncUsersFromSupabase() async {
  final url = "$supabaseUrl/rest/v1/employees?select=*";
  print("🔥 URL: $url");
  print("🔥 Calling Supabase API");
  final response = await http.get(Uri.parse(url), headers: {
    "apikey": supabaseApiKey,
    "Authorization": "Bearer $supabaseApiKey",
    "Content-Type": "application/json",
  });
  print("🔥 Status Code: ${response.statusCode}");
  print(response.body);
  if (response.statusCode == 200) {
    List data = jsonDecode(response.body);
    final firestore = FirebaseFirestore.instance;

    for (var emp in data) {
      print("Syncing user: ${emp['employee_id']}");
      await firestore.collection('users').doc(emp['employee_id'].toString()).set({
        'employee_id': emp['employee_id'],
        'name': emp['name'],
        'role': emp['role'],
        'team_leader_id': emp['team_leader'],
        'fm_id': emp['fm'],
        'online': false,
        'last_seen': null,
        'profile_photo': null,
      });
    }
    print("✅ All users synced to Firestore!");
  } else {
    print("❌ Failed to fetch users from Supabase");
  }
}