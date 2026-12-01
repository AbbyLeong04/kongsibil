import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// API 出错时丢出的例外，画面可以从这里拿到要显示的讯息
class ApiException implements Exception {
  final String message;
  final int? statusCode; // null = 根本没连上服务器
  final Map<String, String> fieldErrors; // 例如 {'email': 'This email is already registered.'}

  ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => statusCode == null;

  @override
  String toString() => message;
}

class ApiService {
  String? _token;

  /// 登录后设定 token，之后每个请求都会自动带上
  set token(String? value) => _token = value;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  // ---------- 四种 HTTP 方法 ----------

  Future<dynamic> get(String path) =>
      _send(() => http.get(_uri(path), headers: _headers));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})));

  Future<dynamic> delete(String path) =>
      _send(() => http.delete(_uri(path), headers: _headers));

  // ---------- 共用：发送请求 + 处理错误 ----------

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(ApiConfig.timeout);
      return _handle(response);
    } on TimeoutException {
      throw ApiException('The server took too long to respond (${ApiConfig.baseUrl}). Please try again.');
    } on ApiException {
      rethrow; // _handle 丢出的错误，原封不动往上传
    } catch (_) {
      throw ApiException("Can't reach the server. Check your internet connection.");
    }
  }

  dynamic _handle(http.Response response) {
    // 1. 把回应内容从 JSON 字串转成 Dart 资料
    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        body = null; // 服务器回传的不是 JSON（例如 PHP 错误页）
      }
    }

    // 2. 2xx = 成功
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    // 3. 失败：整理 Laravel 的错误格式 {"message": "...", "errors": {"email": ["..."]}}
    var message = 'Something went wrong (error ${response.statusCode}).';
    final fieldErrors = <String, String>{};

    if (body is Map<String, dynamic>) {
      if (body['message'] is String) message = body['message'];
      final errors = body['errors'];
      if (errors is Map<String, dynamic>) {
        errors.forEach((field, messages) {
          if (messages is List && messages.isNotEmpty) {
            fieldErrors[field] = messages.first.toString();
          }
        });
      }
    }

    throw ApiException(message, statusCode: response.statusCode, fieldErrors: fieldErrors);
  }
}