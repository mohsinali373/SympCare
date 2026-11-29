import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

const _shapPreview = 10;

/// Personalised attention level with every contributing factor listed.
class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.risk, required this.session});

  final Map<String, dynamic> risk;
  final AppSession session;

  /// Points over the maximum the rules allow; reports saved before that
  /// maximum existed fall back to the level's position in the scale.
  double _gaugeFraction() {
    final max = risk['max_points'] as num?;
    if (max != null && max > 0) return (risk['points'] as num) / max;
    final levels = session.riskLevels.length;
    return levels == 0 ? 0 : (session.riskIndex(risk['level'] as String?) + 1) / levels;
  }

  @override
  Widget build(BuildContext context) {
    final color = Palette.level(session.riskIndex(risk['level'] as String?), session.riskLevels.length);
    final factors = (risk['factors'] as List).cast<Map>();
    final maxPoints = factors.fold<num>(1, (m, f) => (f['points'] as num) > m ? f['points'] as num : m);
    return TiltCard(
      maxTilt: .025,
      child: GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(child: PanelTitle('Your personalised attention level', icon: Icons.person_search_outlined)),
            LevelBadge(label: risk['level'] as String, color: color, pulse: true),
          ]),
          const SizedBox(height: Space.lg),
          Wrap(
            spacing: Space.xl,
            runSpacing: Space.lg,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RiskGauge(
                fraction: _gaugeFraction(),
                color: color,
                center: (risk['points'] as num).toDouble(),
                caption: risk['max_points'] == null ? 'points' : 'of ${risk['max_points']} points',
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Text(risk['advice'] as String, style: const TextStyle(fontSize: 18, height: 1.5, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: Space.xl),
          for (final f in factors) ...[
            MetricBar(
              label: '${f['factor']} · ${f['detail']}',
              value: (f['points'] as num) / maxPoints,
              display: '+${f['points']}',
              color: color,
            ),
            const SizedBox(height: Space.md),
          ],
          Text('Total ${risk['points']} points. ${risk['method']}', style: TextStyle(color: Palette.muted, height: 1.5)),
          const SizedBox(height: Space.xs),
          Text(risk['review_status'] as String, style: TextStyle(color: Palette.muted, fontSize: 13)),
        ]),
      ),
    );
  }
}

class ScoresPanel extends StatelessWidget {
  const ScoresPanel({super.key, required this.report});

  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final predictions = (report['predictions'] as List).cast<Map>();
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Closest disease patterns', icon: Icons.bar_chart_rounded),
        const SizedBox(height: Space.sm),
        Text(report['dataset_status'] as String? ?? report['notice'] as String,
            style: TextStyle(color: Palette.muted)),
        const SizedBox(height: Space.lg),
        for (int i = 0; i < predictions.length; i++) ...[
          MetricBar(
            label: predictions[i]['label'] as String,
            value: (predictions[i]['demo_score'] as num).toDouble(),
            display: percent(predictions[i]['demo_score'] as num),
            emphasis: i == 0,
            color: i == 0 ? Palette.pine : Palette.sage,
          ),
          const SizedBox(height: Space.lg),
        ],
      ]),
    );
  }
}

class PlainExplanation extends StatelessWidget {
  const PlainExplanation({super.key, required this.lines});

  final List<dynamic> lines;

  @override
  Widget build(BuildContext context) => InkPanel(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.record_voice_over_outlined, color: Palette.heroAccent),
            SizedBox(width: Space.md),
            Text('In plain words', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: Space.lg),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Icon(Icons.circle, size: 6, color: Palette.accentGlow),
                ),
                const SizedBox(width: Space.md),
                Expanded(child: Text(line as String, style: const TextStyle(color: Colors.white, height: 1.55, fontSize: 15))),
              ]),
            ),
        ]),
      );
}

/// Impact bar: every bar grows left to right; colour, arrow and sign show
/// whether the symptom supports (green, up) or lowers (clay, down) the result.
class ImpactBar extends StatelessWidget {
  const ImpactBar({super.key, required this.label, required this.value, required this.scale});

