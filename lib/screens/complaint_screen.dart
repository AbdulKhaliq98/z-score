import 'package:flutter/material.dart';
import 'package:abdul_khaliq/services/supabase_helper.dart';

class ComplaintScreen extends StatefulWidget {
  final String complaintType;

  const ComplaintScreen({
    super.key,
    required this.complaintType,
  });

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {

  List<Map<String, dynamic>> questions = [];
  List<Map<String, dynamic>> options = [];

  int currentQuestionId = 1;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final q = await SupabaseHelper.fetchQuestions();
      final o = await SupabaseHelper.fetchOptions();

      setState(() {
        questions = q;
        options = o;

        final first = q.firstWhere(
              (q) => q['category'] == widget.complaintType,
        );

        currentQuestionId = first['id'];

        loading = false;
      });
    } catch (e) {
      print("Error: $e");
    }
  }

  // 🔥 FILTER QUESTIONS BASED ON TYPE
  List<Map<String, dynamic>> get filteredQuestions {
    return questions.where((q) {
      return q['category'] == widget.complaintType;
    }).toList();
  }

  void showResult(String result) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text("Result"),
          ],
        ),
        content: Text(result),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => currentQuestionId = 1);
            },
            child: const Text("Restart"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final questionList = filteredQuestions;

    if (questionList.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("No questions for this type")),
      );
    }

    final question = questionList.firstWhere(
          (q) => q['id'] == currentQuestionId,
      orElse: () => questionList.first,
    );

    final currentOptions = options
        .where((o) => o['question_id'] == question['id'])
        .toList();

    double progress = currentQuestionId / questionList.length;

    return Scaffold(

      appBar: AppBar(
        title: const Text("Complaint Tool"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff3A7BD5), Color(0xff00d2ff)],
            ),
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 🔵 PROGRESS BAR
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade300,
              color: Colors.blue,
              minHeight: 6,
            ),

            const SizedBox(height: 20),

            // 🧠 QUESTION CARD (ANIMATED)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Card(
                key: ValueKey(currentQuestionId),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Text(
                    question['question'],
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),

                child: ListView(
                  key: ValueKey(currentQuestionId),

                  children: currentOptions.map((opt) {

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),

                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),

                        onTap: () {

                          final result = opt['result'];
                          final next = opt['next_question_id'];

                          if (result != null) {
                            showResult(result);
                          } else if (next != null) {
                            setState(() {
                              currentQuestionId = next;
                            });
                          } else {
                            setState(() {
                              currentQuestionId++;
                            });
                          }
                        },

                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade300),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),

                          child: Text(
                            opt['option_text'],
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}