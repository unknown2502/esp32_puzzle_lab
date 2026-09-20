import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class SparkyStep {
  final String title;
  final String text;
  final GlobalKey? targetKey;
  final bool requireAction; // If true, hide "NEXT" button; user must perform the action.
  final Alignment cardAlignment;
  final bool allowFullCanvasInteraction;

  const SparkyStep({
    required this.title,
    required this.text,
    this.targetKey,
    this.requireAction = false,
    this.cardAlignment = Alignment.bottomCenter,
    this.allowFullCanvasInteraction = false,
  });
}

class SparkyGuideOverlay extends StatefulWidget {
  final List<SparkyStep> steps;
  final int currentStepIndex;
  final VoidCallback? onNext;
  final VoidCallback onSkip;
  final List<GlobalKey> dragTargetKeys;
  final List<GlobalKey> blockedKeys;

  const SparkyGuideOverlay({
    super.key,
    required this.steps,
    required this.currentStepIndex,
    this.onNext,
    required this.onSkip,
    this.dragTargetKeys = const [],
    this.blockedKeys = const [],
  });

  @override
  State<SparkyGuideOverlay> createState() => _SparkyGuideOverlayState();
}

class _SparkyGuideOverlayState extends State<SparkyGuideOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _hoverController;
  late final AnimationController _blinkController;
  late final AnimationController _pulseController;

  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _hoverController.addListener(_onAnimationTick);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  void _onAnimationTick() {
    _calculateTargetRect();
    _calculateAllowedRects();
    _calculateBlockedRects();
  }

  @override
  void dispose() {
    _hoverController.removeListener(_onAnimationTick);
    _hoverController.dispose();
    _blinkController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  List<Rect> _allowedRects = [];

  void _calculateAllowedRects() {
    if (!mounted) return;
    final RenderBox? overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return;

    final List<Rect> rects = [];
    for (final key in widget.dragTargetKeys) {
      if (key.currentContext == null) continue;
      final RenderBox? renderBox = key.currentContext!.findRenderObject() as RenderBox?;
      if (renderBox == null || !renderBox.attached) continue;

      final globalPosition = renderBox.localToGlobal(Offset.zero);
      final localPosition = overlayBox.globalToLocal(globalPosition);
      final size = renderBox.size;
      rects.add(localPosition & size);
    }

    bool changed = rects.length != _allowedRects.length;
    if (!changed) {
      for (int i = 0; i < rects.length; i++) {
        if (rects[i] != _allowedRects[i]) {
          changed = true;
          break;
        }
      }
    }

    if (changed) {
      setState(() {
        _allowedRects = rects;
      });
    }
  }

  List<Rect> _blockedRects = [];

  void _calculateBlockedRects() {
    if (!mounted) return;
    final RenderBox? overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return;

    final List<Rect> rects = [];
    final targetKey = widget.currentStepIndex < widget.steps.length
        ? widget.steps[widget.currentStepIndex].targetKey
        : null;

    for (final key in widget.blockedKeys) {
      if (key == targetKey) continue;
      if (key.currentContext == null) continue;
      final RenderBox? renderBox = key.currentContext!.findRenderObject() as RenderBox?;
      if (renderBox == null || !renderBox.attached) continue;

      final globalPosition = renderBox.localToGlobal(Offset.zero);
      final localPosition = overlayBox.globalToLocal(globalPosition);
      final size = renderBox.size;
      rects.add(localPosition & size);
    }

    bool changed = rects.length != _blockedRects.length;
    if (!changed) {
      for (int i = 0; i < rects.length; i++) {
        if (rects[i] != _blockedRects[i]) {
          changed = true;
          break;
        }
      }
    }

    if (changed) {
      setState(() {
        _blockedRects = rects;
      });
    }
  }

  void _calculateTargetRect() {
    if (!mounted) return;
    if (widget.currentStepIndex >= widget.steps.length) return;
    final targetKey = widget.steps[widget.currentStepIndex].targetKey;
    if (targetKey == null || targetKey.currentContext == null) {
      if (_targetRect != null) {
        setState(() {
          _targetRect = null;
        });
      }
      return;
    }

    final RenderBox? overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null || !overlayBox.hasSize) return;

    final RenderBox renderBox =
        targetKey.currentContext!.findRenderObject() as RenderBox;
    if (!renderBox.attached) return;

    final globalPosition = renderBox.localToGlobal(Offset.zero);
    final localPosition = overlayBox.globalToLocal(globalPosition);
    final size = renderBox.size;
    final newRect = localPosition & size;

    if (_targetRect != newRect) {
      setState(() {
        _targetRect = newRect;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentStepIndex >= widget.steps.length) return const SizedBox.shrink();
    final step = widget.steps[widget.currentStepIndex];

    // Periodically update target coordinates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calculateTargetRect();
      _calculateAllowedRects();
      _calculateBlockedRects();
    });

    return CutoutBarrier(
      cutoutRect: _targetRect,
      blockedRects: _blockedRects,
      allowFullInteraction: step.allowFullCanvasInteraction,
      child: SizedBox.expand(
        child: Stack(
          children: [
        // 1. Semi-transparent cutout backdrop overlay
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _CutoutPainter(
                cutoutRect: _targetRect,
                noDim: step.allowFullCanvasInteraction,
              ),
            ),
          ),
        ),

        // 2. Glowing target box
        if (_targetRect != null)
          Positioned.fromRect(
            rect: _targetRect!.inflate(6),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.8),
                        width: 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(
                              alpha: 0.25 + 0.2 * _pulseController.value),
                          blurRadius: 10 + 6 * _pulseController.value,
                          spreadRadius: 1 + 2 * _pulseController.value,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

        // 3. Glowing neon arrow from Sparky to target
        if (_targetRect != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _hoverController,
                builder: (context, child) {
                  final startOffset = _getSparkyArrowAnchor(context);
                  final endOffset = Offset(
                    _targetRect!.left + _targetRect!.width / 2,
                    _targetRect!.top + _targetRect!.height / 2,
                  );
                  return CustomPaint(
                    painter: _GlowingArrowPainter(
                      start: startOffset,
                      end: endOffset,
                      pulse: _pulseController.value,
                    ),
                  );
                },
              ),
            ),
          ),

        // 4. Sparky Character Widget (bottom-right)
        Positioned(
          right: 16,
          bottom: 110,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _hoverController,
              builder: (context, child) {
                final hoverOffset = math.sin(_hoverController.value * math.pi * 2) * 8.0;
                return Transform.translate(
                  offset: Offset(0, hoverOffset),
                  child: SizedBox(
                    width: 90,
                    height: 110,
                    child: CustomPaint(
                      painter: _SparkyRobotPainter(
                        blink: _blinkController.value,
                        pulse: _pulseController.value,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // 5. Speech Bubble dialog card next to Sparky
        Positioned(
          left: 16,
          right: 116,
          bottom: 120,
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141426).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.cyanAccent.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Sparky's label & step counts
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.bolt, color: Colors.cyanAccent, size: 16),
                                  SizedBox(width: 4),
                                  Text(
                                    'SPARKY',
                                    style: TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${widget.currentStepIndex + 1}/${widget.steps.length}',
                                style: const TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white12, height: 12),
                          // Title
                          Text(
                            step.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Text description
                          Text(
                            step.text,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: widget.onSkip,
                                child: const Text(
                                  'Skip Guide',
                                  style: TextStyle(
                                    color: Colors.white30,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              if (!step.requireAction)
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.cyanAccent,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    elevation: 2,
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: widget.onNext,
                                  child: Text(
                                    widget.currentStepIndex == widget.steps.length - 1
                                        ? 'FINISHED'
                                        : 'NEXT',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.cyanAccent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Colors.cyanAccent.withValues(alpha: 0.3)),
                                  ),
                                  child: const Text(
                                    'PERFORM TASK',
                                    style: TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);
}

  Offset _getSparkyArrowAnchor(BuildContext context) {
    final RenderBox? overlayBox = context.findRenderObject() as RenderBox?;
    final width = overlayBox?.hasSize == true ? overlayBox!.size.width : MediaQuery.of(context).size.width;
    final height = overlayBox?.hasSize == true ? overlayBox!.size.height : MediaQuery.of(context).size.height;
    // Sparky is at right: 16, bottom: 110, size: 90x110
    final hoverOffset = math.sin(_hoverController.value * math.pi * 2) * 8.0;
    return Offset(
      width - 16 - 45, // horizontal center of Sparky
      height - 110 - 55 + hoverOffset, // vertical center of Sparky
    );
  }
}

class _SparkyRobotPainter extends CustomPainter {
  final double blink;
  final double pulse;

  _SparkyRobotPainter({required this.blink, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Paints
    final bodyPaint = Paint()
      ..color = const Color(0xFF2E2E4A)
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final glowPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.35 + 0.15 * pulse)
      ..style = PaintingStyle.fill;

    // Draw Thruster Flame (oscillating orange flame)
    final flameHeight = 12 + 6 * pulse;
    final flamePath = Path()
      ..moveTo(cx - 8, cy + 30)
      ..lineTo(cx, cy + 30 + flameHeight)
      ..lineTo(cx + 8, cy + 30)
      ..close();
    canvas.drawPath(
        flamePath,
        Paint()
          ..color = Colors.orangeAccent
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        flamePath,
        Paint()
          ..color = Colors.yellowAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);

    // Draw Floating Support Ring
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 28), width: 44, height: 10),
      Paint()..color = const Color(0xFF1C1C30),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 28), width: 44, height: 10),
      outlinePaint,
    );

    // Antennas
    canvas.drawLine(Offset(cx - 15, cy - 25), Offset(cx - 24, cy - 42), outlinePaint);
    canvas.drawLine(Offset(cx + 15, cy - 25), Offset(cx + 24, cy - 42), outlinePaint);
    canvas.drawCircle(Offset(cx - 24, cy - 42), 4, Paint()..color = Colors.cyanAccent);
    canvas.drawCircle(Offset(cx + 24, cy - 42), 4, Paint()..color = Colors.cyanAccent);

    // Robot body base (metallic floating chassis)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 10), width: 48, height: 32),
        const Radius.circular(10),
      ),
      bodyPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 10), width: 48, height: 32),
        const Radius.circular(10),
      ),
      outlinePaint,
    );

    // Robot head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 12), width: 54, height: 36),
        const Radius.circular(12),
      ),
      bodyPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 12), width: 54, height: 36),
        const Radius.circular(12),
      ),
      outlinePaint,
    );

    // Matrix visor plate
    final visorRect = Rect.fromCenter(center: Offset(cx, cy - 12), width: 44, height: 20);
    canvas.drawRRect(
      RRect.fromRectAndRadius(visorRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF0F0F1B),
    );

    // Glowing Eyes (blinking state machine)
    final bool isBlinking = (blink > 0.85 && blink < 0.95);
    if (!isBlinking) {
      // Draw matrix dots for eyes
      canvas.drawCircle(Offset(cx - 10, cy - 12), 4.5, glowPaint);
      canvas.drawCircle(Offset(cx - 10, cy - 12), 2.5, Paint()..color = Colors.white);

      canvas.drawCircle(Offset(cx + 10, cy - 12), 4.5, glowPaint);
      canvas.drawCircle(Offset(cx + 10, cy - 12), 2.5, Paint()..color = Colors.white);
    } else {
      // Blinking (flat narrow horizontal lines)
      canvas.drawLine(
        Offset(cx - 14, cy - 12),
        Offset(cx - 6, cy - 12),
        Paint()
          ..color = Colors.cyanAccent
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        Offset(cx + 6, cy - 12),
        Offset(cx + 14, cy - 12),
        Paint()
          ..color = Colors.cyanAccent
          ..strokeWidth = 2,
      );
    }

    // Glowing chest core indicator
    canvas.drawCircle(
      Offset(cx, cy + 10),
      5 + 1.5 * pulse,
      glowPaint,
    );
    canvas.drawCircle(
      Offset(cx, cy + 10),
      3,
      Paint()..color = Colors.cyanAccent,
    );
  }

  @override
  bool shouldRepaint(_SparkyRobotPainter oldDelegate) =>
      oldDelegate.blink != blink || oldDelegate.pulse != pulse;
}

