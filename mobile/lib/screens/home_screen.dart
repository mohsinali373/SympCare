import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/depth_orb.dart';
import '../widgets/glass.dart';
import '../widgets/history_tile.dart';
import '../widgets/motion.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.onStart,
    required this.onOpen,
    required this.onNavigate,
    this.scroll,
  });

  final AppSession session;
  final VoidCallback onStart;
  final ValueChanged<String> onOpen;
  final ValueChanged<int> onNavigate;
  final ScrollController? scroll;

  static const historyTab = 2;
  static const profileTab = 4;
  static const modelTab = 5;
  static const recentCount = 3;

  @override
  Widget build(BuildContext context) {
    final user = session.user ?? const {};
    final first = (user['name'] as String? ?? '').trim().split(' ').first;
    final theme = Theme.of(context).textTheme;
    return Stacked(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hello, $first.', style: theme.displaySmall),
        const SizedBox(height: Space.sm),
        Text('Start an assessment or review your saved reports.', style: theme.bodyLarge?.copyWith(color: Palette.muted)),
      ]),
      ResponsiveSplit(start: _hero(context), end: _profileCard(context)),
      _stats(context),
      _recent(context),
      _modelCard(context),
    ]);
  }

  Widget _hero(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final showOrb = constraints.maxWidth >= 520;
          return InkPanel(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.monitor_heart_outlined, color: Palette.heroAccent, size: 30),
                  const SizedBox(height: Space.lg),
                  Text('Symptom assessment',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white)),
                  const SizedBox(height: Space.sm),
                  const Text('Choose symptoms or describe how you feel. Every result explains itself.',
                      style: TextStyle(color: Color(0xDDFFFFFF), height: 1.5)),
                  const SizedBox(height: Space.xl),
                  Pressable(
                    child: FilledButton.icon(
                      onPressed: session.busy ? null : onStart,
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Palette.pineDeep),
                      icon: const Icon(Icons.add),
                      label: const Text('Start a check-in'),
                    ),
                  ),
                ]),
              ),
              if (showOrb) DepthOrb(size: 200, scroll: scroll, onDark: true),
            ]),
          );
        },
      );

  Widget _profileCard(BuildContext context) {
    final user = session.user ?? const {};
    final fields = [user['age'] != null, user['gender'] != session.rules['default_gender'], (user['medical_history'] as String? ?? '').isNotEmpty];
    final done = fields.where((f) => f).length;
    return TiltCard(
      child: GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PanelTitle('Your profile', icon: Icons.person_outline),
          const SizedBox(height: Space.md),
          Text(
            done == fields.length
                ? 'Your context is complete and personalises every attention level.'
                : 'Add age, gender and medical history to personalise your attention level.',
            style: TextStyle(color: Palette.muted, height: 1.5),
          ),
          const SizedBox(height: Space.lg),
          MetricBar(label: 'Profile context', value: done / fields.length, display: '$done of ${fields.length}'),
          const SizedBox(height: Space.lg),
          OutlinedButton(onPressed: () => onNavigate(profileTab), child: const Text('Edit profile')),
        ]),
      ),
    );
  }

  Widget _stats(BuildContext context) {
    final items = session.assessments;
    final latest = items.isEmpty ? null : items.first as Map<String, dynamic>;
    final latestLevel = latest?['risk_level'] as String?;
    final tiles = [
      ('Saved check-ins', '${items.length}', Icons.folder_open_outlined, null),
      ('Latest attention level', latestLevel ?? '—', Icons.speed_outlined,
          latestLevel == null ? null : Palette.level(session.riskIndex(latestLevel), session.riskLevels.length)),
      ('Conditions modelled', '${(session.model['classes'] as List?)?.length ?? 0}', Icons.hub_outlined, null),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= Space.compactBreakpoint ? tiles.length : 1;
      final width = (constraints.maxWidth - Space.lg * (columns - 1)) / columns;
      return Wrap(spacing: Space.lg, runSpacing: Space.lg, children: [
        for (final t in tiles)
          SizedBox(
            width: width,
            child: TiltCard(
              child: GlassPanel(
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (t.$4 ?? Palette.pine).withValues(alpha: .12),
                      boxShadow: [BoxShadow(color: (t.$4 ?? Palette.pine).withValues(alpha: .25), blurRadius: 14)],
                    ),
                    child: Icon(t.$3, color: t.$4 ?? Palette.pine),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.$1, style: TextStyle(color: Palette.muted, fontSize: 13)),
                      _statValue(t.$2, TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: t.$4 ?? Palette.ink)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ]);
    });
  }

  /// Numbers count up into place; text values (e.g. a level name) show as-is.
  Widget _statValue(String value, TextStyle style) {
    final number = int.tryParse(value);
    if (number == null) return Text(value, style: style);
    return CountUp(value: number.toDouble(), format: (v) => v.round().toString(), style: style);
  }

  Widget _recent(BuildContext context) {
    final recent = session.assessments.take(recentCount).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('Saved check-ins (${session.assessments.length})', style: Theme.of(context).textTheme.titleLarge)),
        if (recent.isNotEmpty) TextButton(onPressed: () => onNavigate(historyTab), child: const Text('View history')),
      ]),
      const SizedBox(height: Space.md),
      if (recent.isEmpty) const GlassPanel(child: Text('Completed assessments appear here.')),
      for (final item in recent) ...[
        HistoryTile(
          item: Map<String, dynamic>.from(item as Map),
          session: session,
          onOpen: session.busy ? null : () => onOpen(item['id'] as String),
        ),
        const SizedBox(height: Space.md),
      ],
    ]);
  }

  Widget _modelCard(BuildContext context) => GlassPanel(
        child: Row(children: [
          Icon(Icons.analytics_outlined, color: Palette.clay, size: 28),
          const SizedBox(width: Space.lg),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('How the model performs', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
              const SizedBox(height: Space.xs),
              Text(
                '${session.model['dataset_status'] ?? ''} · Accuracy, precision, recall and F1 for Random Forest, SVM and Logistic Regression.',
                style: TextStyle(color: Palette.muted, height: 1.5),
              ),
            ]),
          ),
          const SizedBox(width: Space.md),
          OutlinedButton(onPressed: () => onNavigate(modelTab), child: const Text('View report')),
        ]),
      );
}
