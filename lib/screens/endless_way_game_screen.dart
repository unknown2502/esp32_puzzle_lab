import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_engine.dart';
import '../models/terrain_state.dart';

// ─── Normalised player X (must match game_engine.dart) ───────────────────────
const double _kPlayerX   = 0.12;
const double _kGroundY   = 0.72;
const double _kPlayerW   = 0.08; // width  as fraction of screen width
const double _kPlayerH   = 0.10; // height as fraction of screen height

class EndlessWayGameScreen extends StatefulWidget {
  const EndlessWayGameScreen({super.key});
  @override
  State<EndlessWayGameScreen> createState() => _EndlessWayGameScreenState();
}

class _EndlessWayGameScreenState extends State<EndlessWayGameScreen>
    with SingleTickerProviderStateMixin {
  late final GameEngine _engine;
  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _bgAnim = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
    _engine = GameEngine(onGameOver: _onGameOver);
    _engine.start();
  }

  void _onGameOver() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _GameOverDialog(engine: _engine),
    );
  }

  @override
  void dispose() {
    _bgAnim.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ChangeNotifierProvider.value(
        value: _engine,
        child: AnimatedBuilder(
          animation: _bgAnim,
          builder: (_, __) => Stack(
            children: [
              // ── Background ──────────────────────────────────────────────
              Positioned.fill(child: _Background(anim: _bgAnim)),
              // ── Ground / water / clouds layer ───────────────────────────
              Positioned.fill(child: _TerrainLayer(anim: _bgAnim)),
              // ── Coins ───────────────────────────────────────────────────
              Positioned.fill(child: _CoinLayer()),
              // ── Obstacles ───────────────────────────────────────────────
              Positioned.fill(child: _ObstacleLayer()),
              // ── Player vehicle ──────────────────────────────────────────
              Positioned.fill(child: _PlayerLayer()),
              // ── HUD ─────────────────────────────────────────────────────
              Positioned.fill(child: _HUD()),
              // ── Control buttons ─────────────────────────────────────────
              Positioned.fill(child: _Controls()),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Background — sky / city / ocean gradient that animates
// ═══════════════════════════════════════════════════════════════════════════════
class _Background extends StatelessWidget {
  final Animation<double> anim;
  const _Background({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) {
        List<Color> skyColors;
        switch (engine.currentTerrain) {
          case Terrain.air:
            skyColors = [const Color(0xFF0D0033), const Color(0xFF1A0080),
                         const Color(0xFF4A00D4), const Color(0xFF7B2FFF)];
            break;
          case Terrain.water:
            skyColors = [const Color(0xFF001233), const Color(0xFF023E8A),
                         const Color(0xFF0096C7), const Color(0xFF48CAE4)];
            break;
          default: // road
            skyColors = [const Color(0xFF0A0A1A), const Color(0xFF1A1A3A),
                         const Color(0xFF2D4A8A), const Color(0xFF4A7EC7)];
        }
        return AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: skyColors,
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Terrain layer — scrolling ground / ocean surface / clouds
// ═══════════════════════════════════════════════════════════════════════════════
class _TerrainLayer extends StatelessWidget {
  final Animation<double> anim;
  const _TerrainLayer({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) => CustomPaint(
        painter: _TerrainPainter(engine.currentTerrain, anim.value),
      ),
    );
  }
}

class _TerrainPainter extends CustomPainter {
  final Terrain terrain;
  final double  scroll; // 0.0 – 1.0 looping

  _TerrainPainter(this.terrain, this.scroll);

  @override
  void paint(Canvas canvas, Size sz) {
    switch (terrain) {
      case Terrain.road:
        _paintRoad(canvas, sz);
        break;
      case Terrain.air:
        _paintSky(canvas, sz);
        break;
      case Terrain.water:
        _paintWater(canvas, sz);
        break;
    }
  }

  void _paintRoad(Canvas canvas, Size sz) {
    final groundY = sz.height * _kGroundY;

    // ── dirt/grass strip ──────────────────────────────────────────────────────
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF1B5E20), const Color(0xFF0D3B0D)],
        ).createShader(Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY)),
    );

    // ── road surface ──────────────────────────────────────────────────────────
    final roadTop  = groundY;
    final roadH    = sz.height * 0.12;
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop, sz.width, roadH),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF37474F), const Color(0xFF263238)],
        ).createShader(Rect.fromLTWH(0, roadTop, sz.width, roadH)),
    );

    // ── dashed centre line ────────────────────────────────────────────────────
    final dashPaint = Paint()..color = const Color(0xFFFFEB3B)..strokeWidth = 3;
    final dashY     = roadTop + roadH * 0.5;
    final offset    = (scroll * sz.width * 2) % 60;
    for (double x = -60 + offset; x < sz.width + 60; x += 60) {
      canvas.drawLine(Offset(x, dashY), Offset(x + 30, dashY), dashPaint);
    }

    // ── sky gradient strip (upper half) ───────────────────────────────────────
    // already handled by background
  }

  void _paintSky(Canvas canvas, Size sz) {
    // Scrolling clouds
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.15);
    final positions  = [0.15, 0.32, 0.55, 0.78, 0.95];
    final heights    = [0.12, 0.22, 0.08, 0.18, 0.25];
    for (int i = 0; i < positions.length; i++) {
      final x = ((positions[i] - scroll * 0.4) % 1.2 - 0.1) * sz.width;
      final y = heights[i] * sz.height;
      _drawCloud(canvas, Offset(x, y), sz.width * 0.12, cloudPaint);
    }

    // Ground floor below sky (thin strip)
    final groundY = sz.height * _kGroundY;
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF4A148C), const Color(0xFF12005E)],
        ).createShader(Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY)),
    );
  }

  void _drawCloud(Canvas c, Offset pos, double r, Paint p) {
    c.drawCircle(pos, r * 0.7, p);
    c.drawCircle(pos.translate(r * 0.6, r * 0.2), r * 0.55, p);
    c.drawCircle(pos.translate(-r * 0.6, r * 0.2), r * 0.5, p);
  }

  void _paintWater(Canvas canvas, Size sz) {
    final groundY = sz.height * _kGroundY;

    // ── Ocean body ────────────────────────────────────────────────────────────
    canvas.drawRect(
      Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0xFF0277BD), const Color(0xFF01579B), const Color(0xFF002171)],
        ).createShader(Rect.fromLTWH(0, groundY, sz.width, sz.height - groundY)),
    );

    // ── Animated wave crest ───────────────────────────────────────────────────
    final wavePaint = Paint()..color = const Color(0xFF4FC3F7).withValues(alpha: 0.6)
                              ..strokeWidth = 3
                              ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(0, groundY);
    for (double x = 0; x <= sz.width; x += 4) {
      final y = groundY +
          math.sin((x / sz.width * math.pi * 4) + scroll * math.pi * 2) * 6;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(_TerrainPainter old) =>
      old.terrain != terrain || old.scroll != scroll;
}

