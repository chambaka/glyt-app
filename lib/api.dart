import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart' show XFile;

class ApiException implements Exception {
  ApiException(this.message, this.status);
  final String message;
  final int status;
  @override
  String toString() => message;
}

class Api {
  Api({required this.baseUrl, this.token, this.onRefresh});

  String baseUrl;
  String? token;
  Future<String?> Function()? onRefresh;
  bool _refreshing = false;

  Uri _uri(String path) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$root$path');
  }

  Map<String, String> _headers({bool json = true, String accept = 'application/json'}) {
    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': accept,
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path) async {
    final response = await _send(() => http.get(_uri(path), headers: _headers(json: false)));
    return _decode(response);
  }

  Future<dynamic> post(String path, [Object? body]) async {
    final response = await _send(() => http.post(_uri(path), headers: _headers(), body: body == null ? null : jsonEncode(body)));
    return _decode(response);
  }

  Future<dynamic> patch(String path, Object body) async {
    final response = await _send(() => http.patch(_uri(path), headers: _headers(), body: jsonEncode(body)));
    return _decode(response);
  }

  Future<dynamic> delete(String path) async {
    final response = await _send(() => http.delete(_uri(path), headers: _headers(json: false)));
    return _decode(response);
  }

  Future<void> upload(String path, XFile file) async {
    final request = http.MultipartRequest('POST', _uri(path));
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    final ext = file.name.split('.').last.toLowerCase();
    final mime = file.mimeType ?? {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'}[ext];
    if (mime == null) throw ApiException('Choose a JPEG, PNG or WebP photo.', 400);
    request.files.add(http.MultipartFile.fromBytes('file', await file.readAsBytes(), filename: file.name,
        contentType: http.MediaType.parse(mime)));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    _decode(response);
  }

  Future<List<int>> bytes(String path) async {
    // Binary endpoints (QR PNG, PDFs) must not send Accept: application/json or Spring returns 406.
    final response = await _send(() => http.get(
          _uri(path),
          headers: _headers(json: false, accept: 'image/*,application/pdf,*/*'),
        ));
    if (response.statusCode >= 400) {
      _decode(response);
    }
    return response.bodyBytes;
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    var response = await call();
    if (response.statusCode == 401 && onRefresh != null && !_refreshing) {
      _refreshing = true;
      try {
        final next = await onRefresh!();
        if (next != null) {
          token = next;
          response = await call();
        }
      } catch (_) {
        return response;
      } finally {
        _refreshing = false;
      }
    }
    return response;
  }

  dynamic _decode(http.Response response) {
    final raw = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode >= 400) {
      final message = raw is Map && raw['error'] is String ? raw['error'] as String : 'Request failed (${response.statusCode}).';
      throw ApiException(message, response.statusCode);
    }
    return raw;
  }
}

Map<String, dynamic> asMap(dynamic value) => Map<String, dynamic>.from(value as Map);

List<Map<String, dynamic>> asList(dynamic value) => (value as List).map(asMap).toList();
