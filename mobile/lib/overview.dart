import 'package:flutter/material.dart';

import 'design.dart';

class Overview extends StatelessWidget {
  const Overview({
    super.key,
    required this.user,
    required this.assessments,
    required this.modelInfo,
    required this.onStart,
    required this.onHistory,
    required this.onProfile,
    required this.recentTiles,
  });

  final Map<String, dynamic> user, modelInfo;
  final List<dynamic> assessments;
  final VoidCallback onStart, onHistory, onProfile;
  final List<Widget> recentTiles;

  @override
  Widget build(BuildContext context) {
    final name = user['name'].toString().trim().split(' ').first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hello, $name.',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1)),
        const SizedBox(height: 8),
        const Text('Start an assessment or review your saved reports.',
            style: TextStyle(color: CareDesign.muted)),
        const SizedBox(height: 24),
        LayoutBuilder(builder: (context, constraints) {
          final showArtwork = constraints.maxWidth >= 880;
          final start = Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: CareDesign.brandGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.monitor_heart_outlined,
                        color: Colors.white, size: 32),
                    const SizedBox(height: 18),
                    const Text('Symptom assessment',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text('Choose symptoms or describe how you feel.',
                        style:
                            TextStyle(color: Color(0xFFE5EDFF), height: 1.5)),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onStart,
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: CareDesign.navy),
                      icon: const Icon(Icons.add),
                      label: const Text('Start a check-in'),
                    ),
                  ],
                )),
                if (showArtwork)
                  const SizedBox(
                      width: 152,
                      height: 152,
                      child: FittedBox(child: CareOrbit())),
              ],
            ),
          );
          final profile = Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.person_outline,
                        color: CareDesign.teal, size: 30),
                    const SizedBox(height: 14),
                    const Text('Your profile',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                        user['age'] == null
                            ? 'Add your age and health context.'
                            : 'Review or update your health context.',
                        style: const TextStyle(
                            color: CareDesign.muted, height: 1.5)),
                    const SizedBox(height: 14),
                    OutlinedButton(
                        onPressed: onProfile,
                        child: const Text('Edit profile')),
                  ]),
            ),
          );
          if (constraints.maxWidth < 640) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [start, const SizedBox(height: 16), profile]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: start),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: profile),
          ]);
        }),
        const SizedBox(height: 28),
        Row(children: [
          Expanded(
              child: Text('Saved check-ins (${assessments.length})',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800))),
          if (recentTiles.isNotEmpty)
            TextButton(onPressed: onHistory, child: const Text('View history')),
        ]),
        const SizedBox(height: 12),
        if (recentTiles.isEmpty)
          const Card(
              child: Padding(
            padding: EdgeInsets.all(22),
            child: Text('Completed assessments appear here.'),
          )),
        for (final tile in recentTiles) ...[tile, const SizedBox(height: 10)],
        const SizedBox(height: 14),
        Text(
          modelInfo['mode'] == 'provisional_dataset'
              ? 'Provisional model pending supervisor approval. Classifier scores are uncalibrated.'
              : 'Research demo using generated examples.',
          style: const TextStyle(color: CareDesign.muted, height: 1.5),
        ),
      ],
    );
  }
}
