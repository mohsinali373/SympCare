import 'package:flutter_test/flutter_test.dart';
import 'package:sympcare/main.dart';

void main() {
  testWidgets('Sign in validates required inputs and signup is reachable', (
    tester,
  ) async {
    await tester.pumpWidget(const SympCareApp());
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Use at least 10 characters'), findsOneWidget);
    await tester.ensureVisible(find.text('New here? Create an account'));
    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    expect(find.text('Full name'), findsOneWidget);
  });
}
