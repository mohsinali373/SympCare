import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../core/google_auth.dart';
import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/auth_parts.dart';
import '../widgets/common.dart';
import '../widgets/depth_orb.dart';
import '../widgets/glass.dart';
import '../widgets/google_button_stub.dart' if (dart.library.js_interop) '../widgets/google_button_web.dart';
import '../widgets/motion.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
const _minPassword = 10;
const _googleButtonWidth = 320.0;

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.session, this.scroll});

  final AppSession session;
  final ScrollController? scroll;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _signup = false;
  bool _obscure = true;
  int _shake = 0;
  String? _googleClientId;

  AppSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
    _loadProviders();
  }

  Future<void> _loadProviders() async {
    try {
      final clientId = (await s.providers())['google_client_id'] as String?;
      if (clientId == null || !mounted) return;
      await GoogleAuth.start(
        clientId: clientId,
        web: kIsWeb,
        onIdToken: (token) => s.run(() => s.googleSignIn(token)),
        onError: s.showError,
      );
      if (mounted) setState(() => _googleClientId = clientId);
    } on ApiError {
      // Server offers email sign-in only.
    }
  }

  @override
  void dispose() {
    GoogleAuth.stop();
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setMode(bool signup) {
    if (signup == _signup) return;
    setState(() => _signup = signup);
    s.clearError();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) {
      setState(() => _shake++);
      return;
    }
    final ok = await s.run(() => s.authenticate(signup: _signup, email: _email.text, password: _password.text, name: _name.text));
    if (ok) {
      _password.clear();
      _confirm.clear();
    } else if (mounted) {
      setState(() => _shake++);
    }
  }

  Future<void> _google() async {
    if (_googleClientId == null) {
      s.showError('Google sign-in is not set up on this server yet. The administrator needs to set SYMPC_GOOGLE_CLIENT_ID.');
      return;
    }
    if (GoogleAuth.canPrompt) await s.run(GoogleAuth.prompt);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= Space.wideBreakpoint;
        final form = ScrollReveal(child: _formCard(context));
        final hero = ScrollReveal(index: 1, child: _Hero(scroll: widget.scroll, wide: wide));
        if (!wide) return Column(children: [form, const SizedBox(height: Space.xl), hero]);
        // Top-aligned so the hero never shifts while the form grows or shrinks.
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 6, child: hero),
          const SizedBox(width: Space.xxl),
          Expanded(flex: 5, child: form),
        ]);
      });

  Widget _formCard(BuildContext context) {
    final busy = s.busy;
    final theme = Theme.of(context).textTheme;
    return Shake(
      trigger: _shake,
      child: GlassPanel(
        padding: const EdgeInsets.all(Space.xxl),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const BrandMark(size: 42),
              const SizedBox(width: Space.md),
              Text('SympCare', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -.8, color: Palette.ink)),
            ]),
            const SizedBox(height: Space.xl),
            ModeSwitch(signup: _signup, onChanged: busy ? null : _setMode),
            const SizedBox(height: Space.xl),
            AnimatedSwitcher(
              duration: Motion.morph,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(0, .3), end: Offset.zero).animate(a), child: child),
              ),
              child: Column(key: ValueKey(_signup), children: [
                Text(_signup ? 'Create your account' : 'Welcome back.',
                    textAlign: TextAlign.center, style: theme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: Space.xs),
                Text(_signup ? 'Save assessments and personalise your results.' : 'Sign in to start or review an assessment.',
                    textAlign: TextAlign.center, style: TextStyle(color: Palette.muted)),
              ]),
            ),
            const SizedBox(height: Space.xl),
            AnimatedSize(
              duration: Motion.morph,
              curve: Motion.curve,
              alignment: Alignment.topCenter,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _fields()),
            ),
            const SizedBox(height: Space.xl),
            GlowButton(
              label: _signup ? 'Create my account' : 'Continue with email',
              icon: Icons.arrow_forward_rounded,
              busy: busy,
              onPressed: _submit,
            ),
            const SizedBox(height: Space.lg),
            const OrDivider(),
            const SizedBox(height: Space.lg),
            Center(
              child: _googleClientId != null && hasWebGoogleButton
                  ? webGoogleButton(dark: Palette.dark, width: _googleButtonWidth)
                  : GoogleButton(onPressed: busy ? null : _google, configured: _googleClientId != null),
            ),
            const SizedBox(height: Space.lg),
            Text('Educational prototype for adults 18+. It does not diagnose.',
                textAlign: TextAlign.center, style: TextStyle(color: Palette.muted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  List<Widget> _fields() => [
        RevealField(
          visible: _signup,
          child: GlowField(
            controller: _name,
            label: 'Full name',
            icon: Icons.person_outline,
            validator: (v) => _signup && (v ?? '').trim().isEmpty ? 'Enter your name' : null,
          ),
        ),
        GlowField(
          controller: _email,
          label: 'Email address',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          autofill: AutofillHints.email,
          validator: (v) => _emailPattern.hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email',
        ),
        const SizedBox(height: Space.lg),
        GlowField(
          controller: _password,
          label: 'Password',
          icon: Icons.lock_outline,
          obscure: _obscure,
          autofill: _signup ? AutofillHints.newPassword : AutofillHints.password,
          helper: 'At least $_minPassword characters',
          onSubmitted: (_) => _submit(),
          suffix: IconButton(
            tooltip: _obscure ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: AnimatedSwitcher(
              duration: Motion.hover,
              child: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, key: ValueKey(_obscure)),
            ),
          ),
          validator: (v) => (v ?? '').length < _minPassword ? 'Use at least $_minPassword characters' : null,
        ),
        RevealField(visible: _signup, top: Space.md, child: StrengthMeter(password: _password.text)),
        RevealField(
          visible: _signup,
          child: GlowField(
            controller: _confirm,
            label: 'Confirm password',
            icon: Icons.lock_reset_outlined,
            obscure: _obscure,
            validator: (v) => _signup && v != _password.text ? 'Passwords must match' : null,
          ),
        ),
      ];
}

