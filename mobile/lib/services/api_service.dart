import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  final String baseUrl = "http://localhost:8000";

  Future<Map<String, dynamic>> sendExpense(String rawText) async {
    final response = await http.post(
      Uri.parse('$baseUrl/parse-expense'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"text": rawText}),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception("Failed to parse");
  }

  Future<List<dynamic>> getExpenses() async {
    final response = await http.get(Uri.parse('$baseUrl/expenses'));
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<Map<String, dynamic>> getPrediction() async {
    final response = await http.get(Uri.parse('$baseUrl/predict'));
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {"prediction": 0.0};
  }

  Future<void> clearAllData() async {
    await http.get(Uri.parse('$baseUrl/clear-data'));
  }
}