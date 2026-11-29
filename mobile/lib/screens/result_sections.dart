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
            LevelBadge(label: risk['level'] as String, color: color),
          ]),
          const SizedBox(height: Space.lg),
          Text(risk['advice'] as String, style: const TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: Space.lg),
          for (final f in factors) ...[
            MetricBar(
              label: '${f['factor']} · ${f['detail']}',
              value: (f['points'] as num) / maxPoints,
              display: '+${f['points']}',
              color: color,
            ),
            const SizedBox(height: Space.md),
          ],
          Text('Total ${risk['points']} points. ${risk['method']}', style: const TextStyle(color: Palette.muted, height: 1.5)),
          const SizedBox(height: Space.xs),
          Text(risk['review_status'] as String, style: const TextStyle(color: Palette.muted, fontSize: 13)),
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
            style: const TextStyle(color: Palette.muted)),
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
          const Row(children: [
            Icon(Icons.record_voice_over_outlined, color: Palette.sageWash),
            SizedBox(width: Space.md),
            Text('In plain words', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: Space.lg),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Icon(Icons.circle, size: 6, color: Palette.clayWash),
                ),
                const SizedBox(width: Space.md),
                Expanded(child: Text(line as String, style: const TextStyle(color: Colors.white, height: 1.55, fontSize: 15))),
              ]),
            ),
        ]),
      );
}

/// Diverging bar: positive values grow right (support), negative grow left.
class DivergingBar extends StatelessWidget {
  const DivergingBar({super.key, required this.label, required this.value, required this.scale});

  final String label;
  final double value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final fraction = scale == 0 ? 0.0 : (value.abs() / scale).clamp(0.0, 1.0);
    final positive = value >= 0;
    final bar = Align(
      alignment: positive ? Alignment.centerLeft : Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: fraction,
        child: Container(
          height: 10,
          decoration: BoxDecoration(
            color: positive ? Palette.pine : Palette.clay,
            borderRadius: const BorderRadius.all(Radii.pill),
          ),
        ),
      ),
    );
    return Semantics(
      label: '$label, ${positive ? 'supports' : 'lowers'} the result by ${value.abs().toStringAsFixed(3)}',
      child: ExcludeSemantics(
        child: Row(children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(height: 1.3))),
          Expanded(flex: 3, child: positive ? const SizedBox() : bar),
          Container(width: 1, height: 22, color: Palette.lineStrong),
          Expanded(flex: 3, child: positive ? bar : const SizedBox()),
          SizedBox(
            width: 72,
            child: Text('${positive ? '+' : ''}${value.toStringAsFixed(3)}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()], color: Palette.inkSoft)),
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
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.explanations.cast<Map>();
    final shown = _all ? items : items.take(_shapPreview).toList();
    final scale = items.fold<double>(0, (m, e) => (e['contribution'] as num).abs() > m ? (e['contribution'] as num).abs().toDouble() : m);
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Why this pattern? (Tree SHAP)', icon: Icons.account_tree_outlined),
        const SizedBox(height: Space.sm),
        Text(
          'Each bar shows how a symptom moved the ${widget.leading} score. Right supports it, left lowers it. '
          'Absent symptoms count too. Association, not causation.',
          style: const TextStyle(color: Palette.muted, height: 1.5),
        ),
        const SizedBox(height: Space.lg),
        for (final e in shown) ...[
          DivergingBar(
            label: '${e['symptom']} · ${e['present'] == true ? 'present' : 'absent'}',
            value: (e['contribution'] as num).toDouble(),
            scale: scale,
          ),
          const SizedBox(height: Space.md),
        ],
        if (items.length > _shapPreview)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all ? 'Show top $_shapPreview' : 'Show all ${items.length} factors'),
            ),
          ),
      ]),
    );
  }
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
          const Text('LIME fits a simple local model around your answers to check which symptoms matter most.',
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
                final factors = (data['factors'] as List).cast<List>();
                final scale = factors.fold<double>(0, (m, f) => (f[1] as num).abs() > m ? (f[1] as num).abs().toDouble() : m);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Explaining: ${data['class']} · local fit R² ${(data['local_fidelity_r2'] as num).toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: Space.md),
                  for (final f in factors) ...[
                    DivergingBar(label: f[0] as String, value: (f[1] as num).toDouble(), scale: scale),
                    const SizedBox(height: Space.md),
                  ],
                  Text(data['notice'] as String, style: const TextStyle(color: Palette.muted)),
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
          Text(item['review_status'] as String, style: const TextStyle(color: Palette.muted, fontSize: 13)),
          SelectableText('Dataset source: ${item['source_url']}', style: const TextStyle(color: Palette.pine, fontSize: 13)),
        ]),
      );
}
