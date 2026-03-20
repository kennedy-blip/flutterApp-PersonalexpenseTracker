import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:js' as js;
import 'services/api_service.dart';

void main() => runApp(const PersonalTrackerApp());

class PersonalTrackerApp extends StatelessWidget {
  const PersonalTrackerApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _controller = TextEditingController();
  final ApiService _api = ApiService();
  List<dynamic> _history = [];
  double _total = 0.0, _prediction = 0.0;
  bool _isLoading = false, _isListening = false;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  // --- REFACTORED VOICE LOGIC ---
  void _startListening() {
    setState(() => _isListening = true);

    // This JS block handles the recognition and reports back to a global variable
    js.context.callMethod('eval', ["""
      var recognition = new (window.SpeechRecognition || window.webkitSpeechRecognition)();
      recognition.lang = 'en-US';
      recognition.start();
      recognition.onresult = function(event) {
        window.latestSpeech = event.results[0][0].transcript;
      };
      recognition.onend = function() {
        window.speechDone = true;
      };
    """]);

    // Poll for the result to avoid 'callMethod' listener issues
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 500));
      if (js.context.hasProperty('latestSpeech')) {
        setState(() {
          _controller.text = js.context['latestSpeech'];
          js.context.deleteProperty('latestSpeech'); // Clean up
          _isListening = false;
        });
        return false; // Stop polling
      }
      return _isListening;
    });
  }

  void _refreshData() async {
    try {
      final expenses = await _api.getExpenses();
      final predData = await _api.getPrediction();
      if (!mounted) return;
      setState(() {
        _history = expenses;
        _total = expenses.fold(0.0, (sum, item) => sum + (item['amount'] ?? 0.0));
        _prediction = (predData['prediction'] as num).toDouble();
      });
    } catch (e) {
      debugPrint("Sync Error: $e");
    }
  }

  void _handleSend() async {
    if (_controller.text.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      await _api.sendExpense(_controller.text);
      _controller.clear();
      _refreshData();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("📊 SmartSpend AI", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined), 
            onPressed: () => js.context.callMethod('open', ['http://localhost:8000/export'])
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none, 
                    color: _isListening ? Colors.red : Colors.teal),
                  onPressed: _startListening,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: _isListening ? "Listening..." : "Log expense...",
                      filled: true, fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
                const SizedBox(width: 10),
                FloatingActionButton(
                  onPressed: _handleSend, mini: true, backgroundColor: Colors.teal,
                  child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send, color: Colors.white),
                )
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            _buildDashboard(),
            const SizedBox(height: 20),
            _buildChartCard("Spending Trend", _buildTrendChart()),
            const SizedBox(height: 20),
            _buildChartCard("Category Mix", _buildCategoryChart()),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        child: TextButton.icon(
          onPressed: () async {
            await _api.clearAllData();
            _refreshData();
          },
          icon: const Icon(Icons.delete_forever, color: Colors.red),
          label: const Text("CLEAR DATABASE", style: TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
      child: Column(children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 10), chart]),
    );
  }

  Widget _buildDashboard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.teal.shade400, Colors.teal.shade700]), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statTile("Total Spent", "KES ${_total.toStringAsFixed(0)}", Colors.white),
          _statTile("AI Forecast", "KES ${_prediction.toStringAsFixed(0)}", Colors.orangeAccent),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, Color color) {
    return Column(children: [Text(label, style: const TextStyle(color: Colors.white70)), Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold))]);
  }

  Widget _buildTrendChart() {
    return SizedBox(height: 150, child: LineChart(LineChartData(
      gridData: const FlGridData(show: false), titlesData: const FlTitlesData(show: false), borderData: FlBorderData(show: false),
      lineBarsData: [LineChartBarData(spots: _history.asMap().entries.map((e) => FlSpot(e.key.toDouble(), (e.value['amount'] as num).toDouble())).toList(), isCurved: true, color: Colors.teal, barWidth: 4, belowBarData: BarAreaData(show: true, color: Colors.teal.withOpacity(0.1)))]
    )));
  }

  Widget _buildCategoryChart() {
    if (_history.isEmpty) return const SizedBox(height: 100, child: Center(child: Text("No data")));
    Map<String, double> cats = {};
    for (var i in _history) { cats[i['category'] ?? 'Other'] = (cats[i['category'] ?? 'Other'] ?? 0) + i['amount']; }
    return SizedBox(height: 180, child: PieChart(PieChartData(sections: cats.entries.map((e) => PieChartSectionData(value: e.value, title: '${e.key}', color: Colors.primaries[cats.keys.toList().indexOf(e.key) % Colors.primaries.length], radius: 40, titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white))).toList())));
  }
}