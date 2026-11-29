import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sympcare/api.dart';
import 'package:sympcare/core/session.dart';
import 'package:sympcare/core/session_store.dart';

/// Fixture API: one account; every token issued expires [lifetime] from now.
Api fixtureApi({Duration lifetime = const Duration(hours: 6), Set<String>? revoked}) => Api(
      client: MockClient((req) async {
        final token = req.headers['Authorization']?.replaceFirst('Bearer ', '');
        if (revoked != null && revoked.contains(token)) {
          return http.Response(jsonEncode({'detail': 'Please sign in again'}), 401);
        }
        final expiresAt = DateTime.now().add(lifetime).millisecondsSinceEpoch ~/ 1000;
        final body = switch (req.url.path) {
          '/auth/login' => {'token': 'session-${DateTime.now().microsecondsSinceEpoch}', 'expires_in': lifetime.inSeconds, 'expires_at': expiresAt},
          '/me' => {'id': 'u1', 'name': 'Student', 'email': 'student@example.test', 'age': null, 'gender': 'Prefer not to say', 'medical_history': ''},
          '/assessments' || '/symptoms' || '/guidance' => <dynamic>[],
          '/model' => {'mode': 'provisional_dataset', 'classes': <String>[]},
          '/rules' => {'categories': <String>[]},
          '/auth/logout' => {'ok': true},
          _ => null,
        };
        return http.Response(jsonEncode(body), body == null ? 404 : 200, headers: {'content-type': 'application/json'});
      }),
    );

Future<void> signIn(AppSession session) =>
    session.authenticate(signup: false, email: 'student@example.test', password: 'Example12345!');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('a reload restores the saved session instead of signing out', () async {
    final first = AppSession(fixtureApi());
    await signIn(first);
    expect(first.signedIn, isTrue);
    first.dispose();

    final reloaded = AppSession(fixtureApi());
    await reloaded.restore();
    expect(reloaded.restoring, isFalse);
    expect(reloaded.signedIn, isTrue);
    expect(reloaded.user?['name'], 'Student');
    reloaded.dispose();
  });

  test('an expired saved session is discarded', () async {
    await SessionStore().save('old-token', DateTime.now().subtract(const Duration(minutes: 1)));
    final session = AppSession(fixtureApi());
    await session.restore();
    expect(session.signedIn, isFalse);
    expect(await SessionStore().load(), isNull);
    session.dispose();
  });

  test('a session the server revoked is cleared on restore', () async {
    await SessionStore().save('revoked-token', DateTime.now().add(const Duration(hours: 1)));
    final session = AppSession(fixtureApi(revoked: {'revoked-token'}));
    await session.restore();
    expect(session.signedIn, isFalse);
    expect(await SessionStore().load(), isNull);
    session.dispose();
  });

  test('the app signs out automatically when the session expires', () async {
    final session = AppSession(fixtureApi(lifetime: const Duration(seconds: 1)));
    await signIn(session);
    expect(session.signedIn, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    expect(session.signedIn, isFalse);
    expect(session.error, AppSession.expiredMessage);
    expect(await SessionStore().load(), isNull);
    session.dispose();
  });

  test('signing out clears the saved session', () async {
    final session = AppSession(fixtureApi());
    await signIn(session);
    await session.signOut();
    expect(session.signedIn, isFalse);
    expect(await SessionStore().load(), isNull);
    session.dispose();
  });
}
