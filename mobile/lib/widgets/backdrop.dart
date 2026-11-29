import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Living aurora: soft colour fields drifting on slow Lissajous paths, with
/// scroll parallax. Gives the liquid glass real colour to refract.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({super.key, required this.child, this.scroll});

  final Widget child;
  final ScrollController? scroll;

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop> with SingleTickerProviderStateMixin {
  static const _cycle = Duration(seconds: 60);
  late final AnimationController _flow = AnimationController(vsync: this, duration: _cycle);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _flow.stop();
    } else if (!_flow.isAnimating) {
      _flow.repeat();
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _AuroraPainter(
              repaint: Listenable.merge([_flow, if (widget.scroll != null) widget.scroll!]),
              time: () => _flow.value,
              scroll: () => widget.scroll != null && widget.scroll!.hasClients ? widget.scroll!.offset : 0,
              colors: Palette.aurora,
              base: Palette.paper,
              dark: Palette.dark,
            ),
          ),
        ),
        widget.child,
      ]);
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required Listenable repaint,
    required this.time,
    required this.scroll,
    required this.colors,
    required this.base,
    required this.dark,
  }) : super(repaint: repaint);

  final double Function() time;
  final double Function() scroll;
  final List<Color> colors;
  final Color base;
  final bool dark;

  static const _paths = [
    (.18, .16, .22, .14, 1.0, 2.0, .0),
    (.82, .22, .18, .20, 2.0, 1.0, 1.3),
    (.28, .82, .20, .16, 1.0, 3.0, 2.1),
    (.78, .78, .16, .18, 3.0, 2.0, .7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);
    final t = time() * 2 * math.pi;
    final parallax = scroll();
    final reach = size.longestSide * .62;
    for (int i = 0; i < _paths.length; i++) {
      final p = _paths[i];
      final center = Offset(
        size.width * (p.$1 + p.$3 * math.sin(t * p.$5 + p.$7)),
        size.height * (p.$2 + p.$4 * math.cos(t * p.$6 + p.$7)) - parallax * (.05 + i * .03),
      );
      final color = colors[i % colors.length];
      canvas.drawCircle(
        center,
        reach,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: dark ? .55 : .60),
            color.withValues(alpha: dark ? .18 : .22),
            color.withValues(alpha: 0),
          ], stops: const [0, .45, 1]).createShader(Rect.fromCircle(center: center, radius: reach)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.dark != dark || old.base != base;
}