class _GlowingArrowPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final double pulse;

  _GlowingArrowPainter({
    required this.start,
    required this.end,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Calculate path
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);

    // Don't draw if target is too close
    if (dist < 80) return;

    // Draw curved path to target
    final controlPoint = Offset(
      start.dx + dx * 0.2,
      start.dy + dy * 0.8 - 40,
    );

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(controlPoint.dx, controlPoint.dy, end.dx, end.dy);

    // Draw glowing glow layer
    final glowPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.12 + 0.08 * pulse)
      ..strokeWidth = 6.0 + 3.0 * pulse
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final linePaint = Paint()
      ..color = Colors.cyanAccent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    // Draw Arrowhead at the end point
    final angle = math.atan2(end.dy - controlPoint.dy, end.dx - controlPoint.dx);
    const arrowSize = 12.0;

    final arrowPath = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - arrowSize * math.cos(angle - math.pi / 6),
        end.dy - arrowSize * math.sin(angle - math.pi / 6),
      )
      ..lineTo(
        end.dx - arrowSize * math.cos(angle + math.pi / 6),
        end.dy - arrowSize * math.sin(angle + math.pi / 6),
      )
      ..close();

    canvas.drawPath(
        arrowPath,
        Paint()
          ..color = Colors.cyanAccent
          ..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_GlowingArrowPainter oldDelegate) =>
      oldDelegate.start != start || oldDelegate.end != end || oldDelegate.pulse != pulse;
}

