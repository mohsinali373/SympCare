import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/backdrop.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import 'assess_screen.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'library_screens.dart';
import 'model_screen.dart';
import 'result_screen.dart';

const _destinations = [
  (Icons.grid_view_outlined, 'Home'),
  (Icons.add_circle_outline, 'Assess'),
  (Icons.history, 'History'),
  (Icons.menu_book_outlined, 'Guidance'),
  (Icons.person_outline, 'Profile'),
];
const _assessTab = 1;

class Workspace extends StatefulWidget {
  const Workspace({super.key, required this.session});

  final AppSession session;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  final _scroll = ScrollController();
  int _tab = 0;
  int _assessRun = 0;
  Map<String, dynamic>? _report;

  AppSession get s => widget.session;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollTop() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });

  void _select(int tab) {
    if (tab >= _destinations.length) {
      _openModel();
      return;
    }
    setState(() {
      _tab = tab;
      _report = null;
      if (tab == _assessTab) _assessRun++;
    });
    s.clearError();
    _scrollTop();
  }

  void _showReport(Map<String, dynamic>? report) {
    setState(() => _report = report);
    _scrollTop();
  }

  Future<void> _open(String id) => s.run(() async {
        final report = await s.openReport(id);
        if (mounted) _showReport(report);
      });

  void _openModel() => Navigator.of(context).push<void>(PageRouteBuilder(
        transitionDuration: Motion.page,
        pageBuilder: (context, _, __) => _ModelPage(session: s),
        transitionsBuilder: (context, animation, _, child) => pageTransition(child, animation),
      ));

  Widget _page() {
    if (!s.signedIn) return AuthScreen(session: s, scroll: _scroll);
    final report = _report;
    if (report != null) return ResultScreen(session: s, report: report, onClose: () => _showReport(null));
    return switch (_tab) {
      0 => HomeScreen(session: s, scroll: _scroll, onStart: () => _select(_assessTab), onOpen: _open, onNavigate: _select),
      1 => AssessScreen(key: ValueKey(_assessRun), session: s, onResult: _showReport, onScrollTop: _scrollTop),
      2 => HistoryScreen(session: s, onOpen: _open),
      3 => GuidanceScreen(session: s),
      _ => ProfileScreen(session: s, onModel: _openModel),
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final wide = MediaQuery.sizeOf(context).width >= Space.wideBreakpoint;
          final signedIn = s.signedIn;
          if (!signedIn) {
            _tab = 0;
            _report = null;
          }
          return Scaffold(
            extendBody: true,
            body: AmbientBackdrop(
              scroll: _scroll,
              child: SafeArea(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (signedIn && wide) _rail(),
                  Expanded(child: _content(wide)),
                ]),
              ),
            ),
            bottomNavigationBar: signedIn && !wide
                ? NavigationBar(
                    selectedIndex: _tab,
                    onDestinationSelected: s.busy ? null : _select,
                    destinations: [for (final d in _destinations) NavigationDestination(icon: Icon(d.$1), label: d.$2)],
                  )
                : null,
          );
        },
      );

  Widget _rail() => Padding(
        padding: const EdgeInsets.fromLTRB(Space.md, Space.lg, 0, Space.lg),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radii.lg),
          child: ColoredBox(
            color: const Color(0x99FFFDF9),
            child: NavigationRail(
              selectedIndex: _tab,
              onDestinationSelected: s.busy ? null : _select,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(padding: EdgeInsets.symmetric(vertical: Space.lg), child: BrandMark(size: 40)),
              destinations: [
                for (final d in _destinations) NavigationRailDestination(icon: Icon(d.$1), label: Text(d.$2)),
              ],
            ),
          ),
        ),
      );

  Widget _content(bool wide) => Column(children: [
        _TopBar(showBrand: !wide || !s.signedIn),
        if (s.busy) const LinearProgressIndicator(minHeight: 2, semanticsLabel: 'Loading'),
        if (s.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, 0),
            child: Semantics(liveRegion: true, child: NoticeBanner(s.error!, urgent: true)),
          ),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(wide ? Space.xxl : Space.lg, Space.lg, wide ? Space.xxl : Space.lg, 120),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Space.maxContent),
                child: AnimatedSwitcher(
                  duration: Motion.page,
                  switchInCurve: Motion.curve,
                  transitionBuilder: pageTransition,
                  layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                  child: KeyedSubtree(
                    key: ValueKey('${s.signedIn}-$_tab-${_report?['id']}-$_assessRun'),
                    child: _page(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]);
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.showBrand});

  final bool showBrand;

  static const _notice = 'Research prototype - not a clinical diagnosis';

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, 0),
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < Space.compactBreakpoint;
          return Row(children: [
            Expanded(
              child: showBrand
                  ? const Row(children: [
                      BrandMark(size: 36),
                      SizedBox(width: Space.md),
                      Flexible(
                        child: Text('SympCare',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -.4)),
                      ),
                    ])
                  : const SizedBox.shrink(),
            ),
            Tooltip(
              message: _notice,
              child: compact
                  ? const Icon(Icons.science_outlined, color: Palette.clay, semanticLabel: _notice)
                  : const LevelBadge(label: 'Research prototype', color: Palette.clay),
            ),
          ]);
        }),
      );
}

class _ModelPage extends StatefulWidget {
  const _ModelPage({required this.session});

  final AppSession session;

  @override
  State<_ModelPage> createState() => _ModelPageState();
}

class _ModelPageState extends State<_ModelPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Model performance')),
        extendBodyBehindAppBar: true,
        body: AmbientBackdrop(
          scroll: _scroll,
          child: SafeArea(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(Space.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.maxContent),
                  child: ModelScreen(session: widget.session),
                ),
              ),
            ),
          ),
        ),
      );
}
