import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sympcare/api.dart';
import 'package:sympcare/main.dart';

/// Endpoint fixtures exercise UI state and payloads, not clinical inference.
void main() {
  testWidgets(
    'Sign up, select a symptom, consent, create and reopen a report',
    (tester) async {
      final requests = <http.Request>[];
      bool saved = false;
      final fixtureReport = {
        'id': 'fixture-assessment',
        'model_version': 'software-test-only',
        'mode': 'synthetic_demo',
        'triage': 'routine',
        'message': 'Software test result only.',
        'notice': 'Not clinical output.',
        'predictions': [
          {'label': 'Fixture pattern', 'demo_score': .7},
        ],
        'explanations': [
          {'symptom': 'Cough', 'present': true, 'contribution': .2},
        ],
        'guidance': <dynamic>[],
        'dataset_knowledge': <dynamic>[],
      };
      final api = Api(
        client: MockClient((req) async {
          requests.add(req);
          dynamic response;
          switch (req.url.path) {
            case '/auth/register':
              response = {'token': 'fixture-session'};
              break;
            case '/me':
              response = {
                'id': 'fixture-user',
                'name': 'Student',
                'email': 'student@example.test',
                'age': null,
                'gender': 'Prefer not to say',
                'medical_history': '',
              };
              break;
            case '/symptoms':
              response = [
                {
                  'id': 'cough',
                  'label': 'Cough',
                  'category': 'Breathing & chest',
                },
              ];
              break;
            case '/guidance':
              response = [
                {
                  'title': 'Test guidance',
                  'diet': ['Fixture diet entry'],
                  'precautions': ['Fixture precaution entry'],
                  'source_url': 'https://example.test/guidance',
                  'review_status': 'Fixture only',
                }
              ];
              break;
            case '/model':
              response = {'mode': 'synthetic_demo', 'trained': false};
              break;
            case '/assessments':
              if (req.method == 'POST') {
                saved = true;
                response = fixtureReport;
              } else {
                response = saved
                    ? [
                        {
                          'id': 'fixture-assessment',
                          'created_at': '2026-11-03 12:00:00',
                          'severity': 2,
                          'duration_days': 1,
                        },
                      ]
                    : [];
              }
              break;
            case '/assessments/fixture-assessment':
              response = fixtureReport;
              break;
            default:
              return http.Response(
                jsonEncode({'detail': 'Unexpected endpoint in test'}),
                404,
              );
          }
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(SympCareApp(api: api));
      await tester.ensureVisible(find.text('New here? Create an account'));
      await tester.tap(find.text('New here? Create an account'));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).at(0), 'Student');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'student@example.test',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'Example12345!');
      await tester.enterText(find.byType(TextFormField).at(3), 'Example12345!');
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Hello, Student.'), findsOneWidget);
      await tester.ensureVisible(find.text('Start a check-in'));
      await tester.tap(find.text('Start a check-in'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Cough'));
      await tester.tap(find.widgetWithText(FilterChip, 'Cough'));
      await tester.pump();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.ensureVisible(find.text('Create assessment'));
      await tester.tap(find.text('Create assessment'));
      await tester.pumpAndSettle();
      expect(find.text('Software test result only.'), findsOneWidget);
      final submitted = requests.firstWhere(
        (r) => r.url.path == '/assessments' && r.method == 'POST',
      );
      final body = jsonDecode(submitted.body);
      expect(body['symptoms'], ['cough']);
      expect(body['consent'], isTrue);
      expect(submitted.headers['Authorization'], 'Bearer fixture-session');
      await tester.ensureVisible(find.text('Back'));
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.history).last);
      await tester.pumpAndSettle();
      expect(find.text('Assessment · 2026-11-03 12:00:00 UTC'), findsOneWidget);
      await tester.ensureVisible(
        find.text('Assessment · 2026-11-03 12:00:00 UTC'),
      );
      await tester.tap(find.text('Assessment · 2026-11-03 12:00:00 UTC'));
      await tester.pumpAndSettle();
      expect(find.text('Software test result only.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.menu_book_outlined).last);
      await tester.pumpAndSettle();
      expect(find.text('Test guidance'), findsOneWidget);
      expect(find.text('Fixture diet entry'), findsOneWidget);
      final filter = find.widgetWithText(ChoiceChip, 'Precautions');
      await tester.ensureVisible(filter);
      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(find.text('Fixture diet entry'), findsNothing);
      expect(find.text('Fixture precaution entry'), findsOneWidget);
    },
  );

  for (final size in [
    const Size(375, 812),
    const Size(812, 375),
    const Size(1200, 850),
  ]) {
    testWidgets('Authentication has no layout exceptions at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const SympCareApp());
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Sign in'));
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
}
