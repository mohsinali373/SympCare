import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Two-option segmented control whose glass thumb slides between options.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.signup, required this.onChanged});

  final bool signup;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Container(
        height: 52,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Palette.sageWash.withValues(alpha: .55),
          borderRadius: const BorderRadius.all(Radii.pill),
          border: Border.all(color: Palette.line),
        ),
        child: Stack(children: [
          AnimatedAlign(
            duration: Motion.morph,
            curve: Motion.spring,
            alignment: signup ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: .5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: const BorderRadius.all(Radii.pill),
                  boxShadow: Shadows.soft,
                  border: Border.all(color: Palette.glassEdge.withValues(alpha: .6)),
                ),
              ),
            ),
          ),
          Row(children: [
            for (final option in const [(false, 'Sign in'), (true, 'Create account')])
              Expanded(
                child: Semantics(
                  selected: signup == option.$1,
                  button: true,
                  child: InkWell(
                    borderRadius: const BorderRadius.all(Radii.pill),
                    onTap: onChanged == null ? null : () => onChanged!(option.$1),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: Motion.hover,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w600,
                          color: signup == option.$1 ? Palette.ink : Palette.muted,
                        ),
                        child: Text(option.$2),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      );
}

/// Text field with a soft coloured glow while focused.
class GlowField extends StatefulWidget {
  const GlowField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.obscure = false,
    this.keyboardType,
    this.autofill,
    this.helper,
    this.suffix,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String>? validator;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? autofill;
  final String? helper;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  State<GlowField> createState() => _GlowFieldState();
}

class _GlowFieldState extends State<GlowField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Focus(
        onFocusChange: (f) => setState(() => _focused = f),
        child: AnimatedContainer(
          duration: Motion.hover,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radii.md),
            boxShadow: _focused ? [BoxShadow(color: Palette.pine.withValues(alpha: .22), blurRadius: 18, spreadRadius: 1)] : const [],
          ),
          child: TextFormField(
            controller: widget.controller,
            obscureText: widget.obscure,
            keyboardType: widget.keyboardType,
            autofillHints: widget.autofill == null ? null : [widget.autofill!],
            textInputAction: widget.onSubmitted == null ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: widget.onSubmitted,
            validator: widget.validator,
            decoration: InputDecoration(
              labelText: widget.label,
              helperText: widget.helper,
              prefixIcon: AnimatedScale(
                scale: _focused ? 1.12 : 1,
                duration: Motion.hover,
                child: Icon(widget.icon, color: _focused ? Palette.pine : Palette.muted),
              ),
              suffixIcon: widget.suffix,
            ),
          ),
        ),
      );
}

/// Slides and fades a field in or out while keeping layout smooth.
class RevealField extends StatelessWidget {
  const RevealField({super.key, required this.visible, required this.child, this.top = 0});

  final bool visible;
  final Widget child;
  final double top;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: Motion.morph,
        switchInCurve: Motion.curve,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, a) => SizeTransition(
          sizeFactor: a,
          axisAlignment: -1,
          child: FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(-.08, 0), end: Offset.zero).animate(a), child: child),
          ),
        ),
        child: visible
            ? Padding(key: const ValueKey(true), padding: EdgeInsets.only(top: top, bottom: top == 0 ? Space.lg : 0), child: child)
            : const SizedBox(key: ValueKey(false), width: double.infinity),
      );
}

/// Primary call to action: gradient, shimmer, press feedback, and a smooth
/// morph into a spinner while the request runs.
class GlowButton extends StatelessWidget {
  const GlowButton({super.key, required this.label, required this.onPressed, this.icon, this.busy = false});

  final String label;
  final IconData? icon;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
        child: AnimatedContainer(
          duration: Motion.morph,
          curve: Motion.curve,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            gradient: const LinearGradient(colors: [Palette.heroEnd, Palette.heroStart]),
            boxShadow: [BoxShadow(color: Palette.heroMid.withValues(alpha: busy ? .2 : .45), blurRadius: 22, offset: const Offset(0, 10))],
            border: Border.all(color: Colors.white.withValues(alpha: .18)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(18)),
            child: Stack(children: [
              const Positioned.fill(child: Shimmer(strength: .18)),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: busy ? null : onPressed,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: Motion.hover,
                      child: busy
                          ? const SizedBox(
                              key: ValueKey('busy'),
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            )
                          : Row(key: ValueKey(label), mainAxisSize: MainAxisSize.min, children: [
                              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16))),
                              if (icon != null) ...[const SizedBox(width: Space.sm), Icon(icon, color: Colors.white, size: 20)],
                            ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Divider(color: Palette.line, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.md),
          child: Text('or', style: TextStyle(color: Palette.muted)),
        ),
        Expanded(child: Divider(color: Palette.line, height: 1)),
      ]);
}

