import 'package:material_ui/material_ui.dart';

// SkinSight Cobalt: action and navigation use one brand hue, while
// clinical status colors are reserved for actual report state.
const ink = Color(0xff18233b),
    teal =
        Color(0xff3158db), // primary cobalt (kept as the existing theme token)
    mist = Color(0xffeaf0ff),
    canvas = Color(0xfff7f8fa),
    muted = Color(0xff657084),
    line = Color(0xffe2e7ef),
    lime = Color(0xffcbd8ff),
    sand = Color(0xfffff1e4),
    lavender = Color(0xfff0f2f7),
    paper = Color(0xffffffff),
    success = Color(0xff18755b),
    successTint = Color(0xffe6f4ee),
    warning = Color(0xff93551c),
    cameraDark = Color(0xff202d48);
const strong = TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 16);
const eyebrow = TextStyle(
  color: muted,
  fontWeight: FontWeight.w700,
  fontSize: 11,
  letterSpacing: .45,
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
      Text(label, style: eyebrow),
      const SizedBox(height: 5),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'DMSans',
                fontWeight: FontWeight.w700,
                fontSize: 31,
                height: 1.13,
                letterSpacing: -1.05,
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
    this.radius = 18,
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

class LensMark extends StatelessWidget {
  final Color color;
  final double size;
  const LensMark({super.key, required this.color, this.size = 30});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _LensMarkPainter(color), size: Size.square(size));
}

class _LensMarkPainter extends CustomPainter {
  final Color color;
  _LensMarkPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .09,
      s.height * .09,
      s.width * .91,
      s.height * .91,
    );
    final p = Paint()
      ..color = color
      ..strokeWidth = s.width * .075
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arm = s.width * .23;
    for (final corner in [
      (r.topLeft, 1, 1),
      (r.topRight, -1, 1),
      (r.bottomLeft, 1, -1),
      (r.bottomRight, -1, -1),
    ]) {
      final q = corner.$1;
      final path = Path()
        ..moveTo(q.dx + arm * corner.$2, q.dy)
        ..lineTo(q.dx + s.width * .06 * corner.$2, q.dy)
        ..quadraticBezierTo(q.dx, q.dy, q.dx, q.dy + s.height * .06 * corner.$3)
        ..lineTo(q.dx, q.dy + arm * corner.$3);
      c.drawPath(path, p);
    }
    c.drawCircle(s.center(Offset.zero), s.width * .16, p);
    p.style = PaintingStyle.fill;
    c.drawCircle(s.center(Offset.zero), s.width * .055, p);
  }

  @override
  bool shouldRepaint(covariant _LensMarkPainter old) => old.color != color;
}

class StepStrip extends StatelessWidget {
  final int selected;
  const StepStrip({super.key, required this.selected});
  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
    radius: 19,
    child: Row(
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0) Container(width: 9, height: 1, color: line),
          Expanded(
            child: Semantics(
              selected: i == selected,
              label:
                  'Step ${i + 1}: ${['Capture', 'Check', 'Report'][i]}${i < selected ? ', complete' : ''}',
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 230),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
                decoration: BoxDecoration(
                  color: i == selected
                      ? teal
                      : i < selected
                      ? mist
                      : canvas,
                  borderRadius: BorderRadius.circular(13),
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
                      size: 18,
                      color: i == selected
                          ? Colors.white
                          : i < selected
                          ? teal
                          : muted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ['01 Capture', '02 Check', '03 Report'][i],
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: i == selected ? Colors.white : ink,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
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
              fontFamily: 'DMSans',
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
