import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sympcare/api.dart';
import 'package:sympcare/main.dart';
import 'package:sympcare/screens/feedback_form.dart';
import 'package:sympcare/widgets/symptom_picker.dart';

/// Endpoint fixtures exercise UI state and payloads, not clinical inference.
void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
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
        'symptoms': ['cough'],
        'risk_assessment': {
          'level': 'Moderate',
          'points': 40,
          'advice': 'Fixture advice for attention level.',
          'method': 'Fixture method.',
          'review_status': 'Fixture review status.',
          'factors': [
            {'factor': 'Reported severity', 'points': 5, 'detail': '2 of 5'},
          ],
        },
        'plain_explanation': ['Fixture plain explanation line.'],
      };
      final rules = {
        'severity_scale': [
          for (final (i, l) in ['Mild', 'Noticeable', 'Moderate', 'Strong', 'Severe'].indexed)
            {'value': i + 1, 'label': l},
        ],
        'default_severity': 2,
        'duration_limits': {'min': 0, 'max': 365, 'default': 1},
        'age_limits': {'min': 18, 'max': 120},
        'gender_options': ['Female', 'Male', 'Other', 'Prefer not to say'],
        'default_gender': 'Prefer not to say',
        'categories': ['Breathing & chest'],
        'urgent_banner': 'Fixture urgent banner.',
        'risk_levels': [
          {'name': 'Low', 'advice': 'a'},
          {'name': 'Moderate', 'advice': 'b'},
          {'name': 'High', 'advice': 'c'},
        ],
      };
      Map<String, dynamic>? savedFeedback;
      final api = Api(
        client: MockClient((req) async {
          requests.add(req);
          dynamic response;
          switch (req.url.path) {
            case '/auth/register':
              response = {'token': 'fixture-session', 'expires_in': 21600};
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
              response = {'mode': 'synthetic_demo', 'trained': false, 'classes': ['Fixture pattern']};
              break;
            case '/auth/providers':
              response = {'password': true, 'google_client_id': null};
              break;
            case '/rules':
              response = rules;
              break;
            case '/assessments/fixture-assessment/feedback':
              if (req.method == 'PUT') {
                savedFeedback = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
                response = {...savedFeedback!, 'updated_at': '2026-11-29 10:00:00'};
              } else {
                response = null;
              }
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
                          'top_label': 'Fixture pattern',
                          'risk_level': 'Moderate',
                          'triage': 'routine',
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
      tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(SympCareApp(api: api));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Student');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'student@example.test',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'Example12345!');
      await tester.enterText(find.byType(TextFormField).at(3), 'Example12345!');
      await tester.ensureVisible(find.text('Create my account'));
      await tester.tap(find.text('Create my account'));
      await tester.pumpAndSettle();
      expect(find.text('Hello, Student.'), findsOneWidget);
      await tester.ensureVisible(find.text('Start a check-in'));
      await tester.tap(find.text('Start a check-in'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(SymptomTile, 'Cough'));
      await tester.tap(find.widgetWithText(SymptomTile, 'Cough'));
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
      expect(find.text('Fixture advice for attention level.'), findsOneWidget);
      expect(find.text('Fixture plain explanation line.'), findsOneWidget);
      final ratings = find.descendant(
        of: find.byType(FeedbackForm),
        matching: find.widgetWithText(OutlinedButton, '4'),
      );
      expect(ratings, findsNWidgets(3));
      for (int i = 0; i < 3; i++) {
        await tester.ensureVisible(ratings.at(i));
        await tester.tap(ratings.at(i));
        await tester.pump();
      }
      await tester.ensureVisible(find.text('Save feedback'));
      await tester.tap(find.text('Save feedback'));
      await tester.pumpAndSettle();
      expect(savedFeedback?['usefulness'], 4);
      expect(savedFeedback?['trust'], 4);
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
      tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(const SympCareApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Continue with email'));
      expect(find.text('Continue with email'), findsOneWidget);
    });
  }
}
