import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

/// An error from the API, already turned into a message we can show the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> fieldErrors;

  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  bool get isUnauthorized => statusCode == 401;

  String? fieldError(String field) => fieldErrors[field]?.first;

  @override
  String toString() => message;
}

/// Thin JSON wrapper around `http` that adds the Sanctum token.
class ApiClient {
  ApiClient._();

  static String? token;

  /// Called when the server says the token is no longer valid.
  static void Function()? onUnauthorized;

  static final http.Client _http = http.Client();

  static Uri uri(String path, [Map<String, Object?>? query]) {
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && '$value'.isNotEmpty) params[key] = '$value';
    });
    return Uri.parse('${AppConfig.apiBaseUrl}$path')
        .replace(queryParameters: params.isEmpty ? null : params);
  }

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<dynamic> get(String path, {Map<String, Object?>? query}) {
    return _send(() => _http.get(uri(path, query), headers: _headers));
  }

  static Future<dynamic> post(String path, [Map<String, Object?>? body]) {
    return _send(
      () => _http.post(uri(path), headers: _headers, body: jsonEncode(body ?? {})),
    );
  }

  static Future<dynamic> patch(String path, Map<String, Object?> body) {
    return _send(
      () => _http.patch(uri(path), headers: _headers, body: jsonEncode(body)),
    );
  }

  static Future<dynamic> delete(String path) {
    return _send(() => _http.delete(uri(path), headers: _headers));
  }

  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;

    try {
      response = await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const ApiException('The server took too long to answer. Please try again.');
    } catch (_) {
      throw const ApiException(
        "Can't reach the server. Make sure the Laravel backend is running.",
      );
    }

    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final errors = <String, List<String>>{};
    if (body is Map && body['errors'] is Map) {
      (body['errors'] as Map).forEach((key, value) {
        errors['$key'] = [for (final message in value as List) '$message'];
      });
    }

    final message = errors.isNotEmpty
        ? errors.values.first.first
        : (body is Map && body['message'] is String)
            ? body['message'] as String
            : 'Something went wrong (error ${response.statusCode}).';

    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }

    throw ApiException(message, statusCode: response.statusCode, fieldErrors: errors);
  }
}
