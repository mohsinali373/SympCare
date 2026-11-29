import 'package:flutter/material.dart';

import 'api.dart';
import 'core/appearance.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'core/tokens.dart';
import 'screens/shell.dart';

void main() => runApp(const SympCareApp());

class SympCareApp extends StatefulWidget {
  const SympCareApp({super.key, this.api, this.appearance});

  final Api? api;
  final Appearance? appearance;

  @override
  State<SympCareApp> createState() => _SympCareAppState();
}

class _SympCareAppState extends State<SympCareApp> {
  late final AppSession _session = AppSession(widget.api ?? Api());
  late final Appearance _appearance = widget.appearance ?? Appearance();

  @override
  void initState() {
    super.initState();
    _appearance.addListener(_onAppearance);
    _session.restore();
    if (widget.appearance == null) {
      _appearance.load(WidgetsBinding.instance.platformDispatcher.platformBrightness);
    }
  }

  /// Theme colours are read from tokens at build time, so every element is
  /// marked dirty to repaint in the new appearance without losing state.
  void _onAppearance() {
    setState(() {});
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  void dispose() {
    _appearance.removeListener(_onAppearance);
    if (widget.appearance == null) _appearance.dispose();
    if (widget.api == null) _session.api.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppearanceScope(
        appearance: _appearance,
        child: MaterialApp(
          title: 'SympCare',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          themeAnimationDuration: Duration.zero,
          builder: (context, child) => ScaledView(child: child ?? const SizedBox.shrink()),
          home: Workspace(session: _session),
        ),
      );
}

/// Lays the app out on a larger logical canvas and scales it down, exactly
/// like browser zoom. Hit testing and text input follow the transform.
class ScaledView extends StatelessWidget {
  const ScaledView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < Display.scaleFromWidth) return child;
    const scale = Display.wideScale;
    final size = media.size / scale;
    return MediaQuery(
      data: media.copyWith(
        size: size,
        padding: media.padding / scale,
        viewPadding: media.viewPadding / scale,
        viewInsets: media.viewInsets / scale,
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: Transform.scale(scale: scale, alignment: Alignment.topLeft, child: child),
        ),
      ),
    );
  }
}
