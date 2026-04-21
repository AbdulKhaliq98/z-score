import 'package:flutter/material.dart';
import 'package:abdul_khaliq/services/supabase_helper.dart';

//agent

class StandingScreen extends StatefulWidget {
  final String empId;

  const StandingScreen({super.key, required this.empId});

  @override
  State<StandingScreen> createState() => _StandingScreenState();
}

class _StandingScreenState extends State<StandingScreen>
    with TickerProviderStateMixin {
  String selectedMetric = "Sale";
  String selectedOption = "Team Wise";

  String rankText = "Loading...";
  List topPerformers = [];
  bool loading = false;

  late AnimationController rankController;

  final List<String> metrics = ["Sale", "Quality", "QC%", "Calls", "HVC"];

  @override
  void initState() {
    super.initState();

    rankController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

    rankController.forward();

    fetchStandings();
  }

  Future<void> fetchStandings() async {
    setState(() {
      loading = true;
      rankText = "Loading...";
      topPerformers = [];
    });

    final empIdInt = int.tryParse(widget.empId);

    if (empIdInt == null) return;

    try {
      String type;

      switch (selectedOption) {
        case "Team Wise":
          type = "team";
          break;
        case "Batch Wise":
          type = "batch";
          break;
        case "Pool Wise":
          type = "fm";
          break;
        default:
          type = "floor";
      }

      if (selectedMetric == "Sale") {
        final data = await SupabaseHelper.getSaleStandings(
          empId: widget.empId,
          type: type,
        );

        setState(() {
          rankText = "${data['rank'] ?? '-'} / ${data['total'] ?? '-'}";
          topPerformers = data['top5'] ?? [];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("This metric will update soon 🚀"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      rankText = "Error";

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => loading = false);
  }

  @override
  void dispose() {
    rankController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),

      /// APP BAR
      appBar: AppBar(
        title: const Text("Performance Leaderboard"),
        backgroundColor: const Color(0xFF00A651),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchStandings,
          )
        ],
      ),

      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [

          /// METRIC DROPDOWN
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: metricDropdown(),
            ),
          ),

          /// FILTER CHIPS
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: filterRow(),
            ),
          ),

          /// RANK CARD
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: rankCard(),
            ),
          ),

          /// HEADER
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Top Performers",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 10)),

          /// LOADING
          if (loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )

          /// LIST
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final item = topPerformers[index];

                    return TweenAnimationBuilder(
                      duration: Duration(milliseconds: 400 + index * 150),
                      tween: Tween(begin: 40.0, end: 0.0),
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(0, value),
                          child: child,
                        );
                      },
                      child: leaderboardCard(index, item),
                    );
                  },
                  childCount: topPerformers.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// METRIC DROPDOWN
  Widget metricDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedMetric,
          isExpanded: true,
          items: metrics.map((metric) {
            return DropdownMenuItem(
              value: metric,
              child: Text(metric,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => selectedMetric = value!);
            fetchStandings();
          },
        ),
      ),
    );
  }

  /// FILTER CHIPS
  Widget filterRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        optionChip("Team Wise"),
        optionChip("Batch Wise"),
        optionChip("Floor Wise"),
        optionChip("Pool Wise"),
      ],
    );
  }

  Widget optionChip(String label) {
    bool isSelected = selectedOption == label;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFF00A651),
      onSelected: (_) {
        setState(() => selectedOption = label);
        fetchStandings();
      },
    );
  }

  /// RANK CARD
  Widget rankCard() {
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: rankController,
        curve: Curves.elasticOut,
      ),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00A651), Color(0xFF008C44)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))
          ],
        ),
        child: Column(
          children: [
            const Text(
              "Your Rank",
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              rankText,
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// LEADERBOARD CARD
  Widget leaderboardCard(int index, dynamic item) {
    Color medalColor;

    if (index == 0) {
      medalColor = Colors.amber;
    } else if (index == 1) {
      medalColor = Colors.grey;
    } else if (index == 2) {
      medalColor = Colors.orange;
    } else {
      medalColor = Colors.green;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: medalColor,
            child: Text(
              "${index + 1}",
              style: const TextStyle(color: Colors.white),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Text(
              item['name'] ?? '',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),

          Text(
            item['sale']?.toString() ?? '0',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF00A651)),
          ),
        ],
      ),
    );
  }
}