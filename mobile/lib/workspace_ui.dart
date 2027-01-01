import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design.dart';

const sectionHeading = TextStyle(
  color: ink,
  fontSize: 18,
  fontWeight: FontWeight.w700,
  letterSpacing: -.35,
);

/// A useful, original vector illustration of a capture interface. It contains
/// no lesion image, score, simulated model output or medical claim.
class AssessmentIllustration extends StatelessWidget {
  const AssessmentIllustration({super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 520),
    curve: Curves.easeOutCubic,
    builder: (_, v, child) => Transform.translate(
      offset: Offset(0, 7 * (1 - v)),
      child: Opacity(opacity: v, child: child),
    ),
    child: CustomPaint(
      painter: _AssessmentIllustrationPainter(),
      size: const Size(118, 132),
    ),
  );
}

class _AssessmentIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 118, s.height / 132);
    final p = Paint()..color = const Color(0xff7892ff).withValues(alpha: .25);
    c.drawCircle(const Offset(65, 64), 55, p);
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .22);
    c.drawCircle(const Offset(65, 64), 47, p);
    c.drawCircle(const Offset(65, 64), 58, p);
    c.save();
    c.translate(61, 65);
    c.rotate(-.16);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-29, -49, 58, 98),
      const Radius.circular(11),
    );
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xff163481).withValues(alpha: .45);
    c.drawRRect(rect.shift(const Offset(5, 5)), p);
    p.color = const Color(0xffe8eeff);
    c.drawRRect(rect, p);
    p.color = ink;
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-25, -44, 50, 88),
        const Radius.circular(8),
      ),
      p,
    );
    p.color = const Color(0xffc9d7ff);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -26, 40, 45),
        const Radius.circular(5),
      ),
      p,
    );
    p
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final q = const Rect.fromLTWH(-13, -18, 26, 28);
    for (final tip in [
      (q.topLeft, 1, 1),
      (q.topRight, -1, 1),
      (q.bottomLeft, 1, -1),
      (q.bottomRight, -1, -1),
    ]) {
      c.drawLine(tip.$1, tip.$1 + Offset(6.0 * tip.$2, 0), p);
      c.drawLine(tip.$1, tip.$1 + Offset(0, 6.0 * tip.$3), p);
    }
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xff7892ff);
    c.drawCircle(const Offset(0, -4), 5, p);
    p.color = Colors.white;
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, -38, 14, 2),
        const Radius.circular(1),
      ),
      p,
    );
    c.drawCircle(const Offset(0, 30), 6, p);
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    c.drawCircle(const Offset(0, 30), 8, p);
    c.restore();
    // Tactile overlay indicates camera capture, not a successful diagnosis.
    final badge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(82, 92, 29, 29),
      const Radius.circular(9),
    );
    p
      ..style = PaintingStyle.fill
      ..color = paper;
    c.drawRRect(badge, p);
    p
      ..color = teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(89, 102, 15, 11),
        const Radius.circular(2),
      ),
      p,
    );
    c.drawCircle(const Offset(96.5, 107.5), 3.2, p);
    c.drawLine(const Offset(94, 100), const Offset(99, 100), p);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _AssessmentIllustrationPainter old) => false;
}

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
      borderRadius: BorderRadius.circular(13),
    ),
    child: Center(
      child:
          [
            Icons.auto_stories_outlined,
            Icons.description_outlined,
            Icons.account_tree_outlined,
            Icons.history_rounded,
          ].contains(icon)
          ? CustomPaint(
              painter: _ProductGlyphPainter(icon),
              size: const Size(24, 24),
            )
          : Icon(icon, color: teal, size: 22),
    ),
  );
}

class _ProductGlyphPainter extends CustomPainter {
  final IconData icon;
  _ProductGlyphPainter(this.icon);
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 24, s.height / 24);
    final p = Paint()
      ..color = teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (icon == Icons.auto_stories_outlined) {
      final left = Path()
        ..moveTo(12, 6)
        ..quadraticBezierTo(7, 2, 3, 5)
        ..lineTo(3, 19)
        ..quadraticBezierTo(7, 17, 12, 21);
      final right = Path()
        ..moveTo(12, 6)
        ..quadraticBezierTo(17, 2, 21, 5)
        ..lineTo(21, 19)
        ..quadraticBezierTo(17, 17, 12, 21)
        ..close();
      c.drawPath(left, p);
      c.drawPath(right, p);
      c.drawLine(const Offset(12, 6), const Offset(12, 21), p);
    } else if (icon == Icons.description_outlined) {
      final q = Path()
        ..moveTo(5, 3)
        ..lineTo(15, 3)
        ..lineTo(20, 8)
        ..lineTo(20, 21)
        ..lineTo(5, 21)
        ..close();
      c.drawPath(q, p);
      c.drawPath(
        Path()
          ..moveTo(15, 3)
          ..lineTo(15, 8)
          ..lineTo(20, 8),
        p,
      );
      for (final y in [12.0, 16.0]) {
        c.drawLine(Offset(8, y), Offset(16, y), p);
      }
    } else if (icon == Icons.history_rounded) {
      c.drawArc(
        const Rect.fromLTWH(4, 3.5, 17, 17),
        -.3,
        math.pi * 1.62,
        false,
        p,
      );
      c.drawPath(
        Path()
          ..moveTo(3, 6)
          ..lineTo(3, 12)
          ..lineTo(9, 12),
        p,
      );
      c.drawPath(
        Path()
          ..moveTo(12.5, 7.5)
          ..lineTo(12.5, 12)
          ..lineTo(16, 14),
        p,
      );
    } else {
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(8, 2, 8, 6),
          const Radius.circular(2),
        ),
        p,
      );
      c.drawPath(
        Path()
          ..moveTo(12, 8)
          ..lineTo(12, 13)
          ..lineTo(5, 13)
          ..lineTo(5, 16),
        p,
      );
      c.drawPath(
        Path()
          ..moveTo(12, 13)
          ..lineTo(19, 13)
          ..lineTo(19, 16),
        p,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(2, 16, 6, 6),
          const Radius.circular(1.5),
        ),
        p,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 16, 6, 6),
          const Radius.circular(1.5),
        ),
        p,
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ProductGlyphPainter old) => old.icon != icon;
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
    final p = Paint()..color = cameraDark;
    c.drawRect(box, p);
    p
      ..color = lime.withValues(alpha: .23)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = Rect.fromCenter(
      center: box.center,
      width: math.min(s.width * .74, 230.0),
      height: s.height * .78,
    );
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)), p);
    p
      ..color = lime.withValues(alpha: .9)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (final tip in [
      (r.topLeft, 1, 1),
      (r.topRight, -1, 1),
      (r.bottomLeft, 1, -1),
      (r.bottomRight, -1, -1),
    ]) {
      c.drawLine(tip.$1, tip.$1 + Offset(19.0 * tip.$2, 0), p);
      c.drawLine(tip.$1, tip.$1 + Offset(0, 19.0 * tip.$3), p);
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
    color: onTap == null ? const Color(0xff36415a) : color,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xffd9e2ff), fontSize: 11),
            ),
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
        ? warning
        : skipped
        ? muted
        : passed
        ? success
        : teal;
    final tint = stopped
        ? sand
        : skipped
        ? canvas
        : passed
        ? successTint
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