  final String label;
  final double value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final fraction = scale == 0 ? 0.0 : (value.abs() / scale).clamp(0.0, 1.0);
    final supports = value >= 0;
    final color = supports ? Palette.pine : Palette.clay;
    return Semantics(
      label: '$label, ${supports ? 'supports' : 'lowers'} the result by ${value.abs().toStringAsFixed(3)}',
      child: ExcludeSemantics(
        child: Row(children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(height: 1.3))),
          const SizedBox(width: Space.md),
          Expanded(
            flex: 6,
            child: Container(
              height: 10,
              decoration: BoxDecoration(color: Palette.sageWash.withValues(alpha: .6), borderRadius: const BorderRadius.all(Radii.pill)),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraction),
                duration: Motion.fill,
                curve: Curves.easeOutQuart,
                builder: (context, v, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: v,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radii.pill),
                      gradient: LinearGradient(colors: [color.withValues(alpha: .7), color]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.md),
          SizedBox(
            width: 92,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(supports ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 16, color: color),
              const SizedBox(width: 2),
              Text('${supports ? '+' : '−'}${value.abs().toStringAsFixed(3)}',
                  style: TextStyle(fontFeatures: const [FontFeature.tabularFigures()], color: color, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class ShapPanel extends StatefulWidget {
  const ShapPanel({super.key, required this.explanations, required this.leading});

  final List<dynamic> explanations;
  final String leading;

  @override
  State<ShapPanel> createState() => _ShapPanelState();
}

class _ShapPanelState extends State<ShapPanel> {
  bool _allAbsent = false;

  static double _size(Map e) => (e['contribution'] as num).abs().toDouble();

  @override
  Widget build(BuildContext context) {
    final items = widget.explanations.cast<Map>();
    final scale = items.fold<double>(0, (m, e) => _size(e) > m ? _size(e) : m);
    final reported = items.where((e) => e['present'] == true).toList()..sort((a, b) => _size(b).compareTo(_size(a)));
    final absent = items.where((e) => e['present'] != true).toList()..sort((a, b) => _size(b).compareTo(_size(a)));
    final shownAbsent = _allAbsent ? absent : absent.take(_shapPreview).toList();
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Why this pattern? (Tree SHAP)', icon: Icons.account_tree_outlined),
        const SizedBox(height: Space.sm),
        Text(
          'How each symptom moved the ${widget.leading} score. Symptoms you did not report count too: '
          'if a symptom is common in other conditions, not having it makes ${widget.leading} more likely. '
          'This shows association, not causation.',
          style: TextStyle(color: Palette.muted, height: 1.5),
        ),
        const SizedBox(height: Space.lg),
        _Legend(leading: widget.leading),
        const SizedBox(height: Space.lg),
        _ShapGroup(
          title: 'What you reported',
          icon: Icons.check_circle_outline,
          items: reported,
          scale: scale,
          label: (e) => e['symptom'] as String,
          empty: 'None of your symptoms changed the score noticeably.',
        ),
        const SizedBox(height: Space.xl),
        _ShapGroup(
          title: 'What you did not report',
          icon: Icons.remove_circle_outline,
          items: shownAbsent,
          scale: scale,
          label: (e) => 'No ${(e['symptom'] as String).toLowerCase()}',
          empty: 'No other symptoms affected the score.',
        ),
        if (absent.length > _shapPreview)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _allAbsent = !_allAbsent),
              child: Text(_allAbsent ? 'Show the top $_shapPreview' : 'Show all ${absent.length}'),
            ),
          ),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.leading});

  final String leading;

  Widget _entry(IconData? icon, Color color, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: Space.xs)],
        Text(text, style: TextStyle(color: icon == null ? Palette.muted : Palette.inkSoft, fontSize: 13)),
      ]);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
        decoration: BoxDecoration(
          color: Palette.sageWash.withValues(alpha: .45),
          borderRadius: const BorderRadius.all(Radii.sm),
        ),
        child: Wrap(spacing: Space.xl, runSpacing: Space.sm, children: [
          _entry(Icons.arrow_upward_rounded, Palette.pine, 'Green: supports $leading'),
          _entry(Icons.arrow_downward_rounded, Palette.clay, 'Clay: lowers $leading'),
          _entry(null, Palette.muted, 'Longer bar = stronger effect'),
        ]),
      );
}

