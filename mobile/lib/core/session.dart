import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api.dart';
import 'session_store.dart';

typedef Json = Map<String, dynamic>;

/// Shared application state. Every value shown in the UI comes from the API.
class AppSession extends ChangeNotifier {
  AppSession(this.api, {SessionStore? store}) : store = store ?? SessionStore();

  static const expiredMessage = 'Your session has expired. Please sign in again.';

  final Api api;
  final SessionStore store;
  Timer? _expiryTimer;
  DateTime? expiresAt;

  /// True while a saved session is being restored at start-up.
  bool restoring = true;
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
      if (api.token == null && user != null) _endSession();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Signs the UI out when a request outside [run] found the session expired.
  void syncAuth() {
    if (api.token == null && user != null) {
      _endSession();
      notifyListeners();
    }
  }

  /// Restores a saved, unexpired session so a page reload keeps the user signed in.
  Future<void> restore() async {
    final saved = await store.load();
    if (saved != null) {
      api.token = saved.token;
      _schedule(saved.expiresAt);
      try {
        await refresh();
      } on ApiError {
        _endSession();
      }
    }
    restoring = false;
    notifyListeners();
  }

  /// Stores the new session and schedules the automatic sign-out at its expiry.
  Future<void> _begin(Map response) async {
    final token = response['token'] as String;
    api.token = token;
    final at = response['expires_at'] as int?;
    final seconds = response['expires_in'] as int?;
    final expiry = at != null
        ? DateTime.fromMillisecondsSinceEpoch(at * 1000)
        : seconds != null
            ? DateTime.now().add(Duration(seconds: seconds))
            : null;
    // Without a known expiry the session stays in memory only.
    if (expiry == null) return;
    _schedule(expiry);
    await store.save(token, expiry);
  }

  void _schedule(DateTime expiry) {
    expiresAt = expiry;
    _expiryTimer?.cancel();
    _expiryTimer = Timer(expiry.difference(DateTime.now()), () {
      _endSession();
      error = expiredMessage;
      notifyListeners();
    });
  }

  /// Clears local sign-in state (token, user, timer, saved session).
  void _endSession() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    expiresAt = null;
    api.token = null;
    user = null;
    assessments = const [];
    unawaited(store.clear());
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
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
    await _begin(response as Map);
    await refresh();
  }

  /// Sign-in options offered by the server (e.g. the Google OAuth client ID).
  Future<Json> providers() async => Json.from(await api.request('GET', '/auth/providers') as Map);

  Future<void> googleSignIn(String idToken) async {
    final response = await api.request('POST', '/auth/google', {'id_token': idToken});
    await _begin(response as Map);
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
    try {
      await api.request('POST', '/auth/logout');
    } finally {
      _endSession();
      notifyListeners();
    }
  }

}
