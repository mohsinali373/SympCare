import 'package:flutter/material.dart';

import '../core/appearance.dart';
import '../core/session.dart';
import '../core/tokens.dart';
import '../widgets/backdrop.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/navigation.dart';
import 'assess_screen.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'library_screens.dart';
import 'model_screen.dart';
import 'result_screen.dart';

const destinations = [
  NavDestination(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Home'),
  NavDestination(Icons.add_circle_outline, Icons.add_circle, 'Assess'),
  NavDestination(Icons.history, Icons.history_toggle_off, 'History'),
  NavDestination(Icons.menu_book_outlined, Icons.menu_book, 'Guidance'),
  NavDestination(Icons.person_outline, Icons.person, 'Profile'),
];
const _assessTab = 1;
const _profileTab = 4;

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
        if (mounted && _scroll.hasClients) _scroll.animateTo(0, duration: Motion.morph, curve: Motion.curve);
      });

  void _select(int tab) {
    if (tab >= destinations.length) {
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

  Future<void> _signOut() => s.run(s.signOut);

  Widget _page() {
    if (s.restoring) return const _RestoringSplash();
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
          final appearance = AppearanceScope.of(context);
          final wide = MediaQuery.sizeOf(context).width >= Space.wideBreakpoint;
          final signedIn = s.signedIn;
          if (!signedIn) {
            _tab = 0;
            _report = null;
          }
          final user = s.user ?? const {};
          return Scaffold(
            extendBody: true,
            backgroundColor: Colors.transparent,
            body: AmbientBackdrop(
              scroll: _scroll,
              child: SafeArea(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (signedIn && wide)
                    SideRail(
                      destinations: destinations,
                      selected: _tab,
                      collapsed: appearance.railCollapsed,
                      dark: appearance.dark,
                      userName: user['name'] as String? ?? '',
                      userEmail: user['email'] as String? ?? '',
                      enabled: !s.busy,
                      onSelect: _select,
                      onToggleCollapse: appearance.toggleRail,
                      onToggleTheme: appearance.toggleDark,
                      onSignOut: _signOut,
                    ),
                  Expanded(child: _content(wide, appearance)),
                ]),
              ),
            ),
            bottomNavigationBar: signedIn && !wide
                ? FloatingNavBar(destinations: destinations, selected: _tab, onSelect: s.busy ? null : _select)
                : null,
          );
        },
      );

  Widget _content(bool wide, Appearance appearance) => Column(children: [
        TopBar(
          showBrand: !wide || !s.signedIn,
          dark: appearance.dark,
          onToggleTheme: appearance.toggleDark,
          userName: s.signedIn && !wide ? (s.user?['name'] as String?) : null,
          onProfile: () => _select(_profileTab),
          onSignOut: _signOut,
        ),
        AnimatedSwitcher(duration: Motion.hover, child: s.busy ? const LiquidLoader() : const SizedBox(height: 3)),
        AnimatedSize(
          duration: Motion.morph,
          curve: Motion.curve,
          child: s.error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, 0),
                  child: Semantics(liveRegion: true, child: NoticeBanner(s.error!, urgent: true)),
                ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(wide ? Space.xxl : Space.lg, Space.lg, wide ? Space.xxl : Space.lg, 132),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Space.maxContent),
                child: AnimatedSwitcher(
                  duration: Motion.page,
                  switchInCurve: Motion.curve,
                  transitionBuilder: pageTransition,
                  layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                  child: KeyedSubtree(
                    key: ValueKey('${s.restoring}-${s.signedIn}-$_tab-${_report?['id']}-$_assessRun'),
                    child: _page(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]);
}

/// Shown briefly at start-up while a saved session is checked, so a signed-in
/// user never sees the sign-in form flash on reload.
class _RestoringSplash extends StatelessWidget {
  const _RestoringSplash();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 420,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandMark(size: 64),
            const SizedBox(height: Space.xl),
            Text('Restoring your session…', style: TextStyle(color: Palette.muted)),
            const SizedBox(height: Space.lg),
            const SizedBox(width: 160, child: LiquidLoader()),
          ]),
        ),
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
        backgroundColor: Colors.transparent,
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
