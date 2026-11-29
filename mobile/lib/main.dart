import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'api.dart';
import 'design.dart';
import 'overview.dart';
import 'assessment_controls.dart';

const ink = CareDesign.ink;
const teal = CareDesign.teal;
const canvas = CareDesign.canvas;
void main() => runApp(const SympCareApp());

class SympCareApp extends StatelessWidget {
  const SympCareApp({super.key, this.api});
  final Api? api;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SympCare',
        debugShowCheckedModeBanner: false,
        theme: CareDesign.theme,
        home: Workspace(api: api),
      );
}

class Workspace extends StatefulWidget {
  const Workspace({super.key, this.api});
  final Api? api;
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  late final Api api;
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  final text = TextEditingController(),
      search = TextEditingController(),
      days = TextEditingController(text: '1');
  final age = TextEditingController(), history = TextEditingController();
  final endpoint = TextEditingController();
  final confirmPassword = TextEditingController();
  final pageScroll = ScrollController();
  final form = GlobalKey<FormState>();
  Map<String, dynamic>? user, report;
  Map<String, dynamic> modelInfo = {'mode': 'unknown'};
  List<dynamic> catalog = [], assessments = [], guidance = [];
  final Set<String> selected = {};
  List<String> candidates = [];
  bool signup = false, busy = false, consent = false, obscure = true;
  int tab = 0, step = 0;
  double severity = 2;
  String gender = 'Prefer not to say';
  String selectedCategory = 'All';
  String guidanceFilter = 'All';
  String? error;
  @override
  void initState() {
    super.initState();
    api = widget.api ?? Api();
    endpoint.text = api.base;
  }

