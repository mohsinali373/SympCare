import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class Api {
  Api({http.Client? client}) : client = client ?? http.Client();
  final http.Client client;
  String base = const bool.hasEnvironment('API_URL')
      ? const String.fromEnvironment('API_URL')
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:8000'
          : 'http://127.0.0.1:8000';
  String? token;
  Map<String, String> get headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
  Future<dynamic> request(String method, String path, [Object? body]) async {
    try {
      final req = http.Request(method, Uri.parse('$base$path'));
      req.headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      final res = await http.Response.fromStream(
        await client.send(req).timeout(const Duration(seconds: 30)),
      );
      if (res.statusCode >= 400) {
        if (res.statusCode == 401) token = null;
        throw ApiError(_errorMessage(res));
      }
      return res.body.isEmpty ? null : jsonDecode(res.body);
    } on ApiError {
      rethrow;
    } on TimeoutException {
      throw ApiError('The server took too long. Please try again.');
    } on Exception {
      throw ApiError(
        'Could not connect. Check that the backend is running and the API address is correct.',
      );
    }
  }

  static const _validationStatus = 422;

  /// Server-provided detail when present; never misreports a reachable
  /// server with an unexpected body as a connection failure.
  static String _errorMessage(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      final detail = body is Map ? body['detail'] : null;
      if (detail is String) return detail;
    } on FormatException {
      // Fall through to a status-based message.
    }
    return res.statusCode == _validationStatus
        ? 'Please check your inputs.'
        : 'The server returned an error (${res.statusCode}). Please try again.';
  }

  Future<Uint8List> report(String id) async {
    final res = await client
        .get(Uri.parse('$base/assessments/$id/report'), headers: headers)
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw ApiError(
        'Could not export this report. Please sign in and try again.',
      );
    }
    return res.bodyBytes;
  }

  void dispose() => client.close();
}

class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}
