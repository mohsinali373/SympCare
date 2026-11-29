import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import 'common.dart';
import 'glass.dart';
import 'motion.dart';

/// One saved assessment, showing the leading pattern and attention level.
class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.item, required this.session, required this.onOpen});

  final Map<String, dynamic> item;
  final AppSession session;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final level = item['risk_level'] as String?;
    final index = session.riskIndex(level);
    final urgent = item['triage'] == 'urgent';
    final topLabel = item['top_label'] as String?;
    final details = [
      if (urgent) 'Urgent symptom rule' else if (topLabel != null) 'Closest pattern: $topLabel',
      '${item['duration_days']} days · Severity ${item['severity']}/5',
    ];
    final badge = level == null ? null : LevelBadge(label: level, color: Palette.level(index, session.riskLevels.length));
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < Space.compactBreakpoint;
      return TiltCard(
        maxTilt: .03,
        child: Pressable(
          child: GlassPanel(
            padding: EdgeInsets.zero,
            blur: 0,
            tint: const Color(0xD9FFFDF9),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.lg)),
              leading: const CircleAvatar(
                backgroundColor: Palette.sageWash,
                child: Icon(Icons.description_outlined, color: Palette.pine),
              ),
              title: Text('Assessment · ${item['created_at']} UTC', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: Space.xs),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(details.join('\n'), style: const TextStyle(color: Palette.muted, height: 1.45)),
                  if (compact && badge != null) ...[const SizedBox(height: Space.sm), badge],
                ]),
              ),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (!compact && badge != null) ...[badge, const SizedBox(width: Space.sm)],
                const Tooltip(message: 'View report', child: Icon(Icons.chevron_right)),
              ]),
              onTap: onOpen,
            ),
          ),
        ),
      );
    });
  }
}
