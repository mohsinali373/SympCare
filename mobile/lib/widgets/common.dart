import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * .32),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Palette.heroEnd, Palette.heroStart],
            ),
            boxShadow: [BoxShadow(color: Palette.heroMid.withValues(alpha: .45), blurRadius: 14, offset: const Offset(0, 6))],
            border: Border.all(color: Colors.white.withValues(alpha: .25)),
          ),
          child: Icon(Icons.monitor_heart_outlined, color: Colors.white, size: size * .56),
        ),
      );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.eyebrow, required this.title, this.subtitle});

  final String eyebrow;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 18, height: 2, color: Palette.clay),
        const SizedBox(width: Space.sm),
        Text(eyebrow.toUpperCase(),
            style: theme.labelMedium?.copyWith(color: Palette.clay, letterSpacing: 2.2, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: Space.sm),
      Semantics(header: true, child: Text(title, style: theme.headlineMedium)),
      if (subtitle != null) ...[
        const SizedBox(height: Space.md),
        Text(subtitle!, style: theme.bodyLarge?.copyWith(color: Palette.muted)),
      ],
    ]);
  }
}

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radii.sm),
              gradient: LinearGradient(colors: [Palette.sageWash, Palette.sageWash.withValues(alpha: .4)]),
              border: Border.all(color: Palette.glassEdge.withValues(alpha: .5)),
            ),
            child: Icon(icon, size: 20, color: Palette.pine),
          ),
          const SizedBox(width: Space.md),
        ],
        Expanded(child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge))),
      ]);
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.message, {super.key, this.urgent = false});

  final String message;
  final bool urgent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: urgent ? Palette.urgentWash : Palette.infoWash,
          borderRadius: const BorderRadius.all(Radii.md),
          border: Border.all(color: urgent ? Palette.high.withValues(alpha: .35) : Palette.line),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(urgent ? Icons.warning_amber_rounded : Icons.info_outline, color: urgent ? Palette.high : Palette.pine),
          const SizedBox(width: Space.md),
          Expanded(child: Text(message, style: TextStyle(height: 1.5, color: Palette.ink))),
        ]),
      );
}

/// Animated bar: gradient fill that grows in, a light sweep across the fill,
/// and a value that counts up alongside it.
class MetricBar extends StatelessWidget {
  const MetricBar({
    super.key,
    required this.label,
    required this.value,
    required this.display,
    this.color,
    this.emphasis = false,
  });

  final String label;
  final double value;
  final String display;
  final Color? color;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final fill = color ?? Palette.pine;
    final height = emphasis ? 12.0 : 8.0;
    return Semantics(
      label: '$label $display',
      child: ExcludeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, style: TextStyle(fontWeight: emphasis ? FontWeight.w600 : FontWeight.w500))),
            Text(display, style: TextStyle(fontFeatures: const [FontFeature.tabularFigures()], color: Palette.inkSoft, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: Space.sm),
          Container(
            height: height,
            decoration: BoxDecoration(color: Palette.sageWash.withValues(alpha: .7), borderRadius: const BorderRadius.all(Radii.pill)),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: still ? value : 0, end: value.clamp(0, 1)),
              duration: Motion.fill,
              curve: Curves.easeOutQuart,
              builder: (context, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radii.pill),
                    gradient: LinearGradient(colors: [fill.withValues(alpha: .75), fill]),
                    boxShadow: [BoxShadow(color: fill.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 2))],
                  ),
                  child: const ClipRRect(borderRadius: BorderRadius.all(Radii.pill), child: Shimmer(strength: .35)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A glowing pill badge; [pulse] adds a breathing halo for important states.
class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.label, required this.color, this.pulse = false});

  final String label;
  final Color color;
  final bool pulse;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .14),
          borderRadius: const BorderRadius.all(Radii.pill),
          border: Border.all(color: color.withValues(alpha: .4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _Dot(color: color, pulse: pulse && !reduceMotion(context)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ]),
      );
}

class _Dot extends StatefulWidget {
  const _Dot({required this.color, required this.pulse});

