import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Lightweight 3D scene: a perspective-projected point sphere with an orbit
/// ring and a pulse core. Rotation follows time, page scroll and the pointer.
class DepthOrb extends StatefulWidget {
  const DepthOrb({super.key, this.size = 260, this.scroll, this.onDark = false});

  final double size;
  final ScrollController? scroll;
  final bool onDark;

  @override
  State<DepthOrb> createState() => _DepthOrbState();
}

class _DepthOrbState extends State<DepthOrb> with SingleTickerProviderStateMixin {
  static const _cycle = Duration(seconds: 48);
  late final AnimationController _spin = AnimationController(vsync: this, duration: _cycle);
  final ValueNotifier<Offset> _pointer = ValueNotifier(Offset.zero);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _pointer.dispose();
    super.dispose();
  }

  double get _scrollOffset {
    final scroll = widget.scroll;
    return scroll != null && scroll.hasClients ? scroll.offset : 0;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: MouseRegion(
          onHover: (event) => _pointer.value = Offset(
            (event.localPosition.dx / widget.size - .5) * 2,
            (event.localPosition.dy / widget.size - .5) * 2,
          ),
          onExit: (_) => _pointer.value = Offset.zero,
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _OrbPainter(
                repaint: Listenable.merge([_spin, _pointer, if (widget.scroll != null) widget.scroll!]),
                angle: () => _spin.value * 2 * math.pi + _scrollOffset * .004,
                pointer: () => _pointer.value,
                onDark: widget.onDark,
              ),
            ),
          ),
        ),
      );
}

class _Vec {
  const _Vec(this.x, this.y, this.z);
  final double x, y, z;
}

final List<_Vec> _sphere = _fibonacciSphere(150);

List<_Vec> _fibonacciSphere(int count) {
  final golden = math.pi * (3 - math.sqrt(5));
  return [
    for (int i = 0; i < count; i++)
      () {
        final y = 1 - (i / (count - 1)) * 2;
        final r = math.sqrt(1 - y * y);
        final theta = golden * i;
        return _Vec(math.cos(theta) * r, y, math.sin(theta) * r);
      }(),
  ];
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required Listenable repaint, required this.angle, required this.pointer, required this.onDark})
      : super(repaint: repaint);

  final double Function() angle;
  final Offset Function() pointer;
  final bool onDark;
  static const _camera = 3.4;
  static const _accentEvery = 13;

  _Vec _rotate(_Vec p, double yaw, double pitch) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final x1 = p.x * cy + p.z * sy;
    final z1 = -p.x * sy + p.z * cy;
    final cp = math.cos(pitch), sp = math.sin(pitch);
    return _Vec(x1, p.y * cp - z1 * sp, p.y * sp + z1 * cp);
  }

  Offset _project(_Vec p, Offset center, double radius) {
    final scale = _camera / (_camera - p.z);
    return center + Offset(p.x * radius * scale, p.y * radius * scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .36;
    final tilt = pointer();
    final yaw = angle() + tilt.dx * .5;
    final pitch = .38 + tilt.dy * .35;
    final back = onDark ? const Color(0x667FA593) : Palette.sage.withValues(alpha: .45);
    final front = onDark ? Colors.white : Palette.pine;

    _paintHalo(canvas, center, radius);
    _paintRing(canvas, center, radius, yaw, pitch, front);

    final points = [for (final p in _sphere) _rotate(p, yaw, pitch)]..sort((a, b) => a.z.compareTo(b.z));
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final depth = (p.z + 1) / 2;
      final accent = i % _accentEvery == 0 && depth > .45;
      final color = accent ? Palette.clay : Color.lerp(back, front, depth)!;
      final dot = (accent ? 3.6 : 1.3) + depth * 2.2;
      final at = _project(p, center, radius);
      if (accent) canvas.drawCircle(at, dot * 2.6, Paint()..color = Palette.clay.withValues(alpha: .14));
      canvas.drawCircle(at, dot, Paint()..color = color.withValues(alpha: .35 + depth * .65));
    }
    _paintCore(canvas, center, radius, front);
  }

  void _paintHalo(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius * 1.55,
      Paint()
        ..shader = RadialGradient(colors: [
          (onDark ? Colors.white : Palette.sage).withValues(alpha: .16),
          Colors.transparent,
        ]).createShader(Rect.fromCircle(center: center, radius: radius * 1.55)),
    );
  }

  void _paintRing(Canvas canvas, Offset center, double radius, double yaw, double pitch, Color front) {
    const steps = 96;
    for (int i = 0; i < steps; i++) {
      final a = i / steps * 2 * math.pi;
      final p = _rotate(_Vec(math.cos(a) * 1.32, 0, math.sin(a) * 1.32), yaw * .35, pitch + .5);
      final depth = (p.z / 1.32 + 1) / 2;
      canvas.drawCircle(
        _project(p, center, radius),
        .8 + depth * 1.2,
        Paint()..color = front.withValues(alpha: .12 + depth * .4),
      );
    }
  }

  void _paintCore(Canvas canvas, Offset center, double radius, Color front) {
    final core = radius * .42;
    canvas.drawCircle(center, core, Paint()..color = (onDark ? Colors.white : Palette.surface).withValues(alpha: .9));
    canvas.drawCircle(
      center,
      core,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Palette.pine.withValues(alpha: .25),
    );
    final w = core * .78;
    final pulse = Path()
      ..moveTo(center.dx - w, center.dy)
      ..lineTo(center.dx - w * .38, center.dy)
      ..lineTo(center.dx - w * .16, center.dy - w * .5)
      ..lineTo(center.dx + w * .1, center.dy + w * .52)
      ..lineTo(center.dx + w * .32, center.dy)
      ..lineTo(center.dx + w, center.dy);
    canvas.drawPath(
      pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = core * .1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Palette.pine,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbPainter oldDelegate) => oldDelegate.onDark != onDark;
}
