import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/tokens.dart';

/// Frosted translucent surface with a crisp 1px edge and layered shadow.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.xl),
    this.tint = const Color(0xB8FFFDF9),
    this.blur = 18,
    this.radius = Radii.lg,
    this.shadows = Shadows.soft,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final double blur;
  final Radius radius;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.all(radius);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: const Color(0xCCFFFFFF)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint, tint.withValues(alpha: tint.a * .82)],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          border: Border.all(color: Palette.line, width: .6),
        ),
        child: Material(type: MaterialType.transparency, child: Padding(padding: padding, child: child)),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadows),
      child: ClipRRect(
        borderRadius: shape,
        child: blur <= 0
            ? surface
            : BackdropFilter(filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: surface),
      ),
    );
  }
}

/// A deep pine surface used for hero blocks.
class InkPanel extends StatelessWidget {
  const InkPanel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.xxl)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radii.lg),
          boxShadow: Shadows.lifted,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Palette.pineDeep, Palette.pine, Color(0xFF2C6153)],
            stops: [0, .6, 1],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radii.lg),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Material(type: MaterialType.transparency, child: Padding(padding: padding, child: child)),
        ),
      );
}