class _ShapGroup extends StatelessWidget {
  const _ShapGroup({required this.title, required this.icon, required this.items, required this.scale, required this.label, required this.empty});

  final String title;
  final IconData icon;
  final List<Map> items;
  final double scale;
  final String Function(Map) label;
  final String empty;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon, size: 18, color: Palette.clay),
          const SizedBox(width: Space.sm),
          Text(title.toUpperCase(), style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: Palette.clay)),
        ]),
        const SizedBox(height: Space.md),
        if (items.isEmpty) Text(empty, style: TextStyle(color: Palette.muted)),
        for (final e in items) ...[
          ImpactBar(label: label(e), value: (e['contribution'] as num).toDouble(), scale: scale),
          const SizedBox(height: Space.md),
        ],
      ]);
}

class LimePanel extends StatefulWidget {
  const LimePanel({super.key, required this.session, required this.reportId});

  final AppSession session;
  final String reportId;

  @override
  State<LimePanel> createState() => _LimePanelState();
}

class _LimePanelState extends State<LimePanel> {
  Future<Map<String, dynamic>>? _future;

  @override
  Widget build(BuildContext context) => GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PanelTitle('Second opinion on the explanation (LIME)', icon: Icons.compare_arrows_outlined),
          const SizedBox(height: Space.sm),
          Text('LIME fits a simple local model around your answers to check which symptoms matter most.',
              style: TextStyle(color: Palette.muted, height: 1.5)),
          const SizedBox(height: Space.lg),
          if (_future == null)
            Align(
              alignment: Alignment.centerLeft,
              child: Pressable(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _future = widget.session.lime(widget.reportId)),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Run LIME explanation'),
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) return NoticeBanner(snapshot.error.toString(), urgent: true);
                if (!snapshot.hasData) return const LinearProgressIndicator(semanticsLabel: 'Loading LIME');
                final data = snapshot.data!;
                final items = [
                  for (final i in (data['items'] as List? ?? const [])) Map<String, dynamic>.from(i as Map),
                ];
                final scale = items.fold<double>(0, (m, i) => (i['contribution'] as num).abs() > m ? (i['contribution'] as num).abs().toDouble() : m);
                final leading = data['class'] as String;
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Explaining: $leading · local fit R² ${(data['local_fidelity_r2'] as num).toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: Space.md),
                  _Legend(leading: leading),
                  const SizedBox(height: Space.lg),
                  _ShapGroup(
                    title: 'What you reported',
                    icon: Icons.check_circle_outline,
                    items: items.where((i) => i['present'] == true).toList(),
                    scale: scale,
                    label: (e) => e['symptom'] as String,
                    empty: 'None of your symptoms were among the strongest LIME factors.',
                  ),
                  const SizedBox(height: Space.xl),
                  _ShapGroup(
                    title: 'What you did not report',
                    icon: Icons.remove_circle_outline,
                    items: items.where((i) => i['present'] != true).toList(),
                    scale: scale,
                    label: (e) => 'No ${(e['symptom'] as String).toLowerCase()}',
                    empty: 'No unreported symptoms were among the strongest LIME factors.',
                  ),
                  const SizedBox(height: Space.md),
                  Text(data['notice'] as String, style: TextStyle(color: Palette.muted)),
                ]);
              },
            ),
        ]),
      );
}

class KnowledgePanel extends StatelessWidget {
  const KnowledgePanel({super.key, required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) => GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PanelTitle(item['disease'] as String, icon: Icons.local_hospital_outlined),
          const SizedBox(height: Space.md),
          Text(item['description'] as String, style: const TextStyle(height: 1.55)),
          const SizedBox(height: Space.lg),
          const Text('Dataset precaution notes', style: TextStyle(fontWeight: FontWeight.w600)),
          for (final note in item['precautions'] as List)
            Padding(padding: const EdgeInsets.only(top: Space.xs), child: Text('• $note')),
          const SizedBox(height: Space.md),
          Text(item['review_status'] as String, style: TextStyle(color: Palette.muted, fontSize: 13)),
          SelectableText('Dataset source: ${item['source_url']}', style: TextStyle(color: Palette.pine, fontSize: 13)),
        ]),
      );
}
