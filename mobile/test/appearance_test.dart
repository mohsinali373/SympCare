import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sympcare/core/appearance.dart';
import 'package:sympcare/core/tokens.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Palette.dark = false);

  test('first run follows system brightness, then toggles and remembers', () async {
    final appearance = Appearance();
    await appearance.load(Brightness.dark);
    expect(appearance.dark, isTrue);
    expect(Palette.dark, isTrue);

    appearance.toggleDark();
    expect(appearance.dark, isFalse);
    expect(Palette.paper, const Color(0xFFF2EFE7));

    final reloaded = Appearance();
    await reloaded.load(Brightness.dark);
    expect(reloaded.dark, isFalse, reason: 'saved choice wins over system brightness');
  });

  test('sidebar collapse state toggles and persists', () async {
    final appearance = Appearance();
    await appearance.load(Brightness.light);
    expect(appearance.railCollapsed, isFalse);
    appearance.toggleRail();
    final reloaded = Appearance();
    await reloaded.load(Brightness.light);
    expect(reloaded.railCollapsed, isTrue);
  });

  test('unknown attention level renders neutral, not as low risk', () {
    expect(Palette.level(-1, 3), Palette.muted);
    expect(Palette.level(0, 3), Palette.low);
    expect(Palette.level(2, 3), Palette.high);
  });
}
