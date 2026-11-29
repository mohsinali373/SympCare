import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Warm paper backdrop with soft colour fields that drift with scroll
/// (parallax), giving the glass panels something real to frost.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({super.key, required this.child, this.scroll});

  final Widget child;
  final ScrollController? scroll;

  static const _fields = [
    (Alignment(-1.1, -1.0), Palette.sage, .42, 520.0, .10),
    (Alignment(1.15, -.35), Palette.clay, .20, 440.0, .18),
    (Alignment(-.6, 1.2), Palette.pine, .16, 560.0, .06),
  ];

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Palette.paper),
        for (final field in _fields)
          AnimatedBuilder(
            animation: scroll ?? const AlwaysStoppedAnimation(0),
            builder: (context, _) {
              final offset = !still && scroll != null && scroll!.hasClients ? scroll!.offset : 0.0;
              return Align(
                alignment: field.$1,
                child: Transform.translate(
                  offset: Offset(0, -offset * field.$5),
                  child: IgnorePointer(
                    child: Container(
                      width: field.$4,
                      height: field.$4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [field.$2.withValues(alpha: field.$3), field.$2.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        child,
      ],
    );
  }
}
