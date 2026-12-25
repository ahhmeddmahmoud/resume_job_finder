import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/backend_config.dart';

/// A request that the JobMatch server refused, or that never reached it.
class BackendException implements Exception {
  const BackendException(this.code);

  /// The server's own code, or one of the two below.
  final String code;

  static const String offline = 'offline';
  static const String badAnswer = 'server_error';

  @override
  String toString() => 'BackendException($code)';
}

/// Sends JSON to the JobMatch server on behalf of the signed-in user.
class BackendClient {
  BackendClient({
    required Future<String?> Function() idToken,
    http.Client? client,
    String baseUrl = backendUrl,
  })  : _idToken = idToken,
        _client = client ?? http.Client(),
        _baseUrl = baseUrl;

  /// The server retries busy AI models itself, so an answer can take a while.
  static const _timeout = Duration(seconds: 90);

  final Future<String?> Function() _idToken;
  final http.Client _client;
  final String _baseUrl;

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final http.Response response;
    try {
      final token = await _idToken();
      if (token == null) throw const BackendException('sign_in_required');
      response = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {
              'authorization': 'Bearer $token',
              'content-type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on BackendException {
      rethrow;
    } catch (error) {
      debugPrint('[BackendClient] $path failed: ${error.runtimeType}');
      throw const BackendException(BackendException.offline);
    }

    final answer = _decode(response.bodyBytes);
    if (response.statusCode == 200 && answer != null) return answer;

    final code = answer?['error'];
    debugPrint('[BackendClient] $path: HTTP ${response.statusCode} $code');
    throw BackendException(code is String ? code : BackendException.badAnswer);
  }

  Map<String, dynamic>? _decode(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}
