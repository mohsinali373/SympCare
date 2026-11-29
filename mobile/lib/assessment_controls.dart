import 'package:flutter/material.dart';

import 'design.dart';

class AssessmentSteps extends StatelessWidget {
  const AssessmentSteps({super.key, required this.current});
  final int current;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (int i = 0; i < 2; i++) ...[
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: i <= current ? CareDesign.teal : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: CareDesign.line),
                ),
                child: Center(
                  child: i < current
                      ? const Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: Colors.white,
                        )
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: i <= current
                                ? Colors.white
                                : CareDesign.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    i == 0 ? 'Your symptoms' : 'Context & review',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: i <= current ? CareDesign.ink : CareDesign.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (i == 0) const SizedBox(width: 12),
      ],
    ],
  );
}

class SeverityPicker extends StatelessWidget {
  const SeverityPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final int value;
  final ValueChanged<int>? onChanged;
  static const labels = ['Mild', 'Noticeable', 'Moderate', 'Strong', 'Severe'];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (int i = 1; i <= 5; i++)
            Semantics(
              label: 'Severity $i of 5, ${labels[i - 1]}',
              selected: i == value,
              child: ExcludeSemantics(
                child: OutlinedButton(
                  onPressed: onChanged == null ? null : () => onChanged!(i),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: i == value
                        ? CareDesign.teal
                        : Colors.white,
                    foregroundColor: i == value ? Colors.white : CareDesign.ink,
                    side: BorderSide(
                      color: i == value ? CareDesign.teal : CareDesign.line,
                      width: i == value ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    '$i',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        '${labels[value - 1]} · $value of 5',
        style: const TextStyle(
          color: CareDesign.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
