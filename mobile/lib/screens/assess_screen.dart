import 'package:flutter/material.dart';

import '../api.dart';
import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/symptom_picker.dart';
import 'assess_controls.dart';

const _allCategories = 'All';

class AssessScreen extends StatefulWidget {
  const AssessScreen({super.key, required this.session, required this.onResult, required this.onScrollTop});

  final AppSession session;
  final ValueChanged<Map<String, dynamic>> onResult;
  final VoidCallback onScrollTop;

  @override
  State<AssessScreen> createState() => _AssessScreenState();
}

class _AssessScreenState extends State<AssessScreen> {
  final _text = TextEditingController();
  final _search = TextEditingController();
  late final _days = TextEditingController(text: '${widget.session.durationLimits['default'] ?? ''}');
  final Set<String> _selected = {};
  List<String> _candidates = [];
  String _category = _allCategories;
  late int _severity = widget.session.rules['default_severity'] as int? ?? 1;
  bool _consent = false;
  int _step = 0;

  AppSession get s => widget.session;

  @override
  void dispose() {
    for (final c in [_text, _search, _days]) {
      c.dispose();
    }
    super.dispose();
  }

  void _goTo(int step) {
    setState(() => _step = step);
    s.clearError();
    widget.onScrollTop();
  }

  Future<void> _findMatches() => s.run(() async {
        final found = await s.parseText(_text.text);
        if (mounted) setState(() => _candidates = found);
      });

  Future<void> _submit() => s.run(() async {
        final min = s.durationLimits['min'] as int, max = s.durationLimits['max'] as int;
        final duration = int.tryParse(_days.text.trim());
        if (duration == null || duration < min || duration > max) {
          throw ApiError('Enter a duration between $min and $max days.');
        }
        if (!_consent) throw ApiError('Please read and accept the consent statement.');
        final report = await s.createAssessment({
          'symptoms': _selected.toList(),
          'text': _text.text,
          'duration_days': duration,
          'severity': _severity,
          'consent': _consent,
        });
        widget.onResult(report);
      });

  @override
  Widget build(BuildContext context) => Stacked(children: [
        SectionHeading(
          eyebrow: 'Assessment',
          title: _step == 0 ? 'Select symptoms' : 'Review your assessment',
          subtitle: 'Step ${_step + 1} of 2 · ${_step == 0 ? 'Choose and confirm' : 'Add context and review'}',
        ),
        AssessmentSteps(current: _step, labels: const ['Your symptoms', 'Context & review']),
        if (s.rules['urgent_banner'] != null) NoticeBanner(s.rules['urgent_banner'] as String, urgent: true),
        if (_step == 0) ..._symptomStep(context) else ..._contextStep(context),
      ]);

