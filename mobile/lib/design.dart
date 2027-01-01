import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const ink = Color(0xff142f2b),
    teal = Color(0xff245c4c),
    mist = Color(0xffdfeddf),
    canvas = Color(0xfff8f6f0),
    muted = Color(0xff64716a),
    line = Color(0xffe6e4db),
    lime = Color(0xffd8f2a0),
    sand = Color(0xffeed4c4),
    lavender = Color(0xffe5e0f6),
    paper = Color(0xfffffdf8);
const strong = TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 16);
const eyebrow = TextStyle(
  color: muted,
  fontWeight: FontWeight.w700,
  fontSize: 11,
  letterSpacing: 1.6,
);

class EditorialTitle extends StatelessWidget {
  final String label, title, description;
  final Widget? trailing;
  const EditorialTitle({
    super.key,
    required this.label,
    required this.title,
    this.description = '',
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: eyebrow),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Fraunces',
                fontSize: 37,
                height: 1.04,
                letterSpacing: -1.8,
                color: ink,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
      if (description.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(color: muted, height: 1.5, fontSize: 15),
        ),
      ],
    ],
  );
}

class Pill extends StatelessWidget {
  final String label;
  final Color color, fg;
  final IconData? icon;
  const Pill(
    this.label, {
    super.key,
    this.color = mist,
    this.fg = ink,
    this.icon,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(50),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            letterSpacing: .15,
          ),
        ),
      ],
    ),
  );
}

class Surface extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final bool border;
  const Surface({
    super.key,
    required this.child,
    this.color = paper,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.border = true,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: line) : null,
    ),
    child: child,
  );
}

class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label, detail;
  final Color color;
  final VoidCallback? onTap;
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.detail,
    this.color = mist,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: paper.withValues(alpha: .8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: ink, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: strong),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_outward_rounded, color: ink, size: 19),
          ],
        ),
      ),
    ),
  );
}

class ScanArtwork extends StatelessWidget {
  final bool compact;
  const ScanArtwork({super.key, this.compact = false});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, child) =>
        CustomPaint(painter: SkinArtPainter(v, compact), size: Size.infinite),
  );
}

class SkinArtPainter extends CustomPainter {
  final double progress;
  final bool compact;
  SkinArtPainter(this.progress, this.compact);
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final p = Paint();
    p.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xff153c32), Color(0xff101f20), Color(0xff254a3c)],
    ).createShader(r);
    c.drawRect(r, p);
    p.shader = null;
    final center = Offset(s.width * (compact ? .55 : .60), s.height * .52);
    final base = math.min(s.width, s.height) * .40;
    // A proprietary abstract biomorphic field, not a clinical image.
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(-.18);
    for (int i = 0; i < 7; i++) {
      final rr = base * (1.83 - i * .20);
      final o = Offset(-base * .10 * i, base * .035 * i);
      final rect = Rect.fromCenter(
        center: o,
        width: rr * 1.6,
        height: rr * 1.22,
      );
      p.shader = RadialGradient(
        center: const Alignment(-.52, -.62),
        radius: 1.05,
        colors: [
          Color.lerp(const Color(0xfff4c5ab), const Color(0xffbde3ad), i / 8)!,
          Color.lerp(const Color(0xff9d5b4c), const Color(0xff326c55), i / 7)!,
          const Color(0xff21392d),
        ],
      ).createShader(rect);
      c.drawOval(rect, p);
    }
    p.shader = null;
    for (int i = 0; i < 18; i++) {
      final rad = base * (.65 + i * .065);
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7
        ..color = const Color(0xfff1dfb7)
            .withValues(alpha: .11 + (.15 * (i % 3) / 3));
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-i * .7, i * .35),
          width: rad * 1.7,
          height: rad * 1.2,
        ),
        p,
      );
    }
    final rng = math.Random(14);
    p.style = PaintingStyle.fill;
    for (int i = 0; i < 250; i++) {
      final a = rng.nextDouble() * math.pi * 2,
          dist = math.sqrt(rng.nextDouble()) * base;
      final q = Offset(math.cos(a) * dist * 1.0, math.sin(a) * dist * .68);
      p.color = const Color(0xfff4e6cf)
          .withValues(alpha: .04 + rng.nextDouble() * .19);
      c.drawCircle(q, .6 + rng.nextDouble() * 1.7, p);
    }
    c.restore();
    final box = Rect.fromCenter(
      center: center,
      width: base * 1.55,
      height: base * 1.55,
    );
    p
      ..color = lime.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(20)), p);
    p
      ..color = lime
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final l = base * .22;
    for (final corner in [
      (box.topLeft, 1, 1),
      (box.topRight, -1, 1),
      (box.bottomLeft, 1, -1),
      (box.bottomRight, -1, -1),
    ]) {
      final q = corner.$1;
      c.drawLine(q, q + Offset(l * corner.$2, 0), p);
      c.drawLine(q, q + Offset(0, l * corner.$3), p);
    }
    final y = box.top + box.height * (.2 + .58 * progress);
    p
      ..strokeWidth = 1.4
      ..color = lime.withValues(alpha: .7);
    c.drawLine(Offset(box.left + 8, y), Offset(box.right - 8, y), p);
    p
      ..style = PaintingStyle.fill
      ..color = lime.withValues(alpha: .2);
    c.drawCircle(center + Offset(0, base * .15), base * .20, p);
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = lime.withValues(alpha: .8);
    c.drawCircle(center + Offset(0, base * .15), base * .20, p);
    for (int i = 0; i < 5; i++) {
      p
        ..color = lime.withValues(alpha: .45)
        ..strokeWidth = 1;
      c.drawLine(
        Offset(18, 18 + i * 12),
        Offset(18 + (i == 2 ? 16 : 8), 18 + i * 12),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SkinArtPainter old) =>
      old.progress != progress || old.compact != compact;
}

class StepStrip extends StatelessWidget {
  final int selected;
  const StepStrip({super.key, required this.selected});
  @override
  Widget build(BuildContext context) => Row(
    children: List.generate(
      3,
      (i) => Expanded(
        child: Padding(
          padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
            decoration: BoxDecoration(
              color: i <= selected ? ink : paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: i <= selected ? ink : line),
            ),
            child: Column(
              children: [
                Icon(
                  i < selected
                      ? Icons.check_circle_outline
                      : [
                          Icons.add_a_photo_outlined,
                          Icons.tune_rounded,
                          Icons.article_outlined,
                        ][i],
                  size: 20,
                  color: i <= selected ? lime : muted,
                ),
                const SizedBox(height: 6),
                Text(
                  ['01 Capture', '02 Check', '03 Report'][i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: i <= selected ? Colors.white : muted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showInfoSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String detail,
  IconData icon = Icons.info_outline_rounded,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  backgroundColor: paper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
  ),
  builder: (ctx) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 57,
              height: 57,
              decoration: BoxDecoration(
                color: mist,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: teal, size: 28),
            ),
          ),
          const SizedBox(height: 18),
          Text(label.toUpperCase(), style: eyebrow),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 32,
              color: ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            detail,
            style: const TextStyle(color: muted, fontSize: 15, height: 1.55),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    ),
  ),
);
