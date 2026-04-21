import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:abdul_khaliq/utils/download_helper.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show kIsWeb;



/// 🔷 CHANGE THESE
const String supabaseUrl = "https://jawcwttsecwejxbzvrwa.supabase.co";
const String supabaseApiKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imphd2N3dHRzZWN3ZWp4Ynp2cndhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA5Njc1NzgsImV4cCI6MjA4NjU0MzU3OH0.XYmYmpsapFEf5XpBOEN-cIOkC9yL4QdEBOgdXGYfU4E";

class PerformanceDashboard extends StatefulWidget {
  final String empId; // add this

  const PerformanceDashboard({super.key, required this.empId});

  @override
  State<PerformanceDashboard> createState() =>
      _PerformanceDashboardState();


}

final List<String> months = [
  "Jan","Feb","Mar","Apr","May","Jun",
  "Jul","Aug","Sep","Oct","Nov","Dec"
];

class _PerformanceDashboardState
    extends State<PerformanceDashboard> {

  List salesData = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }
  Future<void> loadData() async {
    debugPrint("Widget empId: ${widget.empId}");

    salesData = await fetchMonthlySales(widget.empId);

    await fetchYearlyScores(widget.empId);   // ← ADD THIS LINE
    salesData.sort((a, b) =>
        months.indexOf(a["month"]).compareTo(months.indexOf(b["month"]))
    );
    debugPrint("Loaded Sales Data: $salesData");

    setState(() {});
  }

  Future<List<Map<String, dynamic>>> fetchMonthlySales(String agentId) async {
    String url =
        "$supabaseUrl/rest/v1/Monthly%20Sale?Agent%20ID=eq.$agentId&order=Month.asc";

    debugPrint("Fetching URL: $url"); // <-- debug

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
      "Content-Type": "application/json",
    });

    debugPrint("Response status: ${response.statusCode}");
    debugPrint("Response body: ${response.body}"); // <-- debug

    if (response.statusCode == 200) {
      List data = jsonDecode(response.body);
      return data.map<Map<String, dynamic>>((e) {
        double revenue = double.tryParse(
          (e["Final Revenue"] ?? "0")
              .toString()
              .replaceAll(",", "") // remove commas
              .trim(),
        ) ?? 0;

        double percentage = double.tryParse(
          (e["Percentage Achieved"] ?? "0")
              .toString()
              .replaceAll("%", "") // remove %
              .trim(),
        ) ?? 0;

        return {
          "month": e["Month"],
          "revenue": revenue,
          "percentage": percentage,
        };
      }).toList();
    }

    debugPrint("Failed to fetch sales: ${response.statusCode} ${response.body}");
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [

        _buildSummaryTable(),


        _buildChartCard(
          title: "Sales Amount",
          chart: _saleAmountChart(),
          onExport: () => exportChartToPDF("Sales Amount", "revenue"),
        ),

        _buildChartCard(
          title: "Sales %",
          chart: _salePercentageChart(),
          onExport: () => exportChartToPDF("Sales %", "percentage"),
        ),

        _buildChartCard(
          title: "QC %",
          chart: _qcChart(),
          onExport: () => exportChartToPDF("QC %", "qc"),
        ),

        _buildChartCard(
          title: "QA %",
          chart: _qaChart(),
          onExport: () => exportChartToPDF("QA %", "qa"),
        ),

        _buildChartCard(
          title: "Rudeness / HangUp",
          chart: _rudenessChart(),
          onExport: () => exportChartToPDF("Rudeness", "rudeness"),
        ),

        _buildChartCard(
          title: "Final KPI",
          chart: _kpiChart(),
          onExport: () => exportChartToPDF("KPI", "kpi"),
        ),

        _buildChartCard(
          title: "Service Commission",
          chart: _serviceCommissionChart(),
          onExport: () => exportChartToPDF("Commission", "commission"),
        ),

        _buildChartCard(
          title: "Final Service Commission",
          chart: _finalCommissionChart(),
          onExport: () => exportChartToPDF("Final Commission", "final_commission"),
        ),

        _buildChartCard(
          title: "Fake Sales",
          chart: _fakeSalesChart(),
          onExport: () => exportChartToPDF("Fake Sales", "fake_sales"),
        ),

        const SizedBox(height: 20),

        ElevatedButton.icon(
          onPressed: exportAllChartsToPDF,
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text("Export All Charts"),
        )
      ],
    );
  }

  /// 🔷 CARD UI
  Widget _buildChartCard({
    required String title,
    required Widget chart,
    required VoidCallback onExport,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold),
              ),
              InkWell(
                onTap: onExport,
                child: const Padding(
                  padding: EdgeInsets.all(8.0), // makes it easier to tap
                  child: Icon(
                    Icons.download,
                    size: 22,
                    color: Colors.black,
                  ),
                ),
              )
            ],
          ),

          const SizedBox(height: 10),

          SizedBox(
            height: 200,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 12, top: 8),
              child: chart,
            ),
          ),
        ],
      ),
    );
  }

  /// 🔷 SALE CHART
  Widget _saleAmountChart() {
    double minY = getMinValue("revenue");
    double maxY = getMaxValue("revenue");
    final m = getAvailableMonths();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),

        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "k",
            ),
          ),
        ),

        borderData: FlBorderData(show: false),

        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "revenue"));
            }),
            isCurved: true,
            color: Colors.blue,
            barWidth: 3,
          ),
        ],
      ),
    );
  }

  Widget _salePercentageChart() {
    double min = getMinValue("percentage");
    double max = getMaxValue("percentage");

    // 🔥 FIX: Clamp properly
    if (min < 70) min = 70;
    if (max < 100) max = 100;
    final m = getAvailableMonths();

    double minY = min;
    double maxY = max;
    return LineChart(


      LineChartData(
        minY: min,
        maxY: max,
        clipData: FlClipData.all(), // 🔥 prevents drawing outside
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "%",
            ),
          ),
        ),

        borderData: FlBorderData(show: false),

        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              double value =getValue(m[i], "percentage");

