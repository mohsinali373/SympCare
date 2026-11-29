import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'common.dart';
import 'glass.dart';

enum GuidanceSection { all, diet, precautions }

class GuidanceCard extends StatelessWidget {
  const GuidanceCard({super.key, required this.entry, this.section = GuidanceSection.all});

  final Map<String, dynamic> entry;
  final GuidanceSection section;

  @override
  Widget build(BuildContext context) => GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PanelTitle(entry['title'] as String, icon: Icons.menu_book_outlined),
          if (section != GuidanceSection.precautions) ...[
            const SizedBox(height: Space.lg),
            _Block(title: 'Diet & hydration', icon: Icons.restaurant_outlined, entries: entry['diet'] as List),
          ],
          if (section != GuidanceSection.diet) ...[
            const SizedBox(height: Space.lg),
            _Block(title: 'Precautions', icon: Icons.health_and_safety_outlined, entries: entry['precautions'] as List),
          ],
          if (entry['review_status'] != null) ...[
            const SizedBox(height: Space.lg),
            Text(entry['review_status'] as String, style: const TextStyle(color: Palette.muted)),
          ],
          if (entry['source_url'] != null) ...[
            const SizedBox(height: Space.xs),
            SelectableText('Source: ${entry['source_url']}', style: const TextStyle(color: Palette.pine, height: 1.5)),
          ],
        ]),
      );
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.icon, required this.entries});

  final String title;
  final IconData icon;
  final List<dynamic> entries;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: Palette.paper.withValues(alpha: .75),
          borderRadius: const BorderRadius.all(Radii.md),
          border: Border.all(color: Palette.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 20, color: Palette.clay),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.only(top: Space.sm),
              child: Text(e.toString(), style: const TextStyle(height: 1.5)),
            ),
        ]),
      );
}
