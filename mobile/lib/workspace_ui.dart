import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design.dart';

const sectionHeading = TextStyle(
  color: ink,
  fontSize: 18,
  fontWeight: FontWeight.w700,
  letterSpacing: -.35,
);

class ProductIcon extends StatelessWidget {
  final IconData icon;
  final Color background;
  const ProductIcon({super.key, required this.icon, this.background = mist});
  @override
  Widget build(BuildContext context) => Container(
    width: 43,
    height: 43,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: teal, size: 22),
  );
}

class ProductRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const ProductRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
        child: Row(
          children: [
            ProductIcon(icon: icon, background: canvas),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: strong),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: muted, size: 21),
          ],
        ),
      ),
    ),
  );
}

void showPipelineGuide(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: paper,
  builder: (ctx) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const EditorialTitle(
            label: 'Research pipeline',
            title: 'How assessment works',
            description: 'Each step must pass before the next is attempted. The model is experimental, not a diagnostic service.',
          ),
          const SizedBox(height: 19),
          for (final item in [
            (
              Icons.tune_rounded,
              '1. Image quality',
              'Checks focus, brightness, contrast and resolution. Poor-quality images are stopped.',
            ),
            (
              Icons.center_focus_strong_outlined,
              '2. Skin relevance',
              'Experimental CLIP screening checks whether an image resembles human skin. It may make mistakes.',
            ),
            (
              Icons.account_tree_outlined,
              '3. Research classification',
              'ViT and optional EfficientNet compare dataset labels. Uncertainty or disagreement can stop the prediction.',
            ),
          ]) ...[
            Surface(
              color: canvas,
              padding: const EdgeInsets.all(14),
              radius: 15,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductIcon(icon: item.$1),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.$2, style: strong),
                        const SizedBox(height: 3),
                        Text(
                          item.$3,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    ),
  ),
);

class CaptureGrid extends StatelessWidget {
  const CaptureGrid({super.key});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GridPainter(), size: Size.infinite);
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final box = Offset.zero & s;
    final p = Paint()..color = const Color(0xffedf4f1);
    c.drawRect(box, p);
    // Quiet, evenly spaced dashed border: this is an empty upload area, not
    // a simulated active scanner or a claimed model output.
    final rect = RRect.fromRectAndRadius(
      box.deflate(7),
      const Radius.circular(14),
    );
    final path = Path()..addRRect(rect);
    p
      ..color = teal.withValues(alpha: .33)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 10) {
        c.drawPath(metric.extractPath(d, math.min(d + 4.5, metric.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => false;
}

class CaptureAction extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const CaptureAction({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null ? canvas : color,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: onTap == null ? muted : teal, size: 24),
                const Spacer(),
                const Icon(Icons.arrow_outward_rounded, size: 17, color: muted),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: muted)),
          ],
        ),
      ),
    ),
  );
}

class PipelineStageRow extends StatelessWidget {
  final int index;
  final String title, state, detail;
  final bool last;
  const PipelineStageRow({
    super.key,
    required this.index,
    required this.title,
    required this.state,
    required this.detail,
    required this.last,
  });
  @override
  Widget build(BuildContext context) {
    final stopped = state == 'stopped' || state == 'failed';
    final skipped = state == 'skipped';
    final passed = state == 'passed';
    final accent = stopped
        ? const Color(0xff924e32)
        : skipped
        ? muted
        : teal;
    final tint = stopped
        ? sand
        : skipped
        ? canvas
        : mist;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
              child: Icon(
                stopped
                    ? Icons.block_outlined
                    : skipped
                    ? Icons.remove_rounded
                    : passed
                    ? Icons.check_rounded
                    : Icons.circle_outlined,
                size: 21,
                color: accent,
              ),
            ),
            if (!last) Container(width: 1, height: 34, color: line),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(title, style: strong)),
                    const SizedBox(width: 6),
                    Text(
                      state.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

void showCaptureGuide(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: paper,
  builder: (ctx) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const EditorialTitle(
            label: 'Capture guide',
            title: 'Take a clear photo',
            description: 'Good photographic quality supports academic assessment, not a medical diagnosis.',
          ),
          const SizedBox(height: 18),
          for (final tip in [
            (
              Icons.light_mode_outlined,
              '01 · Even light',
              'Avoid glare, harsh shadows and filters.',
            ),
            (
              Icons.center_focus_strong_outlined,
              '02 · Sharp focus',
              'Keep the area in frame and the device steady.',
            ),
            (
              Icons.lock_outline,
              '03 · Permission first',
              'Use academic or explicitly consented research images only.',
            ),
          ]) ...[
            Surface(
              color: canvas,
              padding: const EdgeInsets.all(14),
              radius: 16,
              child: Row(
                children: [
                  Icon(tip.$1, color: teal),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tip.$2, style: strong),
                        Text(
                          tip.$3,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    ),
  ),
);
