import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'api.dart';
import 'capture.dart';
import 'design.dart';
import 'auth_ui.dart';
import 'firebase_session.dart';
import 'workspace_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = FirebaseSession();
  await auth.initialize();
  runApp(SkinSightApp(api: HttpAssessmentApi(auth: auth)));
}

class SkinSightApp extends StatelessWidget {
  final AssessmentApi api;
  final bool skipIntro;
  const SkinSightApp({super.key, required this.api, this.skipIntro = false});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SkinSight AI',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'DMSans',
      colorScheme: ColorScheme.fromSeed(
        seedColor: teal,
        surface: canvas,
        primary: teal,
      ),
      scaffoldBackgroundColor: canvas,
      textTheme: const TextTheme(
        bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: ink),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 22,
          color: ink,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'DMSans',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: line),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        contentPadding: const EdgeInsets.all(17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: line),
        ),
      ),
    ),
    home: skipIntro
        ? Shell(api: api)
        : LaunchFlow(
            api: api,
            homeBuilder: (account, exit) =>
                Shell(api: api, account: account, onExit: exit),
          ),
  );
}

class Shell extends StatefulWidget {
  final AssessmentApi api;
  final AccountSession? account;
  final VoidCallback? onExit;
  const Shell({super.key, required this.api, this.account, this.onExit});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  List<Assessment> history = [];
  bool retain = false;
  static const items = [
    ('Overview', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
    (
      'Scan',
      Icons.center_focus_strong_outlined,
      Icons.center_focus_strong_rounded,
    ),
    ('Library', Icons.auto_stories_outlined, Icons.auto_stories_rounded),
    ('History', Icons.history_rounded, Icons.history_rounded),
  ];
  void go(int i) {
    if (i != tab) setState(() => tab = i);
  }

  void save(Assessment value) {
    if (retain) setState(() => history.insert(0, value));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final child = IndexedStack(
      index: tab,
      children: [
        Overview(
          onScan: () => go(1),
          onInfo: () => go(2),
          onHistory: () => go(3),
          records: history,
          retain: retain,
          accountName: widget.account?.name,
        ),
        Scanner(
          api: widget.api,
          onResult: save,
          retain: retain,
          account: widget.account,
        ),
        const ConditionLibrary(),
        HistoryScreen(
          records: history,
          retain: retain,
          onRetain: (v) => setState(() {
            retain = v;
            if (!v) history.clear();
          }),
          onClear: () => setState(() => history.clear()),
          onDelete: (a) => setState(() => history.remove(a)),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 20,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Brand(),
        ),
        actions: [
          if (widget.onExit != null)
            IconButton(
              tooltip: widget.account == null ? 'Sign in' : 'Account',
              icon: Icon(
                widget.account == null
                    ? Icons.person_outline
                    : Icons.account_circle_outlined,
                color: ink,
              ),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                backgroundColor: paper,
                builder: (ctx) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SkinLogo(),
                        const SizedBox(height: 14),
                        Text(
                          widget.account?.name ?? 'Guest researcher',
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 27,
                            color: ink,
                          ),
                        ),
                        Text(
                          widget.account?.email ??
                              'Guest mode: quality checks only',
                          style: const TextStyle(color: muted),
                        ),
                        const SizedBox(height: 15),
                        FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            widget.onExit!();
                          },
                          child: Text(
                            widget.account == null
                                ? 'Log in or sign up'
                                : 'Sign out',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: ink,
                backgroundColor: paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                  side: const BorderSide(color: line),
                ),
              ),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => StatusDialog(api: widget.api),
              ),
              icon: const Icon(Icons.circle_outlined, size: 16),
              label: const Text('System'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (wide)
              Container(
                width: 210,
                padding: const EdgeInsets.fromLTRB(14, 20, 14, 20),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: line)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 12, bottom: 12),
                      child: Text('WORKSPACE', style: eyebrow),
                    ),
                    for (int i = 0; i < items.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: NavChoice(
                          label: items[i].$1,
                          icon: items[i].$2,
                          selected: tab == i,
                          onTap: () => go(i),
                        ),
                      ),
                    const Spacer(),
                    const Surface(
                      color: mist,
                      border: false,
                      padding: EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.shield_outlined, color: teal),
                          SizedBox(height: 8),
                          Text('Research mode', style: strong),
                          Text(
                            'Not a clinical diagnosis.',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : Material(
              color: paper,
              child: SafeArea(
                top: false,
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: line)),
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 7, 12, 6),
                  child: Row(
                    children: [
                      for (int i = 0; i < items.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: i == tab,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => go(i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                  horizontal: 2,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          MediaQuery.disableAnimationsOf(
                                            context,
                                          )
                                          ? Duration.zero
                                          : const Duration(milliseconds: 220),
                                      curve: Curves.easeOutCubic,
                                      width: 52,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: i == tab
                                            ? mist
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(
                                        i == tab ? items[i].$3 : items[i].$2,
                                        color: i == tab ? teal : muted,
                                        size: 23,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      items[i].$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: i == tab ? teal : muted,
                                        fontSize: 11,
                                        fontWeight: i == tab
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class NavChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const NavChoice({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: selected ? mist : Colors.transparent,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: selected ? teal : muted),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: selected ? teal : ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SkinLogo(size: 38),
      const SizedBox(width: 9),
      const Text(
        'skinsight',
        style: TextStyle(
          color: ink,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.2,
        ),
      ),
      const Text(
        '.',
        style: TextStyle(
          color: teal,
          fontSize: 29,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(width: 3),
      const Text(
        'AI',
        style: TextStyle(
          color: muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class Frame extends StatelessWidget {
  final List<Widget> children;
  const Frame({super.key, required this.children});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1030),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

class Overview extends StatelessWidget {
  final VoidCallback onScan, onInfo, onHistory;
  final List<Assessment> records;
  final bool retain;
  final String? accountName;
  const Overview({
    super.key,
    required this.onScan,
    required this.onInfo,
    required this.onHistory,
    required this.records,
    required this.retain,
    this.accountName,
  });

  @override
  Widget build(BuildContext context) {
    final firstName = accountName?.trim().split(RegExp(r'\s+')).first;
    final latest = records.isEmpty ? null : records.first;
    final check = HeroScan(onScan: onScan);
    final recent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Recent activity', style: sectionHeading),
            ),
            TextButton(onPressed: onHistory, child: const Text('View history')),
          ],
        ),
        const SizedBox(height: 6),
        Surface(
          radius: 18,
          padding: const EdgeInsets.all(16),
          child: latest == null
              ? Row(
                  children: [
                    const ProductIcon(
                      icon: Icons.history_rounded,
                      background: mist,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('No reports yet', style: strong),
                          const SizedBox(height: 3),
                          Text(
                            retain
                                ? 'New report summaries will appear here.'
                                : 'Session history is off.',
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Open session history',
                      onPressed: onHistory,
                      icon: const Icon(
                        Icons.chevron_right_rounded,
                        color: muted,
                      ),
                    ),
                  ],
                )
              : InkWell(
                  onTap: onHistory,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      const ProductIcon(icon: Icons.description_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(latest.title, style: strong),
                            const SizedBox(height: 3),
                            Text(
                              '${records.length} session report${records.length == 1 ? '' : 's'}',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: muted),
                    ],
                  ),
                ),
        ),
      ],
    );
    final exploration = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Explore', style: sectionHeading),
        const SizedBox(height: 9),
        Surface(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
          radius: 18,
          child: Column(
            children: [
              ProductRow(
                icon: Icons.auto_stories_outlined,
                title: 'Condition library',
                subtitle: 'Browse 21 academic categories',
                onTap: onInfo,
              ),
              const Divider(height: 1, color: line),
              ProductRow(
                icon: Icons.description_outlined,
                title: 'Preview sample report',
                subtitle: 'See an example without uploading a photo',
                onTap: () => showExampleReport(context),
              ),
              const Divider(height: 1, color: line),
              ProductRow(
                icon: Icons.account_tree_outlined,
                title: 'How assessment works',
                subtitle: 'Quality, relevance and model comparison',
                onTap: () => showPipelineGuide(context),
              ),
            ],
          ),
        ),
      ],
    );
    return Frame(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                firstName == null || firstName.isEmpty
                    ? 'Your workspace'
                    : 'Hi, $firstName',
                style: const TextStyle(
                  color: ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.2,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Pill(
              'Research',
              color: mist,
              fg: teal,
              icon: Icons.school_outlined,
            ),
          ],
        ),
        const SizedBox(height: 5),
        const Text(
          'Skin image checks and research reports.',
          style: TextStyle(color: muted, fontSize: 14),
        ),
        const SizedBox(height: 19),
        LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth < 680) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  check,
                  const SizedBox(height: 17),
                  recent,
                  const SizedBox(height: 18),
                  exploration,
                  const SizedBox(height: 17),
                  const Notice(),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 11,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      check,
                      const SizedBox(height: 18),
                      const Notice(),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 9,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [recent, const SizedBox(height: 19), exploration],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

void showExampleReport(BuildContext context) {
  final sample = Assessment(
    id: 'synthetic-example',
    status: 'research_gate_rejected',
    message: 'Actual synthetic checkerboard smoke test. The pretrained relevance gate rejected the image and disease classification was skipped.',
    date: DateTime.utc(2027, 1, 1),
    qualityDecision: 'pass',
    skinPresence: 'unverified',
    width: 320,
    height: 320,
    brightness: 130,
    contrast: 28.31,
    sharpness: 1573.97,
    warnings: const [],
    pipelineStages: const [
      {
        'name': 'Image quality',
        'state': 'passed',
        'detail': 'Photographic thresholds passed.',
      },
      {
        'name': 'Skin relevance',
        'state': 'stopped',
        'detail':
            'Experimental CLIP gate did not establish skin-image relevance.',
      },
      {
        'name': 'Disease classifiers',
        'state': 'skipped',
        'detail': 'Classification not run.',
      },
    ],
  );
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (ctx) => SafeArea(
      child: FractionallySizedBox(
        heightFactor: .88,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Pill('SYNTHETIC DEMO', color: lavender),
              const SizedBox(height: 10),
              ReportCard(report: sample),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close preview'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class HeroScan extends StatelessWidget {
  final VoidCallback onScan;
  const HeroScan({super.key, required this.onScan});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: teal,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: teal.withValues(alpha: .16),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.center_focus_strong_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'New assessment',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Check a skin photo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.75,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Capture an image and check its quality before research analysis.',
                      style: TextStyle(
                        color: Color(0xffedf1ff),
                        fontSize: 13,
                        height: 1.42,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const SizedBox(
                width: 105,
                height: 122,
                child: AssessmentIllustration(),
              ),
            ],
          ),
          const SizedBox(height: 19),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: paper,
              foregroundColor: teal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            onPressed: onScan,
            child: const Row(
              children: [
                Icon(Icons.camera_alt_outlined, size: 20),
                SizedBox(width: 10),
                Text('Start scan'),
                Spacer(),
                Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.lock_outline, size: 15, color: Colors.white70),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Photos are not saved',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => showCaptureGuide(context),
                child: const Text(
                  'Photo guide',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class Notice extends StatelessWidget {
  const Notice({super.key});
  @override
  Widget build(BuildContext context) => const Surface(
    color: lavender,
    border: false,
    padding: EdgeInsets.all(15),
    radius: 18,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: muted),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            disclaimer,
            style: TextStyle(fontSize: 12, color: muted, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class Scanner extends StatefulWidget {
  final AssessmentApi api;
  final ValueChanged<Assessment> onResult;
  final bool retain;
  final AccountSession? account;
  const Scanner({
    super.key,
    required this.api,
    required this.onResult,
    required this.retain,
    this.account,
  });
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  Uint8List? bytes;
  Assessment? result;
  String? error;
  bool busy = false, picking = false, experimentalConsent = false;
  int generation = 0;
  final reportKey = GlobalKey();
  Future<void> select(bool live) async {
    if (picking || busy) return;
    setState(() => picking = true);
    try {
      Uint8List? picked;
      if (live) {
        picked = await Navigator.push<Uint8List>(
          context,
          MaterialPageRoute(builder: (_) => const LiveCapture()),
        );
      } else {
        final f = await ImagePicker().pickImage(source: ImageSource.gallery);
        if (f != null) {
          if (await f.length() > maxImageBytes) {
            throw const ApiException('Choose a photo under 8 MB.');
          }
          picked = await f.readAsBytes();
        }
      }
      if (!mounted || picked == null) return;
      if (picked.length > maxImageBytes || picked.isEmpty) {
        throw const ApiException('Choose a valid photo under 8 MB.');
      }
      generation++;
      setState(() {
        bytes = picked;
        result = null;
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is ApiException ? e.message : 'Could not open the camera or gallery. Check permissions and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> analyze() async {
    final image = bytes;
    if (image == null || busy) return;
    final ticket = ++generation;
    final keep = widget.retain;
    setState(() {
      busy = true;
      error = null;
      result = null;
    });
    try {
      final api = widget.api;
      final value =
          experimentalConsent &&
              widget.account != null &&
              api is HttpAssessmentApi
          ? await api.analyzeResearch(image)
          : await api.analyze(image);
      if (!mounted || ticket != generation) return;
      setState(() => result = value);
      if (keep && widget.retain) widget.onResult(value);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = reportKey.currentContext;
        if (!mounted || ticket != generation || target == null) return;
        Scrollable.ensureVisible(
          target,
          alignment: .04,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      });
    } catch (e) {
      if (mounted && ticket == generation) {
        setState(
          () => error = e is ApiException ? e.message : 'Could not reach the local research server. Check the connection and try again.',
        );
      }
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }

  void clear() {
    generation++;
    setState(() {
      bytes = null;
      result = null;
      error = null;
      busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => Frame(
    children: [
      const EditorialTitle(
        label: 'New assessment',
        title: 'Scan your image',
        description: 'Academic or consented research photos only.',
      ),
      const SizedBox(height: 12),
      StepStrip(
        selected: result != null
            ? 2
            : bytes != null
            ? 1
            : 0,
      ),
      const SizedBox(height: 12),
      Surface(
        color: ink,
        radius: 22,
        border: false,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 3, 4, 10),
              child: Row(
                children: [
                  const Icon(Icons.camera_alt_outlined, size: 18, color: lime),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Photo input',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    bytes == null ? 'Ready to capture' : 'Image selected',
                    style: const TextStyle(color: lime, fontSize: 11),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 270),
              child: ClipRRect(
                key: ValueKey(bytes != null),
                borderRadius: BorderRadius.circular(15),
                child: SizedBox(
                  height: 155,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (bytes == null) ...[
                        const CaptureGrid(),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const LensMark(color: lime, size: 36),
                              const SizedBox(height: 8),
                              const Text(
                                'No image selected',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'JPEG, PNG, WebP · 8 MB max',
                                style: TextStyle(
                                  color: Color(0xffd2dced),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 7,
                          right: 7,
                          child: IconButton(
                            tooltip: 'Capture guide',
                            onPressed: () => showCaptureGuide(context),
                            icon: const Icon(
                              Icons.info_outline_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xff37476c),
                            ),
                          ),
                        ),
                      ] else ...[
                        Container(
                          color: ink,
                          child: Image.memory(
                            bytes!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Center(
                              child: Text(
                                'Image preview unavailable',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 7,
                          right: 7,
                          child: IconButton.filled(
                            onPressed: clear,
                            tooltip: 'Remove image',
                            icon: const Icon(Icons.close_rounded),
                            style: IconButton.styleFrom(
                              backgroundColor: paper,
                              foregroundColor: ink,
                            ),
                          ),
                        ),
                        if (busy)
                          const Positioned.fill(
                            child: ColoredBox(
                              color: Color(0xaa18233b),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(color: lime),
                                    SizedBox(height: 10),
                                    Text(
                                      'Checking image…',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: CaptureAction(
                    icon: Icons.camera_alt_outlined,
                    title: 'Live camera',
                    subtitle: 'Take a photo',
                    color: teal,
                    onTap: busy || picking ? null : () => select(true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CaptureAction(
                    icon: Icons.photo_library_outlined,
                    title: 'Upload photo',
                    subtitle: 'From your device',
                    color: cameraDark,
                    onTap: busy || picking ? null : () => select(false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Surface(
        padding: const EdgeInsets.fromLTRB(13, 8, 13, 12),
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ProductIcon(icon: Icons.science_outlined),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Experimental models', style: strong),
                ),
                Switch(
                  value: experimentalConsent,
                  onChanged: widget.account == null || busy
                      ? null
                      : (v) => setState(() => experimentalConsent = v),
                ),
              ],
            ),
            Text(
              widget.account == null
                  ? 'Sign in for research comparison. Guests can check image quality.'
                  : 'Only enable for academic dataset images or consented research images. Do not use model results to assess your health.',
              style: const TextStyle(color: muted, fontSize: 12, height: 1.4),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: bytes != null && !busy && !picking ? analyze : null,
        icon: const Icon(Icons.analytics_outlined),
        label: Text(busy ? 'Checking image…' : 'Analyze image'),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lock_outline, size: 14, color: muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              widget.retain
                  ? 'Report summary kept for this session. No photo is stored.'
                  : 'Session history is off. No photo is stored.',
              style: const TextStyle(fontSize: 11, color: muted),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (error != null) ...[
        Surface(
          color: const Color(0xfffce8e6),
          border: false,
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: Color(0xff8d2922)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  error!,
                  style: const TextStyle(color: Color(0xff8d2922)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (result != null) ...[
        ReportCard(key: reportKey, report: result!),
        const SizedBox(height: 12),
      ],
      TextButton.icon(
        onPressed: () => showCaptureGuide(context),
        icon: const Icon(Icons.lightbulb_outline),
        label: const Text('How to capture a clear photo'),
      ),
      const Notice(),
    ],
  );
}

class ReportCard extends StatelessWidget {
  final Assessment report;
  const ReportCard({super.key, required this.report});
  @override
  Widget build(BuildContext context) {
    final pass = report.qualityDecision == 'pass';
    final resultColor = report.status == 'research_unvalidated'
        ? lavender
        : report.status == 'research_result'
        ? successTint
        : sand;
    return Surface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              const Pill('RESEARCH REPORT', color: lavender),
              Pill(
                'QUALITY ${report.qualityDecision.toUpperCase()}',
                color: pass ? successTint : sand,
                fg: pass ? success : warning,
                icon: pass ? Icons.check_circle_outline : Icons.info_outline,
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: resultColor,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  report.prediction == null
                      ? Icons.shield_outlined
                      : Icons.science_outlined,
                  color: ink,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  report.title,
                  style: const TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(report.message),
                if (report.prediction != null) ...[
                  const SizedBox(height: 14),
                  Text(report.prediction!, style: strong),
                  Text(
                    'Calibrated research score: ${(report.confidence! * 100).toStringAsFixed(1)}%',
                  ),
                  Text('Model: ${report.modelVersion}'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (report.pipelineStages.isNotEmpty) ...[
            const Text('Assessment steps', style: strong),
            const SizedBox(height: 9),
            for (final (index, stage) in report.pipelineStages.indexed)
              PipelineStageRow(
                index: index,
                title: stage['name'] as String,
                state: stage['state'] as String,
                detail: stage['detail'] as String,
                last: index == report.pipelineStages.length - 1,
              ),
          ],
          if (report.modelObservations.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Pill('UNVALIDATED RESEARCH SCORES', color: sand),
            const SizedBox(height: 10),
            const Text(
              'Experimental dataset-label outputs only, not a diagnosis or probabilities of disease.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 10),
            for (final m in report.modelObservations)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Surface(
                  color: lavender,
                  border: false,
                  padding: const EdgeInsets.all(13),
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m['model'] as String, style: eyebrow),
                      Text(m['label'] as String, style: strong),
                      MetricLine(
                        label: 'Raw model score (not confidence)',
                        value: (m['raw_score'] as num).toDouble(),
                        max: 1,
                        accent: teal,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          Text('Image quality details', style: strong),
          const SizedBox(height: 7),
          Text(
            '${report.width} × ${report.height} pixels',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 10),
          MetricLine(
            label: 'Brightness',
            value: report.brightness,
            max: 255,
            accent: teal,
          ),
          MetricLine(
            label: 'Contrast',
            value: report.contrast,
            max: 128,
            accent: const Color(0xff6e85cc),
          ),
          Surface(
            color: canvas,
            padding: const EdgeInsets.all(13),
            radius: 14,
            child: Row(
              children: [
                const Icon(Icons.blur_on_outlined, color: muted),
                const SizedBox(width: 8),
                const Expanded(child: Text('Sharpness index')),
                Text(report.sharpness.toStringAsFixed(1), style: strong),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('How to interpret these values', style: strong),
              children: [
                Text(
                  'Quality metrics are preliminary photographic measurements, not evidence of a disease. ${report.skinPresence == 'experimental_gate_passed'
                      ? 'An experimental relevance check passed; skin presence is not clinically verified.'
                      : report.skinPresence == 'unverified'
                      ? 'Skin presence is not verified.'
                      : 'Research domain checks completed.'}',
                  style: const TextStyle(color: muted),
                ),
              ],
            ),
          ),
          for (final warning in report.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('• $warning'),
            ),
          const SizedBox(height: 10),
          const Notice(),
        ],
      ),
    );
  }
}

class MetricLine extends StatelessWidget {
  final String label;
  final double value, max;
  final Color accent;
  const MetricLine({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.accent,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: strong)),
            Text(
              value.toStringAsFixed(1),
              style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (value / max).clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 500),
          builder: (_, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: v,
              minHeight: 8,
              color: accent,
              backgroundColor: line,
            ),
          ),
        ),
      ],
    ),
  );
}

class ConditionLibrary extends StatefulWidget {
  const ConditionLibrary({super.key});
  @override
  State<ConditionLibrary> createState() => _LibraryState();
}

class _LibraryState extends State<ConditionLibrary> {
  String query = '';
  int filter = 0;
  final Set<String> saved = {};
  static const options = ['All', 'A–E', 'I–P', 'R–W', 'Saved'];
  bool matches(String c) {
    if (!c.toLowerCase().contains(query.toLowerCase())) return false;
    final first = c[0].codeUnitAt(0);
    return switch (filter) {
      1 => first <= 69,
      2 => first >= 73 && first <= 80,
      3 => first >= 82,
      4 => saved.contains(c),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filtered = supportedClasses.where(matches).toList();
    return Frame(
      children: [
        const EditorialTitle(
          label: 'Browse',
          title: 'Condition library',
          description: 'Explore the dataset taxonomy. These are research labels, not self-diagnostic guides.',
        ),
        const SizedBox(height: 18),
        Surface(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const ProductIcon(icon: Icons.auto_stories_outlined),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('21 supported labels', style: strong),
                    Text(
                      'PacificRM v6 · Research collection',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          onChanged: (s) => setState(() => query = s),
          decoration: const InputDecoration(
            hintText: 'Search categories',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(options[i]),
                    selected: filter == i,
                    selectedColor: mist,
                    checkmarkColor: teal,
                    labelStyle: TextStyle(
                      color: filter == i ? teal : ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => filter = i);
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('${filtered.length} categories', style: eyebrow),
        const SizedBox(height: 10),
        for (final c in filtered)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Material(
              color: paper,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  showInfoSheet(
                    context,
                    title: c,
                    label: 'PacificRM research label',
                    detail: 'This is one of the 21 supervised categories in the academic model taxonomy. Its presence in the library does not mean the app can reliably diagnose it. Only a qualified clinician can assess a skin condition.',
                    icon: Icons.auto_stories_outlined,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: canvas,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            '${supportedClasses.indexOf(c) + 1}'.padLeft(
                              2,
                              '0',
                            ),
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              color: ink,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(c, style: strong)),
                      IconButton(
                        onPressed: () => setState(
                          () => saved.contains(c)
                              ? saved.remove(c)
                              : saved.add(c),
                        ),
                        tooltip: saved.contains(c)
                            ? 'Remove bookmark'
                            : 'Bookmark label',
                        icon: Icon(
                          saved.contains(c)
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: teal,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (filtered.isEmpty)
          const Surface(
            child: Text(
              'No matching categories. Try another search or filter.',
            ),
          ),
        const Notice(),
      ],
    );
  }
}

class HistoryScreen extends StatelessWidget {
  final List<Assessment> records;
  final bool retain;
  final ValueChanged<bool> onRetain;
  final VoidCallback onClear;
  final ValueChanged<Assessment> onDelete;
  const HistoryScreen({
    super.key,
    required this.records,
    required this.retain,
    required this.onRetain,
    required this.onClear,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) => Frame(
    children: [
      const EditorialTitle(
        label: 'Reports',
        title: 'Session history',
        description: 'A private, temporary timeline of research reports. Nothing is saved by default.',
      ),
      const SizedBox(height: 20),
      Surface(
        color: mist,
        border: false,
        child: Row(
          children: [
            const Icon(Icons.lock_outline_rounded, color: teal, size: 31),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keep this session', style: strong),
                  Text(
                    'Store report summaries in memory only.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
            Switch(value: retain, onChanged: onRetain),
          ],
        ),
      ),
      const SizedBox(height: 15),
      if (records.isEmpty)
        Surface(
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: lavender,
                  borderRadius: BorderRadius.circular(29),
                ),
                child: const Icon(
                  Icons.history_toggle_off,
                  color: ink,
                  size: 49,
                ),
              ),
              const SizedBox(height: 19),
              const Text(
                'No saved reports',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 25,
                  color: ink,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Enable session history to keep future report summaries. Closing the app clears them.',
                style: TextStyle(color: muted),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
      else ...[
        Row(
          children: [
            Expanded(child: Text('${records.length} reports', style: eyebrow)),
            TextButton(
              onPressed: () => showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Clear reports?'),
                  content: const Text('This removes every session report.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () {
                        onClear();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
              ),
              child: const Text('Clear all'),
            ),
          ],
        ),
        for (final r in records)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(r.title, style: strong)),
                      IconButton(
                        tooltip: 'Delete report',
                        onPressed: () => onDelete(r),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                  Text(
                    r.date.toLocal().toString().split('.')[0],
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(r.message),
                  TextButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => Dialog(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(10),
                          child: ReportCard(report: r),
                        ),
                      ),
                    ),
                    child: const Text('View report'),
                  ),
                ],
              ),
            ),
          ),
      ],
      const SizedBox(height: 15),
      const Notice(),
    ],
  );
}

class StatusDialog extends StatefulWidget {
  final AssessmentApi api;
  const StatusDialog({super.key, required this.api});
  @override
  State<StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<StatusDialog> {
  String status = 'Not checked';
  bool busy = false;
  Future<void> check() async {
    setState(() => busy = true);
    try {
      final ready = await widget.api.health();
      if (mounted) {
        setState(
          () => status = ready
              ? 'Research engine connected'
              : 'Backend connected · classifier not ready',
        );
      }
    } catch (_) {
      if (mounted) setState(() => status = 'Backend unreachable');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: paper,
    title: const Text(
      'System status',
      style: TextStyle(fontFamily: 'DMSans', fontSize: 27, color: ink),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Pill('RESEARCH MODE', color: mist),
        const SizedBox(height: 14),
        Text(
          'API: ${widget.api.endpoint}',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Text(status, style: strong),
        const SizedBox(height: 12),
        const Text(
          'Pretrained research scores are not medical results. Independent calibration and validation are still required.',
        ),
        if (widget.api is HttpAssessmentApi)
          for (final model
              in (widget.api as HttpAssessmentApi).pretrainedModels)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                '• $model',
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
      FilledButton(
        onPressed: busy ? null : check,
        child: Text(busy ? 'Checking…' : 'Check connection'),
      ),
    ],
  );
}
