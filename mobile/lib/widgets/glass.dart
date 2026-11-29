import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Boosts saturation of what is behind the glass so colour "bleeds" through.
const _saturate = ColorFilter.matrix(<double>[
  1.45, -0.32, -0.13, 0, 0, //
  -0.13, 1.33, -0.20, 0, 0, //
  -0.13, -0.32, 1.45, 0, 0, //
  0, 0, 0, 1, 0,
]);

/// Liquid glass surface: saturated backdrop blur, a specular rim brightest at
/// the top-left and an inner highlight. No hover wash, so content stays crisp.
class GlassPanel extends StatefulWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.xl),
    this.radius = Radii.lg,
    this.blur = 24,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Radius radius;
  final double blur;
  final Color? tint;

  @override
  State<GlassPanel> createState() => _GlassPanelState();
}

class _GlassPanelState extends State<GlassPanel> {
  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.all(widget.radius);
    final tint = widget.tint ?? Palette.glassTint;
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint.withValues(alpha: (tint.a + .12).clamp(0, 1)), tint, tint.withValues(alpha: tint.a * .7)],
          stops: const [0, .45, 1],
        ),
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius: widget.radius, dark: Palette.dark),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: Shadows.soft),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.compose(outer: ImageFilter.blur(sigmaX: widget.blur, sigmaY: widget.blur), inner: _saturate),
          child: Material(type: MaterialType.transparency, child: surface),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.dark});

  final Radius radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(.6), radius);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: dark ? .45 : .95),
          Colors.white.withValues(alpha: dark ? .06 : .25),
          Colors.white.withValues(alpha: dark ? .02 : .1),
          Colors.white.withValues(alpha: dark ? .22 : .55),
        ],
        stops: const [0, .35, .7, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);
    final inner = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [Colors.white.withValues(alpha: dark ? .07 : .35), Colors.white.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), inner);
  }

  @override
  bool shouldRepaint(covariant _RimPainter old) => old.dark != dark || old.radius != radius;
}

/// Deep green hero surface with a moving light band, used for key calls to action.
class InkPanel extends StatelessWidget {
  const InkPanel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.xxl)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radii.lg),
          boxShadow: Shadows.lifted,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Palette.heroStart, Palette.heroMid, Palette.heroEnd],
            stops: [0, .6, 1],
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radii.lg),
          child: CustomPaint(
            foregroundPainter: _RimPainter(radius: Radii.lg, dark: true),
            child: Stack(children: [
              const Positioned.fill(child: Shimmer(period: Duration(seconds: 6), strength: .08)),
              Material(type: MaterialType.transparency, child: Padding(padding: padding, child: child)),
            ]),
          ),
        ),
      );
}
