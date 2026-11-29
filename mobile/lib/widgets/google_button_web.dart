import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as gsi;

/// On the web Google requires its own rendered button (Google Identity Services).
const bool hasWebGoogleButton = true;

Widget webGoogleButton({required bool dark, required double width}) => gsi.renderButton(
      configuration: gsi.GSIButtonConfiguration(
        theme: dark ? gsi.GSIButtonTheme.filledBlack : gsi.GSIButtonTheme.outline,
        size: gsi.GSIButtonSize.large,
        text: gsi.GSIButtonText.continueWith,
        shape: gsi.GSIButtonShape.pill,
        minimumWidth: width,
      ),
    );
