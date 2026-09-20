import 'dart:ui';
import 'package:flutter/material.dart';

class TutorialStep {
  final String title;
  final String description;
  final GlobalKey? targetKey;
  final Alignment cardAlignment;

  const TutorialStep({
    required this.title,
    required this.description,
    this.targetKey,
    this.cardAlignment = Alignment.center,
  });
}

class TutorialOverlayWidget extends StatefulWidget {
  final List<TutorialStep> steps;
  final VoidCallback onComplete;
  final VoidCallback onSkip;

  const TutorialOverlayWidget({
    super.key,
    required this.steps,
    required this.onComplete,
    required this.onSkip,
  });

  @override
  State<TutorialOverlayWidget> createState() => _TutorialOverlayWidgetState();
}

class _TutorialOverlayWidgetState extends State<TutorialOverlayWidget>
    with SingleTickerProviderStateMixin {
  int _currentStepIndex = 0;
  Rect? _cutoutRect;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _calculateCutout());
  }

  @override
  void didUpdateWidget(covariant TutorialOverlayWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _calculateCutout();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _calculateCutout() {
    if (_currentStepIndex >= widget.steps.length) return;
    final targetKey = widget.steps[_currentStepIndex].targetKey;
    if (targetKey == null || targetKey.currentContext == null) {
      setState(() {
        _cutoutRect = null;
      });
      return;
    }

    final RenderBox renderBox =
        targetKey.currentContext!.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    setState(() {
      _cutoutRect = position & size;
    });
  }

  void _nextStep() {
    if (_currentStepIndex < widget.steps.length - 1) {
      _animationController.reverse().then((_) {
        setState(() {
          _currentStepIndex++;
          _calculateCutout();
        });
        _animationController.forward();
      });
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentStepIndex >= widget.steps.length) return const SizedBox.shrink();
    final step = widget.steps[_currentStepIndex];

    // Recalculate cutout in case layout changed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final key = step.targetKey;
      if (key != null && key.currentContext != null) {
        final RenderBox renderBox =
            key.currentContext!.findRenderObject() as RenderBox;
        final position = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        final newRect = position & size;
        if (_cutoutRect != newRect) {
          setState(() {
            _cutoutRect = newRect;
          });
        }
      }
    });

    return Stack(
      children: [
        // Darkened background with circular/rounded cutout
        Positioned.fill(
          child: CustomPaint(
            painter: CutoutPainter(cutoutRect: _cutoutRect),
          ),
        ),

        // Glowing border around highlight area
        if (_cutoutRect != null)
          Positioned.fromRect(
            rect: _cutoutRect!.inflate(8),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _animationController,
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
                          color: Colors.cyanAccent.withValues(alpha: 0.3 * _fadeAnimation.value),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

        // Explanatory card
        Align(
          alignment: step.cardAlignment,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161628).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white12,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header step index + skip
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.cyanAccent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'STEP ${_currentStepIndex + 1}/${widget.steps.length}',
                                  style: const TextStyle(
                                    color: Colors.cyanAccent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: widget.onSkip,
                                child: const Text(
                                  'Skip Tour',
                                  style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Title
                          Text(
                            step.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Description
                          Text(
                            step.description,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.cyanAccent,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  elevation: 4,
                                ),
                                onPressed: _nextStep,
                                child: Text(
                                  _currentStepIndex == widget.steps.length - 1
                                      ? 'GOT IT'
                                      : 'NEXT',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CutoutPainter extends CustomPainter {
  final Rect? cutoutRect;
  final double padding;

  CutoutPainter({this.cutoutRect, this.padding = 8.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.75);
    if (cutoutRect == null) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }

    final cutout = cutoutRect!.inflate(padding);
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
  bool shouldRepaint(CutoutPainter oldDelegate) =>
      cutoutRect != oldDelegate.cutoutRect || padding != oldDelegate.padding;
}