// ═══════════════════════════════════════════════════════════════════════════════
// Player Layer — cartoon car / plane / ship
// ═══════════════════════════════════════════════════════════════════════════════
class _PlayerLayer extends StatelessWidget {
  const _PlayerLayer();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) => CustomPaint(
        painter: _PlayerPainter(engine.playerY, engine.currentTerrain),
      ),
    );
  }
}

class _PlayerPainter extends CustomPainter {
  final double  playerY;
  final Terrain terrain;
  _PlayerPainter(this.playerY, this.terrain);

  @override
  void paint(Canvas canvas, Size sz) {
    final cx = sz.width  * _kPlayerX;
    final cy = sz.height * playerY;
    final w  = sz.width  * _kPlayerW;
    final h  = sz.height * _kPlayerH;

    switch (terrain) {
      case Terrain.road:
        _drawCar(canvas, cx, cy, w, h);
        break;
      case Terrain.air:
        _drawPlane(canvas, cx, cy, w, h);
        break;
      case Terrain.water:
        _drawShip(canvas, cx, cy, w, h);
        break;
    }
  }

  // ── Cartoon Car ─────────────────────────────────────────────────────────────
  void _drawCar(Canvas c, double cx, double cy, double w, double h) {
    // Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: w * 2.2, height: h * 0.55),
      const Radius.circular(8),
    );
    c.drawRRect(bodyRect, Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
      ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: w * 2.2, height: h)));

    // Cabin
    final cabinRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w * 0.5, cy - h * 0.75, w * 1.2, h * 0.55),
      const Radius.circular(6),
    );
    c.drawRRect(cabinRect, Paint()..color = const Color(0xFFB71C1C));
    // Windshield
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.35, cy - h * 0.7, w * 0.9, h * 0.4),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF80DEEA).withValues(alpha: 0.85),
    );

    // Wheels
    _drawWheel(c, Offset(cx - w * 0.75, cy + h * 0.18), w * 0.28);
    _drawWheel(c, Offset(cx + w * 0.75, cy + h * 0.18), w * 0.28);

    // Headlight
    c.drawCircle(Offset(cx + w, cy - h * 0.05), w * 0.1,
        Paint()..color = const Color(0xFFFFF176));
  }

  void _drawWheel(Canvas c, Offset center, double r) {
    c.drawCircle(center, r, Paint()..color = const Color(0xFF212121));
    c.drawCircle(center, r * 0.55, Paint()..color = const Color(0xFF9E9E9E));
    c.drawCircle(center, r * 0.2, Paint()..color = const Color(0xFF424242));
  }

  // ── Cartoon Plane ───────────────────────────────────────────────────────────
  void _drawPlane(Canvas c, double cx, double cy, double w, double h) {
    // Fuselage
    final fuse = Path()
      ..moveTo(cx - w * 1.2, cy)
      ..quadraticBezierTo(cx, cy - h * 0.3, cx + w * 1.3, cy)
      ..quadraticBezierTo(cx, cy + h * 0.25, cx - w * 1.2, cy)
      ..close();
    c.drawPath(fuse, Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE3F2FD), Color(0xFF1565C0)],
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
      ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: w * 2.6, height: h)));

    // Wing
    final wing = Path()
      ..moveTo(cx - w * 0.2, cy + h * 0.05)
      ..lineTo(cx - w * 0.9, cy + h * 0.6)
      ..lineTo(cx + w * 0.5, cy + h * 0.05)
      ..close();
    c.drawPath(wing, Paint()..color = const Color(0xFF1976D2));

    // Tail fin
    final tail = Path()
      ..moveTo(cx - w * 1.1, cy)
      ..lineTo(cx - w * 1.4, cy - h * 0.5)
      ..lineTo(cx - w * 0.7, cy)
      ..close();
    c.drawPath(tail, Paint()..color = const Color(0xFF1565C0));

    // Window
    c.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.3, cy - h * 0.07),
          width: w * 0.35, height: h * 0.22),
      Paint()..color = const Color(0xFF80DEEA).withValues(alpha: 0.9),
    );

    // Engine glow
    c.drawCircle(Offset(cx + w * 1.2, cy), w * 0.12,
        Paint()..color = const Color(0xFFFF6D00).withValues(alpha: 0.8));
  }

  // ── Cartoon Ship ────────────────────────────────────────────────────────────
  void _drawShip(Canvas c, double cx, double cy, double w, double h) {
    // Hull
    final hull = Path()
      ..moveTo(cx - w * 1.2, cy)
      ..lineTo(cx - w * 1.0, cy + h * 0.4)
      ..lineTo(cx + w * 1.0, cy + h * 0.4)
      ..lineTo(cx + w * 1.2, cy)
      ..close();
    c.drawPath(hull, Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF37474F), Color(0xFF102027)],
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(cx - w, cy, w * 2, h)));

    // Hull stripe
    c.drawLine(Offset(cx - w, cy + h * 0.3), Offset(cx + w, cy + h * 0.3),
        Paint()..color = const Color(0xFFEF9A9A)..strokeWidth = 3);

    // Superstructure
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.6, cy - h * 0.55, w * 1.2, h * 0.55),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFECEFF1),
    );

    // Stack / chimney
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.15, cy - h * 0.9, w * 0.3, h * 0.38),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFBF360C),
    );

    // Smoke puff
    c.drawCircle(Offset(cx, cy - h), w * 0.18,
        Paint()..color = Colors.grey.withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(_PlayerPainter old) =>
      old.playerY != playerY || old.terrain != terrain;
}

