import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_state.dart';
import '../services/audio_service.dart';
import 'settings_screen.dart';
import 'workspace_screen.dart';
import 'simulation_screen.dart'; // contains LevelSelectScreen
import 'knowledge_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  MainMenuScreen — premium animated main menu
// ═══════════════════════════════════════════════════════════════════════════
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin {
  // ── Master entrance controller ──────────────────────────────────────
  late final AnimationController _entranceCtrl;

  // ── Continuous animations ──────────────────────────────────────────
  late final AnimationController _pulseCtrl;       // logo glow pulse
  late final AnimationController _ringCtrl;        // rotating ring

  // ── Staggered button animations ─────────────────────────────────────
  late final Animation<double> _logoFade;
  late final Animation<Offset> _logoSlide;
  late final List<Animation<double>> _btnFades;
  late final List<Animation<Offset>> _btnSlides;
  late final Animation<double> _coinFade;
  late final Animation<Offset> _coinSlide;

  // ── Achievement popup queue ─────────────────────────────────────────
  final List<String> _pendingAchievements = [];
  String? _currentPopupId;

  @override
  void initState() {
    super.initState();

    // ── Entrance (one-shot) ─────────────────────────────────────────
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..forward();

    // Logo: 0.0 → 0.30
    _logoFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.0, 0.30, curve: Curves.easeOut)),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic)),
    );

    // Buttons: staggered from 0.25 → 0.85 (3 buttons)
    _btnFades = List.generate(3, (i) {
      final start = 0.25 + i * 0.09;
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _entranceCtrl, curve: Interval(start, (start + 0.18).clamp(0, 1), curve: Curves.easeOut)),
      );
    });
    _btnSlides = List.generate(3, (i) {
      final start = 0.25 + i * 0.09;
      return Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
        CurvedAnimation(parent: _entranceCtrl, curve: Interval(start, (start + 0.22).clamp(0, 1), curve: Curves.easeOutCubic)),
      );
    });

    // Coin badge: 0.80 → 1.0
    _coinFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.80, 1.0, curve: Curves.easeOut)),
    );
    _coinSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.80, 1.0, curve: Curves.easeOutCubic)),
    );

    // ── Continuous animations ───────────────────────────────────────
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _ringCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _pulseCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  // ── Navigation ─────────────────────────────────────────────────────
  void _goToLevels() => Navigator.push(context, _route(const LevelSelectScreen()));
  void _goToKnowledge() => Navigator.push(context, _route(const KnowledgeScreen()));
  void _goToSettings() => Navigator.push(context, _route(const SettingsScreen()));

  static PageRoute _route(Widget page) => PageRouteBuilder(
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) => FadeTransition(
      opacity: animation,
      child: child,
    ),
    transitionDuration: const Duration(milliseconds: 300),
  );

  // ── Build ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07071A),
      body: Stack(
        children: [
          // ── Static circuit grid ──────────────────────────────────
          const Positioned.fill(
            child: CustomPaint(
              painter: _StaticGridPainter(),
            ),
          ),

          // ── Glow orb behind logo ────────────────────────────────
          Center(
            child: AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, child) {
                final v = Tween<double>(begin: 0.85, end: 1.0)
                    .evaluate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
                return Container(
                  width: 380 * v,
                  height: 380 * v,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.cyanAccent.withValues(alpha: 0.12 * v),
                        Colors.deepPurple.withValues(alpha: 0.04),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Main content ────────────────────────────────────────
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const SizedBox(height: 12),

                          // ── Logo (animated entrance) ───────────────────────
                          SlideTransition(
                            position: _logoSlide,
                            child: FadeTransition(
                              opacity: _logoFade,
                              child: _buildLogo(),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // ── Buttons (staggered entrance) ───────────────────
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Column(
                              children: [
                                _staggeredButton(0, 'START', Icons.play_arrow_rounded, Colors.cyanAccent, _goToLevels),
                                const SizedBox(height: 12),
                                _staggeredButton(1, 'KNOWLEDGE BANK', Icons.menu_book_rounded, Colors.greenAccent, _goToKnowledge),
                                const SizedBox(height: 12),
                                _staggeredButton(2, 'SETTINGS', Icons.settings_rounded, Colors.white60, _goToSettings),
                              ],
                            ),
                          ),

                          const Spacer(),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _staggeredButton(int i, String label, IconData icon, Color color, VoidCallback onTap) {
    return SlideTransition(
      position: _btnSlides[i],
      child: FadeTransition(
        opacity: _btnFades[i],
        child: _MenuButton(label: label, icon: icon, color: color, onTap: onTap),
      ),
    );
  }

  // ── Logo with rotating ring ──────────────────────────────────────
  Widget _buildLogo() {
    return Column(
      children: [
        SizedBox(
          width: 130, height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rotating dashed ring
              AnimatedBuilder(
                animation: _ringCtrl,
                builder: (context, child) => Transform.rotate(
                  angle: _ringCtrl.value * 2 * math.pi,
                  child: CustomPaint(
                    size: const Size(130, 130),
                    painter: _DashedRingPainter(
                      color: Colors.cyanAccent.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
              // Logo circle
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, child) {
                  final v = Tween<double>(begin: 0.85, end: 1.0)
                      .evaluate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
                  return Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0D1B2A),
                      border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.6), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.25 * v),
                          blurRadius: 40,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.developer_board, color: Colors.cyanAccent, size: 52),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Title with shimmer
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.cyanAccent, Colors.white, Colors.cyanAccent],
            stops: [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: const Text(
            'ESP32',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 10,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'PUZZLE LAB',
          style: TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        // Animated subtitle
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (context, child) {
            final v = Tween<double>(begin: 0.35, end: 0.55)
                .evaluate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
            return Text(
              'Build · Code · Simulate',
              style: TextStyle(
                color: Colors.white.withValues(alpha: v),
                fontSize: 13,
                letterSpacing: 2,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCoinBadge() {
    return Consumer<GameState>(
      builder: (context, gs, child) => AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (context, child) {
          final v = Tween<double>(begin: 0.9, end: 1.0)
              .evaluate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
          return Transform.scale(
            scale: v,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Streak badge
                if (gs.streakCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: Colors.deepOrangeAccent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.deepOrangeAccent.withValues(alpha: 0.4)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_fire_department, color: Colors.deepOrangeAccent, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${gs.streakCount}',
                        style: const TextStyle(
                            color: Colors.deepOrangeAccent, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ]),
                  ),
                // Coin badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.1 * v),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on, color: Colors.amber, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '${gs.totalCoins} coins',
                        style: const TextStyle(
                            color: Colors.amber, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

}


// ═══════════════════════════════════════════════════════════════════════════
//  Menu button with hover/press animations
// ═══════════════════════════════════════════════════════════════════════════
class _MenuButton extends StatefulWidget {
  final String   label;
  final IconData icon;
  final Color    color;
  final VoidCallback onTap;

  const _MenuButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<_MenuButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _hoverCtrl;

  @override
  void initState() {
    super.initState();
    _hoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void dispose() {
    _hoverCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _hoverCtrl.forward(),
      onExit: (_) => _hoverCtrl.reverse(),
      child: GestureDetector(
        onTapDown:   (d) => setState(() => _pressed = true),
        onTapUp:     (d) { setState(() => _pressed = false); AudioService.play('click.mp3'); widget.onTap(); },
        onTapCancel: ()  => setState(() => _pressed = false),
        child: AnimatedBuilder(
          animation: _hoverCtrl,
          builder: (context, child) {
            final hoverV = _hoverCtrl.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: double.infinity,
              height: 50,
              transform: Matrix4.diagonal3Values(
                _pressed ? 0.96 : (1.0 + 0.03 * hoverV),
                _pressed ? 0.96 : (1.0 + 0.03 * hoverV),
                1.0,
              ),
              transformAlignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    widget.color.withValues(alpha: _pressed ? 0.22 : (0.05 + 0.04 * hoverV)),
                    widget.color.withValues(alpha: _pressed ? 0.28 : (0.09 + 0.12 * hoverV)),
                    widget.color.withValues(alpha: _pressed ? 0.22 : (0.05 + 0.04 * hoverV)),
                  ],
                  stops: [0.0, (0.3 + 0.4 * hoverV).clamp(0.0, 1.0), 1.0],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.color.withValues(
                      alpha: _pressed ? 0.95 : (0.45 + 0.35 * hoverV)),
                  width: 1.5 + 0.5 * hoverV,
                ),
                boxShadow: _pressed
                    ? []
                    : [
                        BoxShadow(
                          color: widget.color.withValues(
                              alpha: 0.12 + 0.18 * hoverV),
                          blurRadius: 18 + 12 * hoverV,
                          spreadRadius: 2 + 2 * hoverV,
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, color: widget.color, size: 22),
                  const SizedBox(width: 12),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.color,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Static circuit grid
// ═══════════════════════════════════════════════════════════════════════════
class _StaticGridPainter extends CustomPainter {
  const _StaticGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.cyanAccent.withValues(alpha: 0.04)
      ..strokeWidth = 1;

    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(_StaticGridPainter old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Dashed ring painter (rotating around logo)
// ═══════════════════════════════════════════════════════════════════════════
class _DashedRingPainter extends CustomPainter {
  final Color color;
  _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    const segments = 16;
    const gapAngle = math.pi / 24;
    const segAngle = (2 * math.pi / segments) - gapAngle;

    for (int i = 0; i < segments; i++) {
      final startAngle = i * (segAngle + gapAngle);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        segAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => old.color != color;
}
