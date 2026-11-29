import 'package:flutter/material.dart';

import '../api.dart';
import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';

const _ratingMax = 5;
const _notConfirmed = '';

/// Usability and trust feedback for one assessment, with an optional
/// clinician-confirmed condition kept for supervised model review.
class FeedbackForm extends StatefulWidget {
  const FeedbackForm({super.key, required this.session, required this.reportId, required this.conditions});

  final AppSession session;
  final String reportId;
  final List<String> conditions;

  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  static const _questions = [
    ('usefulness', 'How useful was this assessment?'),
    ('explanation_clarity', 'How clear were the explanations?'),
    ('trust', 'How much do you trust this result?'),
  ];
  final _comment = TextEditingController();
  final Map<String, int> _ratings = {};
  String _confirmed = _notConfirmed;
  bool _loading = true;
  bool _saving = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final existing = await widget.session.feedback(widget.reportId);
      if (!mounted) return;
      setState(() {
        if (existing != null) {
          for (final q in _questions) {
            _ratings[q.$1] = existing[q.$1] as int;
          }
          _confirmed = existing['confirmed_condition'] as String? ?? _notConfirmed;
          _comment.text = existing['comment'] as String? ?? '';
          _status = 'Saved ${existing['updated_at']} UTC';
        }
      });
    } on ApiError catch (e) {
      widget.session.syncAuth();
      if (mounted) setState(() => _status = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_ratings.length < _questions.length) {
      setState(() => _status = 'Please answer all three questions.');
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await widget.session.saveFeedback(widget.reportId, {
        ..._ratings,
        'confirmed_condition': _confirmed == _notConfirmed ? null : _confirmed,
        'comment': _comment.text.trim(),
      });
      if (mounted) setState(() => _status = 'Thank you. Saved ${saved['updated_at']} UTC');
    } on ApiError catch (e) {
      widget.session.syncAuth();
      if (mounted) setState(() => _status = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Modelled conditions, plus a previously saved one no longer modelled,
  /// so the dropdown always contains its current value exactly once.
  List<String> get _conditionOptions => [
        ...widget.conditions,
        if (_confirmed != _notConfirmed && !widget.conditions.contains(_confirmed)) _confirmed,
      ];

  @override
  Widget build(BuildContext context) => GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PanelTitle('Your feedback', icon: Icons.rate_review_outlined),
          const SizedBox(height: Space.sm),
          const Text('Your answers help evaluate usability and trust. They never change your result.',
              style: TextStyle(color: Palette.muted)),
          const SizedBox(height: Space.lg),
          if (_loading) const LinearProgressIndicator(semanticsLabel: 'Loading feedback'),
          if (!_loading) ...[
            for (final q in _questions) ...[
              Text(q.$2, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: Space.sm),
              _RatingRow(value: _ratings[q.$1], onChanged: (v) => setState(() => _ratings[q.$1] = v)),
              const SizedBox(height: Space.lg),
            ],
            DropdownButtonFormField<String>(
              initialValue: _confirmed,
              decoration: const InputDecoration(labelText: 'Did a doctor confirm a condition? (optional)'),
              items: [
                const DropdownMenuItem(value: _notConfirmed, child: Text('Not confirmed / prefer not to say')),
                for (final c in _conditionOptions) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _confirmed = v ?? _notConfirmed),
            ),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _comment,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Comments (optional)'),
            ),
            Row(children: [
              Pressable(
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('Save feedback'),
                ),
              ),
              const SizedBox(width: Space.lg),
              if (_status != null) Expanded(child: Text(_status!, style: const TextStyle(color: Palette.muted))),
            ]),
          ],
        ]),
      );
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(spacing: Space.sm, children: [
        for (int i = 1; i <= _ratingMax; i++)
          Semantics(
            label: '$i of $_ratingMax',
            selected: value == i,
            button: true,
            child: ExcludeSemantics(
              child: Pressable(
                child: OutlinedButton(
                  onPressed: () => onChanged(i),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    backgroundColor: value == i ? Palette.clay : Colors.white.withValues(alpha: .6),
                    foregroundColor: value == i ? Colors.white : Palette.ink,
                    side: BorderSide(color: value == i ? Palette.clay : Palette.lineStrong),
                  ),
                  child: Text('$i'),
                ),
              ),
            ),
          ),
      ]);
}
