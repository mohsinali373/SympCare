import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/depth_orb.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
const _minPassword = 10;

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
  late final _endpoint = TextEditingController(text: widget.session.api.base);
  bool _signup = false;
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm, _endpoint]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final ok = await widget.session.run(() => widget.session.authenticate(
          signup: _signup,
          email: _email.text,
          password: _password.text,
          name: _name.text,
        ));
    if (ok) {
      _password.clear();
      _confirm.clear();
    }
  }

  void _applyEndpoint() {
    final value = _endpoint.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty) {
      widget.session.showError('Enter a valid API URL');
      return;
    }
    widget.session.api.base = value.replaceAll(RegExp(r'/$'), '');
    widget.session.clearError();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= Space.wideBreakpoint;
          final form = ScrollReveal(child: _formCard(context));
          final intro = ScrollReveal(index: 1, child: _intro(context, wide));
          if (!wide) return Column(children: [form, const SizedBox(height: Space.xl), intro]);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: intro),
              const SizedBox(width: Space.xxl),
              Expanded(flex: 5, child: form),
            ],
          );
        },
      );

  Widget _intro(BuildContext context, bool wide) {
    final theme = Theme.of(context).textTheme;
    const points = [
      (Icons.checklist_rounded, 'Select symptoms or describe them in your own words.'),
      (Icons.insights_outlined, 'See which symptoms influenced the result, explained with SHAP and LIME.'),
      (Icons.person_search_outlined, 'Get an attention level personalised to your age, history and severity.'),
      (Icons.picture_as_pdf_outlined, 'Reopen saved assessments and export a PDF report.'),
    ];
    return InkPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (wide) Center(child: DepthOrb(size: 240, scroll: widget.scroll, onDark: true)),
          if (wide) const SizedBox(height: Space.lg),
          Text('Early symptom insight you can understand.',
              style: theme.displaySmall?.copyWith(color: Colors.white, fontSize: 34)),
          const SizedBox(height: Space.xl),
          for (final item in points)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(item.$1, size: 22, color: Palette.sageWash),
                const SizedBox(width: Space.md),
                Expanded(child: Text(item.$2, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5))),
              ]),
            ),
          const Divider(color: Color(0x33FFFFFF)),
          const Text(
            'Educational prototype for adults 18+. It does not diagnose. Seek urgent care in an emergency.',
            style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    final busy = widget.session.busy;
    final theme = Theme.of(context).textTheme;
    return GlassPanel(
      padding: const EdgeInsets.all(Space.xxl),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              BrandMark(size: 44),
              SizedBox(width: Space.md),
              Flexible(child: Text('SympCare', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: -.8))),
            ]),
            const SizedBox(height: Space.xl),
            Text(_signup ? 'Create your account' : 'Welcome back.', textAlign: TextAlign.center, style: theme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Space.sm),
            Text(
              _signup ? 'Create a profile to save your assessments.' : 'Sign in to start or review an assessment.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Palette.muted),
            ),
            const SizedBox(height: Space.xl),
            if (_signup) ...[
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
              ),
              const SizedBox(height: Space.lg),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => _emailPattern.hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email',
            ),
            const SizedBox(height: Space.lg),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'At least $_minPassword characters',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (v) => (v ?? '').length < _minPassword ? 'Use at least $_minPassword characters' : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_signup) ...[
              const SizedBox(height: Space.lg),
              TextFormField(
                controller: _confirm,
                obscureText: _obscure,
                decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_outline)),
                validator: (v) => v != _password.text ? 'Passwords must match' : null,
              ),
            ],
            const SizedBox(height: Space.xl),
            Pressable(
              child: FilledButton.icon(
                onPressed: busy ? null : _submit,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(_signup ? 'Create account' : 'Sign in'),
              ),
            ),
            const SizedBox(height: Space.sm),
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                        _signup = !_signup;
                        widget.session.clearError();
                      }),
              child: Text(_signup ? 'Already have an account? Sign in' : 'New here? Create an account'),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: const Text('Connection settings', style: TextStyle(color: Palette.muted)),
              children: [
                TextField(
                  controller: _endpoint,
                  decoration: const InputDecoration(
                    labelText: 'API base URL',
                    helperText: 'Android emulator: http://10.0.2.2:8000',
                  ),
                ),
                const SizedBox(height: Space.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(onPressed: busy ? null : _applyEndpoint, child: const Text('Apply address')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
