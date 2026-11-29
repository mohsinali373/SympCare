import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/guidance_card.dart';
import '../widgets/motion.dart';
import 'feedback_form.dart';
import 'result_sections.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.session, required this.report, required this.onClose});

  final AppSession session;
  final Map<String, dynamic> report;
  final VoidCallback onClose;

  String get _id => report['id'] as String;
  bool get _urgent => report['triage'] == 'urgent';
  List<dynamic> get _predictions => report['predictions'] as List? ?? const [];

  Future<void> _preview(BuildContext context) => session.run(() async {
        final bytes = await session.api.report(_id);
        if (!context.mounted) return;
        await Navigator.of(context).push<void>(MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Report preview')),
            body: PdfPreview(
              build: (_) => bytes,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              maxPageWidth: 800,
              pdfFileName: 'sympcare-assessment.pdf',
            ),
          ),
        ));
      });

  Future<void> _export() => session.run(() async {
        final bytes = await session.api.report(_id);
        await Printing.layoutPdf(onLayout: (_) => bytes, name: 'SympCare assessment');
      });

  void _copy(BuildContext context) {
    final risk = report['risk_assessment'] as Map?;
    final lines = [
      'SympCare assessment $_id',
      if (risk != null) 'Attention level: ${risk['level']} - ${risk['advice']}',
      if (_predictions.isNotEmpty) 'Closest pattern: ${_predictions.first['label']} (${percent(_predictions.first['demo_score'] as num)})',
      ...(report['plain_explanation'] as List? ?? const []).cast<String>(),
      report['notice'] as String,
    ];
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report summary copied')));
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this assessment?'),
        content: const Text('The saved report, its symptom links and your feedback will be removed permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Palette.high),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await session.run(() => session.deleteReport(_id));
    if (ok) onClose();
  }

  @override
  Widget build(BuildContext context) {
    final risk = report['risk_assessment'] as Map<String, dynamic>?;
    final plain = report['plain_explanation'] as List? ?? const [];
    final explanations = report['explanations'] as List? ?? const [];
    final hasModel = !_urgent && _predictions.isNotEmpty;
    return Stacked(children: [
      SectionHeading(
        eyebrow: 'Your assessment',
        title: 'Assessment report',
        subtitle: 'Saved report · ${report['model_version']} · ${(report['symptoms'] as List? ?? const []).map((s) => session.symptomLabel(s as String)).join(', ')}',
      ),
      _actions(context),
      NoticeBanner(report['message'] as String, urgent: _urgent),
      if (risk != null) RiskCard(risk: risk, session: session),
      if (hasModel && plain.isNotEmpty) PlainExplanation(lines: plain),
      if (hasModel) ScoresPanel(report: report),
      if (hasModel && explanations.isNotEmpty)
        ShapPanel(explanations: explanations, leading: _predictions.first['label'] as String),
      if (hasModel && report['mode'] == 'provisional_dataset') LimePanel(session: session, reportId: _id),
      for (final item in report['dataset_knowledge'] as List? ?? const [])
        KnowledgePanel(item: Map<String, dynamic>.from(item as Map)),
      for (final g in report['guidance'] as List? ?? const []) GuidanceCard(entry: Map<String, dynamic>.from(g as Map)),
      NoticeBanner(report['notice'] as String),
      FeedbackForm(
        session: session,
        reportId: _id,
        conditions: List<String>.from(session.model['classes'] as List? ?? const []),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: session.busy ? null : () => _delete(context),
          style: TextButton.styleFrom(foregroundColor: Palette.high),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Delete assessment'),
        ),
      ),
    ]);
  }

  Widget _actions(BuildContext context) {
    final busy = session.busy;
    return Wrap(spacing: Space.md, runSpacing: Space.md, children: [
      Pressable(
        child: FilledButton.icon(
          onPressed: busy ? null : () => _preview(context),
          icon: const Icon(Icons.preview_outlined),
          label: const Text('Preview PDF'),
        ),
      ),
      Pressable(
        child: FilledButton.icon(
          onPressed: busy ? null : _export,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Export PDF'),
        ),
      ),
      OutlinedButton.icon(onPressed: busy ? null : () => _copy(context), icon: const Icon(Icons.copy), label: const Text('Copy summary')),
      OutlinedButton(onPressed: busy ? null : onClose, child: const Text('Back')),
    ]);
  }
}
