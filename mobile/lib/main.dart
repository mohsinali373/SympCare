import 'package:flutter/material.dart';

import 'api.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'screens/shell.dart';

void main() => runApp(const SympCareApp());

class SympCareApp extends StatefulWidget {
  const SympCareApp({super.key, this.api});

  final Api? api;

  @override
  State<SympCareApp> createState() => _SympCareAppState();
}

class _SympCareAppState extends State<SympCareApp> {
  late final AppSession _session = AppSession(widget.api ?? Api());

  @override
  void dispose() {
    if (widget.api == null) _session.api.dispose();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SympCare',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: Workspace(session: _session),
      );
}
