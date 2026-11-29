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
              colors: [Palette.pine, Palette.pineDeep],
            ),
            boxShadow: Shadows.soft,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: theme.labelMedium?.copyWith(color: Palette.clay, letterSpacing: 2, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: Space.sm),
        Semantics(header: true, child: Text(title, style: theme.headlineMedium)),
        if (subtitle != null) ...[
          const SizedBox(height: Space.md),
          Text(subtitle!, style: theme.bodyLarge?.copyWith(color: Palette.muted)),
        ],
      ],
    );
  }
}

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Palette.sageWash, borderRadius: BorderRadius.all(Radii.sm)),
              child: Icon(icon, size: 20, color: Palette.pine),
            ),
            const SizedBox(width: Space.md),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
        ],
      );
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.message, {super.key, this.urgent = false});

  final String message;
  final bool urgent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: urgent ? Palette.urgentWash : Palette.infoWash.withValues(alpha: .85),
          borderRadius: const BorderRadius.all(Radii.md),
          border: Border.all(color: urgent ? Palette.high.withValues(alpha: .25) : Palette.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(urgent ? Icons.warning_amber_rounded : Icons.info_outline, color: urgent ? Palette.high : Palette.pine),
            const SizedBox(width: Space.md),
            Expanded(child: Text(message, style: const TextStyle(height: 1.5, color: Palette.ink))),
          ],
        ),
      );
}

/// Horizontal bar for a 0..1 value with a label and formatted value.
class MetricBar extends StatelessWidget {
  const MetricBar({super.key, required this.label, required this.value, required this.display, this.color, this.emphasis = false});

  final String label;
  final double value;
  final String display;
  final Color? color;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Semantics(
      label: '$label $display',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(label, style: TextStyle(fontWeight: emphasis ? FontWeight.w600 : FontWeight.w500)),
              ),
              Text(display, style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()], color: Palette.inkSoft)),
            ]),
            const SizedBox(height: Space.sm),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radii.pill),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? value : 0, end: value.clamp(0, 1)),
                duration: Motion.reveal,
                curve: Motion.curve,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: emphasis ? 10 : 7,
                  color: color ?? Palette.pine,
                  backgroundColor: Palette.sageWash.withValues(alpha: .7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: const BorderRadius.all(Radii.pill),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Vertical list with consistent gaps, optionally revealed on scroll.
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
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < Space.compactBreakpoint) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [start, const SizedBox(height: Space.lg), end],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: startFlex, child: start),
              const SizedBox(width: Space.lg),
              Expanded(flex: endFlex, child: end),
            ],
          );
        },
      );
}

String percent(num value) => '${(value * 100).toStringAsFixed(1)}%';
