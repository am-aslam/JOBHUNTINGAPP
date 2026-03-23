// lib/services/api_service.dart - HTTP client for FastAPI backend

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _defaultBaseUrl = 'http://10.0.2.2:8000'; // Android emulator
  
  static Future<String> get baseUrl async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_url') ?? _defaultBaseUrl;
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final url = await baseUrl;
    try {
      final response = await http.get(
        Uri.parse('$url$path'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      return _handle(response);
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  static Future<dynamic> getList(String path) async {
    final url = await baseUrl;
    try {
      final response = await http.get(
        Uri.parse('$url$path'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      }
      throw ApiException('Error ${response.statusCode}: ${response.body}');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    final url = await baseUrl;
    try {
      final response = await http.post(
        Uri.parse('$url$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));
      return _handle(response);
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  static Future<Map<String, dynamic>> postMultipart(String path, String fieldName, List<int> bytes, String filename) async {
    final url = await baseUrl;
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$url$path'));
      request.files.add(http.MultipartFile.fromBytes(fieldName, bytes, filename: filename));
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      return _handle(response);
    } catch (e) {
      throw ApiException('Upload error: $e');
    }
  }

  static Map<String, dynamic> _handle(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    }
    String detail = 'Request failed';
    try {
      final err = jsonDecode(response.body);
      detail = err['detail'] ?? detail;
    } catch (_) {}
    throw ApiException('${response.statusCode}: $detail');
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  
  @override
  String toString() => message;
}
