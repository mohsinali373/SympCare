import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

const _modelNames = {'random_forest': 'Random Forest', 'svm': 'SVM', 'logistic_regression': 'Logistic Regression'};
const _metrics = [('accuracy', 'Accuracy'), ('macro_precision', 'Precision'), ('macro_recall', 'Recall'), ('macro_f1', 'F1')];

/// Model performance report: held-out metrics, per-class scores, confusion
/// matrix and cross-validated comparison, all read from `/model/performance`.
class ModelScreen extends StatefulWidget {
  const ModelScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<ModelScreen> createState() => _ModelScreenState();
}

class _ModelScreenState extends State<ModelScreen> {
  late final Future<Map<String, dynamic>> _future = widget.session.performance();

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) return NoticeBanner(snapshot.error.toString(), urgent: true);
          if (!snapshot.hasData) return const LinearProgressIndicator(semanticsLabel: 'Loading model report');
          final data = snapshot.data!;
          final heldOut = data['held_out'] as Map<String, dynamic>?;
          final cv = data['cross_validation'] as Map<String, dynamic>?;
          return Stacked(children: [
            SectionHeading(
              eyebrow: 'Model report',
              title: 'How the model performs',
              subtitle: '${data['model_version']} · ${data['dataset_status']}',
            ),
            NoticeBanner(data['interpretation'] as String? ?? ''),
            if (cv != null) _comparison(context, cv),
            if (heldOut != null) _perClass(context, heldOut),
            if (heldOut != null) _confusion(context, heldOut),
          ]);
        },
      );

  Widget _comparison(BuildContext context, Map<String, dynamic> cv) {
    final rows = (cv['rows'] as List).cast<Map>().where((r) => r['protocol'] == 'repeated').toList();
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Model comparison (repeated cross-validation)', icon: Icons.compare_outlined),
        const SizedBox(height: Space.sm),
        Text('${cv['k']}-fold × ${cv['repeats']} repeats on ${cv['unique_patterns']} unique patterns '
            '(${cv['duplicates_removed']} duplicate rows removed from ${cv['raw_rows']}).',
            style: const TextStyle(color: Palette.muted)),
        const SizedBox(height: Space.lg),
        for (final row in rows) ...[
          Text(_modelNames[row['model']] ?? row['model'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: Space.sm),
          for (final m in _metrics) ...[
            MetricBar(
              label: m.$2,
              value: (row[m.$1] as num).toDouble(),
              display: '${(row[m.$1] as num).toStringAsFixed(3)} ± ${(row['${m.$1}_sd'] as num).toStringAsFixed(3)}',
              color: row['model'] == 'random_forest' ? Palette.pine : Palette.sage,
            ),
            const SizedBox(height: Space.sm),
          ],
          const SizedBox(height: Space.lg),
        ],
      ]),
    );
  }

  Widget _perClass(BuildContext context, Map<String, dynamic> heldOut) => GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PanelTitle('Held-out results per condition', icon: Icons.table_chart_outlined),
          const SizedBox(height: Space.sm),
          Text('${heldOut['evaluation_type']} · accuracy ${(heldOut['accuracy'] as num).toStringAsFixed(3)}',
              style: const TextStyle(color: Palette.muted)),
          const SizedBox(height: Space.lg),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: const TextStyle(fontWeight: FontWeight.w600, color: Palette.ink),
              columns: const [
                DataColumn(label: Text('Condition')),
                DataColumn(label: Text('Precision'), numeric: true),
                DataColumn(label: Text('Recall'), numeric: true),
                DataColumn(label: Text('F1'), numeric: true),
                DataColumn(label: Text('Cases'), numeric: true),
              ],
              rows: [
                for (final c in (heldOut['per_class'] as List).cast<Map>())
                  DataRow(cells: [
                    DataCell(Text(c['label'] as String)),
                    DataCell(Text((c['precision'] as num).toStringAsFixed(2))),
                    DataCell(Text((c['recall'] as num).toStringAsFixed(2))),
                    DataCell(Text((c['f1'] as num).toStringAsFixed(2))),
                    DataCell(Text('${c['support']}')),
                  ]),
              ],
            ),
          ),
        ]),
      );

  Widget _confusion(BuildContext context, Map<String, dynamic> heldOut) {
    final labels = (heldOut['class_order'] as List).cast<String>();
    final matrix = (heldOut['confusion_matrix'] as List).cast<List>();
    final peak = matrix.expand((r) => r).fold<num>(1, (m, v) => (v as num) > m ? v : m);
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Confusion matrix (rows: true, columns: predicted)', icon: Icons.grid_on_outlined),
        const SizedBox(height: Space.lg),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const FixedColumnWidth(92),
            children: [
              TableRow(children: [
                const SizedBox(),
                for (final l in labels) Padding(padding: const EdgeInsets.all(6), child: Text(l, style: const TextStyle(fontSize: 12, color: Palette.muted))),
              ]),
              for (int i = 0; i < labels.length; i++)
                TableRow(children: [
                  Padding(padding: const EdgeInsets.all(6), child: Text(labels[i], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                  for (final v in matrix[i])
                    Container(
                      margin: const EdgeInsets.all(3),
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Color.lerp(Palette.paper, Palette.pine, (v as num) / peak),
                        borderRadius: const BorderRadius.all(Radii.sm),
                      ),
                      child: Text('$v', style: TextStyle(color: v / peak > .5 ? Colors.white : Palette.ink, fontWeight: FontWeight.w600)),
                    ),
                ]),
            ],
          ),
        ),
      ]),
    );
  }
}
