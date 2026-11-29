import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'motion.dart';

/// Icon names allowed in rules.json `symptom_categories[].icon`.
const _categoryIcons = <String, IconData>{
  'air': Icons.air_rounded,
  'face': Icons.face_retouching_natural_outlined,
  'restaurant': Icons.restaurant_outlined,
  'psychology': Icons.psychology_outlined,
  'thermostat': Icons.thermostat_outlined,
};
const _allIcon = Icons.apps_rounded;
const _tileMinWidth = 190.0;
const _tileHeight = 64.0;
const _maxColumns = 5;
const _minColumns = 2;
const _maxWeight = 7;
const _weightDots = 3;

IconData categoryIcon(String? name) => _categoryIcons[name] ?? Icons.label_outline;

/// Clearly-labelled filter row: each body-area tab shows an icon, how many
/// symptoms it holds and a dot when something inside it is selected.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.allLabel,
    required this.categories,
    required this.icons,
    required this.counts,
    required this.selectedIn,
    required this.active,
    required this.onSelected,
  });

  final String allLabel;
  final List<String> categories;
  final Map<String, String> icons;
  final Map<String, int> counts;
  final Set<String> selectedIn;
  final String active;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.filter_list_rounded, size: 18, color: Palette.clay),
          const SizedBox(width: Space.sm),
          Text('FILTER BY BODY AREA', style: TextStyle(fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w600, color: Palette.clay)),
        ]),
        const SizedBox(height: Space.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(children: [
            for (final name in [allLabel, ...categories]) ...[
              _FilterTab(
                label: name,
                icon: name == allLabel ? _allIcon : categoryIcon(icons[name]),
                count: counts[name] ?? 0,
                active: active == name,
                marked: selectedIn.contains(name),
                onTap: () => onSelected(name),
              ),
              const SizedBox(width: Space.sm),
            ],
          ]),
        ),
      ]);
}

class _FilterTab extends StatefulWidget {
  const _FilterTab({required this.label, required this.icon, required this.count, required this.active, required this.marked, required this.onTap});

  final String label;
  final IconData icon;
  final int count;
  final bool active;
  final bool marked;
  final VoidCallback onTap;

  @override
  State<_FilterTab> createState() => _FilterTabState();
}

class _FilterTabState extends State<_FilterTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.active ? Colors.white : Palette.ink;
    return Semantics(
      button: true,
      selected: widget.active,
      label: '${widget.label}, ${widget.count} symptoms',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Pressable(
            child: AnimatedContainer(
              duration: Motion.hover,
              curve: Motion.curve,
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              transform: Matrix4.translationValues(0, _hover && !widget.active ? -2 : 0, 0),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radii.pill),
                gradient: widget.active ? const LinearGradient(colors: [Palette.heroEnd, Palette.heroStart]) : null,
                color: widget.active ? null : Palette.fieldFill,
                border: Border.all(color: widget.active ? Colors.white.withValues(alpha: .2) : (_hover ? Palette.pine : Palette.lineStrong)),
                boxShadow: widget.active ? [BoxShadow(color: Palette.heroMid.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 6))] : const [],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.icon, size: 18, color: widget.active ? Palette.heroAccent : Palette.pine),
                const SizedBox(width: Space.sm),
                Text(widget.label, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                const SizedBox(width: Space.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: widget.active ? Colors.white.withValues(alpha: .18) : Palette.sageWash,
                    borderRadius: const BorderRadius.all(Radii.pill),
                  ),
                  child: Text('${widget.count}', style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                AnimatedSize(
                  duration: Motion.hover,
                  child: widget.marked
                      ? Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Container(width: 8, height: 8, decoration: BoxDecoration(color: Palette.clay, shape: BoxShape.circle)),
                        )
                      : const SizedBox.shrink(),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Responsive grid of symptom tiles.
class SymptomGrid extends StatelessWidget {
  const SymptomGrid({super.key, required this.items, required this.selected, required this.onToggle});

  final List<Map<String, dynamic>> items;
  final Set<String> selected;
  final ValueChanged<String>? onToggle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final columns = (constraints.maxWidth / _tileMinWidth).floor().clamp(_minColumns, _maxColumns);
        final width = (constraints.maxWidth - Space.sm * (columns - 1)) / columns;
        return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: SymptomTile(
                key: ValueKey(item['id']),
                label: item['label'] as String,
                weight: item['severity_weight'] as int?,
                urgent: item['urgent'] == true,
                selected: selected.contains(item['id']),
                onTap: onToggle == null ? null : () => onToggle!(item['id'] as String),
              ),
            ),
        ]);
      });
}

