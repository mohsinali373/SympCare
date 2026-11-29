import 'package:flutter/widgets.dart';

/// Non-web platforms use the app's own Google button and the native picker.
const bool hasWebGoogleButton = false;

Widget webGoogleButton({required bool dark, required double width}) => const SizedBox.shrink();
