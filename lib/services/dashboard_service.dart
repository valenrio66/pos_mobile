import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class DashboardService {
  Future<Map<String, dynamic>> getDailySummary() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null) throw Exception('Sesi habis');

    final url = Uri.parse('${ApiConstants.baseUrl}/reports/daily-summary');

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['code'] == 200) {
          return responseData['data']; // Mengembalikan data date, total_transactions, dan total_revenue
        } else {
          throw Exception(responseData['message']);
        }
      } else {
        throw Exception('Gagal memuat ringkasan (${response.statusCode})');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