/// A selectable symptom: animated check, dataset severity dots, urgent tag.
class SymptomTile extends StatefulWidget {
  const SymptomTile({super.key, required this.label, required this.weight, required this.urgent, required this.selected, required this.onTap});

  final String label;
  final int? weight;
  final bool urgent;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<SymptomTile> createState() => _SymptomTileState();
}

class _SymptomTileState extends State<SymptomTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.urgent ? Palette.high : Palette.pine;
    final on = widget.selected;
    final filled = widget.weight == null ? 0 : (widget.weight! / _maxWeight * _weightDots).ceil().clamp(1, _weightDots);
    return Semantics(
      button: true,
      selected: on,
      label: '${widget.label}${widget.urgent ? ', urgent symptom' : ''}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Pressable(
            child: AnimatedContainer(
              duration: Motion.hover,
              curve: Motion.curve,
              height: _tileHeight,
              padding: const EdgeInsets.symmetric(horizontal: Space.md),
              transform: Matrix4.translationValues(0, _hover && !on ? -2 : 0, 0),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radii.md),
                gradient: on
                    ? LinearGradient(
                        colors: widget.urgent ? [Palette.high, Palette.high.withValues(alpha: .8)] : const [Palette.heroEnd, Palette.heroStart],
                      )
                    : null,
                color: on ? null : Palette.fieldFill,
                border: Border.all(color: on ? Colors.white.withValues(alpha: .25) : (_hover ? accent : Palette.lineStrong), width: _hover && !on ? 1.4 : 1),
                boxShadow: on
                    ? [BoxShadow(color: accent.withValues(alpha: .35), blurRadius: 16, offset: const Offset(0, 6))]
                    : (_hover ? Shadows.soft : const []),
              ),
              child: Row(children: [
                AnimatedContainer(
                  duration: Motion.hover,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? Colors.white : Colors.transparent,
                    border: Border.all(color: on ? Colors.white : Palette.lineStrong, width: 1.6),
                  ),
                  child: AnimatedScale(
                    scale: on ? 1 : 0,
                    duration: Motion.morph,
                    curve: Motion.spring,
                    child: Icon(Icons.check_rounded, size: 16, color: accent),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w600, color: on ? Colors.white : Palette.ink, height: 1.2)),
                    if (widget.urgent)
                      Text('Urgent', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: on ? Colors.white : Palette.high)),
                  ]),
                ),
                if (filled > 0)
                  Tooltip(
                    message: 'Dataset severity weight ${widget.weight} of $_maxWeight',
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (int i = 0; i < _weightDots; i++)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < filled ? (on ? Colors.white : Palette.clay) : (on ? Colors.white.withValues(alpha: .3) : Palette.lineStrong),
                          ),
                        ),
                    ]),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Summary of the current selection with a one-tap clear.
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key, required this.count, required this.onClear});

  final int count;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Row(children: [
        AnimatedContainer(
          duration: Motion.hover,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radii.pill),
            color: count > 0 ? Palette.pine.withValues(alpha: .14) : Palette.sageWash.withValues(alpha: .6),
            border: Border.all(color: count > 0 ? Palette.pine.withValues(alpha: .4) : Palette.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.checklist_rounded, size: 18, color: count > 0 ? Palette.pine : Palette.muted),
            const SizedBox(width: Space.sm),
            Text('$count symptoms selected', style: TextStyle(fontWeight: FontWeight.w600, color: count > 0 ? Palette.pine : Palette.muted)),
          ]),
        ),
        const Spacer(),
        if (count > 0) TextButton.icon(onPressed: onClear, icon: const Icon(Icons.close_rounded, size: 18), label: const Text('Clear')),
      ]);
}
