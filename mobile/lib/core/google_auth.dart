import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

/// Thin wrapper over google_sign_in v7. The OAuth client ID comes from the
/// backend (`/auth/providers`), so nothing is hard-coded in the app.
class GoogleAuth {
  GoogleAuth._();

  static String? _initializedFor;
  static StreamSubscription<GoogleSignInAuthenticationEvent>? _subscription;

  /// Initialises Google sign-in once and forwards each ID token to [onIdToken].
  static Future<void> start({
    required String clientId,
    required bool web,
    required void Function(String idToken) onIdToken,
    required void Function(String message) onError,
  }) async {
    final signIn = GoogleSignIn.instance;
    if (_initializedFor != clientId) {
      await signIn.initialize(clientId: web ? clientId : null, serverClientId: web ? null : clientId);
      _initializedFor = clientId;
    }
    await _subscription?.cancel();
    _subscription = signIn.authenticationEvents.listen(
      (event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          final token = event.user.authentication.idToken;
          if (token == null) {
            onError('Google did not return an identity token.');
          } else {
            onIdToken(token);
          }
        }
      },
      onError: (Object error) => onError(error is GoogleSignInException
          ? (error.description ?? 'Google sign-in was cancelled.')
          : 'Google sign-in failed.'),
    );
  }

  /// Opens the native account picker where the platform supports it (Android, iOS).
  static bool get canPrompt => GoogleSignIn.instance.supportsAuthenticate();

  static Future<void> prompt() => GoogleSignIn.instance.authenticate();

  static Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
