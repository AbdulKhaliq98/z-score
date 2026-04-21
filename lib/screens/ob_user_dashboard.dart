import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class OBUserDashboard extends StatefulWidget {
  final String empId;
  final String name;
  final String mobile;

  const OBUserDashboard({
    super.key,
    required this.empId,
    required this.name,
    required this.mobile,
  });

  @override
  State<OBUserDashboard> createState() => _OBUserDashboardState();
}

class _OBUserDashboardState extends State<OBUserDashboard> {
  bool isLoading = true;

  // Mock stats (replace with actual fetched data)
  double leads = 0;
  double conversions = 0;
  double performance = 0;
  double tasks = 0;

  @override
  void initState() {
    super.initState();
    fetchQualityOB();
  }

  Future<void> fetchQualityOB() async {
    setState(() => isLoading = true);

    await Future.delayed(const Duration(seconds: 2)); // Simulate API fetch

    setState(() {
      leads = 12;
      conversions = 8;
      performance = 75;
      tasks = 5;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fb),
      appBar: AppBar(
        title: const Text(
          "OB User Dashboard",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00B140),
      ),
      body: RefreshIndicator(
        onRefresh: fetchQualityOB,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 👤 USER CARD
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFF00B140),
                      child: Icon(Icons.person, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "Emp ID: ${widget.empId}",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        Text(
                          widget.mobile,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text(
                "Overview",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              // 🔹 Stats Grid
              Expanded(
                child: isLoading
                    ? GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  children: List.generate(
                    4,
                        (index) => Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                )
                    : GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  children: [
                    animatedStatCard("Leads", leads, Icons.call, Colors.blue),
                    animatedStatCard(
                        "Conversions", conversions, Icons.trending_up, Colors.orange),
                    animatedStatCard(
                        "Performance", performance, Icons.analytics, Colors.green),
                    animatedStatCard("Tasks", tasks, Icons.task, Colors.purple),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Animated stat card
  Widget animatedStatCard(
      String title, double value, IconData icon, Color color) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(seconds: 1),
      builder: (context, val, child) {
        return GestureDetector(
          onTap: () => showCategoryDetails(title),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black12, blurRadius: 6, offset: const Offset(0, 3))
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: color),
                const SizedBox(height: 8),
                Text(val.toStringAsFixed(0),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 8),
                Text(title, style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: val / 100,
                  color: color,
                  backgroundColor: color.withOpacity(0.2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Mock expandable category popup
  void showCategoryDetails(String title) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("$title Details"),
        content: SizedBox(
          height: 150,
          child: ListView.builder(
            itemCount: 5,
            itemBuilder: (_, index) => ListTile(
              leading: const Icon(Icons.call),
              title: Text("Call #${index + 1}"),
              subtitle: const Text("Details of the call here."),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
        ],
      ),
    );
  }
}