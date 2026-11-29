import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tokens.dart';

/// Light/dark mode and sidebar state, remembered between visits.
class Appearance extends ChangeNotifier {
  static const _darkKey = 'appearance.dark';
  static const _collapsedKey = 'appearance.railCollapsed';

  bool _dark = false;
  bool _railCollapsed = false;
  SharedPreferences? _prefs;

  bool get dark => _dark;
  bool get railCollapsed => _railCollapsed;

  /// Loads saved choices; falls back to the system brightness on first run.
  Future<void> load(Brightness system) async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } on Exception {
      _prefs = null;
    }
    _dark = _prefs?.getBool(_darkKey) ?? system == Brightness.dark;
    _railCollapsed = _prefs?.getBool(_collapsedKey) ?? false;
    Palette.dark = _dark;
    notifyListeners();
  }

  void toggleDark() {
    _dark = !_dark;
    Palette.dark = _dark;
    _prefs?.setBool(_darkKey, _dark);
    notifyListeners();
  }

  void toggleRail() {
    _railCollapsed = !_railCollapsed;
    _prefs?.setBool(_collapsedKey, _railCollapsed);
    notifyListeners();
  }
}

/// Exposes [Appearance] to the widget tree.
class AppearanceScope extends InheritedNotifier<Appearance> {
  const AppearanceScope({super.key, required Appearance appearance, required super.child})
      : super(notifier: appearance);

  static Appearance of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppearanceScope>()!.notifier!;
}
