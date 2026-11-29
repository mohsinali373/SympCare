import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/guidance_card.dart';
import '../widgets/history_tile.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.session, required this.onOpen});

  final AppSession session;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Stacked(gap: Space.md, children: [
        const SectionHeading(
          eyebrow: 'Your timeline',
          title: 'Assessment history',
          subtitle: 'Revisit your inputs, attention levels and explanations. All entries belong to your account.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: session.busy ? null : () => session.run(session.refresh),
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh history'),
          ),
        ),
        if (session.assessments.isEmpty) const NoticeBanner('No assessments yet. Start your first check-in from Home.'),
        for (final item in session.assessments)
          HistoryTile(
            key: ValueKey(item['id']),
            item: Map<String, dynamic>.from(item as Map),
            session: session,
            onOpen: session.busy ? null : () => onOpen(item['id'] as String),
          ),
      ]);
}

class GuidanceScreen extends StatefulWidget {
  const GuidanceScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<GuidanceScreen> createState() => _GuidanceScreenState();
}

class _GuidanceScreenState extends State<GuidanceScreen> {
  static const _filters = [
    (GuidanceSection.all, 'All'),
    (GuidanceSection.diet, 'Diet & hydration'),
    (GuidanceSection.precautions, 'Precautions'),
  ];
  GuidanceSection _section = GuidanceSection.all;

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return Stacked(children: [
      const SectionHeading(
        eyebrow: 'Guidance',
        title: 'Diet and precautions',
        subtitle: 'General, source-labelled information. Your assessment links the topics that match your symptoms.',
      ),
      Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
        for (final f in _filters)
          ChoiceChip(
            label: Text(f.$2),
            selected: _section == f.$1,
            selectedColor: Palette.sageWash,
            onSelected: (_) => setState(() => _section = f.$1),
          ),
      ]),
      if (s.guidance.isEmpty) const NoticeBanner('Guidance is currently unavailable. Refresh to try again.'),
      for (final entry in s.guidance) GuidanceCard(entry: Map<String, dynamic>.from(entry as Map), section: _section),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: s.busy ? null : () => s.run(s.refresh),
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh guidance'),
        ),
      ),
    ]);
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.session, required this.onModel});

  final AppSession session;
  final VoidCallback onModel;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AppSession s = widget.session;
  late final _name = TextEditingController(text: s.user?['name'] as String? ?? '');
  late final _age = TextEditingController(text: s.user?['age']?.toString() ?? '');
  late final _history = TextEditingController(text: s.user?['medical_history'] as String? ?? '');
  late String _gender = s.user?['gender'] as String? ?? s.rules['default_gender'] as String? ?? '';

  @override
  void dispose() {
    for (final c in [_name, _age, _history]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final min = s.ageLimits['min'] as int, max = s.ageLimits['max'] as int;
    final age = _age.text.trim().isEmpty ? null : int.tryParse(_age.text.trim());
    if (_name.text.trim().isEmpty || (_age.text.trim().isNotEmpty && (age == null || age < min || age > max))) {
      s.showError('Enter a name and an age between $min and $max.');
      return;
    }
    final ok = await s.run(() => s.saveProfile({
          'name': _name.text.trim(),
          'age': age,
          'gender': _gender,
          'medical_history': _history.text.trim(),
        }));
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = s.user ?? const {};
    final options = s.genderOptions.contains(_gender) ? s.genderOptions : [...s.genderOptions, _gender];
    return Stacked(children: [
      const SectionHeading(
        eyebrow: 'Your context',
        title: 'Profile & privacy',
        subtitle: 'Age, gender and medical history personalise your attention level on every new assessment.',
      ),
      GlassPanel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const CircleAvatar(radius: 24, backgroundColor: Palette.sageWash, child: Icon(Icons.person_outline, color: Palette.pine)),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user['name'] as String? ?? '', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                Text(user['email'] as String? ?? '', style: const TextStyle(color: Palette.muted)),
              ]),
            ),
          ]),
          const Divider(),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
          const SizedBox(height: Space.lg),
          TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Age (${s.ageLimits['min']}–${s.ageLimits['max']}, optional)'),
          ),
          const SizedBox(height: Space.lg),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: const InputDecoration(labelText: 'Gender (optional)'),
            items: [for (final g in options) DropdownMenuItem(value: g, child: Text(g))],
            onChanged: (v) => setState(() => _gender = v ?? _gender),
          ),
          const SizedBox(height: Space.lg),
          TextField(
            controller: _history,
            maxLines: 3,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Medical history (optional)',
              helperText: 'For example: asthma, diabetes, high blood pressure, pregnancy',
            ),
          ),
          const SizedBox(height: Space.md),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(onPressed: s.busy ? null : _save, icon: const Icon(Icons.check), label: const Text('Save profile')),
          ),
        ]),
      ),
      NoticeBanner(
        s.model['storage'] == 'firebase'
            ? 'Firebase mode: your profile and assessments are stored in the configured project. Signing out revokes this account\'s sessions.'
            : 'Local SQLite mode: data is stored in a file on the server computer. Sessions stay in app memory and expire automatically.',
      ),
      Wrap(spacing: Space.md, runSpacing: Space.md, children: [
        OutlinedButton.icon(onPressed: widget.onModel, icon: const Icon(Icons.analytics_outlined), label: const Text('Model performance')),
        OutlinedButton.icon(
          onPressed: s.busy ? null : () => s.run(s.signOut),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ]),
    ]);
  }
}
