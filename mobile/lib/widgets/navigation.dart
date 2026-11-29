import 'package:flutter/material.dart';

import '../core/tokens.dart';
import 'common.dart';
import 'glass.dart';
import 'motion.dart';

class NavDestination {
  const NavDestination(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

const _itemHeight = 50.0;
const _itemGap = 6.0;
const _labelMinWidth = 170.0;

/// Collapsible liquid-glass sidebar with a sliding active pill, theme switch,
/// account card and sign-out.
class SideRail extends StatelessWidget {
  const SideRail({
    super.key,
    required this.destinations,
    required this.selected,
    required this.collapsed,
    required this.dark,
    required this.userName,
    required this.userEmail,
    required this.enabled,
    required this.onSelect,
    required this.onToggleCollapse,
    required this.onToggleTheme,
    required this.onSignOut,
  });

  final List<NavDestination> destinations;
  final int selected;
  final bool collapsed;
  final bool dark;
  final String userName;
  final String userEmail;
  final bool enabled;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleCollapse;
  final VoidCallback onToggleTheme;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: Motion.morph,
        curve: Motion.curve,
        width: collapsed ? Space.railCollapsed : Space.railExpanded,
        padding: const EdgeInsets.fromLTRB(Space.md, Space.md, 0, Space.md),
        child: GlassPanel(
          padding: const EdgeInsets.all(Space.md),
          child: LayoutBuilder(builder: (context, constraints) {
            final showLabels = constraints.maxWidth >= _labelMinWidth;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _header(showLabels),
              const SizedBox(height: Space.xl),
              _items(showLabels),
              const Spacer(),
              RailAction(
                icon: dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                label: dark ? 'Light mode' : 'Dark mode',
                showLabel: showLabels,
                onTap: onToggleTheme,
                spinIcon: true,
              ),
              RailAction(icon: Icons.logout_rounded, label: 'Sign out', showLabel: showLabels, onTap: enabled ? onSignOut : null, danger: true),
              const SizedBox(height: Space.md),
              _account(showLabels),
            ]);
          }),
        ),
      );

  Widget _header(bool showLabels) {
    if (!showLabels) {
      return Column(children: [const BrandMark(size: 36), const SizedBox(height: Space.sm), _collapseButton()]);
    }
    return Row(children: [
        const BrandMark(size: 36),
        if (showLabels) ...[
          const SizedBox(width: Space.md),
          Expanded(
            child: Text('SympCare',
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: Palette.ink, letterSpacing: -.4)),
          ),
        ],
        if (showLabels) _collapseButton(),
      ]);
  }

  Widget _collapseButton() => IconButton(
        tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
        onPressed: onToggleCollapse,
        icon: AnimatedRotation(
          turns: collapsed ? .5 : 0,
          duration: Motion.morph,
          child: Icon(Icons.keyboard_double_arrow_left_rounded, color: Palette.muted),
        ),
      );

  Widget _items(bool showLabels) => SizedBox(
        height: destinations.length * (_itemHeight + _itemGap),
        child: Stack(children: [
          AnimatedPositioned(
            duration: Motion.morph,
            curve: Motion.spring,
            top: selected * (_itemHeight + _itemGap),
            left: 0,
            right: 0,
            height: _itemHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radii.md),
                gradient: const LinearGradient(colors: [Palette.heroEnd, Palette.heroStart]),
                boxShadow: [BoxShadow(color: Palette.heroMid.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 6))],
                border: Border.all(color: Colors.white.withValues(alpha: .2)),
              ),
            ),
          ),
          Column(children: [
            for (int i = 0; i < destinations.length; i++) ...[
              _RailItem(
                destination: destinations[i],
                active: i == selected,
                showLabel: showLabels,
                onTap: enabled ? () => onSelect(i) : null,
              ),
              const SizedBox(height: _itemGap),
            ],
          ]),
        ]),
      );

  Widget _account(bool showLabels) {
    final initials = userName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      padding: const EdgeInsets.all(Space.sm),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radii.md),
        color: Palette.sageWash.withValues(alpha: .45),
        border: Border.all(color: Palette.line),
      ),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Palette.accentGlow, Color(0xFFB0603B)]),
          ),
          child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
        if (showLabels) ...[
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(userName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: Palette.ink)),
              Text(userEmail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Palette.muted)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _RailItem extends StatefulWidget {
  const _RailItem({required this.destination, required this.active, required this.showLabel, required this.onTap});

  final NavDestination destination;
  final bool active;
  final bool showLabel;
  final VoidCallback? onTap;

  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.active ? Colors.white : (_hover ? Palette.ink : Palette.muted);
    final content = Row(
      mainAxisAlignment: widget.showLabel ? MainAxisAlignment.start : MainAxisAlignment.center,
      children: [
        if (widget.showLabel) const SizedBox(width: Space.md),
        AnimatedScale(
          scale: _hover && !widget.active ? 1.15 : 1,
          duration: Motion.hover,
          child: Icon(widget.active ? widget.destination.activeIcon : widget.destination.icon, color: color),
        ),
        if (widget.showLabel) ...[
          const SizedBox(width: Space.md),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: Motion.hover,
              style: TextStyle(fontFamily: 'Outfit', color: color, fontWeight: FontWeight.w600, fontSize: 15),
              child: Text(widget.destination.label, maxLines: 1, softWrap: false, overflow: TextOverflow.fade),
            ),
          ),
        ],
      ],
    );
    return Tooltip(
      message: widget.showLabel ? '' : widget.destination.label,
      child: Semantics(
        selected: widget.active,
        button: true,
        label: widget.destination.label,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: AnimatedContainer(
            duration: Motion.hover,
            height: _itemHeight,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radii.md),
              color: _hover && !widget.active ? Palette.sageWash.withValues(alpha: .6) : Colors.transparent,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: const BorderRadius.all(Radii.md),
                onTap: widget.onTap,
                child: Pressable(child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary sidebar action (theme switch, sign out).
class RailAction extends StatelessWidget {
  const RailAction({
    super.key,
    required this.icon,
    required this.label,
    required this.showLabel,
    required this.onTap,
    this.danger = false,
    this.spinIcon = false,
  });

  final IconData icon;
  final String label;
  final bool showLabel;
  final VoidCallback? onTap;
  final bool danger;
  final bool spinIcon;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Palette.high : Palette.inkSoft;
    final glyph = AnimatedSwitcher(
      duration: Motion.morph,
      transitionBuilder: (child, a) => RotationTransition(turns: Tween(begin: spinIcon ? .5 : 0.0, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: child)),
      child: Icon(icon, key: ValueKey(icon), color: color),
    );
    return Tooltip(
      message: showLabel ? '' : label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: const BorderRadius.all(Radii.md),
          onTap: onTap,
          child: SizedBox(
            height: 46,
            child: Row(mainAxisAlignment: showLabel ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
              if (showLabel) const SizedBox(width: Space.md),
              glyph,
              if (showLabel) ...[
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.fade,
                      style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Phone navigation: a floating glass bar with a sliding active pill.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({super.key, required this.destinations, required this.selected, required this.onSelect});

  final List<NavDestination> destinations;
  final int selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.md),
          child: GlassPanel(
            radius: Radii.pill,
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              height: 60,
              child: LayoutBuilder(builder: (context, constraints) {
                final slot = constraints.maxWidth / destinations.length;
                return Stack(children: [
                  AnimatedPositioned(
                    duration: Motion.morph,
                    curve: Motion.spring,
                    left: slot * selected,
                    width: slot,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(Radii.pill),
                        gradient: const LinearGradient(colors: [Palette.heroEnd, Palette.heroStart]),
                        boxShadow: [BoxShadow(color: Palette.heroMid.withValues(alpha: .4), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                    ),
                  ),
                  Row(children: [
                    for (int i = 0; i < destinations.length; i++)
                      Expanded(
                        child: Semantics(
                          selected: i == selected,
                          button: true,
                          label: destinations[i].label,
                          child: InkWell(
                            borderRadius: const BorderRadius.all(Radii.pill),
                            onTap: onSelect == null ? null : () => onSelect!(i),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              AnimatedScale(
                                scale: i == selected ? 1.1 : 1,
                                duration: Motion.hover,
                                child: Icon(i == selected ? destinations[i].activeIcon : destinations[i].icon,
                                    color: i == selected ? Colors.white : Palette.muted, size: 22),
                              ),
                              const SizedBox(height: 2),
                              Text(destinations[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: i == selected ? Colors.white : Palette.muted)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ]);
              }),
            ),
          ),
        ),
      );
}

/// Top bar: brand on phones and on the sign-in page, theme switch, and an
/// account menu on phones (the sidebar covers these on wide screens).
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.showBrand,
    required this.dark,
    required this.onToggleTheme,
    required this.userName,
    required this.onProfile,
    required this.onSignOut,
  });

  static const _notice = 'Research prototype - not a clinical diagnosis';

  final bool showBrand;
  final bool dark;
  final VoidCallback onToggleTheme;
  final String? userName;
  final VoidCallback onProfile;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.xs),
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < Space.compactBreakpoint;
          return Row(children: [
            Expanded(
              child: showBrand
                  ? Row(children: [
                      const BrandMark(size: 36),
                      const SizedBox(width: Space.md),
                      Flexible(
                        child: Text('SympCare',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -.4, color: Palette.ink)),
                      ),
                    ])
                  : const SizedBox.shrink(),
            ),
            Tooltip(
              message: _notice,
              child: compact
                  ? Icon(Icons.science_outlined, color: Palette.clay, semanticLabel: _notice)
                  : LevelBadge(label: 'Research prototype', color: Palette.clay),
            ),
            if (showBrand) ...[
              const SizedBox(width: Space.sm),
              IconButton(
                tooltip: dark ? 'Switch to light mode' : 'Switch to dark mode',
                onPressed: onToggleTheme,
                icon: AnimatedSwitcher(
                  duration: Motion.morph,
                  transitionBuilder: (child, a) => RotationTransition(turns: Tween(begin: .5, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: child)),
                  child: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, key: ValueKey(dark), color: Palette.ink),
                ),
              ),
            ],
            if (userName != null)
              PopupMenuButton<int>(
                tooltip: 'Account',
                onSelected: (v) => v == 0 ? onProfile() : onSignOut(),
                itemBuilder: (context) => [
                  PopupMenuItem(value: 0, child: Row(children: [Icon(Icons.person_outline, color: Palette.ink), const SizedBox(width: Space.md), const Text('Profile')])),
                  PopupMenuItem(value: 1, child: Row(children: [Icon(Icons.logout_rounded, color: Palette.high), const SizedBox(width: Space.md), const Text('Sign out')])),
                ],
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Palette.clay,
                  child: Text(userName!.isEmpty ? '?' : userName!.trim()[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
          ]);
        }),
      );
}
