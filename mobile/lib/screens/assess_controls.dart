import 'package:flutter/material.dart';

import '../core/tokens.dart';
import '../widgets/motion.dart';

class AssessmentSteps extends StatelessWidget {
  const AssessmentSteps({super.key, required this.current, required this.labels});

  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (int i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Row(children: [
                AnimatedContainer(
                  duration: Motion.hover,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: i <= current ? Palette.pine : Colors.white.withValues(alpha: .7),
                    shape: BoxShape.circle,
                    border: Border.all(color: i <= current ? Palette.pine : Palette.lineStrong),
                  ),
                  child: Center(
                    child: i < current
                        ? const Icon(Icons.check_rounded, size: 20, color: Colors.white)
                        : Text('${i + 1}',
                            style: TextStyle(color: i <= current ? Colors.white : Palette.muted, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(labels[i],
                      style: TextStyle(fontWeight: FontWeight.w600, color: i <= current ? Palette.ink : Palette.muted)),
                ),
              ]),
            ),
            if (i < labels.length - 1)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: Space.md),
                  color: i < current ? Palette.pine : Palette.lineStrong,
                ),
              ),
          ],
        ],
      );
}

/// Severity buttons built from the scale returned by `/rules`.
class SeverityPicker extends StatelessWidget {
  const SeverityPicker({super.key, required this.scale, required this.value, required this.onChanged});

  final List<Map<String, dynamic>> scale;
  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final current = scale.firstWhere((s) => s['value'] == value, orElse: () => const {'label': ''});
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
        for (final s in scale)
          Semantics(
            label: 'Severity ${s['value']} of ${scale.length}, ${s['label']}',
            selected: s['value'] == value,
            button: true,
            child: ExcludeSemantics(
              child: Pressable(
                child: OutlinedButton(
                  onPressed: onChanged == null ? null : () => onChanged!(s['value'] as int),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(56, 56),
                    backgroundColor: s['value'] == value ? Palette.pine : Colors.white.withValues(alpha: .6),
                    foregroundColor: s['value'] == value ? Colors.white : Palette.ink,
                    side: BorderSide(color: s['value'] == value ? Palette.pine : Palette.lineStrong),
                  ),
                  child: Text('${s['value']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: Space.md),
      Text('${current['label']} · $value of ${scale.length}',
          style: const TextStyle(color: Palette.muted, fontWeight: FontWeight.w600)),
    ]);
  }
}