/// Google-styled button for platforms with a native account picker.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed, required this.configured});

  final VoidCallback? onPressed;
  final bool configured;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: configured ? 'Continue with your Google account' : 'Google sign-in is not set up on this server yet',
        child: Pressable(
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                backgroundColor: Palette.dark ? const Color(0xFF131314) : Colors.white,
                foregroundColor: Palette.dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F),
                side: BorderSide(color: Palette.dark ? const Color(0xFF8E918F) : const Color(0xFF747775)),
                shape: const StadiumBorder(),
              ),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(width: 20, height: 20, child: CustomPaint(painter: _GoogleLogo())),
                SizedBox(width: Space.md),
                Flexible(child: Text('Continue with Google', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        ),
      );
}

/// The four-colour Google "G", drawn as arcs plus the crossbar.
class _GoogleLogo extends CustomPainter {
  const _GoogleLogo();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .2;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    Paint arc(int color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Color(color);
    canvas.drawArc(rect, -math.pi * .25, -math.pi * .55, false, arc(0xFFEA4335));
    canvas.drawArc(rect, -math.pi * .8, -math.pi * .55, false, arc(0xFFFBBC05));
    canvas.drawArc(rect, math.pi * .65, -math.pi * .55, false, arc(0xFF34A853));
    canvas.drawArc(rect, math.pi * .1, math.pi * .55, false, arc(0xFF4285F4));
    canvas.drawRect(Rect.fromLTWH(size.width * .5, size.height * .42, size.width * .5, stroke), Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant _GoogleLogo oldDelegate) => false;
}

/// Live password strength from length and character variety.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({super.key, required this.password});

  final String password;

  static const _labels = ['Too short', 'Weak', 'Fair', 'Good', 'Strong'];
  static const _longLength = 14;

  int get _score {
    if (password.length < 10) return 0;
    final variety = [
      RegExp('[a-z]'),
      RegExp('[A-Z]'),
      RegExp(r'\d'),
      RegExp(r'[^A-Za-z0-9]'),
    ].where((r) => r.hasMatch(password)).length;
    return math.min(4, (variety - 1).clamp(1, 3) + (password.length >= _longLength ? 1 : 0));
  }

  @override
  Widget build(BuildContext context) {
    final score = _score;
    final color = [Palette.high, Palette.high, Palette.moderate, Palette.low, Palette.low][score];
    return Row(children: [
      for (int i = 0; i < 4; i++)
        Expanded(
          child: AnimatedContainer(
            duration: Motion.morph,
            curve: Motion.curve,
            height: 6,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radii.pill),
              color: i < score ? color : Palette.sageWash,
              boxShadow: i < score ? [BoxShadow(color: color.withValues(alpha: .4), blurRadius: 8)] : const [],
            ),
          ),
        ),
      const SizedBox(width: Space.sm),
      AnimatedSwitcher(
        duration: Motion.hover,
        child: Text(_labels[score], key: ValueKey(score), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

/// Glass chip floating up and down in 3D around the hero orb.
class FloatChip extends StatefulWidget {
  const FloatChip({super.key, required this.icon, required this.label, required this.phase});

  final IconData icon;
  final String label;
  final int phase;

  @override
  State<FloatChip> createState() => _FloatChipState();
}

class _FloatChipState extends State<FloatChip> with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _float,
        builder: (context, child) {
          final t = _float.value * 2 * math.pi + widget.phase * 2.1;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .002)
              ..translateByDouble(0.0, math.sin(t) * 10, 0.0, 1.0)
              ..rotateY(math.cos(t) * .25)
              ..rotateX(math.sin(t) * .12),
            child: child,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .12),
            borderRadius: const BorderRadius.all(Radii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 10))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(widget.icon, size: 18, color: Palette.heroAccent),
            const SizedBox(width: 8),
            Text(widget.label, style: const TextStyle(color: Palette.heroText, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

/// Headline whose words rise into place one after another.
class StaggeredHeadline extends StatelessWidget {
  const StaggeredHeadline({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    final still = reduceMotion(context);
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Wrap(children: [
          for (int i = 0; i < words.length; i++)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: still ? 1 : 0, end: 1),
              duration: Motion.reveal + Motion.stagger * i,
              curve: Interval(math.min(.85, i * .1), 1, curve: Motion.curve),
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: child),
              ),
              child: Text('${words[i]} ', style: style),
            ),
        ]),
      ),
    );
  }
}
