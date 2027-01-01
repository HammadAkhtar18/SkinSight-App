import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'api.dart';
import 'capture.dart';
import 'design.dart';
import 'auth_ui.dart';

void main() => runApp(SkinSightApp(api: HttpAssessmentApi()));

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
          backgroundColor: ink,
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
          count: history.length,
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
        toolbarHeight: 76,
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
                            fontFamily: 'Fraunces',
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
          : SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 5, 16, 10),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: [
                    BoxShadow(
                      color: ink.withValues(alpha: .17),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < items.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == tab,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => go(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 2,
                              ),
                              decoration: BoxDecoration(
                                color: i == tab ? lime : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    i == tab ? items[i].$3 : items[i].$2,
                                    color: i == tab ? ink : Colors.white70,
                                    size: 23,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    items[i].$1,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: i == tab ? ink : Colors.white70,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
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
    color: selected ? ink : Colors.transparent,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: selected ? lime : muted),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : ink,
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
      Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(15),
        ),
        child: const Icon(
          Icons.center_focus_strong_rounded,
          color: lime,
          size: 27,
        ),
      ),
      const SizedBox(width: 9),
      const Text(
        'skinsight',
        style: TextStyle(
          color: ink,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.5,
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
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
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
  final int count;
  const Overview({
    super.key,
    required this.onScan,
    required this.onInfo,
    required this.onHistory,
    required this.count,
  });
  @override
  Widget build(BuildContext context) => Frame(
    children: [
      Row(
        children: [
          const Expanded(
            child: Text('SKIN HEALTH • RESEARCH LAB', style: eyebrow),
          ),
          const SizedBox(width: 8),
          const Pill('21 labels', color: mist),
        ],
      ),
      const SizedBox(height: 12),
      const Text(
        'A clearer picture.',
        style: TextStyle(
          fontFamily: 'Fraunces',
          color: ink,
          fontSize: 40,
          height: 1,
          letterSpacing: -2.2,
        ),
      ),
      const SizedBox(height: 9),
      const Text(
        'A thoughtful first step in understanding your skin.',
        style: TextStyle(color: muted, fontSize: 15),
      ),
      const SizedBox(height: 22),
      HeroScan(onScan: onScan),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (context, c) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: (c.maxWidth - 10) / 2,
              child: DashboardMetric(
                icon: Icons.layers_outlined,
                value: '21',
                label: 'Dataset categories',
                color: lavender,
                onTap: onInfo,
              ),
            ),
            SizedBox(
              width: (c.maxWidth - 10) / 2,
              child: DashboardMetric(
                icon: Icons.history_toggle_off,
                value: '$count',
                label: 'Session reports',
                color: sand,
                onTap: onHistory,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Scan smarter',
              style: TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 26,
                letterSpacing: -.7,
                color: ink,
              ),
            ),
          ),
          TextButton(
            onPressed: () => showInfoSheet(
              context,
              title: 'Before you scan',
              label: 'Capture guide',
              detail: 'Take a well-lit, sharp photograph, avoid filters and glare, and keep the area in focus. Quality checks do not establish the presence of a disease. Select only a photo you have permission to share.',
              icon: Icons.light_mode_outlined,
            ),
            child: const Text('View guide'),
          ),
        ],
      ),
      const SizedBox(height: 4),
      const Text(
        'A simple, quality-first workflow.',
        style: TextStyle(color: muted),
      ),
      const SizedBox(height: 12),
      ActionTile(
        icon: Icons.camera_alt_outlined,
        label: 'Capture a clear image',
        detail: 'Lighting & framing tips',
        color: mist,
        onTap: () => showInfoSheet(
          context,
          title: 'Frame the image',
          label: 'Step 01',
          detail: 'Avoid strong shadows and extreme close-ups. Keep the affected area in focus. Use the live camera or choose a previously captured image.',
          icon: Icons.camera_alt_outlined,
        ),
      ),
      const SizedBox(height: 8),
      ActionTile(
        icon: Icons.tune_rounded,
        label: 'Check image quality',
        detail: 'Blur, exposure and detail',
        color: lavender,
        onTap: () => showInfoSheet(
          context,
          title: 'Quality comes first',
          label: 'Step 02',
          detail: 'The research server measures sharpness, brightness, contrast and resolution. Poor inputs are rejected or flagged for retake before model inference.',
          icon: Icons.tune_rounded,
        ),
      ),
      const SizedBox(height: 8),
      ActionTile(
        icon: Icons.shield_outlined,
        label: 'Read a responsible report',
        detail: 'No forced diagnosis',
        color: sand,
        onTap: () => showInfoSheet(
          context,
          title: 'Know the limits',
          label: 'Step 03',
          detail: 'An unsupported or uncertain image does not receive a forced label. A calibrated research estimate is not a diagnosis. Consult a dermatologist for medical assessment.',
          icon: Icons.shield_outlined,
        ),
      ),
      const SizedBox(height: 8),
      ActionTile(
        icon: Icons.article_outlined,
        label: 'Preview sample report',
        detail: 'Interactive synthetic-image example',
        color: paper,
        onTap: () => showExampleReport(context),
      ),
      const SizedBox(height: 16),
      const Notice(),
    ],
  );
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
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(30),
    child: Container(
      color: ink,
      child: LayoutBuilder(
        builder: (context, c) {
          final horizontal = c.maxWidth > 650;
          final art = SizedBox(
            height: horizontal ? 280 : 166,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ScanArtwork(),
                Positioned(
                  top: 14,
                  right: 14,
                  child: Pill(
                    'ILLUSTRATION',
                    color: Colors.black.withValues(alpha: .34),
                    fg: Colors.white,
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 14,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: lime,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'QUALITY-FIRST PIPELINE',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
          final copy = Padding(
            padding: const EdgeInsets.all(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Pill(
                  'RESEARCH MODE',
                  color: Color(0xff33564a),
                  fg: lime,
                  icon: Icons.science_outlined,
                ),
                const SizedBox(height: 13),
                const Text(
                  'Your skin,\nin focus.',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Fraunces',
                    fontSize: 34,
                    height: 1.03,
                    letterSpacing: -1.1,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Capture or upload a photo and check its quality before research analysis.',
                  style: TextStyle(
                    color: Color(0xffd2ded5),
                    height: 1.45,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: lime,
                      foregroundColor: ink,
                    ),
                    onPressed: onScan,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.center_focus_strong_rounded),
                        SizedBox(width: 10),
                        Text(
                          'Start scan',
                          style: TextStyle(fontFamily: 'DMSans'),
                        ),
                        Spacer(),
                        Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
          return horizontal
              ? Row(
                  children: [
                    Expanded(child: copy),
                    Expanded(child: art),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [art, copy],
                );
        },
      ),
    ),
  );
}

class DashboardMetric extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  final VoidCallback onTap;
  const DashboardMetric({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(23),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: ink, size: 22),
                const Spacer(),
                const Icon(Icons.arrow_outward_rounded, color: ink, size: 18),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 32,
                height: 1,
                color: ink,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Notice extends StatelessWidget {
  const Notice({super.key});
  @override
  Widget build(BuildContext context) => const Surface(
    color: Color(0xfff4ecdd),
    border: false,
    padding: EdgeInsets.all(15),
    radius: 18,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: Color(0xff855e29)),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            disclaimer,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xff624a2d),
              height: 1.45,
            ),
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
        label: '01 / Image assessment',
        title: 'Scan your image',
        description: 'Your image stays in the research workflow. Only submit photos you have permission to use.',
      ),
      const SizedBox(height: 18),
      StepStrip(
        selected: result != null
            ? 2
            : bytes != null
            ? 1
            : 0,
      ),
      const SizedBox(height: 16),
      Surface(
        color: mist,
        border: false,
        padding: const EdgeInsets.all(13),
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.science_outlined, color: teal),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Experimental model comparison', style: strong),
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
                  ? 'Sign in to enable the pretrained research pipeline. Guests can check image quality.'
                  : 'Only enable for academic dataset images or consented research images. Do not use model results to assess your health.',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Surface(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: ClipRRect(
                key: ValueKey(bytes != null),
                borderRadius: BorderRadius.circular(21),
                child: SizedBox(
                  height: 186,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (bytes == null) ...[
                        const ScanArtwork(compact: true),
                        Container(color: ink.withValues(alpha: .23)),
                        const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                color: Colors.white,
                                size: 35,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'No image selected',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
                              ),
                              Text(
                                'JPEG, PNG, WebP · 8 MB max',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          bottom: 12,
                          left: 12,
                          child: const Pill(
                            'GUIDE',
                            color: Colors.white,
                            fg: ink,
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
                          top: 9,
                          right: 9,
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
                          const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: lime),
                                SizedBox(height: 10),
                                Text(
                                  'Checking image…',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ActionTile(
              icon: Icons.camera_alt_outlined,
              label: 'Live camera',
              detail: 'Take a new photo',
              color: mist,
              onTap: busy || picking ? null : () => select(true),
            ),
            const SizedBox(height: 8),
            ActionTile(
              icon: Icons.photo_library_outlined,
              label: 'Upload photo',
              detail: 'Choose from your device',
              color: lavender,
              onTap: busy || picking ? null : () => select(false),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: bytes != null && !busy && !picking ? analyze : null,
              icon: const Icon(Icons.analytics_outlined),
              label: Text(busy ? 'Checking image…' : 'Analyze image'),
            ),
            const SizedBox(height: 10),
            Text(
              widget.retain
                  ? 'Report summary kept for this session. No photo is stored.'
                  : 'Report history is off. No photo is stored.',
              style: const TextStyle(color: muted, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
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
        ReportCard(report: result!),
        const SizedBox(height: 12),
      ],
      TextButton.icon(
        onPressed: () => showInfoSheet(
          context,
          title: 'A good photo makes a difference',
          label: 'Capture guide',
          detail: 'Use natural, even light, keep the image sharp and avoid shadows, filters and glare. A quality pass is not a medical assessment. Unsupported images must not receive a forced diagnosis.',
          icon: Icons.light_mode_outlined,
        ),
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
        ? mist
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
                color: pass ? mist : sand,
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
                    fontFamily: 'Fraunces',
                    fontSize: 28,
                    height: 1.1,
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
            const Text('Layered inference', style: strong),
            const SizedBox(height: 9),
            for (final stage in report.pipelineStages)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Surface(
                  color: canvas,
                  padding: const EdgeInsets.all(12),
                  radius: 16,
                  child: Row(
                    children: [
                      Icon(
                        stage['state'] == 'stopped'
                            ? Icons.block_outlined
                            : stage['state'] == 'skipped'
                            ? Icons.remove_circle_outline
                            : Icons.check_circle_outline,
                        color: stage['state'] == 'stopped'
                            ? const Color(0xff9a4b2e)
                            : teal,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stage['name'] as String, style: strong),
                            Text(
                              stage['detail'] as String,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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
            accent: const Color(0xff7868a2),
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
          label: '02 / Reference library',
          title: 'Condition library',
          description: 'Explore the dataset taxonomy. These are research labels, not self-diagnostic guides.',
        ),
        const SizedBox(height: 18),
        Surface(
          color: ink,
          border: false,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: lime,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.auto_stories_outlined,
                  color: ink,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '21 supported labels',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'PacificRM v6 • Research collection',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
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
                    selectedColor: ink,
                    checkmarkColor: lime,
                    labelStyle: TextStyle(
                      color: filter == i ? Colors.white : ink,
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
                          color: [
                            mist,
                            lavender,
                            sand,
                          ][supportedClasses.indexOf(c) % 3],
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            '${supportedClasses.indexOf(c) + 1}'.padLeft(
                              2,
                              '0',
                            ),
                            style: const TextStyle(
                              fontFamily: 'Fraunces',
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
        label: '03 / Private workspace',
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
                  fontFamily: 'Fraunces',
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
      style: TextStyle(fontFamily: 'Fraunces', fontSize: 27, color: ink),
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
