import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class AuthService {
  Future<bool> login(String email, String password) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/users/login');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        if (responseData['code'] == 200) {
          final data = responseData['data'];
          final accessToken = data['access_token'];
          final role = data['role'];

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('access_token', accessToken);
          await prefs.setString('user_role', role);

          return true; // Login sukses
        } else {
          throw Exception(responseData['message'] ?? 'Login gagal');
        }
      } else if (response.statusCode == 401 || response.statusCode == 400) {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        throw Exception(errorData['message']);
      } else {
        throw Exception(
          'Gagal terhubung ke server (Error ${response.statusCode})',
        );
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null) {
      throw Exception('Sesi habis, silakan login kembali');
    }

    final url = Uri.parse('${ApiConstants.baseUrl}/users/me');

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
          return responseData['data'];
        } else {
          throw Exception(responseData['message'] ?? 'Gagal mengambil profil');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Token tidak valid atau kedaluwarsa');
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