class _CutoutPainter extends CustomPainter {
  final Rect? cutoutRect;
  final bool noDim;

  _CutoutPainter({this.cutoutRect, this.noDim = false});

  @override
  void paint(Canvas canvas, Size size) {
    if (noDim) return;
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.55);
    if (cutoutRect == null) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }

    final cutout = cutoutRect!.inflate(6);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(cutout, const Radius.circular(14)),
          ),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CutoutPainter oldDelegate) =>
      oldDelegate.cutoutRect != cutoutRect || oldDelegate.noDim != noDim;
}

class CutoutBarrier extends SingleChildRenderObjectWidget {
  final Rect? cutoutRect;
  final List<Rect> blockedRects;
  final bool allowFullInteraction;
  const CutoutBarrier({
    super.key,
    required this.cutoutRect,
    this.blockedRects = const [],
    this.allowFullInteraction = false,
    super.child,
  });

  @override
  RenderCutoutBarrier createRenderObject(BuildContext context) {
    return RenderCutoutBarrier(cutoutRect, blockedRects, allowFullInteraction);
  }

  @override
  void updateRenderObject(BuildContext context, RenderCutoutBarrier renderObject) {
    renderObject.cutoutRect = cutoutRect;
    renderObject.blockedRects = blockedRects;
    renderObject.allowFullInteraction = allowFullInteraction;
  }
}

