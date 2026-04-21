import 'package:flutter/material.dart';
import 'package:abdul_khaliq/services/supabase_helper.dart';

class DeleteScreen extends StatefulWidget {
  final String table;
  final String title;

  const DeleteScreen({super.key, required this.table, required this.title});

  @override
  State<DeleteScreen> createState() => _DeleteScreenState();
}

class _DeleteScreenState extends State<DeleteScreen> {

  List<String> dates = [];
  List<String> selectedDates = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadDates();
  }

  Future<void> loadDates() async {
    dates = await SupabaseHelper.fetchAvailableDates(widget.table);
    setState(() => isLoading = false);
  }

  Future<void> deleteData() async {
    await SupabaseHelper.deleteByDates(widget.table, selectedDates);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Deleted successfully")),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Delete ${widget.title}")),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [

          Expanded(
            child: ListView.builder(
              itemCount: dates.length,
              itemBuilder: (_, i) {
                final date = dates[i];
                final selected = selectedDates.contains(date);

                return CheckboxListTile(
                  title: Text(date),
                  value: selected,
                  onChanged: (val) {
                    setState(() {
                      if (val!) {
                        selectedDates.add(date);
                      } else {
                        selectedDates.remove(date);
                      }
                    });
                  },
                );
              },
            ),
          ),

          ElevatedButton(
            onPressed: deleteData,
            child: const Text("Delete Selected"),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}