// 🔥 HARD CLAMP (fix overflow)
              if (value < min) value = min;
              if (value > max) value = max;

              return FlSpot(i.toDouble(), value);
            }),
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
          ),
        ],
      ),
    );
  }

  FlTitlesData _titles() {
    final availableMonths = getAvailableMonths();

    return FlTitlesData(
      topTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: false), // ❌ remove top numbers
      ),
      rightTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: false), // ❌ remove right numbers
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 1,
          reservedSize: 28,
          getTitlesWidget: (value, meta) {
            int index = value.toInt();

            if (index < 0 || index >= availableMonths.length) {
              return const SizedBox();
            }

            return Text(
              availableMonths[index],
              style: const TextStyle(fontSize: 10),
            );
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(showTitles: true),
      ),
    );
  }

  SideTitles leftTitles({
    required double min,
    required double max,
    required String suffix,
  }) {
    double interval = (max - min) / 4;

    if (interval <= 0) interval = 1;

    return SideTitles(
      showTitles: true,
      reservedSize: 40,
      interval: interval,
      getTitlesWidget: (value, meta) {
        return Text(
          suffix == "k"
              ? "${(value / 1000).toStringAsFixed(0)}k"
              : "${value.toStringAsFixed(0)}$suffix",
          style: const TextStyle(fontSize: 9),
        );
      },
    );
  }

  /// 🔷 DUMMY CHART (REPLACE LATER)
  Widget _qcChart() {
    final m = getAvailableMonths();

    double minY = getMinValue("qc");
    double maxY = getMaxValue("qc");

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "%",
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "qc"));
            }),
            isCurved: true,
            color: Colors.orange,
            barWidth: 3,
          ),
        ],
      ),
    );
  }
  /// 🔷 EXPORT SINGLE
  Future<void> exportChartToPDF(String title, String key) async {
    try {
      final pdf = pw.Document();

      final bytes = await rootBundle.load('assets/zong.jpeg');
      final image = pw.MemoryImage(bytes.buffer.asUint8List());

      pdf.addPage(
        pw.Page(
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text("Z-Score",
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),

              pw.Text("A Project by Abdul Khaliq"),

              pw.SizedBox(height: 10),

              pw.Image(image, height: 60),

              pw.SizedBox(height: 20),

              pw.Text(title,
                  style: pw.TextStyle(
                      fontSize: 18, fontWeight: pw.FontWeight.bold)),

              pw.SizedBox(height: 20),

              pw.Table.fromTextArray(
                headers: ["Month", "Value"],
                data: months.map((m) {
                  return [
                    m,
                    getValue(m, key).toStringAsFixed(2)
                  ];
                }).toList(),
              ),
            ],
          ),
        ),
      );

      final pdfBytes = await pdf.save();

      if (kIsWeb) {
        downloadFile(pdfBytes, "$title.pdf");
      } else {
        await Printing.layoutPdf(
          onLayout: (format) async => pdfBytes,
        );
      }

    } catch (e) {
      debugPrint("PDF ERROR: $e");
    }
  }


  /// 🔷 EXPORT ALL
  Future<void> exportAllChartsToPDF() async {
    try {
      final pdf = pw.Document();

      final bytes = await rootBundle.load('assets/zong.jpeg');
      final image = pw.MemoryImage(bytes.buffer.asUint8List());

      final charts = [
        {"title": "Sales Amount", "key": "revenue"},
        {"title": "Sales %", "key": "percentage"},
        {"title": "QC %", "key": "qc"},
        {"title": "QA %", "key": "qa"},
        {"title": "Rudeness", "key": "rudeness"},
        {"title": "Final KPI", "key": "kpi"},
        {"title": "Service Commission", "key": "commission"},
        {"title": "Final Commission", "key": "final_commission"},
        {"title": "Fake Sales", "key": "fake_sales"},
      ];

      for (var chart in charts) {
        pdf.addPage(
          pw.Page(
            build: (context) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [

                pw.Text("Z-Score",
                    style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold)),

                pw.Text("A Project by Abdul Khaliq"),

                pw.SizedBox(height: 10),

                pw.Image(image, height: 60),

                pw.SizedBox(height: 20),

                pw.Text(chart["title"].toString(),
                    style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold)),

                pw.SizedBox(height: 20),

                pw.Table.fromTextArray(
                  headers: ["Month", "Value"],
                  data: months.map((m) {
                    return [
                      m,
                      getValue(m, chart["key"].toString())
                          .toStringAsFixed(2)
                    ];
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      }

      final pdfBytes = await pdf.save();

      // 🔥 PLATFORM FIX
      if (kIsWeb) {
        downloadFile(pdfBytes, "All_Charts_Report.pdf");
      } else {
        await Printing.layoutPdf(
          onLayout: (format) async => pdfBytes,
        );
      }

    } catch (e) {
      debugPrint("PDF ALL ERROR: $e");
    }
  }

  double getValue(String month, String key) {
    try {
      final item = salesData.firstWhere((e) => e["month"] == month);
      return (item[key] ?? 0).toDouble();
    } catch (e) {
      return 0;
    }
  }
  Widget _qaChart() {
    final m = getAvailableMonths();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 25,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  "${value.toInt()}%",
                  style: const TextStyle(fontSize: 9),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "qa"));
            }),
            isCurved: true,
            color: Colors.green,
            barWidth: 3,
          ),
        ],
      ),
    );
  }
  Widget _rudenessChart() {
    final m = getAvailableMonths();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles(),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(),getValue(m[i], "rudeness"));
            }),
            isCurved: true,
            color: Colors.red,
            barWidth: 3,
          ),
        ],
      ),
    );
  }
  Widget _kpiChart() {
    final m = getAvailableMonths();

    double minY = getMinValue("kpi");
    double maxY = getMaxValue("kpi");

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "",
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "kpi"));
            }),
            isCurved: true,
            color: Colors.purple,
            barWidth: 3,
          ),
        ],
      ),
    );
  }
  Widget _serviceCommissionChart() {
    final m = getAvailableMonths();

    double minY = getMinValue("commission");
    double maxY = getMaxValue("commission");

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "k",
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "commission"));
            }),
            isCurved: true,
            color: Colors.teal,
            barWidth: 3,
          ),
        ],
      ),
    );
  }
  Widget _finalCommissionChart() {
    final m = getAvailableMonths();

    double minY = getMinValue("final_commission");
    double maxY = getMaxValue("final_commission");

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles().copyWith(
          leftTitles: AxisTitles(
            sideTitles: leftTitles(
              min: minY,
              max: maxY,
              suffix: "k",
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "final_commission"));
            }),
            isCurved: true,
            color: Colors.indigo,
            barWidth: 3,
          ),
        ],
      ),
    );
  }

  Widget _fakeSalesChart() {
    final m = getAvailableMonths();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true),
        clipData: FlClipData.all(),
        titlesData: _titles(),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(m.length, (i) {
              return FlSpot(i.toDouble(), getValue(m[i], "fake_sales"));
            }),
            isCurved: true,
            color: Colors.black,
            barWidth: 3,
          ),
        ],
      ),
    );
  }

  Future<void> fetchYearlyScores(String agentId) async {

    String url =
        "$supabaseUrl/rest/v1/yearlyscores?Agent%20ID=eq.$agentId";

    final response = await http.get(Uri.parse(url), headers: {
      "apikey": supabaseApiKey,
      "Authorization": "Bearer $supabaseApiKey",
      "Content-Type": "application/json",
    });

    if (response.statusCode == 200) {

      List data = jsonDecode(response.body);

      for (var e in data) {

        String month = (e["Month"] ?? "").toString();

        double qc = double.tryParse(
            (e["QC Productivity Initial %"] ?? "0")
                .toString()
                .replaceAll("%", "")
                .trim()) ??
            0;

        double qa = double.tryParse(
            (e["QA Stats"] ?? "0")
                .toString()
                .replaceAll("%", "")
                .trim()) ??
            0;

        double rudeness = double.tryParse(
            (e["Rudeness/Hang up Count"] ?? "0").toString()) ??
            0;

        double kpi =
            double.tryParse((e["Final KPI"] ?? "0").toString()) ?? 0;

        double commission = double.tryParse(
            (e["Final Service Commission (Rs.) Over Number of Working Days"] ??
                "0")
                .toString()
                .replaceAll(",", "")
                .trim()) ??
            0;

        double finalCommission = double.tryParse(
            (e["Final Service Commission (Rs.) Over Adherence Check"] ??
                "0")
                .toString()
                .replaceAll(",", "")
                .trim()) ??
            0;

        /// Fake sales logic
        double fakeSales = 0;

        String remarks = (e["Remarks"] ?? "").toString().toLowerCase();

        if (remarks.contains("fake") || remarks.contains("fraud")) {
          fakeSales = 1;
        }

        /// merge into existing list
        int index =
        salesData.indexWhere((item) => item["month"] == month);

        if (index != -1) {

          salesData[index]["qc"] = qc;
          salesData[index]["qa"] = qa;
          salesData[index]["rudeness"] = rudeness;
          salesData[index]["kpi"] = kpi;
          salesData[index]["commission"] = commission;
          salesData[index]["final_commission"] = finalCommission;
          salesData[index]["fake_sales"] = fakeSales;

        }
      }
    }
  }

  double getMaxValue(String key) {
    double maxVal = 0;

    for (var item in salesData) {
      double v = (item[key] ?? 0).toDouble();
      if (v > maxVal) maxVal = v;
    }

    if (maxVal == 0) return 10;

    return maxVal * 1.2; // safe top padding
  }

  double getMinValue(String key) {
    double minVal = double.infinity;

    for (var item in salesData) {
      double v = (item[key] ?? 0).toDouble();
      if (v < minVal) minVal = v;
    }

    if (minVal == double.infinity || minVal <= 0) {
      return 0; // never go negative
    }

    return minVal * 0.9; // small padding
  }

  List<String> getAvailableMonths() {
    final uniqueMonths = salesData
        .map((e) => e["month"].toString())
        .toSet()
        .toList();

    uniqueMonths.sort((a, b) =>
        months.indexOf(a).compareTo(months.indexOf(b)));

    return uniqueMonths;
  }

  Widget _buildSummaryTable() {
    final m = getAvailableMonths();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Performance Summary",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              InkWell(
                onTap: exportTableToPDF,
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.download, size: 22),
                ),
              )
            ],
          ),

          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor:
              MaterialStateProperty.all(Colors.green.shade100),

              columns: const [
                DataColumn(label: Text("Month", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Sale Amt", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Sale %", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("QC %", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("QA %", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Rude", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("KPI", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Comm", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Final Comm", style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text("Fake", style: TextStyle(fontWeight: FontWeight.bold))),


              ],

              rows: m.map((month) {
                return DataRow(cells: [
                  DataCell(Text(month)),

                  DataCell(Text(
                      getValue(month, "revenue").toStringAsFixed(0))),

                  DataCell(Text(
                      "${getValue(month, "percentage").toStringAsFixed(0)}%")),

                  DataCell(Text(
                      "${getValue(month, "qc").toStringAsFixed(0)}%")),

                  DataCell(Text(
                      "${getValue(month, "qa").toStringAsFixed(0)}%")),

                  DataCell(Text(
                      getValue(month, "rudeness").toStringAsFixed(0))),

                  DataCell(Text(
                      getValue(month, "kpi").toStringAsFixed(0))),

                  DataCell(Text(
                      getValue(month, "commission").toStringAsFixed(0))),

                  DataCell(Text(
                      getValue(month, "final_commission")
                          .toStringAsFixed(0))),

                  DataCell(Text(
                      getValue(month, "fake_sales").toStringAsFixed(0))),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> exportTableToPDF() async {
    try {
      final pdf = pw.Document();

      final bytes = await rootBundle.load('assets/zong.jpeg');
      final image = pw.MemoryImage(bytes.buffer.asUint8List());

      final m = getAvailableMonths();

      pdf.addPage(
        pw.Page(
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [

              pw.Text("Z-Score",
                  style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold)),

              pw.Text("A Project by Abdul Khaliq"),

              pw.SizedBox(height: 10),

              pw.Image(image, height: 60),

              pw.SizedBox(height: 20),

              pw.Text("Performance Summary",
                  style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold)),

              pw.SizedBox(height: 20),

              pw.Table.fromTextArray(
                headers: [
                  "Month",
                  "Sale Amt",
                  "Sale %",
                  "QC %",
                  "QA %",
                  "Rude",
                  "KPI",
                  "Comm",
                  "Final Comm",
                  "Fake"
                ],
                data: m.map((month) {
                  return [
                    month,
                    getValue(month, "revenue").toStringAsFixed(0),
                    "${getValue(month, "percentage").toStringAsFixed(0)}%",
                    "${getValue(month, "qc").toStringAsFixed(0)}%",
                    "${getValue(month, "qa").toStringAsFixed(0)}%",
                    getValue(month, "rudeness").toStringAsFixed(0),
                    getValue(month, "kpi").toStringAsFixed(0),
                    getValue(month, "commission").toStringAsFixed(0),
                    getValue(month, "final_commission").toStringAsFixed(0),
                    getValue(month, "fake_sales").toStringAsFixed(0),
                  ];
                }).toList(),
              ),
            ],
          ),
        ),
      );

      final pdfBytes = await pdf.save();

      if (kIsWeb) {
        downloadFile(pdfBytes, "Performance_Table.pdf");
      } else {
        await Printing.layoutPdf(
          onLayout: (format) async => pdfBytes,
        );
      }
    } catch (e) {
      debugPrint("TABLE PDF ERROR: $e");
    }
  }
}