  @override
  void dispose() {
    for (final c in [
      email,
      password,
      name,
      text,
      search,
      days,
      age,
      history,
      endpoint,
      confirmPassword,
    ]) {
      c.dispose();
    }
    if (widget.api == null) api.dispose();
    pageScroll.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          if (api.token == null) user = null;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void scrollToTop() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && pageScroll.hasClients) pageScroll.jumpTo(0);
      });

  Future<void> showLime(String id) async {
    final explanation = api.request('GET', '/assessments/$id/lime');
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('LIME explanation'),
        content: SizedBox(
          width: 460,
          child: FutureBuilder<dynamic>(
            future: explanation,
            builder: (context, snapshot) {
              if (snapshot.hasError) return Text(snapshot.error.toString());
              if (!snapshot.hasData) {
                return const LinearProgressIndicator(
                    semanticsLabel: 'Loading LIME');
              }
              final data = snapshot.data as Map<String, dynamic>;
              final factors = data['factors'] as List;
              final scale = factors.fold<double>(0, (max, factor) {
                final value = (factor[1] as num).abs().toDouble();
                return value > max ? value : max;
              });
              return SingleChildScrollView(
                child: spaced([
                  Text('Model class: ${data['class']}'),
                  Text(data['notice'] as String),
                  for (final factor in factors)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${factor[0]}: ${(factor[1] as num).toStringAsFixed(4)}'),
                        LinearProgressIndicator(
                          value:
                              scale == 0 ? 0 : (factor[1] as num).abs() / scale,
                          color: (factor[1] as num) >= 0
                              ? teal
                              : Colors.orange.shade800,
                        ),
                      ],
                    ),
                ]),
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'))
        ],
      ),
    );
  }

  Future<void> refresh() async {
    final me = await api.request('GET', '/me');
    final items = await api.request('GET', '/assessments');
    final syms = await api.request('GET', '/symptoms');
    final tips = await api.request('GET', '/guidance');
    final model = await api.request('GET', '/model');
    if (!mounted) return;
    setState(() {
      user = Map<String, dynamic>.from(me);
      assessments = items;
      catalog = syms;
      guidance = tips;
      modelInfo = Map<String, dynamic>.from(model);
    });
    name.text = user!['name'];
    age.text = user!['age']?.toString() ?? '';
    gender = user!['gender'];
    history.text = user!['medical_history'];
  }

  Future<void> authenticate() => run(() async {
        if (!form.currentState!.validate()) return;
        final response = await api.request(
          'POST',
          signup ? '/auth/register' : '/auth/login',
          {
            'email': email.text.trim(),
            'password': password.text,
            if (signup) 'name': name.text.trim(),
          },
        );
        api.token = response['token'];
        password.clear();
        confirmPassword.clear();
        await refresh();
      });
  void start() => setState(() {
        tab = 1;
        step = 0;
        report = null;
        selected.clear();
        text.clear();
        search.clear();
        selectedCategory = 'All';
        candidates = [];
        consent = false;
        days.text = '1';
        severity = 2;
        error = null;
        scrollToTop();
      });
  Widget heading(String eyebrow, String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              color: teal,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Color(0xFF586781),
            ),
          ),
        ],
      );
  Widget panel(Widget child, {Color? color}) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: CareDesign.line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x081D4480),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: child,
          ),
        ),
      );
  Widget notice(String message, {bool urgent = false}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: urgent ? const Color(0xFFFFE9E7) : const Color(0xFFECF2FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              urgent ? Icons.warning_amber_rounded : Icons.info_outline,
              color: urgent ? Colors.red.shade800 : teal,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(height: 1.5))),
          ],
        ),
      );
  Widget button(
    String label,
    VoidCallback onTap, {
    IconData icon = Icons.arrow_forward_rounded,
  }) =>
      FilledButton.icon(
        onPressed: busy ? null : onTap,
        icon: Icon(icon),
        label: Text(label),
      );
  Widget spaced(List<Widget> children) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 20),
            children[i],
          ],
        ],
      );
  void changeTab(int value) => setState(() {
        tab = value;
        error = null;
        report = null;
        scrollToTop();
      });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: canvas,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: teal,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.health_and_safety_outlined,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'SympCare',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          if (MediaQuery.sizeOf(context).width >= 500)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Chip(
                label: const Text('RESEARCH DEMO'),
                avatar: const Icon(Icons.science_outlined, size: 18),
                side: BorderSide.none,
                backgroundColor: const Color(0xFFE7EEFF),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(16),
              child: Tooltip(
                message: 'Research demo - not clinical diagnosis',
                child: Icon(Icons.science_outlined),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (busy)
              const LinearProgressIndicator(
                minHeight: 3,
                semanticsLabel: 'Loading',
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Semantics(
                  liveRegion: true,
                  child: notice(error!, urgent: true),
                ),
              ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (user != null && wide)
                    NavigationRail(
                      selectedIndex: tab,
                      onDestinationSelected: busy ? null : changeTab,
                      labelType: NavigationRailLabelType.all,
                      backgroundColor: Colors.white,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.grid_view_outlined),
                          label: Text('Home'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.add_circle_outline),
                          label: Text('Assess'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.history),
                          label: Text('History'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline),
                          label: Text('Profile'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.menu_book_outlined),
                          label: Text('Guidance'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: pageScroll,
                      padding: EdgeInsets.all(wide ? 32 : 20),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: user == null
                              ? authView(wide)
                              : (report != null
                                  ? resultView()
                                  : switch (tab) {
                                      0 => dashboard(),
                                      1 => assessmentView(),
                                      2 => historyView(),
                                      3 => profileView(),
                                      _ => guidanceView(),
                                    }),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: user != null && !wide
          ? NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: busy ? null : changeTab,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  label: 'Assess',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  label: 'Profile',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  label: 'Guidance',
                ),
              ],
            )
          : null,
    );
  }

  Widget authView(bool wide) {
    final intro = Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: CareDesign.brandGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.monitor_heart_outlined,
              size: 42, color: Colors.white),
          const SizedBox(height: 24),
          const Text('Understand your assessment',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  height: 1.15)),
          const SizedBox(height: 18),
          for (final item in const [
            (
              Icons.checklist_rounded,
              'Select symptoms or describe them in your own words.'
            ),
            (
              Icons.insights_outlined,
              'See which symptoms influenced the model output.'
            ),
            (
              Icons.picture_as_pdf_outlined,
              'Reopen saved assessments and export a PDF.'
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(item.$1, size: 21, color: const Color(0xFFBCD2FF)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(item.$2,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 15, height: 1.45))),
              ]),
            ),
          const Divider(color: Color(0x5583AAFF)),
          const Text(
              'Educational prototype for adults 18+. Model outputs are for demonstration. Seek urgent care in an emergency.',
              style: TextStyle(
                  color: Color(0xFFE7EEFF), fontSize: 13, height: 1.5)),
        ],
      ),
    );
    final login = panel(
      Form(
        key: form,
        child: spaced([
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CareMark(size: 44),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  'SympCare',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.8,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                signup ? 'Create your account' : 'Welcome back.',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                signup
                    ? 'Create a profile to save your assessments.'
                    : 'Sign in to start or review an assessment.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: CareDesign.muted, height: 1.5),
              ),
            ],
          ),
          if (signup)
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Enter your name' : null,
            ),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (v) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '')
                    ? null
                    : 'Enter a valid email',
          ),
          TextFormField(
            controller: password,
            obscureText: obscure,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              helperText: 'At least 10 characters',
              suffixIcon: IconButton(
                tooltip: obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) =>
                (v ?? '').length < 10 ? 'Use at least 10 characters' : null,
            onFieldSubmitted: (_) => authenticate(),
          ),
          if (signup)
            TextFormField(
              controller: confirmPassword,
              obscureText: obscure,
              autofillHints: const [AutofillHints.newPassword],
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (value) =>
                  value != password.text ? 'Passwords must match' : null,
            ),
          SizedBox(
            width: double.infinity,
            child: button(signup ? 'Create account' : 'Sign in', authenticate),
          ),
          TextButton(
            onPressed: busy
                ? null
                : () => setState(() {
                      signup = !signup;
                      error = null;
                    }),
            child: Text(
              signup
                  ? 'Already have an account? Sign in'
                  : 'New here? Create an account',
            ),
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Connection settings'),
            children: [
              TextField(
                controller: endpoint,
                decoration: const InputDecoration(
                  labelText: 'API base URL',
                  helperText: 'Android emulator: http://10.0.2.2:8000',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () {
                        final uri = Uri.tryParse(endpoint.text.trim());
                        if (uri == null ||
                            !['http', 'https'].contains(uri.scheme) ||
                            uri.host.isEmpty) {
                          setState(() => error = 'Enter a valid API URL');
                          return;
                        }
                        api.base = endpoint.text.trim().replaceAll(
                              RegExp(r'/$'),
                              '',
                            );
                        setState(() => error = null);
                      },
                child: const Text('Apply address'),
              ),
            ],
          ),
        ]),
      ),
    );
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: intro),
              const SizedBox(width: 40),
              Expanded(child: login),
            ],
          )
        : spaced([login, intro]);
  }

  Widget dashboard() => Overview(
        user: user!,
        assessments: assessments,
        modelInfo: modelInfo,
        onStart: () {
          if (!busy) start();
        },
        onHistory: () {
          if (!busy) changeTab(2);
        },
        onProfile: () {
          if (!busy) changeTab(3);
        },
        recentTiles: [
          for (final item in assessments.take(3)) historyTile(item)
        ],
      );
  Widget historyTile(dynamic item) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFECF2FF),
            child: Icon(Icons.description_outlined, color: teal),
          ),
          title: Text('Assessment · ${item['created_at']} UTC'),
          subtitle: Text(
            '${item['duration_days']} days · Severity ${item['severity']}/5',
          ),
          trailing: const Tooltip(
              message: "View report", child: Icon(Icons.chevron_right)),
          onTap: busy
              ? null
              : () => run(() async {
                    final value = await api.request(
                      'GET',
                      "/assessments/${item['id']}",
                    );
                    if (mounted) {
                      setState(() => report = Map<String, dynamic>.from(value));
                    }
                  }),
        ),
      );
  Widget historyView() => spaced([
        heading(
          'Your timeline',
          'Assessment history',
          'Revisit your inputs and explanations. All entries belong to your account.',
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => run(refresh),
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh history'),
        ),
        if (assessments.isEmpty)
          notice('No assessments yet. Start your first check-in from Home.'),
        for (final item in assessments) historyTile(item),
      ]);
  Widget assessmentView() {
    final visible = catalog.where(
      (s) =>
          s['label'].toString().toLowerCase().contains(
                search.text.toLowerCase(),
              ) &&
          (selectedCategory == 'All' ||
              (s['category'] ?? 'General') == selectedCategory),
    );
    final categoryNames = catalog
        .map((s) => (s['category'] ?? 'General').toString())
        .toSet()
        .toList()
      ..sort();
    final categories = ['All', ...categoryNames];
    return spaced([
      heading(
        'Assessment',
        step == 0 ? 'Select symptoms' : 'Review your assessment',
        'Step ${step + 1} of 2 · ${step == 0 ? 'Choose and confirm' : 'Add context and review'}',
      ),
      AssessmentSteps(current: step),
      notice(
        'Chest pain or difficulty breathing? Seek urgent care now. Do not wait for this demo to assess you.',
        urgent: true,
      ),
      if (step == 0) ...[
        panel(
          spaced([
            const Text(
              'In your own words',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: text,
              maxLines: 3,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Describe your symptoms',
                hintText: 'For example: I have a cough and fever',
              ),
            ),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => run(() async {
                        final result = await api.request('POST', '/nlp/parse', {
                          'text': text.text,
                        });
                        if (mounted) {
                          setState(
                            () => candidates = List<String>.from(
                              result['symptoms'],
                            ),
                          );
                        }
                      }),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Find symptom matches'),
            ),
            const Text(
              'Review the suggested matches and add only the symptoms you experience.',
            ),
            if (candidates.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final id in candidates)
                    InputChip(
                      label: Text(
                        'Add ${catalog.firstWhere((s) => s['id'] == id)['label']}',
                      ),
                      onPressed: () => setState(() => selected.add(id)),
                      avatar: const Icon(Icons.add, size: 18),
                    ),
                ],
              ),
            if (candidates.isEmpty && text.text.isNotEmpty)
              const Text(
                'No confirmed matches yet. You can select symptoms manually.',
              ),
          ]),
        ),
        panel(
          spaced([
            const Text(
              'Choose what you feel',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Search symptoms',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories)
                  ChoiceChip(
                    label: Text(category),
                    selected: selectedCategory == category,
                    onSelected: busy
                        ? null
                        : (_) => setState(() => selectedCategory = category),
                  ),
              ],
            ),
            if (visible.isEmpty)
              const Text(
                'No matching symptoms. Try another search or category.',
              ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final s in visible)
                  FilterChip(
                    selectedColor: CareDesign.teal,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: selected.contains(s['id'])
                          ? Colors.white
                          : CareDesign.ink,
                      fontWeight: selected.contains(s['id'])
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(s['label']),
                    ),
                    selected: selected.contains(s['id']),
                    onSelected: busy
                        ? null
                        : (v) => setState(() {
                              if (v) {
                                selected.add(s['id']);
                              } else {
                                selected.remove(s['id']);
                              }
                            }),
                  ),
              ],
            ),
            Text(
              '${selected.length} symptoms selected',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ]),
        ),
        button('Continue', () {
          if (selected.isEmpty) {
            setState(() => error = 'Select at least one symptom to continue.');
          } else {
            setState(() {
              step = 1;
              error = null;
              scrollToTop();
            });
          }
        }),
      ] else ...[
        panel(
          spaced([
            const Text(
              'A little more context',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            TextField(
              controller: days,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duration in days (0–365)',
              ),
            ),
            Text(
              'How intense does it feel? ${severity.round()}/5',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SeverityPicker(
              value: severity.round(),
              onChanged: busy
                  ? null
                  : (value) => setState(() => severity = value.toDouble()),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in selected)
                  Chip(
                    label: Text(
                      catalog.firstWhere((s) => s['id'] == id)['label'],
                    ),
                  ),
              ],
            ),
            notice(
              'Demographics and health history are recorded from Profile. This demo model uses symptoms only; duration and severity also inform demonstration rules.',
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              onChanged:
                  busy ? null : (v) => setState(() => consent = v ?? false),
              title: const Text(
                'I am 18+ and understand this is an educational demo. I agree to save this assessment in the local database.',
              ),
            ),
          ]),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () {
                      setState(() => step = 0);
                      scrollToTop();
                    },
              child: const Text('Back to symptoms'),
            ),
            button(
              'Create assessment',
              () => run(() async {
                final duration = int.tryParse(days.text);
                if (duration == null || duration < 0 || duration > 365) {
                  throw ApiError('Enter a duration between 0 and 365 days.');
                }
                if (!consent) {
                  throw ApiError(
                    'Please read and accept the consent statement.',
                  );
                }
                final result = await api.request('POST', '/assessments', {
                  'symptoms': selected.toList(),
                  'text': text.text,
                  'duration_days': duration,
                  'severity': severity.round(),
                  'consent': consent,
                });
                if (!mounted) return;
                setState(() => report = Map<String, dynamic>.from(result));
                scrollToTop();
                await refresh();
              }),
            ),
          ],
        ),
      ],
    ]);
  }

  Widget resultView() {
    final r = report!, urgent = r['triage'] == 'urgent';
    return spaced([
      heading(
        'Your assessment',
        'Assessment report',
        'Saved report · ${r['model_version']}',
      ),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          button(
            'Preview PDF',
            () => run(() async {
              final bytes = await api.report(r['id']);
              if (!mounted) return;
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
            }),
            icon: Icons.preview_outlined,
          ),
          button(
            'Export PDF',
            () => run(() async {
              final bytes = await api.report(r['id']);
              await Printing.layoutPdf(
                onLayout: (_) => bytes,
                name: 'SympCare assessment',
              );
            }),
            icon: Icons.picture_as_pdf_outlined,
          ),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            'SympCare educational assessment ${r['id']}\n${r['notice']}\n${r['message']}',
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Report summary copied')),
                    );
                  },
            icon: const Icon(Icons.copy),
            label: const Text('Copy summary'),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => setState(() => report = null),
            child: const Text('Back'),
          ),
        ],
      ),
      if (r['duration_days'] != null || r['severity'] != null)
        panel(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Assessment details',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (r['duration_days'] != null)
                Chip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Duration: ${r['duration_days']} days')),
              if (r['severity'] != null)
                Chip(
                    avatar: const Icon(Icons.speed_outlined, size: 16),
                    label: Text('Severity: ${r['severity']}/5')),
            ]),
          ]),
        ),
      notice(r['message'], urgent: urgent),
      notice(r['notice']),
      if (r['triage'] != null)
        notice('Rule-based indicator: . '
            'High: urgent symptom rule. Medium: severity at least 4/5 or duration at least 7 days. '
            'Low: neither threshold reached. These categories are not clinically validated.'),
      if (!urgent && (r['predictions'] as List).isNotEmpty)
        panel(
          spaced([
            const Text(
              'Model scores',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              r['mode'] == 'provisional_dataset'
                  ? 'Provisional - Pending Supervisor Approval. Uncalibrated scores; not clinical risk.'
                  : 'Synthetic classifier scores - NOT disease probabilities',
            ),
            for (final p in r['predictions'])
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p['label'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        '${((p['demo_score'] as num) * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: (p['demo_score'] as num).toDouble(),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
          ]),
        ),
      if (!urgent && (r['explanations'] as List).isNotEmpty)
        panel(
          spaced([
            const Text(
              'Why this pattern?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Text(
              'Tree SHAP explains the leading model class. Positive values support that output; negative values lower it. Absent symptoms can contribute too. Association does not establish causation.',
            ),
            for (final e in r['explanations'])
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${e['symptom']} · ${e['present'] ? 'present' : 'absent'}',
                        ),
                      ),
                      Text(
                        '${(e['contribution'] as num) >= 0 ? '+' : ''}${e['contribution']}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: ((e['contribution'] as num).abs().toDouble() * 2)
                        .clamp(0.0, 1.0),
                    color: (e['contribution'] as num) >= 0
                        ? teal
                        : Colors.orange.shade800,
                    backgroundColor: canvas,
                    minHeight: 5,
                  ),
                ],
              ),
          ]),
        ),
      if (!urgent &&
          r['mode'] == 'provisional_dataset' &&
          (r['predictions'] as List).isNotEmpty)
        panel(spaced([
          const Text('LIME explanation',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text('A local approximation of the model output.'),
          OutlinedButton(
              onPressed: () => showLime(r['id'] as String),
              child: const Text('View LIME factors')),
        ])),
      if (r['context_notice'] != null) notice(r['context_notice']),
      for (final item in r['dataset_knowledge'] ?? [])
        panel(
          spaced([
            Text(
              item['disease'],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(item['description']),
            const Text(
              'Unreviewed dataset precaution notes',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            for (final note in item['precautions']) Text('• $note'),
            Text(item['review_status']),
            SelectableText('Dataset source: ${item['source_url']}'),
            const Text(
              'Do not follow dataset notes as a treatment plan. A clinician must review this content.',
            ),
          ]),
        ),
      for (final g in r['guidance'] ?? []) guidanceCard(g),
      TextButton.icon(
        onPressed: busy
            ? null
            : () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete this assessment?'),
                    content: const Text(
                      'The saved report and symptom links will be removed.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await run(() async {
                    await api.request('DELETE', "/assessments/${r['id']}");
                    await refresh();
                    if (mounted) setState(() => report = null);
                  });
                }
              },
        icon: const Icon(Icons.delete_outline),
        label: const Text('Delete assessment'),
      ),
    ]);
  }

  Widget guidanceView() => spaced([
        heading('Guidance', 'Diet and precautions',
            'Browse general information and review the source for each topic.'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final label in const ['All', 'Diet & hydration', 'Precautions'])
            ChoiceChip(
              label: Text(label),
              selected: guidanceFilter == label,
              onSelected: (_) => setState(() => guidanceFilter = label),
            ),
        ]),
        if (guidance.isEmpty)
          panel(const Text(
              'Guidance is currently unavailable. Refresh to try again.')),
        for (final entry in guidance)
          guidanceCard(entry, section: guidanceFilter),
        OutlinedButton.icon(
          onPressed: busy ? null : () => run(refresh),
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh guidance'),
        ),
      ]);

  Widget guidanceCard(dynamic g, {String section = 'All'}) => panel(spaced([
        Row(children: [
          const CircleAvatar(
            backgroundColor: CareDesign.mint,
            child: Icon(Icons.menu_book_outlined, color: CareDesign.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(g['title'],
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800))),
        ]),
        if (section != 'Precautions')
          guidanceSection(
              'Diet & hydration', Icons.restaurant_outlined, g['diet']),
        if (section != 'Diet & hydration')
          guidanceSection('Precautions', Icons.health_and_safety_outlined,
              g['precautions']),
        if (g['review_status'] != null)
          Text(g['review_status'],
              style: const TextStyle(color: CareDesign.muted)),
        if (g['source_url'] != null)
          SelectableText('Source: ${g['source_url']}',
              style: const TextStyle(color: CareDesign.navy, height: 1.5)),
      ]));

  Widget guidanceSection(String title, IconData icon, List<dynamic> entries) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6FD),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 20, color: CareDesign.navy),
            const SizedBox(width: 8),
            Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child:
                  Text(entry.toString(), style: const TextStyle(height: 1.5)),
            ),
        ]),
      );

  Widget profileView() => spaced([
        heading(
          'Your context',
          'Profile & privacy',
          'Your local account. Your health context.',
        ),
        panel(
          spaced([
            Row(children: [
              const CircleAvatar(
                backgroundColor: CareDesign.mint,
                child: Icon(Icons.person_outline, color: CareDesign.navy),
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(user!['name'],
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(user!['email'],
                        style: const TextStyle(color: CareDesign.muted)),
                  ])),
            ]),
            const Divider(),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            TextField(
              controller: age,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Age (18–120, optional)',
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: gender,
              decoration: const InputDecoration(labelText: 'Gender (optional)'),
              items: [
                'Prefer not to say',
                'Female',
                'Male',
                'Other',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => gender = v ?? gender,
            ),
            TextField(
              controller: history,
              maxLines: 3,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Medical history (optional)',
              ),
            ),
            button(
              'Save profile',
              () => run(() async {
                final a = age.text.isEmpty ? null : int.tryParse(age.text);
                if (name.text.trim().isEmpty ||
                    (age.text.isNotEmpty && (a == null || a < 18 || a > 120))) {
                  throw ApiError('Enter a name and valid adult age.');
                }
                await api.request('PUT', '/me', {
                  'name': name.text.trim(),
                  'age': a,
                  'gender': gender,
                  'medical_history': history.text,
                });
                await refresh();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profile saved')));
                }
              }),
              icon: Icons.check,
            ),
          ]),
        ),
        notice(
          modelInfo['storage'] == 'firebase'
              ? 'Firebase mode: your profile and assessments are stored in the configured project. Sessions remain in app memory. Signing out revokes this account\'s Firebase sessions. Use fictional information for prototype demonstrations.'
              : 'Local SQLite mode: data is stored in an unencrypted file on this computer. Use fictional demonstration information. Sessions stay in app memory and expire after 8 hours.',
        ),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () => run(() async {
                    await api.request('POST', '/auth/logout');
                    api.token = null;
                    if (mounted) {
                      setState(() {
                        user = null;
                        report = null;
                        assessments = [];
                        selected.clear();
                        text.clear();
                        history.clear();
                        age.clear();
                        name.clear();
                        tab = 0;
                      });
                    }
                  }),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => changeTab(4),
          icon: const Icon(Icons.menu_book_outlined),
          label: const Text('Browse guidance'),
        ),
      ]);
}