  List<Widget> _symptomStep(BuildContext context) => [
        GlassPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PanelTitle('In your own words', icon: Icons.edit_note_outlined),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _text,
              maxLines: 3,
              maxLength: 2000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Describe your symptoms',
                hintText: 'For example: I have a cough and a runny nose',
              ),
            ),
            const SizedBox(height: Space.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: Pressable(
                child: OutlinedButton.icon(
                  onPressed: s.busy || _text.text.trim().isEmpty ? null : _findMatches,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Find symptom matches'),
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            Text('Review the suggested matches and add only the symptoms you experience.',
                style: TextStyle(color: Palette.muted)),
            if (_candidates.isNotEmpty) ...[
              const SizedBox(height: Space.md),
              Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                for (final id in _candidates)
                  InputChip(
                    avatar: Icon(_selected.contains(id) ? Icons.check : Icons.add, size: 18),
                    label: Text('${_selected.contains(id) ? 'Added' : 'Add'} ${s.symptomLabel(id)}'),
                    onPressed: () => setState(() => _selected.add(id)),
                  ),
              ]),
            ],
          ]),
        ),
        _chooser(context),
        Align(
          alignment: Alignment.centerLeft,
          child: Pressable(
            child: FilledButton.icon(
              onPressed: s.busy
                  ? null
                  : () => _selected.isEmpty ? s.showError('Select at least one symptom to continue.') : _goTo(1),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Continue'),
            ),
          ),
        ),
      ];

  Widget _chooser(BuildContext context) {
    final query = _search.text.toLowerCase();
    final items = [for (final item in s.catalog) Map<String, dynamic>.from(item as Map)];
    final matching = items.where((item) => (item['label'] as String).toLowerCase().contains(query)).toList();
    final visible = matching.where((item) => _category == _allCategories || item['category'] == _category).toList();
    final counts = <String, int>{_allCategories: matching.length};
    for (final item in matching) {
      counts.update(item['category'] as String, (n) => n + 1, ifAbsent: () => 1);
    }
    final selectedIn = {for (final item in items) if (_selected.contains(item['id'])) item['category'] as String};
    final icons = Map<String, String>.from(s.rules['category_icons'] as Map? ?? const {});
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PanelTitle('Choose what you feel', icon: Icons.touch_app_outlined),
        const SizedBox(height: Space.lg),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Search symptoms',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_search.clear),
                  ),
          ),
        ),
        const SizedBox(height: Space.lg),
        CategoryFilterBar(
          allLabel: _allCategories,
          categories: s.categories,
          icons: icons,
          counts: counts,
          selectedIn: selectedIn,
          active: _category,
          onSelected: (c) => setState(() => _category = c),
        ),
        const SizedBox(height: Space.lg),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.lg),
            child: Text('No matching symptoms. Try another search or body area.', style: TextStyle(color: Palette.muted)),
          ),
        AnimatedSwitcher(
          duration: Motion.morph,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(a), child: child),
          ),
          child: SymptomGrid(
            key: ValueKey('$_category|$query'),
            items: visible,
            selected: _selected,
            onToggle: s.busy ? null : (id) => setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id)),
          ),
        ),
        const SizedBox(height: Space.lg),
        SelectionBar(count: _selected.length, onClear: () => setState(_selected.clear)),
      ]),
    );
  }


  List<Widget> _contextStep(BuildContext context) {
    final limits = s.durationLimits;
    final user = s.user ?? const {};
    final profileBits = [
      'Age: ${user['age'] ?? 'not set'}',
      'Gender: ${user['gender'] ?? 'not set'}',
      'History: ${(user['medical_history'] as String? ?? '').isEmpty ? 'none recorded' : 'recorded'}',
    ];
    return [
      GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PanelTitle('A little more context', icon: Icons.tune_outlined),
          const SizedBox(height: Space.lg),
          TextField(
            controller: _days,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Duration in days (${limits['min']}–${limits['max']})'),
          ),
          const SizedBox(height: Space.xl),
          Text('How intense does it feel? $_severity/${s.severityScale.length}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: Space.md),
          SeverityPicker(
            scale: s.severityScale,
            value: _severity,
            onChanged: s.busy ? null : (v) => setState(() => _severity = v),
          ),
          const SizedBox(height: Space.xl),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final id in _selected) Chip(label: Text(s.symptomLabel(id))),
          ]),
          const SizedBox(height: Space.xl),
          NoticeBanner(
            'Your attention level is personalised from your profile (${profileBits.join(' · ')}), '
            'severity, duration and symptom weights. ${s.rules['personalization_method'] ?? ''}',
          ),
          const SizedBox(height: Space.md),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _consent,
            onChanged: s.busy ? null : (v) => setState(() => _consent = v ?? false),
            title: const Text(
              'I am 18+ and understand this is an educational tool, not a diagnosis. I agree to save this assessment to my account.',
            ),
          ),
        ]),
      ),
      Wrap(spacing: Space.md, runSpacing: Space.md, children: [
        OutlinedButton(onPressed: s.busy ? null : () => _goTo(0), child: const Text('Back to symptoms')),
        Pressable(
          child: FilledButton.icon(
            onPressed: s.busy ? null : _submit,
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Create assessment'),
          ),
        ),
      ]),
    ];
  }
}