  final Color color;
  final bool pulse;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (widget.pulse) _beat.repeat();
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 10,
        height: 10,
        child: AnimatedBuilder(
          animation: _beat,
          builder: (context, _) => CustomPaint(
            painter: _DotPainter(widget.color, widget.pulse ? _beat.value : 0),
          ),
        ),
      );
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.color, this.t);

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (t > 0) canvas.drawCircle(c, 4 + t * 7, Paint()..color = color.withValues(alpha: (1 - t) * .45));
    canvas.drawCircle(c, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DotPainter old) => old.t != t || old.color != color;
}

/// Ring gauge with a gradient arc that sweeps in, a glowing head and a
/// counting centre value; tilts slightly in 3D for depth.
class RiskGauge extends StatelessWidget {
  const RiskGauge({super.key, required this.fraction, required this.color, required this.center, required this.caption, this.size = 168});

  final double fraction;
  final Color color;
  final double center;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) => TiltCard(
        maxTilt: .12,
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion(context) ? fraction : 0, end: fraction.clamp(0, 1)),
            duration: Motion.fill,
            curve: Curves.easeOutQuart,
            builder: (context, v, _) => CustomPaint(
              painter: _GaugePainter(v, color, Palette.sageWash, Palette.dark),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text((center * v / (fraction == 0 ? 1 : fraction)).round().toString(),
                      style: TextStyle(fontSize: size * .24, fontWeight: FontWeight.w600, color: Palette.ink, height: 1)),
                  Text(caption, style: TextStyle(color: Palette.muted, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.v, this.color, this.track, this.dark);

  final double v;
  final Color color;
  final Color track;
  final bool dark;
  static const _start = math.pi * .75;
  static const _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * .085;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - stroke);
    canvas.drawArc(rect, _start, _sweep, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track);
    if (v <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: _start,
        endAngle: _start + _sweep,
        colors: [color.withValues(alpha: .45), color],
        transform: const GradientRotation(0),
      ).createShader(rect);
    canvas.drawArc(rect, _start, _sweep * v, false, arc);
    final head = _start + _sweep * v;
    final at = rect.center + Offset(math.cos(head), math.sin(head)) * rect.width / 2;
    canvas.drawCircle(at, stroke * 1.3, Paint()..color = color.withValues(alpha: .25));
    canvas.drawCircle(at, stroke * .42, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) => old.v != v || old.color != color || old.dark != dark;
}

/// Indeterminate loader: a liquid gradient band gliding along a thin track.
class LiquidLoader extends StatefulWidget {
  const LiquidLoader({super.key});

  @override
  State<LiquidLoader> createState() => _LiquidLoaderState();
}

class _LiquidLoaderState extends State<LiquidLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300), value: .5);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _run.stop();
    } else if (!_run.isAnimating) {
      _run.repeat();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: SizedBox(
          height: 3,
          child: AnimatedBuilder(
            animation: _run,
            builder: (context, _) {
              final x = -1.5 + Curves.easeInOutCubic.transform(_run.value) * 3;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(x - .7, 0),
                    end: Alignment(x + .7, 0),
                    colors: [Palette.pine.withValues(alpha: 0), Palette.pine, Palette.clay, Palette.clay.withValues(alpha: 0)],
                    stops: const [0, .45, .55, 1],
                  ),
                ),
              );
            },
          ),
        ),
      );
}

/// Vertical list with consistent gaps, revealed in a staggered, scroll-synced way.
class Stacked extends StatelessWidget {
  const Stacked({super.key, required this.children, this.gap = Space.xl, this.reveal = true});

  final List<Widget> children;
  final double gap;
  final bool reveal;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            reveal ? ScrollReveal(index: i, child: children[i]) : children[i],
          ],
        ],
      );
}

/// Two columns on wide layouts, stacked on narrow ones.
class ResponsiveSplit extends StatelessWidget {
  const ResponsiveSplit({super.key, required this.start, required this.end, this.startFlex = 3, this.endFlex = 2});

  final Widget start;
  final Widget end;
  final int startFlex;
  final int endFlex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < Space.compactBreakpoint) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [start, const SizedBox(height: Space.lg), end]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: startFlex, child: start),
          const SizedBox(width: Space.lg),
          Expanded(flex: endFlex, child: end),
        ]);
      });
}

String percent(num value) => '${(value * 100).toStringAsFixed(1)}%';