class _Hero extends StatelessWidget {
  const _Hero({required this.scroll, required this.wide});

  final ScrollController? scroll;
  final bool wide;

  static const _chips = [
    (Icons.account_tree_outlined, 'Tree SHAP', Alignment(-1.0, -.55), 0),
    (Icons.compare_arrows_outlined, 'LIME check', Alignment(1.0, -.2), 1),
    (Icons.person_search_outlined, 'Personalised', Alignment(-.85, .75), 2),
  ];
  static const _points = [
    'Describe symptoms in your own words or pick them.',
    'See exactly which symptoms moved the result.',
    'Get an attention level tuned to your profile.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return InkPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (wide)
          SizedBox(
            height: 330,
            child: Stack(alignment: Alignment.center, children: [
              DepthOrb(size: 320, scroll: scroll, onDark: true),
              for (final chip in _chips)
                Align(alignment: chip.$3, child: FloatChip(icon: chip.$1, label: chip.$2, phase: chip.$4)),
            ]),
          ),
        if (wide) const SizedBox(height: Space.lg),
        StaggeredHeadline(
          text: 'Early symptom insight you can understand.',
          style: theme.displaySmall?.copyWith(color: Palette.heroText, fontSize: wide ? 38 : 30),
        ),
        const SizedBox(height: Space.xl),
        for (final p in _points)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: Row(children: [
              const Icon(Icons.check_circle_outline, size: 20, color: Palette.heroAccent),
              const SizedBox(width: Space.md),
              Expanded(child: Text(p, style: const TextStyle(color: Palette.heroText, height: 1.5))),
            ]),
          ),
        const SizedBox(height: Space.sm),
        const Text('Not a diagnosis. Seek urgent care in an emergency.', style: TextStyle(color: Palette.heroMuted, fontSize: 13)),
      ]),
    );
  }
}
