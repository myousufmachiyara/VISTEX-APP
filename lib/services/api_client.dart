import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  /// field name -> messages (validation errors from the server)
  final Map<String, dynamic>? errors;
  ApiException(this.message, [this.statusCode, this.errors]);
  @override
  String toString() => message;
}

class ApiClient {
  static Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<Map<String, String>> _headers({bool json = true}) async {
    final token = await _token();
    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);
    final res = await http.get(uri, headers: await _headers());
    return _handle(res);
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final res = await http.post(uri, headers: await _headers(), body: jsonEncode(body));
    return _handle(res);
  }

  static Future<dynamic> multipart(
    String path,
    Map<String, String> fields,
    Map<String, List<String>> filePaths, // fieldName -> list of file paths
  ) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(await _headers(json: false));
    request.fields.addAll(fields);

    for (final entry in filePaths.entries) {
      for (final path in entry.value) {
        request.files.add(await http.MultipartFile.fromPath(entry.key, path));
      }
    }

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _handle(res);
  }

  /// POST with nested values (lists / maps) and files: values are sent as items[0][qty] style form fields.
  static Future<dynamic> multipartNested(String path, Map<String, dynamic> values, Map<String, List<String>> filePaths,
      {Map<String, String>? query}) async {
    final fields = <String, String>{};
    void walk(String key, dynamic v) {
      if (v == null) return;
      if (v is Map) {
        v.forEach((k, child) => walk('$key[$k]', child));
      } else if (v is List) {
        for (var i = 0; i < v.length; i++) {
          walk('$key[$i]', v[i]);
        }
      } else if (v is bool) {
        fields[key] = v ? '1' : '0';
      } else {
        fields[key] = v.toString();
      }
    }
    values.forEach((k, v) => walk(k, v));
    final uri = Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(await _headers(json: false));
    request.fields.addAll(fields);
    for (final entry in filePaths.entries) {
      for (final p in entry.value) {
        request.files.add(await http.MultipartFile.fromPath(entry.key, p));
      }
    }
    final res = await http.Response.fromStream(await request.send());
    return _handle(res);
  }

  static Future<dynamic> postQuery(String path, Map<String, dynamic> body, {Map<String, String>? query}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);
    final res = await http.post(uri, headers: await _headers(), body: jsonEncode(body));
    return _handle(res);
  }

  static dynamic _handle(http.Response res) {
    dynamic body;
    try {
      body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final message = (body is Map && body['message'] != null) ? body['message'].toString() : 'Something went wrong.';
    final errors = (body is Map && body['errors'] is Map) ? Map<String, dynamic>.from(body['errors'] as Map) : null;
    throw ApiException(message, res.statusCode, errors);
  }
}