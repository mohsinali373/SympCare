import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sympcare/api.dart';

void main() {
  test('Expired session is cleared and server error is preserved', () async {
    final api = Api(
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode({'detail': 'Please sign in again'}), 401),
      ),
    );
    addTearDown(api.dispose);
    api.token = 'expired';
    await expectLater(
      api.request('GET', '/me'),
      throwsA(
        isA<ApiError>().having(
          (e) => e.message,
          'message',
          'Please sign in again',
        ),
      ),
    );
    expect(api.token, isNull);
  });
  test('No-content delete response is accepted', () async {
    final api = Api(
      client: MockClient((req) async {
        expect(req.method, 'DELETE');
        expect(req.headers['Authorization'], 'Bearer test-session');
        return http.Response('', 204);
      }),
    );
    addTearDown(api.dispose);
    api.token = 'test-session';
    expect(await api.request('DELETE', '/assessments/test'), isNull);
  });
}
