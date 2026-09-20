import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'main_menu_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // ── Animation controllers ──────────────────────────────────────────
  late final AnimationController _ctrl;
  late final Animation<double>   _fadeLogo;
  late final Animation<double>   _scaleAnim;
  late final Animation<double>   _fadeTitle;
  late final Animation<double>   _fadeOut;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );

    // Logo fades + scales in during 0–0.45
    _fadeLogo = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _scaleAnim = Tween<double>(begin: 0.60, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
      ),
    );

    // Title and terminal console fade in during 0.25–0.65
    _fadeTitle = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.25, 0.65, curve: Curves.easeIn),
    );

    // Everything fades out during 0.82–1.0
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.82, 1.00, curve: Curves.easeOut),
      ),
    );

    // Start animation, then navigate
    _ctrl.forward().then((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondary) => const MainMenuScreen(),
          transitionsBuilder: (context, anim, secondary, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060614),
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeOut.value,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double screenHeight = constraints.maxHeight;
                final bool isShortScreen = screenHeight < 680;

                // Adjust spacing and sizes based on screen height to prevent overlap
                final double ringsSize = isShortScreen ? 160.0 : 220.0;
                final double logoSize = isShortScreen ? 90.0 : 130.0;
                final double topSpacer = isShortScreen ? 16.0 : 36.0;
                final double midSpacer = isShortScreen ? 6.0 : 8.0;
                final double botSpacer = isShortScreen ? 16.0 : 32.0;
                final double consoleSpacer = isShortScreen ? 16.0 : 30.0;
                final double titleFontSize = isShortScreen ? 28.0 : 36.0;
                final double subTitleFontSize = isShortScreen ? 11.0 : 13.0;

                return Stack(
                  children: [
                    // ── Animated Grid and Circuit Traces Background ──────
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SplashGridPainter(progress: _ctrl.value),
                      ),
                    ),

                    // ── Deep space ambient ambient glows ─────────────────
                    Center(
                      child: Container(
                        width: (isShortScreen ? 280 : 380) * _fadeLogo.value,
                        height: (isShortScreen ? 280 : 380) * _fadeLogo.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.cyanAccent.withValues(alpha: 0.15 * _fadeLogo.value),
                              Colors.purpleAccent.withValues(alpha: 0.05 * _fadeLogo.value),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // ── Centre content ─────────────────────────────────
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Rotating Tech HUD rings + Centered Logo
                              Opacity(
                                opacity: _fadeLogo.value,
                                child: Transform.scale(
                                  scale: _scaleAnim.value,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      // Outer rotating ring (Clockwise)
                                      Transform.rotate(
                                        angle: _ctrl.value * 2 * math.pi,
                                        child: CustomPaint(
                                          painter: _HUDRingPainter(
                                            color: Colors.cyanAccent.withValues(alpha: 0.4),
                                            radius: ringsSize * 0.36,
                                            dashWidth: isShortScreen ? 9 : 12,
                                            dashSpace: isShortScreen ? 6 : 8,
                                          ),
                                          size: Size(ringsSize * 0.9, ringsSize * 0.9),
                                        ),
                                      ),
                                      // Inner rotating ring (Counter-clockwise)
                                      Transform.rotate(
                                        angle: -_ctrl.value * 2.8 * math.pi,
                                        child: CustomPaint(
                                          painter: _HUDRingPainter(
                                            color: Colors.purpleAccent.withValues(alpha: 0.3),
                                            radius: ringsSize * 0.42,
                                            dashWidth: isShortScreen ? 18 : 24,
                                            dashSpace: isShortScreen ? 9 : 12,
                                          ),
                                          size: Size(ringsSize, ringsSize),
                                        ),
                                      ),
                                      // Interactive Pulsing & Rippling Logo
                                      _InteractiveLogoWidget(
                                        logoSize: logoSize,
                                        isShortScreen: isShortScreen,
                                        fadeLogoValue: _fadeLogo.value,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: topSpacer),

                              // "ESP32" tag line
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: Text(
                                  'ESP32',
                                  style: TextStyle(
                                    color: Colors.cyanAccent,
                                    fontSize: isShortScreen ? 11 : 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 10 + (1.0 - _ctrl.value) * 6,
                                    shadows: [
                                      Shadow(
                                        color: Colors.cyanAccent.withValues(alpha: 0.8),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: midSpacer),

                              // "PUZZLE LAB" main title
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: Text(
                                  'PUZZLE LAB',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: titleFontSize,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4 + (1.0 - _ctrl.value) * 4,
                                    shadows: [
                                      Shadow(
                                        color: Colors.cyanAccent.withValues(alpha: 0.5),
                                        blurRadius: 18,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 10),

                              // Sub-tag
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: Text(
                                  'Build · Code · Simulate',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.38),
                                    fontSize: subTitleFontSize,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),

                              SizedBox(height: botSpacer),

                              // Loading dots
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: _LoadingDots(progress: _ctrl.value),
                              ),

                              SizedBox(height: consoleSpacer),

                              // Translucent Boot Console/Terminal
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                  width: 340,
                                  height: isShortScreen ? 102 : 114,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.12)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (_ctrl.value > 0.30)
                                        _buildConsoleLine('[SYSTEM] Booting ESP32 Puzzle Lab Core...'),
                                      if (_ctrl.value > 0.42) ...[
                                        const SizedBox(height: 4),
                                        _buildConsoleLine('[SYSTEM] Mount flash partition (SRAM 520KB)... OK'),
                                      ],
                                      if (_ctrl.value > 0.54) ...[
                                        const SizedBox(height: 4),
                                        _buildConsoleLine('[SYSTEM] Initialize capacitive Touch & ADC lines... OK'),
                                      ],
                                      if (_ctrl.value > 0.66) ...[
                                        const SizedBox(height: 4),
                                        _buildConsoleLine('[SYSTEM] Load logic puzzles databases... OK'),
                                      ],
                                      if (_ctrl.value > 0.78) ...[
                                        const SizedBox(height: 4),
                                        _buildConsoleLine('[SYSTEM] Launching cyber laboratory menu... READY'),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Opacity(
                                opacity: _fadeTitle.value,
                                child: Text(
                                  'by VoltCode',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 1.5,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildConsoleLine(String text) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.cyanAccent,
        fontFamily: 'monospace',
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

// ── Animated loading dots ─────────────────────────────────────────────────
class _LoadingDots extends StatelessWidget {
  final double progress;
  const _LoadingDots({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final double phase = (progress * 3.0 - i).clamp(0.0, 1.0);
        final double size  = 6.0 + 4.0 * (phase < 0.5 ? phase * 2 : (1.0 - phase) * 2);
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width:  size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.cyanAccent.withValues(alpha: 0.4 + 0.6 * phase),
          ),
        );
      }),
    );
  }
}

// ── Rotating HUD Ring Painter ─────────────────────────────────────────────
class _HUDRingPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dashWidth;
  final double dashSpace;

  _HUDRingPainter({
    required this.color,
    required this.radius,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double perimeter = 2 * math.pi * radius;
    final int dashCount = (perimeter / (dashWidth + dashSpace)).floor();
    if (dashCount <= 0) return;
    
    final double angleStep = 2 * math.pi / dashCount;
    final double dashAngle = angleStep * (dashWidth / (dashWidth + dashSpace));

    for (int i = 0; i < dashCount; i++) {
      final double startAngle = i * angleStep;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HUDRingPainter old) =>
      old.color != color || old.radius != radius || old.dashWidth != dashWidth || old.dashSpace != dashSpace;
}

// ── Circuit grid background ───────────────────────────────────────────────
class _SplashGridPainter extends CustomPainter {
  final double progress;
  _SplashGridPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Draw background grid
    final paint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const step = 40.0;
    for (double x = 0; x < w; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), paint);
    }
    for (double y = 0; y < h; y += step) {
      canvas.drawLine(Offset(0, y), Offset(w, y), paint);
    }
    
    final dotPaint = Paint()..color = Colors.cyanAccent.withValues(alpha: 0.08);
    for (double x = 0; x < w; x += step) {
      for (double y = 0; y < h; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }

    // Draw circuit traces (2 on left, 2 on right)
    final tracePaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    
    final padPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    // Helper to draw trace path and pad at start/end
    void drawTrace(List<Offset> points) {
      final path = Path();
      if (points.isNotEmpty) {
        path.moveTo(points.first.dx, points.first.dy);
        for (int i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }
        canvas.drawPath(path, tracePaint);
        // Solder pads
        canvas.drawCircle(points.first, 3.5, padPaint);
        canvas.drawCircle(points.last, 3.5, padPaint);
        
        // Draw moving electric charge pulse along the trace
        _drawChargePulse(canvas, points);
      }
    }

    // Top-Left Trace
    drawTrace([
      Offset(0, h * 0.25),
      Offset(w * 0.25, h * 0.25),
      Offset(w * 0.32, h * 0.35),
      Offset(w * 0.40, h * 0.35),
    ]);

    // Bottom-Left Trace
    drawTrace([
      Offset(0, h * 0.70),
      Offset(w * 0.20, h * 0.70),
      Offset(w * 0.28, h * 0.58),
      Offset(w * 0.38, h * 0.58),
    ]);

    // Top-Right Trace
    drawTrace([
      Offset(w, h * 0.25),
      Offset(w * 0.75, h * 0.25),
      Offset(w * 0.68, h * 0.35),
      Offset(w * 0.60, h * 0.35),
    ]);

    // Bottom-Right Trace
    drawTrace([
      Offset(w, h * 0.70),
      Offset(w * 0.80, h * 0.70),
      Offset(w * 0.72, h * 0.58),
      Offset(w * 0.62, h * 0.58),
    ]);

    // Scanning Laser Line
    final double laserY = h * progress;
    final laserPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.cyanAccent.withValues(alpha: 0.0),
          Colors.cyanAccent.withValues(alpha: 0.25),
          Colors.cyanAccent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, laserY - 20, w, 40));
    canvas.drawRect(Rect.fromLTWH(0, laserY - 20, w, 40), laserPaint);
    canvas.drawLine(
      Offset(0, laserY),
      Offset(w, laserY),
      Paint()..color = Colors.cyanAccent.withValues(alpha: 0.5)..strokeWidth = 1.5,
    );
  }

  void _drawChargePulse(Canvas canvas, List<Offset> points) {
    if (points.isEmpty) return;
    
    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    try {
      final metrics = path.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final metric = metrics.first;
        final double pulseRatio = (progress * 3.0) % 1.0;
        final tangent = metric.getTangentForOffset(metric.length * pulseRatio);
        if (tangent != null) {
          final pos = tangent.position;
          final dotPaint = Paint()
            ..color = Colors.cyanAccent
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
          canvas.drawCircle(pos, 4.0, dotPaint);
          
          canvas.drawCircle(
            pos,
            10.0,
            Paint()..color = Colors.cyanAccent.withValues(alpha: 0.35)..style = PaintingStyle.fill,
          );
        }
      }
    } catch (_) {
      // Fallback
    }
  }

  @override
  bool shouldRepaint(_SplashGridPainter old) => old.progress != progress;
}

// ── Interactive Pulsing & Rippling Logo Widget ────────────────────────────────
class _InteractiveLogoWidget extends StatefulWidget {
  final double logoSize;
  final bool isShortScreen;
  final double fadeLogoValue;

  const _InteractiveLogoWidget({
    required this.logoSize,
    required this.isShortScreen,
    required this.fadeLogoValue,
  });

  @override
  State<_InteractiveLogoWidget> createState() => _InteractiveLogoWidgetState();
}

class _InteractiveLogoWidgetState extends State<_InteractiveLogoWidget>
    with TickerProviderStateMixin {
  late final AnimationController _hoverPulseCtrl;
  late final AnimationController _rippleCtrl;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _hoverPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _rippleCtrl.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _hoverPulseCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _triggerRipple() {
    if (_rippleCtrl.isAnimating) {
      _rippleCtrl.stop();
    }
    _rippleCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final double pulseScale = 1.0 + 0.03 * _hoverPulseCtrl.value + (_isHovered ? 0.04 : 0.0);
    final double glowIntensity = 0.35 + 0.15 * _hoverPulseCtrl.value + (_isHovered ? 0.25 : 0.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: _triggerRipple,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // ── Emitted Ripple Waves ─────────────────────────────────────────
            if (_rippleCtrl.isAnimating)
              ...List.generate(2, (index) {
                final double progress = (_rippleCtrl.value - index * 0.3).clamp(0.0, 1.0);
                if (progress <= 0.0 || progress >= 1.0) return const SizedBox.shrink();

                final double rippleSize = widget.logoSize + progress * 160.0;
                final double opacity = (1.0 - progress) * 0.6 * widget.fadeLogoValue;

                return IgnorePointer(
                  child: Container(
                    width: rippleSize,
                    height: rippleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: index == 0
                            ? Colors.cyanAccent.withValues(alpha: opacity)
                            : Colors.purpleAccent.withValues(alpha: opacity),
                        width: 2.0 - progress * 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (index == 0 ? Colors.cyanAccent : Colors.purpleAccent)
                              .withValues(alpha: opacity * 0.5),
                          blurRadius: 10 + progress * 20,
                          spreadRadius: 1 + progress * 4,
                        ),
                      ],
                    ),
                  ),
                );
              }),

            // ── Interactive Pulsing Logo ─────────────────────────────────────
            AnimatedScale(
              scale: pulseScale,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: Container(
                width: widget.logoSize,
                height: widget.logoSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0A1128),
                  border: Border.all(
                    color: Colors.cyanAccent.withValues(
                        alpha: (0.8 + (_isHovered ? 0.2 : 0.0)) * widget.fadeLogoValue),
                    width: widget.isShortScreen ? 1.8 : 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withValues(
                          alpha: glowIntensity * widget.fadeLogoValue),
                      blurRadius: widget.isShortScreen ? 25 : 40,
                      spreadRadius: widget.isShortScreen ? 5 : 8,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/icons/icon-1.jpeg',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