// ═══════════════════════════════════════════════════════════════════════════════
// Obstacle Layer — cartoon graphics per type
// ═══════════════════════════════════════════════════════════════════════════════
class _ObstacleLayer extends StatelessWidget {
  const _ObstacleLayer();
  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) =>
          CustomPaint(painter: _ObstaclePainter(engine)),
    );
  }
}

class _ObstaclePainter extends CustomPainter {
  final GameEngine engine;
  _ObstaclePainter(this.engine);

  @override
  void paint(Canvas canvas, Size sz) {
    for (final obs in engine.obstacles) {
      final ox = obs.x * sz.width;
      final oy = obs.y * sz.height;
      switch (obs.type) {
        case 'upper_wall':
          _drawUpperWall(canvas, sz, ox, oy);
          break;
        case 'lower_wall':
          _drawLowerWall(canvas, sz, ox, oy);
          break;
        case 'pothole':
          _drawPothole(canvas, ox, oy, sz);
          break;
        case 'bird':
          _drawBird(canvas, ox, oy, sz);
          break;
        case 'balloon':
          _drawBalloon(canvas, ox, oy, sz);
          break;
        case 'high_wave':
          _drawWave(canvas, ox, oy, sz, high: true);
          break;
        case 'low_wave':
          _drawWave(canvas, ox, oy, sz, high: false);
          break;
      }
    }
  }

