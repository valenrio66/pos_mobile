import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class TransactionService {
  Future<Map<String, dynamic>> inquiry(List<Map<String, int>> items) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token == null) throw Exception('Sesi habis');

    final url = Uri.parse('${ApiConstants.baseUrl}/transactions/inquiry');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'items': items}),
      );

      final Map<String, dynamic> responseData = jsonDecode(response.body);
      if (response.statusCode == 200 && responseData['code'] == 200) {
        return responseData['data'];
      } else {
        throw Exception(responseData['message'] ?? 'Gagal memproses inquiry');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> checkout({
    required List<Map<String, int>> items,
    required int paidAmount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token == null) throw Exception('Sesi habis');

    final url = Uri.parse('${ApiConstants.baseUrl}/transactions/checkout');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'paid_amount': paidAmount, 'items': items}),
      );

      final Map<String, dynamic> responseData = jsonDecode(response.body);
      if ((response.statusCode == 201 || response.statusCode == 200) &&
          (responseData['code'] == 201 || responseData['code'] == 200)) {
        return responseData['data'];
      } else {
        throw Exception(responseData['message'] ?? 'Checkout gagal');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
