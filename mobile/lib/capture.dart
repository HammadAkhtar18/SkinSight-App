import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';

import 'design.dart';

class LiveCapture extends StatefulWidget {
  const LiveCapture({super.key});
  @override
  State<LiveCapture> createState() => _LiveCaptureState();
}

class _LiveCaptureState extends State<LiveCapture> with WidgetsBindingObserver {
  CameraController? controller;
  String? error;
  bool busy = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final ticket = ++generation;
    CameraController? next;
    try {
      final devices = await availableCameras();
      if (devices.isEmpty) throw StateError('No camera');
      final back = devices.where(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      next = CameraController(
        back.isEmpty ? devices.first : back.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await next.initialize();
      if (!mounted || ticket != generation) {
        await next.dispose();
        return;
      }
      setState(() {
        controller = next;
        error = null;
      });
    } catch (_) {
      await next?.dispose();
      if (mounted && ticket == generation) {
        setState(
          () => error = 'Camera unavailable or permission denied. Check permissions or choose a photo from your device.',
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      generation++;
      final old = controller;
      controller = null;
      old?.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && controller == null) {
      _initialize();
    }
  }

  Future<void> _capture() async {
    final active = controller;
    if (active == null || busy) return;
    setState(() => busy = true);
    try {
      final file = await active.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) Navigator.pop<Uint8List>(context, bytes);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Capture failed. Try again or use the gallery.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    generation++;
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    appBar: AppBar(
      backgroundColor: ink,
      foregroundColor: Colors.white,
      title: const Text(
        'Live camera',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 18),
          child: Pill('PHOTO ONLY', color: Color(0xff33564a), fg: lime),
        ),
      ],
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child: Column(
          children: [
            const Text(
              'FRAME THE AREA',
              style: TextStyle(
                color: lime,
                fontSize: 11,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Keep your photo sharp and evenly lit.',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  color: const Color(0xff223e35),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (error != null)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(26),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.no_photography_outlined,
                                  color: lime,
                                  size: 50,
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: () {
                                    setState(() => error = null);
                                    _initialize();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Retry camera'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (controller?.value.isInitialized == true) ...[
                        Center(
                          child: AspectRatio(
                            aspectRatio: controller!.value.aspectRatio,
                            child: CameraPreview(controller!),
                          ),
                        ),
                        const IgnorePointer(
                          child: CustomPaint(painter: FrameGuide()),
                        ),
                      ] else
                        const Center(
                          child: CircularProgressIndicator(color: lime),
                        ),
                      if (busy)
                        Container(
                          color: Colors.black38,
                          child: const Center(
                            child: CircularProgressIndicator(color: lime),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wb_sunny_outlined, color: lime, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'Even light • Steady hands',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Semantics(
              button: true,
              label: 'Capture photo',
              child: GestureDetector(
                onTap:
                    controller?.value.isInitialized == true &&
                        !busy &&
                        error == null
                    ? _capture
                    : null,
                child: Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: lime, width: 2),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          controller?.value.isInitialized == true &&
                              error == null
                          ? lime
                          : Colors.white24,
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: ink,
                      size: 29,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Capture photo',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class FrameGuide extends CustomPainter {
  const FrameGuide();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .78;
    final h = size.height * .58;
    final box = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: w,
      height: h,
    );
    final mask = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(24)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: .32));
    final p = Paint()
      ..color = lime
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final c in [
      (box.topLeft, 1, 1),
      (box.topRight, -1, 1),
      (box.bottomLeft, 1, -1),
      (box.bottomRight, -1, -1),
    ]) {
      canvas.drawLine(c.$1, c.$1 + Offset(24 * c.$2.toDouble(), 0), p);
      canvas.drawLine(c.$1, c.$1 + Offset(0, 24 * c.$3.toDouble()), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
