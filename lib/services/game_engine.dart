import 'dart:math';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/terrain_state.dart';
import '../models/obstacle.dart';
import '../models/coin.dart';

// ─── Player physics constants ─────────────────────────────────────────────────
const double _groundY    = 0.72;   // player rests here (normalised 0-1)
const double _jumpForce  = -0.022; // initial upward velocity per tick
const double _gravity    = 0.0015; // downward acceleration per tick²
const double _playerX    = 0.12;   // fixed horizontal player position

// ─── Obstacle spawn Y positions ───────────────────────────────────────────────
// Road
const double _roadFloorY    = _groundY;        // ground-level obstacle
const double _roadCeilingY  = 0.15;            // ceiling / upper-terrain obstacle
const double _potholeY      = _groundY + 0.02; // embedded in ground
// Air
const double _birdHighY     = 0.25;
const double _birdLowY      = 0.50;
const double _balloonY      = 0.18;
// Water
const double _highWaveY     = _groundY - 0.10;
const double _lowWaveY      = _groundY + 0.05;

/// Core game loop and state for the Endless Way game.
class GameEngine extends ChangeNotifier {
  // ── Public observable state ────────────────────────────────────────────────
  double distance    = 0.0;
  int    coinsCount  = 0;
  bool   isGameOver  = false;

  double get playerY       => _playerY;
  Terrain get currentTerrain => _terrainState.current;
  List<Obstacle> get obstacles => List.unmodifiable(_obstacles);
  List<Coin>     get coins     => List.unmodifiable(_coins);

  // ── Private internals ──────────────────────────────────────────────────────
  final TerrainState   _terrainState = TerrainState(switchInterval: 400);
  final List<Obstacle> _obstacles    = [];
  final List<Coin>     _coins        = [];
  final Random         _rand         = Random();
  final VoidCallback   onGameOver;

  Timer?  _timer;
  double  _playerY  = _groundY;
  double  _velY     = 0.0;
  bool    _onGround = true;
  double  _speed    = 0.018; // obstacle scroll speed (fraction of screen / tick)

  GameEngine({required this.onGameOver});

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  void start() {
    isGameOver = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), _tick); // ~60fps
  }

  void restart() {
    distance     = 0.0;
    coinsCount   = 0;
    isGameOver   = false;
    _playerY     = _groundY;
    _velY        = 0.0;
    _onGround    = true;
    _speed       = 0.018;
    _terrainState.current           = Terrain.road;
    _terrainState.distanceTravelled = 0.0;
    _obstacles.clear();
    _coins.clear();
    notifyListeners();
    start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ── Game tick ─────────────────────────────────────────────────────────────
  void _tick(Timer _) {
    if (isGameOver) return;

    // player physics
    _velY    += _gravity;
    _playerY += _velY;
    if (_playerY >= _groundY) {
      _playerY  = _groundY;
      _velY     = 0.0;
      _onGround = true;
    }

    distance += 1;
    _terrainState.update(1);

    // gradually increase scroll speed
    _speed = 0.018 + distance * 0.000003;

    _spawnObstacles();
    _spawnCoins();
    _moveItems();
    _checkCollisions();
    _checkCoinCollection();

    notifyListeners();
  }

  // ── Spawn logic ───────────────────────────────────────────────────────────
  void _spawnObstacles() {
    if (_rand.nextDouble() > 0.015) return; // ~once per ~67 ticks at 60fps

    switch (currentTerrain) {
      case Terrain.road:
        final pick = _rand.nextInt(3);
        if (pick == 0) {
          _obstacles.add(Obstacle(x: 1.0, y: _roadFloorY,   type: 'lower_wall'));
        } else if (pick == 1) {
          _obstacles.add(Obstacle(x: 1.0, y: _roadCeilingY, type: 'upper_wall'));
        } else {
          _obstacles.add(Obstacle(x: 1.0, y: _potholeY,     type: 'pothole'));
        }
        break;

      case Terrain.air:
        final pick = _rand.nextInt(3);
        if (pick == 0) {
          _obstacles.add(Obstacle(x: 1.0, y: _birdHighY,  type: 'bird'));
        } else if (pick == 1) {
          _obstacles.add(Obstacle(x: 1.0, y: _birdLowY,   type: 'bird'));
        } else {
          _obstacles.add(Obstacle(x: 1.0, y: _balloonY,   type: 'balloon'));
        }
        break;

      case Terrain.water:
        final pick = _rand.nextInt(2);
        if (pick == 0) {
          _obstacles.add(Obstacle(x: 1.0, y: _highWaveY, type: 'high_wave'));
        } else {
          _obstacles.add(Obstacle(x: 1.0, y: _lowWaveY,  type: 'low_wave'));
        }
        break;
    }
  }

  void _spawnCoins() {
    if (_rand.nextDouble() > 0.01) return;
    // Coins float at a reachable mid-air Y
    final coinY = _groundY - 0.08 - _rand.nextDouble() * 0.25;
    _coins.add(Coin(x: 1.0, y: coinY.clamp(0.1, _groundY)));
  }

  // ── Movement ──────────────────────────────────────────────────────────────
  void _moveItems() {
    for (int i = _obstacles.length - 1; i >= 0; i--) {
      final o = _obstacles[i];
      final nx = o.x - _speed;
      if (nx < -0.1) {
        _obstacles.removeAt(i);
      } else {
        _obstacles[i] = o.copyWith(x: nx);
      }
    }
    for (int i = _coins.length - 1; i >= 0; i--) {
      final c = _coins[i];
      final nx = c.x - _speed;
      if (nx < -0.05) {
        _coins.removeAt(i);
      } else {
        _coins[i] = c.copyWith(x: nx);
      }
    }
  }

  // ── Collision ─────────────────────────────────────────────────────────────
  void _checkCollisions() {
    const hitW = 0.06;
    const hitH = 0.08;
    for (final obs in _obstacles) {
      final dx = (obs.x - _playerX).abs();
      final dy = (obs.y - _playerY).abs();
      if (dx < hitW && dy < hitH) {
        _timer?.cancel();
        isGameOver = true;
        notifyListeners();
        onGameOver();
        return;
      }
    }
  }

  void _checkCoinCollection() {
    for (int i = _coins.length - 1; i >= 0; i--) {
      final c = _coins[i];
      if ((c.x - _playerX).abs() < 0.06 && (c.y - _playerY).abs() < 0.08) {
        coinsCount++;
        _coins.removeAt(i);
      }
    }
  }

  // ── Player actions ────────────────────────────────────────────────────────
  /// Jump — launches the player upward. Double-jump allowed in air terrain.
  void jump() {
    if (_onGround || currentTerrain == Terrain.air) {
      _velY     = _jumpForce;
      _onGround = false;
    }
  }

  /// Duck — pull back up from a jump quickly (acts as fast descend).
  void duck() {
    if (!_onGround) {
      _velY = max(_velY, 0.012); // accelerate downward
    }
  }
}