  // Road: upper terrain wall (spike from top)
  void _drawUpperWall(Canvas c, Size sz, double ox, double oy) {
    final w = sz.width * 0.04;
    final h = sz.height * 0.18;
    // Stone block
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(ox - w, 0, w * 2, oy + h * 0.5),
        const Radius.circular(4),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF78909C), Color(0xFF455A64)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(ox - w, 0, w * 2, oy + h)),
    );
    // Spike tip
    final tip = Path()
      ..moveTo(ox - w, oy)
      ..lineTo(ox, oy + h * 0.6)
      ..lineTo(ox + w, oy)
      ..close();
    c.drawPath(tip, Paint()..color = const Color(0xFF37474F));
    // Brick lines
    final brick = Paint()..color = Colors.black26..strokeWidth = 1;
    for (double by = 10; by < oy; by += 14) {
      c.drawLine(Offset(ox - w, by), Offset(ox + w, by), brick);
    }
    c.drawLine(Offset(ox, 0), Offset(ox, oy), brick);
  }

  // Road: lower terrain wall (block from bottom)
  void _drawLowerWall(Canvas c, Size sz, double ox, double oy) {
    final w = sz.width  * 0.04;
    final h = sz.height * 0.12;
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(ox - w, oy - h, w * 2, sz.height - oy + h),
        const Radius.circular(4),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF1B5E20)],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(ox - w, oy - h, w * 2, sz.height - oy + h)),
    );
    // Cartoon outline
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(ox - w, oy - h, w * 2, sz.height - oy + h),
        const Radius.circular(4),
      ),
      Paint()
        ..color = const Color(0xFF1B5E20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Grass tufts on top
    for (final dx in [-w * 0.5, 0.0, w * 0.5]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(ox + dx, oy - h), width: w * 0.5, height: h * 0.25),
        Paint()..color = const Color(0xFF66BB6A),
      );
    }
  }

  // Road: pothole
  void _drawPothole(Canvas c, double ox, double oy, Size sz) {
    final r = sz.width * 0.04;
    // Shadow
    c.drawOval(Rect.fromCenter(center: Offset(ox, oy + r * 0.3), width: r * 2.4, height: r * 0.8),
        Paint()..color = Colors.black45);
    // Dark pit
    c.drawOval(Rect.fromCenter(center: Offset(ox, oy), width: r * 2, height: r * 0.9),
        Paint()..color = const Color(0xFF212121));
    // Cracked edges
    final crackPaint = Paint()
      ..color = const Color(0xFF37474F)
      ..strokeWidth = 2;
    c.drawArc(Rect.fromCenter(center: Offset(ox, oy), width: r * 2.4, height: r),
        0, math.pi, false, crackPaint);
    // Outline
    c.drawOval(Rect.fromCenter(center: Offset(ox, oy), width: r * 2, height: r * 0.9),
        Paint()
          ..color = const Color(0xFF78909C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  // Air: cartoon bird (M-shape wings)
  void _drawBird(Canvas c, double ox, double oy, Size sz) {
    final r = sz.width * 0.03;
    final paint = Paint()
      ..color = const Color(0xFF212121)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Left wing
    final leftWing = Path()
      ..moveTo(ox - r * 2.2, oy - r * 0.3)
      ..quadraticBezierTo(ox - r * 1.1, oy - r * 1.1, ox, oy);
    c.drawPath(leftWing, paint);
    // Right wing
    final rightWing = Path()
      ..moveTo(ox + r * 2.2, oy - r * 0.3)
      ..quadraticBezierTo(ox + r * 1.1, oy - r * 1.1, ox, oy);
    c.drawPath(rightWing, paint);

    // Body
    c.drawCircle(Offset(ox, oy), r * 0.5, Paint()..color = const Color(0xFF424242));
    // Eye
    c.drawCircle(Offset(ox + r * 0.25, oy - r * 0.15), r * 0.15,
        Paint()..color = Colors.white);
    c.drawCircle(Offset(ox + r * 0.3, oy - r * 0.15), r * 0.07,
        Paint()..color = Colors.black);
    // Beak
    final beak = Path()
      ..moveTo(ox + r * 0.5, oy)
      ..lineTo(ox + r * 0.9, oy - r * 0.1)
      ..lineTo(ox + r * 0.5, oy + r * 0.15)
      ..close();
    c.drawPath(beak, Paint()..color = const Color(0xFFFFA000));
  }

  // Air: weather balloon
  void _drawBalloon(Canvas c, double ox, double oy, Size sz) {
    final r = sz.width * 0.045;
    // Balloon body gradient
    c.drawCircle(
      Offset(ox, oy),
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [const Color(0xFFFF8F00), const Color(0xFFE65100)],
        ).createShader(Rect.fromCircle(center: Offset(ox, oy), radius: r)),
    );
    // Highlight
    c.drawCircle(Offset(ox - r * 0.3, oy - r * 0.35), r * 0.2,
        Paint()..color = Colors.white.withValues(alpha: 0.5));
    // Outline
    c.drawCircle(Offset(ox, oy), r,
        Paint()
          ..color = const Color(0xFFBF360C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    // Vertical stripes
    for (final dx in [-r * 0.3, 0.0, r * 0.3]) {
      c.drawLine(
        Offset(ox + dx, oy - r * 0.85),
        Offset(ox + dx, oy + r * 0.85),
        Paint()
          ..color = const Color(0xFFBF360C).withValues(alpha: 0.35)
          ..strokeWidth = 4,
      );
    }
    // Basket
    final basketRect = Rect.fromLTWH(ox - r * 0.35, oy + r * 0.95, r * 0.7, r * 0.45);
    c.drawRRect(RRect.fromRectAndRadius(basketRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFF795548));
    c.drawRRect(RRect.fromRectAndRadius(basketRect, const Radius.circular(3)),
        Paint()
          ..color = const Color(0xFF4E342E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    // Ropes
    final ropePaint = Paint()..color = const Color(0xFF795548)..strokeWidth = 1.2;
    c.drawLine(Offset(ox - r * 0.28, oy + r), Offset(ox - r * 0.3, oy + r * 0.95), ropePaint);
    c.drawLine(Offset(ox + r * 0.28, oy + r), Offset(ox + r * 0.3, oy + r * 0.95), ropePaint);
  }

  // Water: wave obstacle (cresting wave)
  void _drawWave(Canvas c, double ox, double oy, Size sz, {required bool high}) {
    final h = high ? sz.height * 0.14 : sz.height * 0.08;
    final w = sz.width  * 0.06;

    // Wave body
    final wavePath = Path();
    wavePath.moveTo(ox - w, oy);
    wavePath.cubicTo(
      ox - w * 0.5, oy - h * 0.3,
      ox - w * 0.2, oy - h,
      ox,           oy - h,
    );
    wavePath.cubicTo(
      ox + w * 0.2, oy - h,
      ox + w * 0.5, oy - h * 0.5,
      ox + w,       oy,
    );
    wavePath.lineTo(ox + w, oy + sz.height * 0.15);
    wavePath.lineTo(ox - w, oy + sz.height * 0.15);
    wavePath.close();

    c.drawPath(wavePath, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: high
            ? [const Color(0xFF00B0FF), const Color(0xFF0277BD)]
            : [const Color(0xFF29B6F6), const Color(0xFF01579B)],
      ).createShader(Rect.fromLTWH(ox - w, oy - h, w * 2, h + sz.height * 0.15)));

    // Foam crest
    final foamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final foamPath = Path();
    foamPath.moveTo(ox - w * 0.7, oy - h * 0.7);
    foamPath.quadraticBezierTo(ox - w * 0.2, oy - h * 1.1, ox, oy - h);
    foamPath.quadraticBezierTo(ox + w * 0.2, oy - h * 0.9, ox + w * 0.5, oy - h * 0.6);
    c.drawPath(foamPath, foamPaint);
  }

  @override
  bool shouldRepaint(covariant _ObstaclePainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════════════════
// Coin Layer — animated sparkle coins
// ═══════════════════════════════════════════════════════════════════════════════
class _CoinLayer extends StatelessWidget {
  const _CoinLayer();
  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) =>
          CustomPaint(painter: _CoinPainter(engine.coins)),
    );
  }
}

class _CoinPainter extends CustomPainter {
  final List coins;
  _CoinPainter(this.coins);

  @override
  void paint(Canvas canvas, Size sz) {
    for (final coin in coins) {
      final ox = coin.x * sz.width;
      final oy = coin.y * sz.height;
      final r  = sz.width * 0.025;

      // Outer glow
      canvas.drawCircle(Offset(ox, oy), r * 1.5,
          Paint()..color = const Color(0xFFFFD700).withValues(alpha: 0.25));
      // Coin body
      canvas.drawCircle(Offset(ox, oy), r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [const Color(0xFFFFF176), const Color(0xFFFFD700),
                       const Color(0xFFF57F17)],
            ).createShader(Rect.fromCircle(center: Offset(ox, oy), radius: r)));
      // Dollar sign
      final tp = TextPainter(
        text: TextSpan(
          text: '✦',
          style: TextStyle(color: const Color(0xFFF57F17), fontSize: r * 1.0,
              fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(ox - tp.width / 2, oy - tp.height / 2));
      // Outline
      canvas.drawCircle(Offset(ox, oy), r,
          Paint()
            ..color = const Color(0xFFF57F17)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(covariant _CoinPainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════════════════
// HUD — Score, Coins, Terrain badge
// ═══════════════════════════════════════════════════════════════════════════════
class _HUD extends StatelessWidget {
  const _HUD();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SafeArea(
          child: Row(
            children: [
              // Distance
              _HudPill(
                icon: Icons.directions_run,
                color: Colors.greenAccent,
                label: '${engine.distance.toStringAsFixed(0)} m',
              ),
              const SizedBox(width: 8),
              // Coins
              _HudPill(
                icon: Icons.star,
                color: Colors.amber,
                label: '${engine.coinsCount}',
              ),
              const Spacer(),
              // Terrain badge
              _TerrainBadge(terrain: engine.currentTerrain),
              const SizedBox(width: 8),
              // Back button
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: const Icon(Icons.close, color: Colors.white70, size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HudPill extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   label;
  const _HudPill({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(color: color, fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _TerrainBadge extends StatelessWidget {
  final Terrain terrain;
  const _TerrainBadge({required this.terrain});

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (terrain) {
      Terrain.road  => (Icons.directions_car,   Colors.greenAccent,  'ROAD'),
      Terrain.air   => (Icons.airplanemode_on,  Colors.purpleAccent, 'AIR'),
      Terrain.water => (Icons.directions_boat,  Colors.cyanAccent,   'WATER'),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 13,
              fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Control Buttons — JUMP (left) | DUCK (right)
// ═══════════════════════════════════════════════════════════════════════════════
class _Controls extends StatelessWidget {
  const _Controls();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, _) => Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // JUMP button (left)
              _CtrlButton(
                onTap: engine.jump,
                icon: Icons.arrow_upward_rounded,
                color: const Color(0xFFFF6D00),
                label: 'JUMP',
              ),
              // DUCK button (right)
              _CtrlButton(
                onTap: engine.duck,
                icon: Icons.arrow_downward_rounded,
                color: const Color(0xFF00BCD4),
                label: 'DUCK',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CtrlButton extends StatefulWidget {
  final VoidCallback onTap;
  final IconData     icon;
  final Color        color;
  final String       label;
  const _CtrlButton({required this.onTap, required this.icon,
      required this.color, required this.label});
  @override
  State<_CtrlButton> createState() => _CtrlButtonState();
}

class _CtrlButtonState extends State<_CtrlButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _anim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 80));
    _scale = Tween(begin: 1.0, end: 0.88).animate(
        CurvedAnimation(parent: _anim, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _press() {
    _anim.forward().then((_) => _anim.reverse());
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _press(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [widget.color, widget.color.withValues(alpha: 0.6)],
            ),
            boxShadow: [
              BoxShadow(color: widget.color.withValues(alpha: 0.5),
                  blurRadius: 18, spreadRadius: 2),
            ],
            border: Border.all(color: Colors.white30, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: Colors.white, size: 32),
              const SizedBox(height: 2),
              Text(widget.label,
                  style: const TextStyle(color: Colors.white, fontSize: 11,
                      fontWeight: FontWeight.bold, letterSpacing: 0.8)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Game-Over Dialog
// ═══════════════════════════════════════════════════════════════════════════════
class _GameOverDialog extends StatelessWidget {
  final GameEngine engine;
  const _GameOverDialog({required this.engine});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0D0D2B), Color(0xFF1A1A3A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.2),
                blurRadius: 30, spreadRadius: 4),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('GAME OVER',
                style: TextStyle(color: Colors.redAccent, fontSize: 28,
                    fontWeight: FontWeight.w900, letterSpacing: 2)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 22),
                const SizedBox(width: 6),
                Text('${engine.coinsCount} coins',
                    style: const TextStyle(color: Colors.amber, fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(width: 20),
                const Icon(Icons.directions_run, color: Colors.greenAccent, size: 22),
                const SizedBox(width: 6),
                Text('${engine.distance.toStringAsFixed(0)} m',
                    style: const TextStyle(color: Colors.greenAccent, fontSize: 18,
                        fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Restart
                _DialogBtn(
                  label: 'PLAY AGAIN',
                  color: Colors.cyanAccent,
                  onTap: () {
                    Navigator.of(context).pop();
                    engine.restart();
                  },
                ),
                // Quit
                _DialogBtn(
                  label: 'QUIT',
                  color: Colors.redAccent,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogBtn extends StatelessWidget {
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  const _DialogBtn({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(30),
          color: color.withValues(alpha: 0.12),
        ),
        child: Text(label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold,
                fontSize: 14, letterSpacing: 1)),
      ),
    );
  }
}
