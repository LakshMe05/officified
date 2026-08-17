import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000/api';
  static String? authToken;

  static Future<http.Response> get(String endpoint) async {
    return await http.get(
      Uri.parse('$baseUrl/$endpoint'),
      headers: _getHeaders(),
    );
  }

  static Future<http.Response> post(String endpoint, dynamic data) async {
    return await http.post(
      Uri.parse('$baseUrl/$endpoint'),
      headers: _getHeaders(),
      body: jsonEncode(data),
    );
  }

  static Future<http.Response> delete(String endpoint) async {
    return await http.delete(
      Uri.parse('$baseUrl/$endpoint'),
      headers: _getHeaders(),
    );
  }

  static Map<String, String> _getHeaders() {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };
    
    if (authToken != null) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    
    return headers;
  }

  static void setAuthToken(String token) {
    authToken = token;
  }
}