class RenderCutoutBarrier extends RenderProxyBox {
  Rect? _cutoutRect;
  List<Rect> _blockedRects;
  bool _allowFullInteraction;
  RenderCutoutBarrier(this._cutoutRect, this._blockedRects, this._allowFullInteraction);

  Rect? get cutoutRect => _cutoutRect;
  set cutoutRect(Rect? value) {
    if (_cutoutRect != value) {
      _cutoutRect = value;
      markNeedsPaint();
    }
  }

  List<Rect> get blockedRects => _blockedRects;
  set blockedRects(List<Rect> value) {
    _blockedRects = value;
    markNeedsPaint();
  }

  bool get allowFullInteraction => _allowFullInteraction;
  set allowFullInteraction(bool value) {
    if (_allowFullInteraction != value) {
      _allowFullInteraction = value;
      markNeedsPaint();
    }
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // 1. Let the overlay UI elements (dialog bubble, Next/Skip buttons) handle touches first
    final bool hitChild = super.hitTest(result, position: position);
    if (hitChild) {
      return true;
    }

    // 2. If full interaction is allowed, pass everything else through
    if (_allowFullInteraction) {
      return false;
    }

    // 3. If touch is on the active target, pass it through
    if (_cutoutRect != null && _cutoutRect!.inflate(6).contains(position)) {
      return false;
    }

    // 4. If touch hits a blocked rect, absorb it!
    for (final rect in _blockedRects) {
      if (rect.contains(position)) {
        return true;
      }
    }

    // 5. Otherwise, pass it through (allows interacting with canvas, components, zoom, pan, etc.)
    return false;
  }
}
