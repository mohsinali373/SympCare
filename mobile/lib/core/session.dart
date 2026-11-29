import 'package:flutter/foundation.dart';

import '../api.dart';

typedef Json = Map<String, dynamic>;

/// Shared application state. Every value shown in the UI comes from the API.
class AppSession extends ChangeNotifier {
  AppSession(this.api);

  final Api api;
  Json? user;
  Json rules = const {};
  Json model = const {};
  List<dynamic> catalog = const [];
  List<dynamic> assessments = const [];
  List<dynamic> guidance = const [];
  bool busy = false;
  String? error;

  bool get signedIn => user != null;

  List<Json> get severityScale => _maps(rules['severity_scale']);
  List<Json> get riskLevels => _maps(rules['risk_levels']);
  List<String> get categories => List<String>.from(rules['categories'] ?? const []);
  List<String> get genderOptions => List<String>.from(rules['gender_options'] ?? const []);
  Json get durationLimits => Json.from(rules['duration_limits'] ?? const {});
  Json get ageLimits => Json.from(rules['age_limits'] ?? const {});

  static List<Json> _maps(dynamic value) =>
      [for (final item in (value as List?) ?? const []) Json.from(item as Map)];

  String symptomLabel(String id) {
    for (final s in catalog) {
      if (s['id'] == id) return s['label'] as String;
    }
    return id;
  }

  int riskIndex(String? level) => riskLevels.indexWhere((l) => l['name'] == level);

  /// Runs [action], exposing progress and a readable error to the UI.
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiError catch (e) {
      error = e.message;
      if (api.token == null) user = null;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Signs the UI out when a request outside [run] found the session expired.
  void syncAuth() {
    if (api.token == null && user != null) {
      user = null;
      notifyListeners();
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  void showError(String message) {
    error = message;
    notifyListeners();
  }

  Future<void> loadRules() async {
    rules = Json.from(await api.request('GET', '/rules') as Map);
    notifyListeners();
  }

  Future<void> refresh() async {
    final results = await Future.wait([
      api.request('GET', '/me'),
      api.request('GET', '/assessments'),
      api.request('GET', '/symptoms'),
      api.request('GET', '/guidance'),
      api.request('GET', '/model'),
      if (rules.isEmpty) api.request('GET', '/rules'),
    ]);
    user = Json.from(results[0] as Map);
    assessments = results[1] as List;
    catalog = results[2] as List;
    guidance = results[3] as List;
    model = Json.from(results[4] as Map);
    if (results.length > 5) rules = Json.from(results[5] as Map);
  }

  Future<void> authenticate({
    required bool signup,
    required String email,
    required String password,
    String name = '',
  }) async {
    final response = await api.request('POST', signup ? '/auth/register' : '/auth/login', {
      'email': email.trim(),
      'password': password,
      if (signup) 'name': name.trim(),
    });
    api.token = response['token'] as String;
    await refresh();
  }

  Future<List<String>> parseText(String text) async {
    final result = await api.request('POST', '/nlp/parse', {'text': text});
    return List<String>.from(result['symptoms'] as List);
  }

  Future<Json> createAssessment(Json payload) async {
    final report = Json.from(await api.request('POST', '/assessments', payload) as Map);
    await refresh();
    return report;
  }

  Future<Json> openReport(String id) async =>
      Json.from(await api.request('GET', '/assessments/$id') as Map);

  Future<void> deleteReport(String id) async {
    await api.request('DELETE', '/assessments/$id');
    await refresh();
  }

  Future<Json> lime(String id) async =>
      Json.from(await api.request('GET', '/assessments/$id/lime') as Map);

  Future<Json?> feedback(String id) async {
    final value = await api.request('GET', '/assessments/$id/feedback');
    return value == null ? null : Json.from(value as Map);
  }

  Future<Json> saveFeedback(String id, Json data) async =>
      Json.from(await api.request('PUT', '/assessments/$id/feedback', data) as Map);

  Future<Json> performance() async =>
      Json.from(await api.request('GET', '/model/performance') as Map);

  Future<void> saveProfile(Json data) async {
    await api.request('PUT', '/me', data);
    await refresh();
  }

  Future<void> signOut() async {
    await api.request('POST', '/auth/logout');
    api.token = null;
    user = null;
    assessments = const [];
    notifyListeners();
  }
}
