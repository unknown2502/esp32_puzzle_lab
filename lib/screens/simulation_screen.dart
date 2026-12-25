import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/levels.dart';
import '../services/game_state.dart';
import 'workspace_screen.dart';
import 'module_screen.dart';
import '../data/modules.dart';
import '../models/module_model.dart';
import '../widgets/sparky_guide_overlay.dart';
import '../widgets/level_hud.dart';
import '../services/audio_service.dart';
import '../data/educational_flows.dart';

// ════════════════════════════════════════════════════════════════════════════
//  _LevelBodyWrapper
// ════════════════════════════════════════════════════════════════════════════
class _LevelBodyWrapper extends StatelessWidget {
  final Widget child;
  const _LevelBodyWrapper({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: child,
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  SimulationScreen
// ════════════════════════════════════════════════════════════════════════════
class SimulationScreen extends StatefulWidget {
  final int levelIndex;
  const SimulationScreen({super.key, this.levelIndex = 0});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen>
    with TickerProviderStateMixin {
   double _l8BatteryVoltage = 4.2;
  // ── Level 1 state ─────────────────────────────────────────────────
  bool _ledOn = false;
  double _blinkSpeed = 1.0;
  Timer? _blinkTimer;
  bool _shownL1SuccessExplanation = false;
  bool _l1ChallengeCompleted = false;

  final Set<int> _shownSuccessExplanationLevels = {};
  final Map<int, bool> _completedLevelChallenges = {};

  bool get _isChallengeCompleted {
    if (widget.levelIndex == 0) return _l1ChallengeCompleted;
    if (widget.levelIndex == 1) return _l2ChallengeCompleted;
    return _completedLevelChallenges[widget.levelIndex] ?? false;
  }

  void _triggerChallengeCompletion() {
    final int idx = widget.levelIndex;
    if (idx == 0) {
      if (!_l1ChallengeCompleted) {
        setState(() {
          _l1ChallengeCompleted = true;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('success.mp3');
        }
      }
    } else if (idx == 1) {
      if (!_l2ChallengeCompleted) {
        setState(() {
          _l2ChallengeCompleted = true;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('success.mp3');
        }
      }
    } else {
      if (_completedLevelChallenges[idx] != true) {
        setState(() {
          _completedLevelChallenges[idx] = true;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('success.mp3');
        }
      }
    }
  }

  // ── Level 2 state ─────────────────────────────────────────────────
  int _trafficPhase = 0;
  Timer? _trafficTimer;
  late AnimationController _carController;
  final List<_SimulationCar> _trafficCars = [];
  DateTime? _lastFrameTime;
  bool _shownL2SuccessExplanation = false;
  bool _l2ChallengeCompleted = false;
  double _trafficDuration = 4.0;

  // ── LED module · Stage 2 state ─────────────────────────────────────
  // Level 25 – Blink 2 LEDs simultaneously
  bool _l25Led1On = false;
  bool _l25Led2On = false;
  double _l25BlinkSpeed = 1.0;
  Timer? _l25BlinkTimer;

  // Level 27 – Opposite Blink (pair + inverse)
  bool _l27PairOn = false;   // LED 1 & LED 2 state
  double _l27BlinkSpeed = 1.0;
  Timer? _l27BlinkTimer;

  // Level 28 – LDR Sensor Reading (Module 3 · Stage 1 · Level 2)
  double _l28LightLevel = 60.0; // 0.0 = pitch dark, 100.0 = full bright
  bool get _l28DoHigh  => _l28LightLevel < 50.0; // DO HIGH when dark
  int  get _l28AoValue => ((1.0 - _l28LightLevel / 100.0) * 4095).round();

  // Level 29 – Night Lamp (LDR module · Stage 2 · Level 1)
  double _l29LightLevel = 70.0; // 0=dark, 100=bright
  bool get _l29DoHigh  => _l29LightLevel < 50.0; // DO HIGH when dark
  bool get _l29LedOn   => _l29DoHigh;             // LED ON when dark

  // Level 30 – Light Sensitive LED (LDR module · Stage 2 · Level 2)
  double _l30LightLevel = 50.0; // 0=dark, 100=bright
  int    get _l30LdrValue     => (_l30LightLevel / 100.0 * 4095).round();
  int    get _l30PwmValue     => (_l30LdrValue / 16).clamp(0, 255).toInt();
  double get _l30LedBrightness => _l30PwmValue / 255.0;

  // Level 32 – Dual LDR Block Code (LDR module · Stage 3 · Level 2)
  double _l32LightLevel = 55.0;
  bool get _l32DoHigh  => _l32LightLevel < 50.0;
  int  get _l32AoValue => (_l32LightLevel / 100.0 * 4095).round();

  // Level 33 – Reading IR Sensor Values (IR Sensor module · Stage 1 · Level 2)
  bool _l33ObjectDetected = false;

  // Level 34 – Object Detection LED (IR Sensor module · Stage 2 · Level 1)
  bool _l34ObjectDetected = false;
  bool get _l34LedOn => _l34ObjectDetected; // LED ON when object detected
  Offset _l34ObjectPos = const Offset(340, 25);
  bool _l34PosInitialized = false;
  bool _l34IsDragging = false;

  // Level 35 – Car Parking Alarm (IR Sensor module · Stage 2 · Level 2)
  double _l35CarDistance = 60.0;
  bool get _l35ObjectDetected => _l35CarDistance < 30.0;
  bool get _l35BuzzerOn => _l35ObjectDetected;
  Timer? _l35BuzzerTimer;
  bool _l35IsDraggingCar = false;

  // Level 36 – Hand-Activated Toggle Lamp (IR Sensor module · Stage 3 · Level 1)
  bool _l36HandPresent = false;
  bool _l36LedState = false;
  bool _l36PrevHandState = false;
  Offset _l36HandPos = const Offset(360, 40);
  bool _l36PosInitialized = false;
  bool _l36IsDragging = false;
  int _l36ToggleCount = 0;

  // Level 37 – OLED Hello World (OLED Display module · Stage 1 · Level 2)
  bool _l37OledInitialized = false;

  // Level 38 – Day/Night Display (OLED Display module · Stage 2 · Level 1)
  bool _l38IsDay = true; // true = day (bright), false = night (dark)

  // Level 39 – Car Parking Warning Display (OLED Display module · Stage 2 · Level 2)
  double _l39CarDistance = 60.0; // 0-100, simulates distance
  bool get _l39TooClose => _l39CarDistance < 30.0;
  bool get _l39BuzzerOn => _l39TooClose;

  // Level 40 – Combined Display System (OLED Display module · Stage 3 · Level 1)
  double _l40LightLevel = 80.0; // 0-100, simulates light intensity
  double _l40CarDistance = 60.0; // 0-100, simulates distance
  bool get _l40IsDay => _l40LightLevel > 50.0;
  bool get _l40TooClose => _l40CarDistance < 30.0;
  bool get _l40BuzzerOn => _l40TooClose;

  // Level 41 (Level 42) – Reading Ultrasonic Sensor (Ultrasonic module · Stage 1 · Level 2)
  double _l41Distance = 25.0; // 2 cm to 100 cm

  // Level 42 (Level 43) – Parking Distance Alarm (Ultrasonic module · Stage 2 · Level 1)
  double _l42CarDistance = 55.0; // 5 cm to 100 cm
  bool get _l42TooClose => _l42CarDistance <= 30.0;
  bool get _l42BuzzerOn => _l42TooClose;

  // Level 43 (Level 44) – Conveyor Belt Object Counter (Ultrasonic module · Stage 2 · Level 2)
  int _l43ObjectCount = 0;
  bool _l43ConveyorRunning = true;
  double _l43BeltOffset = 0.0;
  List<double> _l43Parcels = [0.15, 0.55]; // normalized x positions (0.0 to 1.0) on conveyor
  double _lastL43FanValue = 0.0;
  bool _l43BeamInterrupted = false; // true while parcel is under sensor
  double get _l43Distance => _l43BeamInterrupted ? 12.0 : 38.0; // cm (12 cm when parcel passes, 38 cm empty belt)

  // ── Level 45 (Level 46) – Relay DC Motor Control (Actuators · Stage 1 · Level 2) ──
  bool _l45RelayActive = false;
  double _l45MotorAngle = 0.0;
  double _l45MotorRpm = 0.0;
  bool _l45AutoPulse = true;
  double _l45CycleTimer = 0.0;
  Timer? _l45Timer;
  DateTime? _l45LastTime;

  // ── Level 46 (Level 47) – Servo Motor 0° to 90° Sweep (Actuators · Stage 2 · Level 2) ──
  double _l46ServoAngle = 0.0; // 0.0 to 90.0 degrees
  double _l46TargetAngle = 90.0;
  bool _l46AutoSweep = true;
  bool _l46SweepingForward = true;
  double _l46PwmPulseWidth = 500.0; // 500us (0°) to 1500us (90°)
  Timer? _l46Timer;
  DateTime? _l46LastTime;

  // ── Level 47 (Level 48) – L298N Bidirectional Motor Control (Actuators · Stage 3 · Level 2) ──
  int _l47Direction = 1; // 1 = CW, -1 = CCW, 0 = Brake
  double _l47SpeedPwm = 1.0; // 0.0 to 1.0
  double _l47MotorAngle = 0.0;
  double _l47MotorSpeed = 0.0; // RPM
  double _l47Countdown = 5.0; // 5s timer
  int _l47Phase = 0; // 0 = CW 5s, 1 = Brake 1.2s, 2 = CCW 5s, 3 = Brake 1.2s
  bool _l47AutoSequence = true;
  Timer? _l47Timer;
  DateTime? _l47LastTime;

  // ── Level 48 (Level 49) – Reading Temperature Sensor (Temperature Sensor · Stage 1 · Level 2) ──
  double _l48Temperature = 26.5; // °C (15°C to 50°C)
  double _l48Humidity = 54.0;    // % RH (20% to 90%)
  bool _l48AutoFluctuate = true;
  double _l48WaveTick = 0.0;
  Timer? _l48Timer;
  DateTime? _l48LastTime;

  // ── Level 49 (Level 50) – Overheating Alarm (Temperature Sensor · Stage 2 · Level 1) ──
  double _l49Temperature = 31.0; // °C
  final double _l49Threshold = 35.0;   // °C
  bool _l49BuzzerOn = false;
  bool _l49HeatSourceActive = false;
  double _l49AlarmPulse = 0.0;
  Timer? _l49Timer;
  DateTime? _l49LastTime;

  // ── Level 50 (Level 51) – Automatic Cooling Fan (Temperature Sensor · Stage 2 · Level 2) ──
  double _l50Temperature = 33.5; // °C
  final double _l50Threshold = 30.0;   // °C
  bool _l50RelayActive = true;
  double _l50FanAngle = 0.0;
  double _l50FanRpm = 1800.0;
  bool _l50HeatSourceActive = true;
  Timer? _l50Timer;
  DateTime? _l50LastTime;

  // ── Level 52 (Level 53) – Connection of Hall Effect Sensor (Hall Effect · Stage 1 · Level 2) ──
  double _l52MagnetDistance = 35.0; // mm (5.0 to 60.0)
  bool _l52IsSouthPole = true;       // South pole activates A3144 Hall switch
  double _l52MagneticFlux = 0.0;    // mT (millitesla)
  bool _l52MagnetDetected = false;  // Active LOW logic when detected
  bool _l52AutoSweep = false;
  double _l52SweepDirection = 1.0;
  double _l52Tick = 0.0;
  Timer? _l52Timer;

  // ── Level 3 state ─────────────────────────────────────────────────
  bool _buttonPressed = false;
  bool _l3LedOn       = false;

  // ── Level 4 state ─────────────────────────────────────────────────
  bool _l4TouchPressed = false;
  bool _l4LampOn = false;

  // ── Level 5 state ─────────────────────────────────────────────────
  // sunProgress: 0.0 = full sun (day), 1.0 = full moon (night)
  double _l5SunProgress = 0.0;
  bool   _l5IsDragging  = false;

  bool get _l5IsNight => _l5SunProgress > 0.5;
  bool get _l5LampOn  => _l5IsNight;

  // ── Level 6 state ─────────────────────────────────────────────────
  double _l6Temperature = 25.0;
  bool get _l6FanOn => _l6Temperature > 30.0;
  late AnimationController _fanController;

  // ── Level 7 state ─────────────────────────────────────────────────
  double _l7Temperature = 25.0;
  bool get _l7FanOn => _l7Temperature > 30.0;

  // ── Level 8 state ─────────────────────────────────────────────────
  double _l8Distance = 80.0;
  bool get _l8BuzzerOn => _l8Distance < 20.0;
  Timer? _buzzerSoundTimer;

  // ── Level 9 state ─────────────────────────────────────────────────
  int _l9ObjectCount = 0;
  final List<double> _l9Parcels = [0.1, 0.45, 0.8];
  double _lastFanValue = 0.0;

  // ── Level 10 state ────────────────────────────────────────────────
  double _l10Moisture = 50.0;
  bool _l10PumpActive = false;
  double _lastL10FanValue = 0.0;
  double _l10SunTemp = 25.0;

  // ── Level 11 state ────────────────────────────────────────────────
  double _l11RainIntensity = 0.0;
  bool get _l11BuzzerOn => _l11RainIntensity > 15.0;

  // ── Level 12 state ────────────────────────────────────────────────
  double _l12Altitude = 0.0;
  double get _l12Pressure => 1013.25 * math.pow(1.0 - (0.0065 * _l12Altitude) / 288.15, 5.255);

  // ── Level 13 state ────────────────────────────────────────────────
  double _l13Acceleration = 16000.0;
  bool get _l13BuzzerOn => _l13Acceleration < 10000.0 || _l13Acceleration > 30000.0;

  // ── Level 14 state ────────────────────────────────────────────────
  double _l14Rpm = 60.0;
  double _l14Angle = 0.0;
  Timer? _l14AnimationTimer;
  DateTime? _l14LastTime;

  void _startL14Simulation() {
    _l14AnimationTimer?.cancel();
    if (_paused) return;
    _l14LastTime = DateTime.now();
    _l14AnimationTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l14LastTime!).inMicroseconds / 1000000.0;
      _l14LastTime = now;
      setState(() {
        final double speedRadPerSec = (_l14Rpm * 2 * math.pi) / 60.0;
        _l14Angle = (_l14Angle + speedRadPerSec * dt) % (2 * math.pi);
      });
    });
  }

  // ── Level 15 state ────────────────────────────────────────────────
  double _l15PersonDistance = 8.0; // 0.0 to 10.0 meters
  double _l15ServoAngle = 0.0; // 0.0 to 90.0 degrees
  double _l15OpenTimer = 0.0; // stays open for 5 seconds
  double _l15DetectCooldown = 0.0; // 1 second cooldown after closing
  Timer? _l15AnimationTimer;
  DateTime? _l15LastTime;
  bool _l15AutoWalk = true;
  bool _l15WalkingForward = true;

  bool get _l15HumanDetected => _l15PersonDistance <= 3.0; // detected when <= 3 meters

  void _startL15Simulation() {
    _l15AnimationTimer?.cancel();
    if (_paused) return;
    _l15LastTime = DateTime.now();
    _l15AnimationTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l15LastTime!).inMicroseconds / 1000000.0;
      _l15LastTime = now;

      setState(() {
        // Auto walk animation update
        if (_l15AutoWalk) {
          if (_l15WalkingForward) {
            if (_l15PersonDistance > 1.5) {
              _l15PersonDistance -= 1.5 * dt;
              if (_l15PersonDistance < 1.5) _l15PersonDistance = 1.5;
            } else {
              // Wait at the door until the cycle completes
              if (_l15ServoAngle == 0.0 && _l15DetectCooldown <= 0.0 && _l15OpenTimer <= 0.0) {
                _l15WalkingForward = false;
              }
            }
          } else {
            if (_l15PersonDistance < 9.0) {
              _l15PersonDistance += 2.0 * dt;
              if (_l15PersonDistance > 9.0) _l15PersonDistance = 9.0;
            } else {
              _l15WalkingForward = true;
            }
          }
        }

        // IR detection logic: OUT goes LOW when human is <= 3m
        if (_l15HumanDetected && _l15OpenTimer <= 0.0 && _l15DetectCooldown <= 0.0) {
          _l15OpenTimer = 5.0; // Trigger 5 seconds open
        }

        if (_l15OpenTimer > 0.0) {
          _l15OpenTimer -= dt;
          if (_l15OpenTimer < 0.0) _l15OpenTimer = 0.0;

          // Open servo smoothly to 90 degrees
          _l15ServoAngle = math.min(90.0, _l15ServoAngle + 180.0 * dt);

          if (_l15OpenTimer == 0.0) {
            _l15DetectCooldown = 1.0; // Start 1.0s close cooldown (delay 1000)
          }
        } else {
          // Close servo smoothly to 0 degrees
          _l15ServoAngle = math.max(0.0, _l15ServoAngle - 180.0 * dt);

          if (_l15DetectCooldown > 0.0) {
            _l15DetectCooldown -= dt;
            if (_l15DetectCooldown < 0.0) _l15DetectCooldown = 0.0;
          }
        }
      });
    });
  }

  // ── Level 16 state ────────────────────────────────────────────────
  double _l16SpeedValue = 100.0; // speed value (0 to 255)
  double _l16EncoderAngle = 0.0; // rotation angle of rotary encoder
  double _l16FanAngle = 0.0;     // rotation angle of BO motor fan blades
  Timer? _l16AnimationTimer;
  DateTime? _l16LastTime;

  void _startL16Simulation() {
    _l16AnimationTimer?.cancel();
    if (_paused) return;
    _l16LastTime = DateTime.now();
    _l16AnimationTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l16LastTime!).inMicroseconds / 1000000.0;
      _l16LastTime = now;

      setState(() {
        final double speedRadPerSec = (_l16SpeedValue / 255.0) * 45.0; // map 255 PWM to 45 rad/s
        _l16FanAngle = (_l16FanAngle + speedRadPerSec * dt) % (2 * math.pi);
      });
    });
  }

  // ── Level 17 state ────────────────────────────────────────────────
  double _l17GasLevel = 15.0; // 0% to 100%
  bool get _l17GasDetected => _l17GasLevel > 40.0; // Gas detected when > 40%
  bool get _l17BuzzerOn => _l17GasDetected;

  // ── Level 18 state ────────────────────────────────────────────────
  int _l18Menu = 0; // 0 = temp, 1 = pressure, 2 = flash
  bool _l18OpenPage = false;
  double _l18JoystickX = 2048.0;
  double _l18JoystickY = 2048.0;
  bool _l18SW = true; // true = unpressed, false = pressed
  bool _l18LedOn = false;
  final double _l18Temp = 28.4;
  final double _l18Pressure = 1012.3;
  Timer? _l18FlashTimer;

  // ── Level 19 state ────────────────────────────────────────────────
  String _l19State = 'idle'; // 'idle', 'countdown', 'active', 'success', 'too_early'
  String _l19Status = 'Press Button\nto Start!';
  bool _l19LedOn = false;
  int _l19ReactionTime = 0;
  Timer? _l19Timer;
  final Stopwatch _l19Stopwatch = Stopwatch();
  bool _l19BuzzerOn = false;
  Timer? _l19BuzzerTimer;

  // ── Level 20 state ────────────────────────────────────────────────
  int _l20DiceValue = 0;
  bool _l20IsRolling = false;
  bool _l20BuzzerOn = false;
  Timer? _l20BuzzerTimer;
  Timer? _l20RollTimer;

  // ── Level 21 state ────────────────────────────────────────────────
  final List<String> _l21Sunlight = ['NORMAL', 'NORMAL', 'NORMAL', 'NORMAL'];
  final List<bool> _l21RoomLight = [false, false, false, false];
  int _l21ActiveChannel = 0;
  Timer? _l21CycleTimer;

  void _startL18FlashTimer() {
    _l18FlashTimer?.cancel();
    _l18FlashTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      if (_l18OpenPage && _l18Menu == 2) {
        setState(() {
          _l18LedOn = !_l18LedOn;
        });
      } else {
        if (_l18LedOn) {
          setState(() {
            _l18LedOn = false;
          });
        }
      }
    });
  }

  void _moveL18Joystick(double dx, double dy) {
    setState(() {
      _l18JoystickX = dx;
      _l18JoystickY = dy;
    });

    if (!_l18OpenPage) {
      // Menu Navigation
      if (dy < 1000) { // DOWN
        setState(() {
          _l18Menu = (_l18Menu + 1) % 3;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('click.mp3');
        }
      } else if (dy > 3000) { // UP
        setState(() {
          _l18Menu = (_l18Menu - 1 + 3) % 3;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('click.mp3');
        }
      }
    } else {
      // Inside Page
      if (dx < 1000) { // BACK (LEFT)
        setState(() {
          _l18OpenPage = false;
          _l18LedOn = false;
        });
        if (GameState.instance.soundEnabled) {
          AudioService.play('click.mp3');
        }
      }
    }
  }

  void _pressL18Switch() {
    setState(() {
      _l18SW = false;
    });
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _l18SW = true;
          if (!_l18OpenPage) {
            _l18OpenPage = true;
          }
        });
      }
    });
  }

  void _startL19Game() {
    _l19Timer?.cancel();
    _l19Stopwatch.stop();
    _l19Stopwatch.reset();
    setState(() {
      _l19State = 'countdown';
      _l19Status = 'Get Ready...';
      _l19LedOn = false;
      _l19ReactionTime = 0;
    });

    final randomMs = math.Random().nextInt(3000) + 1500; // 1.5s to 4.5s
    _l19Timer = Timer(Duration(milliseconds: randomMs), () {
      if (!mounted || _paused) return;
      if (_l19State == 'countdown') {
        setState(() {
          _l19State = 'active';
          _l19Status = 'PRESS NOW!!!';
          _l19LedOn = true;
          _l19Stopwatch.start();
        });
        _beepL19Buzzer(150);
      }
    });
  }

  void _pressL19Button() {
    if (_l19State == 'countdown') {
      _l19Timer?.cancel();
      setState(() {
        _l19State = 'too_early';
        _l19Status = 'Too Early!\nTry Again.';
        _l19LedOn = false;
      });
      _beepL19Buzzer(400);
    } else if (_l19State == 'active') {
      _l19Stopwatch.stop();
      setState(() {
        _l19ReactionTime = _l19Stopwatch.elapsedMilliseconds;
        _l19State = 'success';
        _l19Status = 'Reflex:\n$_l19ReactionTime ms!';
        _l19LedOn = false;
      });
      _beepL19Buzzer(100);
      Future.delayed(const Duration(milliseconds: 150), () {
        if (mounted && _l19State == 'success') _beepL19Buzzer(100);
      });
    } else {
      _startL19Game();
    }
  }

  void _beepL19Buzzer(int ms) {
    _l19BuzzerTimer?.cancel();
    setState(() => _l19BuzzerOn = true);
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
    _l19BuzzerTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) {
        setState(() => _l19BuzzerOn = false);
      }
    });
  }

  void _rollL20Dice() {
    if (_l20IsRolling) return;
    _l20RollTimer?.cancel();

    setState(() {
      _l20IsRolling = true;
    });

    int ticks = 0;
    _l20RollTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      setState(() {
        _l20DiceValue = math.Random().nextInt(6) + 1;
      });
      _beepL20Buzzer(40);

      ticks++;
      if (ticks >= 12) {
        timer.cancel();
        setState(() {
          _l20IsRolling = false;
        });
        _beepL20Buzzer(250);
      }
    });
  }

  void _beepL20Buzzer(int ms) {
    _l20BuzzerTimer?.cancel();
    setState(() => _l20BuzzerOn = true);
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
    _l20BuzzerTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) {
        setState(() => _l20BuzzerOn = false);
      }
    });
  }

  void _startL21Simulation() {
    _l21CycleTimer?.cancel();
    if (_paused) return;
    _l21CycleTimer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      setState(() {
        _l21ActiveChannel = (_l21ActiveChannel + 1) % 4;
        
        final String sun = _l21Sunlight[_l21ActiveChannel];
        if (sun == 'LOW') {
          _l21RoomLight[_l21ActiveChannel] = true;
        } else if (sun == 'HIGH') {
          _l21RoomLight[_l21ActiveChannel] = false;
        }
      });
    });
  }

  void _startL45Simulation() {
    _l45Timer?.cancel();
    if (_paused) return;
    _l45LastTime = DateTime.now();
    _l45Timer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l45LastTime!).inMicroseconds / 1000000.0;
      _l45LastTime = now;

      setState(() {
        if (_l45AutoPulse) {
          _l45CycleTimer += dt;
          _l45RelayActive = (_l45CycleTimer % 5.0) < 2.5;
        }

        final double targetRpm = _l45RelayActive ? 1200.0 : 0.0;
        final double accelRate = _l45RelayActive ? 2400.0 : 1600.0;
        if (_l45MotorRpm < targetRpm) {
          _l45MotorRpm = math.min(targetRpm, _l45MotorRpm + accelRate * dt);
        } else if (_l45MotorRpm > targetRpm) {
          _l45MotorRpm = math.max(targetRpm, _l45MotorRpm - accelRate * dt);
        }

        if (_l45MotorRpm > 0.0) {
          final double speedRadPerSec = (_l45MotorRpm * 2 * math.pi) / 60.0;
          _l45MotorAngle = (_l45MotorAngle + speedRadPerSec * dt) % (2 * math.pi);
        }
      });
    });
  }

  void _startL46Simulation() {
    _l46Timer?.cancel();
    if (_paused) return;
    _l46LastTime = DateTime.now();
    _l46Timer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l46LastTime!).inMicroseconds / 1000000.0;
      _l46LastTime = now;

      setState(() {
        if (_l46AutoSweep) {
          const double sweepSpeed = 45.0; // deg/sec (2 seconds for 0° to 90°)
          if (_l46SweepingForward) {
            _l46ServoAngle += sweepSpeed * dt;
            if (_l46ServoAngle >= 90.0) {
              _l46ServoAngle = 90.0;
              _l46SweepingForward = false;
            }
          } else {
            _l46ServoAngle -= sweepSpeed * dt;
            if (_l46ServoAngle <= 0.0) {
              _l46ServoAngle = 0.0;
              _l46SweepingForward = true;
            }
          }
        } else {
          final double diff = _l46TargetAngle - _l46ServoAngle;
          if (diff.abs() > 0.5) {
            _l46ServoAngle += diff * math.min(1.0, 8.0 * dt);
          } else {
            _l46ServoAngle = _l46TargetAngle;
          }
        }

        _l46PwmPulseWidth = 500.0 + (_l46ServoAngle / 180.0) * 2000.0;
      });
    });
  }

  void _startL47Simulation() {
    _l47Timer?.cancel();
    if (_paused) return;
    _l47LastTime = DateTime.now();
    _l47Timer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l47LastTime!).inMicroseconds / 1000000.0;
      _l47LastTime = now;

      setState(() {
        if (_l47AutoSequence) {
          _l47Countdown -= dt;
          if (_l47Countdown <= 0.0) {
            if (_l47Phase == 0) {
              _l47Phase = 1;
              _l47Direction = 0;
              _l47Countdown = 1.2;
            } else if (_l47Phase == 1) {
              _l47Phase = 2;
              _l47Direction = -1;
              _l47Countdown = 5.0;
            } else if (_l47Phase == 2) {
              _l47Phase = 3;
              _l47Direction = 0;
              _l47Countdown = 1.2;
            } else {
              _l47Phase = 0;
              _l47Direction = 1;
              _l47Countdown = 5.0;
            }
          }
        }

        final double targetSpeed = _l47Direction * 1000.0 * _l47SpeedPwm;
        final double accelRate = 2500.0;
        if (_l47MotorSpeed < targetSpeed) {
          _l47MotorSpeed = math.min(targetSpeed, _l47MotorSpeed + accelRate * dt);
        } else if (_l47MotorSpeed > targetSpeed) {
          _l47MotorSpeed = math.max(targetSpeed, _l47MotorSpeed - accelRate * dt);
        }

        if (_l47MotorSpeed.abs() > 1.0) {
          final double speedRadPerSec = (_l47MotorSpeed * 2 * math.pi) / 60.0;
          _l47MotorAngle = (_l47MotorAngle + speedRadPerSec * dt) % (2 * math.pi);
        }
      });
    });
  }

  void _startL48Simulation() {
    _l48Timer?.cancel();
    if (_paused) return;
    _l48LastTime = DateTime.now();
    _l48Timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l48LastTime!).inMicroseconds / 1000000.0;
      _l48LastTime = now;

      setState(() {
        _l48WaveTick += dt * 3.0;
        if (_l48AutoFluctuate) {
          _l48Temperature = (26.5 + 2.5 * math.sin(_l48WaveTick * 0.5)).clamp(15.0, 50.0);
          _l48Humidity = (54.0 - 1.8 * math.sin(_l48WaveTick * 0.5)).clamp(20.0, 90.0);
        }
      });
    });
  }

  void _startL49Simulation() {
    _l49Timer?.cancel();
    if (_paused) return;
    _l49LastTime = DateTime.now();
    _l49Timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l49LastTime!).inMicroseconds / 1000000.0;
      _l49LastTime = now;

      setState(() {
        if (_l49HeatSourceActive) {
          _l49Temperature = math.min(48.0, _l49Temperature + 4.5 * dt);
        } else if (_l49Temperature > 28.0) {
          _l49Temperature = math.max(28.0, _l49Temperature - 1.8 * dt);
        }

        final bool wasBuzzerOn = _l49BuzzerOn;
        _l49BuzzerOn = _l49Temperature > _l49Threshold;

        if (_l49BuzzerOn) {
          _l49AlarmPulse = (_l49AlarmPulse + dt * 6.0) % (2 * math.pi);
          if (!wasBuzzerOn) {
            _triggerBuzzerSoundLoop();
            _triggerChallengeCompletion();
          }
        } else {
          _l49AlarmPulse = 0.0;
        }
      });
    });
  }

  void _startL50Simulation() {
    _l50Timer?.cancel();
    if (_paused) return;
    _l50LastTime = DateTime.now();
    _l50Timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      final now = DateTime.now();
      final dt = now.difference(_l50LastTime!).inMicroseconds / 1000000.0;
      _l50LastTime = now;

      setState(() {
        // Thermal dynamics simulation
        final double heatIn = _l50HeatSourceActive ? 3.5 * dt : 0.6 * dt;
        final double heatOut = (_l50FanRpm / 1800.0) * 5.2 * dt;
        _l50Temperature = (_l50Temperature + heatIn - heatOut).clamp(18.0, 48.0);

        // Thermostat relay trigger logic
        _l50RelayActive = _l50Temperature > _l50Threshold;

        // Fan motor response
        if (_l50RelayActive) {
          _l50FanRpm = math.min(1800.0, _l50FanRpm + 3200.0 * dt);
        } else {
          _l50FanRpm = math.max(0.0, _l50FanRpm - 1400.0 * dt);
        }

        if (_l50FanRpm > 0.0) {
          final double speedRadPerSec = (_l50FanRpm * 2 * math.pi) / 60.0;
          _l50FanAngle = (_l50FanAngle + speedRadPerSec * dt) % (2 * math.pi);
        }
      });
    });
  }

  void _startL52Simulation() {
    _l52Timer?.cancel();
    if (_paused) return;
    _l52Timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted || _paused) {
        timer.cancel();
        return;
      }
      setState(() {
        _l52Tick += 0.03;
        if (_l52AutoSweep) {
          _l52MagnetDistance += _l52SweepDirection * 0.7;
          if (_l52MagnetDistance >= 52.0) {
            _l52MagnetDistance = 52.0;
            _l52SweepDirection = -1.0;
          } else if (_l52MagnetDistance <= 9.0) {
            _l52MagnetDistance = 9.0;
            _l52SweepDirection = 1.0;
          }
        }
        final double distCm = _l52MagnetDistance / 10.0;
        final double rawFlux = 120.0 / (1.0 + (distCm * distCm * 0.75));
        final double sign = _l52IsSouthPole ? 1.0 : -1.0;
        _l52MagneticFlux = sign * (rawFlux + math.sin(_l52Tick * 4) * 0.3);

        // A3144 Hall Switch operate threshold: Bop ~ 18.0 mT with South pole
        // Release threshold: Brp ~ 12.0 mT
        if (_l52IsSouthPole && _l52MagneticFlux >= 18.0) {
          if (!_l52MagnetDetected) {
            _l52MagnetDetected = true;
            _triggerChallengeCompletion();
          }
        } else if (!_l52IsSouthPole || _l52MagneticFlux < 12.0) {
          _l52MagnetDetected = false;
        }
      });
    });
  }

  void _l9ConveyorListener() {
    if (widget.levelIndex != 9 || _paused) return;
    final double currentVal = _fanController.value;
    double diff = currentVal - _lastFanValue;
    if (diff < 0) {
      diff += 1.0;
    }
    _lastFanValue = currentVal;

    final double speed = 0.06 * diff;
    setState(() {
      for (int i = 0; i < _l9Parcels.length; i++) {
        final double prevVal = _l9Parcels[i];
        _l9Parcels[i] += speed;
        // Check if it crossed x = 0.65
        if (prevVal < 0.65 && _l9Parcels[i] >= 0.65) {
          _l9ObjectCount++;
          if (GameState.instance.soundEnabled) {
            AudioService.play('click.mp3');
          }
        }
        if (_l9Parcels[i] >= 1.0) {
          _l9Parcels[i] = 0.0;
        }
      }
    });
  }

  void _l43ConveyorListener() {
    if ((widget.levelIndex != 43 && widget.levelIndex != 44) || _paused || !_l43ConveyorRunning) return;
    final double currentVal = _fanController.value;
    double diff = currentVal - _lastL43FanValue;
    if (diff < 0) {
      diff += 1.0;
    }
    _lastL43FanValue = currentVal;

    final double speed = 0.08 * diff;
    setState(() {
      _l43BeltOffset = (_l43BeltOffset + speed * 150) % 30.0;
      bool anyUnderSensor = false;
      for (int i = 0; i < _l43Parcels.length; i++) {
        final double prevVal = _l43Parcels[i];
        _l43Parcels[i] += speed;
        // Overhead HC-SR04 ultrasonic cone detection zone (x ≈ 0.58 to 0.72)
        if (_l43Parcels[i] >= 0.58 && _l43Parcels[i] <= 0.72) {
          anyUnderSensor = true;
        }
        // Crossing threshold triggering count
        if (prevVal < 0.65 && _l43Parcels[i] >= 0.65) {
          _l43ObjectCount++;
          if (GameState.instance.soundEnabled) {
            AudioService.play('click.mp3');
          }
        }
        if (_l43Parcels[i] >= 1.05) {
          _l43Parcels[i] = -0.05;
        }
      }
      _l43BeamInterrupted = anyUnderSensor;
    });
  }

  void _l43ManualSendParcel() {
    setState(() {
      _l43Parcels.add(0.0);
    });
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
  }

  void _l43ToggleConveyor() {
    setState(() {
      _l43ConveyorRunning = !_l43ConveyorRunning;
    });
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
  }

  void _l43ResetCount() {
    setState(() {
      _l43ObjectCount = 0;
    });
    if (GameState.instance.soundEnabled) {
      AudioService.play('click.mp3');
    }
  }

  void _l10MoistureListener() {
    if (widget.levelIndex != 10 || _paused) return;
    final double currentVal = _fanController.value;
    double diff = currentVal - _lastL10FanValue;
    if (diff < 0) {
      diff += 1.0;
    }
    _lastL10FanValue = currentVal;

    setState(() {
      // Automatic Closed-loop Moisture Control
      // Trigger pump ON below 30%
      // Turn pump OFF at 70% (fully watered)
      if (_l10Moisture < 30.0) {
        _l10PumpActive = true;
      } else if (_l10Moisture >= 70.0) {
        _l10PumpActive = false;
      }

      if (_l10PumpActive) {
        // Water pump is running: moisture increases by 10% per second
        _l10Moisture += 10.0 * diff * 0.8;
        if (_l10Moisture > 80.0) _l10Moisture = 80.0;
      } else {
        // Soil moisture decreases (evaporates) faster at higher sun temperatures
        final double dryRate = 1.0 + (_l10SunTemp - 15.0) / 10.0; // range: 1.0% to 4.0% per sec
        _l10Moisture -= dryRate * diff * 0.8;
        if (_l10Moisture < 10.0) _l10Moisture = 10.0;
      }
    });
  }

  void _l13FallListener() {
    if (widget.levelIndex != 13 || _paused) return;
    final int timeMs = DateTime.now().millisecondsSinceEpoch;
    final double cycleProgress = (timeMs % 8000) / 8000.0;

    double targetAcceleration;
    if (cycleProgress < 0.5) {
      // Walking phase (0.0 to 4.0s): acceleration is normal (16000)
      targetAcceleration = 16000.0;
    } else if (cycleProgress < 0.55) {
      // Slipping/Freefall phase (4.0s to 4.4s): acceleration drops to simulate free fall
      targetAcceleration = 4000.0; 
    } else if (cycleProgress < 0.8) {
      // Impact/Lying phase (4.4s to 6.4s): acceleration spikes/remains high (38000) so buzzer stays active
      targetAcceleration = 38000.0;
    } else {
      // Getting up / resetting phase (6.4s to 8.0s): acceleration returns to normal (16000)
      targetAcceleration = 16000.0;
    }

    if ((_l13Acceleration - targetAcceleration).abs() > 1.0) {
      setState(() {
        final bool wasBuzzerOn = _l13BuzzerOn;
        _l13Acceleration = targetAcceleration;
        if (_l13BuzzerOn && !wasBuzzerOn) {
          _triggerBuzzerSoundLoop();
        } else if (!_l13BuzzerOn) {
          _buzzerSoundTimer?.cancel();
          _buzzerSoundTimer = null;
        }
      });
    }
  }

  void _triggerBuzzerSoundLoop() {
    _buzzerSoundTimer?.cancel();
    if (_paused) return;

    bool isBuzzerOn = false;
    if (widget.levelIndex == 8 && _l8BuzzerOn) {
      isBuzzerOn = true;
    } else if (widget.levelIndex == 11 && _l11BuzzerOn) {
      isBuzzerOn = true;
    } else if (widget.levelIndex == 13 && _l13BuzzerOn) {
      isBuzzerOn = true;
    } else if (widget.levelIndex == 17 && _l17BuzzerOn) {
      isBuzzerOn = true;
    } else if ((widget.levelIndex == 49 || widget.levelIndex == 51) && _l49BuzzerOn) {
      isBuzzerOn = true;
    }

    if (!isBuzzerOn) return;

    if (GameState.instance.soundEnabled) {
      AudioService.play('warning.mp3');
    }

    int delayMs = 1500;

    _buzzerSoundTimer = Timer(
      Duration(milliseconds: delayMs),
      _triggerBuzzerSoundLoop,
    );
  }

  // ── Pause state ───────────────────────────────────────────────────
  bool _paused = false;

  final GlobalKey _lampKey = GlobalKey();
  final GlobalKey _sliderKey = GlobalKey();
  final GlobalKey _completionKey = GlobalKey();
  final GlobalKey _pauseBtnKey = GlobalKey();

  bool _showTutorial = false;
  int _sparkyStep = 0;

  Future<void> _checkTutorial() async {
    if (widget.levelIndex != 0) return;
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('completed_simulation_tutorial') ?? false;
    if (!completed) {
      setState(() {
        _showTutorial = true;
        _sparkyStep = 0;
      });
    }
  }

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_simulation_tutorial', true);
    setState(() {
      _showTutorial = false;
    });
  }

  void _skipTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_simulation_tutorial', true);
    setState(() {
      _showTutorial = false;
    });
  }

  List<SparkyStep> get _simulationSteps => [
        const SparkyStep(
          title: 'Interactive Device Simulation',
          text: 'Congratulations on completing the wiring and code structure! Now, you are in the Simulation environment, which displays your circuit executing in real-time.',
          cardAlignment: Alignment.center,
        ),
        SparkyStep(
          title: 'Warning Lamp Execution',
          text: 'This lamp blinks ON and OFF according to your block code logic. The pulse and light status reflect physical hardware behavior.',
          targetKey: _lampKey,
          cardAlignment: Alignment.bottomCenter,
        ),
        SparkyStep(
          title: 'Adjust Blink Speed',
          text: 'You can slide this bar to increase or decrease the frequency of the simulation ticks to verify program responsiveness.',
          targetKey: _sliderKey,
          requireAction: true,
          cardAlignment: Alignment.topCenter,
        ),
        SparkyStep(
          title: 'Complete and Proceed',
          text: 'You\'ve successfully completed Level 1! You earned coins as a reward. Tap "Next Level" to unlock the next challenge or "Main Menu" to exit.',
          targetKey: _completionKey,
          requireAction: true,
          cardAlignment: Alignment.topCenter,
        ),
      ];

  int _lastLives = 3;
  bool _showFlash = false;

  @override
  void initState() {
    super.initState();
    _carController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addListener(() {
        if ((widget.levelIndex == 1 || widget.levelIndex == 25) && !_paused) {
          _updateTrafficSimulation();
        }
      });
    _fanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.levelIndex == 9) {
      _fanController.addListener(_l9ConveyorListener);
    } else if (widget.levelIndex == 10) {
      _fanController.addListener(_l10MoistureListener);
    } else if (widget.levelIndex == 13) {
      _fanController.addListener(_l13FallListener);
    } else if (widget.levelIndex == 43 || widget.levelIndex == 44) {
      _fanController.addListener(_l43ConveyorListener);
    }
    EducationalFlow? flow;
    try {
      flow = educationalFlows.firstWhere((f) => f.levelIndex == widget.levelIndex);
    } catch (_) {}

    if (flow != null) {
      if (widget.levelIndex == 0) {
        _startBlinking();
      } else if (widget.levelIndex == 1) {
        _startTrafficLight();
      }
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && flow != null) {
          _showSuccessExplanationDialog(flow);
        }
      });
    }

    // ── LED module (Stage 1) simulations ──────────────────────────────
    if (widget.levelIndex == 22) {
      _ledOn = true; // LED Connection: steady ON, no blink timer
    } else if (widget.levelIndex == 23) {
      _startBlinking(); // Blink LED: reuse Level 1 blink
    }
    // ── LED module (Stage 2) simulations ──────────────────────────────
    if (widget.levelIndex == 24) {
      _startBlink2Leds(); // Blink 2 LEDs simultaneously
    } else if (widget.levelIndex == 25) {
      _startTrafficLight(); // Traffic Light: reuse Level 2 traffic sim
    }

    if (widget.levelIndex == 5 ||
        widget.levelIndex == 6 ||
        widget.levelIndex == 8 ||
        widget.levelIndex == 9 ||
        widget.levelIndex == 10 ||
        widget.levelIndex == 11 ||
        widget.levelIndex == 12 ||
        widget.levelIndex == 13 ||
        widget.levelIndex == 17 ||
        widget.levelIndex == 43 ||
        widget.levelIndex == 44) {
      _updateFanAnimation();
    }
    if (widget.levelIndex == 14) {
      _startL14Simulation();
    } else if (widget.levelIndex == 15) {
      _startL15Simulation();
    } else if (widget.levelIndex == 16) {
      _startL16Simulation();
    } else if (widget.levelIndex == 18) {
      _startL18FlashTimer();
    } else if (widget.levelIndex == 19) {
      _startL19Game();
    } else if (widget.levelIndex == 21) {
      _startL21Simulation();
    } else if (widget.levelIndex == 45) {
      _startL45Simulation();
    } else if (widget.levelIndex == 46) {
      _startL46Simulation();
    } else if (widget.levelIndex == 47) {
      _startL47Simulation();
    } else if (widget.levelIndex == 48) {
      _startL48Simulation();
    } else if (widget.levelIndex == 49 || widget.levelIndex == 51) {
      _startL49Simulation();
    } else if (widget.levelIndex == 50) {
      _startL50Simulation();
    } else if (widget.levelIndex == 52) {
      _startL52Simulation();
    }
    GameState.instance.addListener(_onGameStateChanged);
    _checkTutorial();
  }

  // ── Pause / Resume ────────────────────────────────────────────────
  void _pause() {
    setState(() => _paused = true);
    GameState.instance.pauseLevelSession();
    _blinkTimer?.cancel();
    _trafficTimer?.cancel();
    _l25BlinkTimer?.cancel();
    _l27BlinkTimer?.cancel();
    _l14AnimationTimer?.cancel();
    _l15AnimationTimer?.cancel();
    _l16AnimationTimer?.cancel();
    _l18FlashTimer?.cancel();
    _l21CycleTimer?.cancel();
    _l45Timer?.cancel();
    _l46Timer?.cancel();
    _l47Timer?.cancel();
    _l48Timer?.cancel();
    _l49Timer?.cancel();
    _l50Timer?.cancel();
    _l52Timer?.cancel();
    _carController.stop();
    _fanController.stop();
    _buzzerSoundTimer?.cancel();
    _buzzerSoundTimer = null;
  }

  void _resume() {
    setState(() => _paused = false);
    GameState.instance.resumeLevelSession();
    if (widget.levelIndex == 0) _startBlinking();
    if (widget.levelIndex == 1) _startTrafficLight();
    // ── LED module (Stage 1) simulations ──────────────────────────────
    if (widget.levelIndex == 22) {
      _ledOn = true; // LED Connection: steady ON
    } else if (widget.levelIndex == 23) {
      _startBlinking(); // Blink LED: reuse Level 1 blink
    }
    // ── LED module (Stage 2) simulations ──────────────────────────────
    if (widget.levelIndex == 24) {
      _startBlink2Leds();
    } else if (widget.levelIndex == 25) {
      _startTrafficLight();
    }
    // ── LED module (Stage 3) simulations ──────────────────────────────
    if (widget.levelIndex == 27) {
      _startOppositeBlink();
    }
    if (widget.levelIndex == 5 ||
        widget.levelIndex == 6 ||
        widget.levelIndex == 8 ||
        widget.levelIndex == 9 ||
        widget.levelIndex == 10 ||
        widget.levelIndex == 11 ||
        widget.levelIndex == 12 ||
        widget.levelIndex == 13 ||
        widget.levelIndex == 17 ||
        widget.levelIndex == 43 ||
        widget.levelIndex == 44) {
      _updateFanAnimation();
    }
    if (widget.levelIndex == 14) {
      _startL14Simulation();
    } else if (widget.levelIndex == 15) {
      _startL15Simulation();
    } else if (widget.levelIndex == 16) {
      _startL16Simulation();
    } else if (widget.levelIndex == 18) {
      _startL18FlashTimer();
    } else if (widget.levelIndex == 19) {
      _startL19Game();
    } else if (widget.levelIndex == 21) {
      _startL21Simulation();
    } else if (widget.levelIndex == 45) {
      _startL45Simulation();
    } else if (widget.levelIndex == 46) {
      _startL46Simulation();
    } else if (widget.levelIndex == 47) {
      _startL47Simulation();
    } else if (widget.levelIndex == 48) {
      _startL48Simulation();
    } else if (widget.levelIndex == 49 || widget.levelIndex == 51) {
      _startL49Simulation();
    } else if (widget.levelIndex == 50) {
      _startL50Simulation();
    } else if (widget.levelIndex == 52) {
      _startL52Simulation();
    }
    if ((widget.levelIndex == 8 && _l8BuzzerOn) ||
        (widget.levelIndex == 11 && _l11BuzzerOn) ||
        (widget.levelIndex == 13 && _l13BuzzerOn) ||
        (widget.levelIndex == 17 && _l17BuzzerOn) ||
        ((widget.levelIndex == 49 || widget.levelIndex == 51) && _l49BuzzerOn)) {
      _triggerBuzzerSoundLoop();
    }
  }

  void _updateFanAnimation() {
    if (!_paused) {
      _fanController.repeat();
    } else {
      _fanController.stop();
    }
  }

  void _showPauseMenu() {
    _pause();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PauseDialog(
        onResume: () { Navigator.pop(context); _resume(); },
        onMainMenu: () {
          Navigator.pop(context);
          Navigator.of(context).popUntil((r) => r.isFirst);
        },
        onExit: () {
          // Pop dialog then pop all screens until LevelSelect is on top.
          // Stack = [Main, LevelSelect, Workspace, (BlockCode?), Simulation].
          // LevelSelect is always at position 2 from bottom — pop everything
          // above it by counting: stop when only the 2nd route is on top.
          Navigator.pop(context); // close dialog
          int count = 0;
          Navigator.of(context).popUntil((route) {
            count++;
            // After first call route = Simulation (already popping),
            // keep going until Workspace is also popped.
            // LevelSelect itself should NOT be popped — it's the target.
            // We stop when route.isFirst (Main) OR when we've done ≥2 pops
            // (which clears Simulation + at most Workspace from stack).
            return route.isFirst || count >= 3;
          });
        },
      ),
    );
  }

  // ── Level 1 ───────────────────────────────────────────────────────
  void _startBlinking() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer.periodic(
      Duration(milliseconds: (_blinkSpeed * 1000).toInt()),
      (_) { if (!_paused) setState(() => _ledOn = !_ledOn); },
    );
  }

  // ── LED module Stage 2 · Level 1 – Blink 2 LEDs simultaneously ───
  void _startBlink2Leds() {
    _l25BlinkTimer?.cancel();
    _l25BlinkTimer = Timer.periodic(
      Duration(milliseconds: (_l25BlinkSpeed * 1000).toInt()),
      (_) {
        if (!_paused) {
          setState(() {
            _l25Led1On = !_l25Led1On;
            _l25Led2On = _l25Led1On; // both in sync
          });
        }
      },
    );
  }

  // ── LED module Stage 3 · Level 2 – Opposite Blink ─────────────────
  void _startOppositeBlink() {
    _l27BlinkTimer?.cancel();
    _l27BlinkTimer = Timer.periodic(
      Duration(milliseconds: (_l27BlinkSpeed * 1000).toInt()),
      (_) {
        if (!_paused) setState(() => _l27PairOn = !_l27PairOn);
      },
    );
  }

  // ── Level 2 ───────────────────────────────────────────────────────
  void _startTrafficLight() {
    _trafficTimer?.cancel();
    _trafficPhase = 0;
    _trafficCars.clear();
    _lastFrameTime = null;
    _trafficCars.add(_SimulationCar(
      x: -120,
      color: const Color(0xFF3A7BD5),
      isBraking: false,
    ));
    _carController.repeat();
    _trafficTimer = Timer.periodic(Duration(milliseconds: (_trafficDuration * 1000).toInt()), (_) {
      if (_paused) return;
      setState(() {
        _trafficPhase = (_trafficPhase + 1) % 3;
      });
    });
  }

  void _updateTrafficSimulation() {
    if (_paused) {
      _lastFrameTime = null;
      return;
    }
    final now = DateTime.now();
    if (_lastFrameTime == null) {
      _lastFrameTime = now;
      return;
    }
    double dt = now.difference(_lastFrameTime!).inMicroseconds / 1000000.0;
    _lastFrameTime = now;
    if (dt <= 0 || dt > 0.1) dt = 0.016;

    final screenW = MediaQuery.of(context).size.width;
    if (screenW <= 0) return;

    final double stopLineX = screenW - 260;
    const double carW = 120.0;
    const double carGap = 24.0;
    const double speed = 180.0;

    setState(() {
      final bool lightIsRedOrYellow = (_trafficPhase == 0 || _trafficPhase == 1);

      // Find the first car that hasn't crossed the stop line yet
      int firstStoppedIndex = -1;
      if (lightIsRedOrYellow) {
        for (int i = 0; i < _trafficCars.length; i++) {
          if (_trafficCars[i].x < stopLineX + 1.0) {
            firstStoppedIndex = i;
            break;
          }
        }
      }

      for (int i = 0; i < _trafficCars.length; i++) {
        final car = _trafficCars[i];
        
        // Calculate limitX for the current car
        double limitX;
        if (firstStoppedIndex != -1) {
          if (i == firstStoppedIndex) {
            limitX = stopLineX;
          } else if (i < firstStoppedIndex) {
            // Cars in front of the stopped car proceed off-screen, keeping distance from the car in front of them
            limitX = (i == 0) ? (screenW + 200) : (_trafficCars[i - 1].x - (carW + carGap));
          } else {
            // Cars behind the stopped car queue up behind the car in front of them
            limitX = _trafficCars[i - 1].x - (carW + carGap);
          }
        } else {
          // No cars stopped (either green light or all cars have crossed). All proceed off-screen, keeping distance
          limitX = (i == 0) ? (screenW + 200) : (_trafficCars[i - 1].x - (carW + carGap));
        }

        if (car.x < limitX) {
          double nextX = car.x + speed * dt;
          if (nextX >= limitX) {
            car.x = limitX;
            car.isBraking = true;
          } else {
            car.x = nextX;
            // Activate brake lights early as we approach the stop limit
            if (limitX - car.x < 100) {
              car.isBraking = true;
            } else {
              car.isBraking = false;
            }
          }
        } else {
          car.isBraking = true;
        }
      }

      _trafficCars.removeWhere((car) => car.x > screenW + 150);

      if (_trafficCars.length < 3 && (_trafficCars.isEmpty || _trafficCars.last.x > 80)) {
        final List<Color> carColors = [
          const Color(0xFF3A7BD5),
          const Color(0xFFD53A3A),
          const Color(0xFF3AD57B),
          const Color(0xFFE5B83B),
          const Color(0xFF8E44AD),
          const Color(0xFF1ABC9C),
        ];
        final randomColor = carColors[math.Random().nextInt(carColors.length)];
        _trafficCars.add(_SimulationCar(
          x: -150,
          color: randomColor,
          isBraking: false,
        ));
      }
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _trafficTimer?.cancel();
    _l25BlinkTimer?.cancel();
    _l27BlinkTimer?.cancel();
    _l35BuzzerTimer?.cancel();
    _buzzerSoundTimer?.cancel();
    _l14AnimationTimer?.cancel();
    _l15AnimationTimer?.cancel();
    _l16AnimationTimer?.cancel();
    _l18FlashTimer?.cancel();
    _l19Timer?.cancel();
    _l19BuzzerTimer?.cancel();
    _l20RollTimer?.cancel();
    _l20BuzzerTimer?.cancel();
    _l21CycleTimer?.cancel();
    _l45Timer?.cancel();
    _l46Timer?.cancel();
    _l47Timer?.cancel();
    _l48Timer?.cancel();
    _l49Timer?.cancel();
    _l50Timer?.cancel();
    _l52Timer?.cancel();
    _fanController.removeListener(_l9ConveyorListener);
    _fanController.removeListener(_l13FallListener);
    _fanController.removeListener(_l43ConveyorListener);
    _carController.dispose();
    _fanController.dispose();
    GameState.instance.removeListener(_onGameStateChanged);
    super.dispose();
  }

  void _onGameStateChanged() {
    if (!mounted) return;
    setState(() {});

    final gs = GameState.instance;
    if (gs.activeLevelIndex == widget.levelIndex) {
      if (gs.currentLives < _lastLives) {
        _lastLives = gs.currentLives;
        _triggerRedFlash();
      } else {
        _lastLives = gs.currentLives;
      }

      if (gs.currentLives <= 0) {
        final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
        if (isCurrent) {
          _showGameOverDialog();
        }
      }
    }
  }

  void _triggerRedFlash() {
    setState(() => _showFlash = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _showFlash = false);
      }
    });
  }

  void _showGameOverDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'GameOver',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (ctx, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        final double scale = 0.4 + 0.6 * anim.value;
        final double opacity = anim.value;

        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: Dialog(
              backgroundColor: const Color(0xFF1E1010).withValues(alpha: 0.85),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Colors.redAccent, width: 2),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withValues(alpha: 0.25),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.redAccent.withValues(alpha: 0.3),
                            blurRadius: 16,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.heart_broken_rounded,
                        color: Colors.redAccent,
                        size: 44,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'GAME OVER',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'You ran out of lives!\nYour circuit layout progress has been reset.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.redAccent, Color(0xFF900C3F)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.redAccent.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          GameState.instance.stopLevelSession();
                          Navigator.of(ctx).pop();
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        },
                        icon: const Icon(Icons.exit_to_app, color: Colors.white),
                        label: const Text(
                          'RETURN TO MENU',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Build ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A1A),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Level not found', style: TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      );
    }
    _checkChallengeStatus();
    final level = levels[widget.levelIndex];
    Widget bodyContent = widget.levelIndex == 0
        ? _buildLevel1Body()
        : widget.levelIndex == 1
            ? _buildLevel2Body()
            : widget.levelIndex == 2
                ? _buildLevel3Body()
                : widget.levelIndex == 3
                    ? _buildLevel4Body()
                    : widget.levelIndex == 4
                        ? _buildLevel5Body()
                        : widget.levelIndex == 5
                            ? _buildLevel6Body()
                            : widget.levelIndex == 6
                                ? _buildLevel7Body()
                                : widget.levelIndex == 7
                                    ? _buildLevelBatteryBody()
                                    : widget.levelIndex == 8
                                        ? _buildLevel8Body()
                                        : widget.levelIndex == 9
                                            ? _buildLevel9Body()
                                            : widget.levelIndex == 10
                                                ? _buildLevel10Body()
                                                : widget.levelIndex == 11
                                                    ? _buildLevel11Body()
                                                    : widget.levelIndex == 12
                                                        ? _buildLevel12Body()
                                                        : widget.levelIndex == 13
                                                            ? _buildLevel13Body()
                                                            : widget.levelIndex == 14
                                                                ? _buildLevel14Body()
                                                                : widget.levelIndex == 15
                                                                    ? _buildLevel15Body()
                                                                    : widget.levelIndex == 16
                                                                        ? _buildLevel16Body()
                                                                        : widget.levelIndex == 17
                                                                            ? _buildLevel17Body()
                                                                            : widget.levelIndex == 18
                                                                                ? _buildLevel18Body()
                                                                                : widget.levelIndex == 19
                                                                                    ? _buildLevel19Body()
                                                                                    : widget.levelIndex == 20
                                                                                        ? _buildLevel20Body()
                                                                                        : _buildLevel21Body();

    // ── LED module (Stage 1) levels reuse existing simulations ────────
    if (widget.levelIndex == 22) bodyContent = _buildLedConnectionBody();
    if (widget.levelIndex == 23) bodyContent = _buildBlinkLedBody();
    // ── LED module (Stage 2) levels ────────────────────────────────────
    if (widget.levelIndex == 24) bodyContent = _buildBlink2LedsBody();
    if (widget.levelIndex == 25) bodyContent = _buildTrafficLightModuleBody();
    // ── LED module (Stage 3) levels ────────────────────────────────────
    if (widget.levelIndex == 26) bodyContent = _buildDebugCircuitBody();
    if (widget.levelIndex == 27) bodyContent = _buildOppositBlinkBody();
    // ── LDR Sensor module (Stage 1 · Level 2) ──────────────────────────
    if (widget.levelIndex == 28) bodyContent = _buildLdrReadingBody();
    // ── LDR Sensor module (Stage 2) ────────────────────────────────────
    if (widget.levelIndex == 29) bodyContent = _buildNightLampBody();
    if (widget.levelIndex == 30) bodyContent = _buildLightSensitiveLedBody();
    // ── LDR Sensor module (Stage 3) ────────────────────────────────────
    if (widget.levelIndex == 31) bodyContent = _buildLdrDebugFixedBody();
    if (widget.levelIndex == 32) bodyContent = _buildDualLdrBody();
    // ── IR Sensor module (Stage 1) ──────────────────────────────────────
    if (widget.levelIndex == 33) bodyContent = _buildIrReadingBody();
    // ── IR Sensor module (Stage 2) ──────────────────────────────────────
    if (widget.levelIndex == 34) bodyContent = _buildIrLedBody();
    if (widget.levelIndex == 35) bodyContent = _buildParkingAlarmBody();
    // ── IR Sensor module (Stage 3) ──────────────────────────────────────
    if (widget.levelIndex == 36) bodyContent = _buildHandToggleLampBody();
    // ── OLED Display module (Stage 1) ───────────────────────────────────
    if (widget.levelIndex == 37) bodyContent = _buildOledHelloWorldBody();
    // ── OLED Display module (Stage 2) ───────────────────────────────────
    if (widget.levelIndex == 38) bodyContent = _buildDayNightDisplayBody();
    if (widget.levelIndex == 39) bodyContent = _buildParkingWarningDisplayBody();
    // ── OLED Display module (Stage 3) ───────────────────────────────────
    if (widget.levelIndex == 40) bodyContent = _buildCombinedDisplayBody(); // Debug level uses combined display
    // ── Ultrasonic Sensor module (Stage 1 · Level 2) ────────────────────
    if (widget.levelIndex == 41) bodyContent = _buildUltrasonicReadingBody();
    // ── Ultrasonic Sensor module (Stage 2 · Level 1) ────────────────────
    if (widget.levelIndex == 42) bodyContent = _buildUltrasonicParkingAlarmBody();
    // ── Ultrasonic Sensor module (Stage 2 · Level 2 & Stage 3 · Level 1) ─
    if (widget.levelIndex == 43 || widget.levelIndex == 44) bodyContent = _buildUltrasonicConveyorCounterBody();
    // ── Actuators module (Stage 1 · Level 2) ────────────────────────────
    if (widget.levelIndex == 45) bodyContent = _buildRelayDcMotorBody();
    // ── Actuators module (Stage 2 · Level 2) ────────────────────────────
    if (widget.levelIndex == 46) bodyContent = _buildServoSweepBody();
    // ── Actuators module (Stage 3 · Level 2) ────────────────────────────
    if (widget.levelIndex == 47) bodyContent = _buildL298nMotorDriverBody();
    // ── Temperature Sensor module (Stage 1 · Level 2) ───────────────────
    if (widget.levelIndex == 48) bodyContent = _buildTemperatureReadingBody();
    // ── Temperature Sensor module (Stage 2 · Level 1 & Stage 3 · Level 1 Debug) ─
    if (widget.levelIndex == 49 || widget.levelIndex == 51) bodyContent = _buildOverheatingAlarmBody();
    // ── Temperature Sensor module (Stage 2 · Level 2) ───────────────────
    if (widget.levelIndex == 50) bodyContent = _buildCoolingFanBody();
    // ── Hall Effect Sensor module (Stage 1 · Level 2) ───────────────────
    if (widget.levelIndex == 52) bodyContent = _buildHallSensorReadingBody();


    if (_showTutorial) {
      bodyContent = Stack(
        children: [
          bodyContent,
          Positioned.fill(
            child: SparkyGuideOverlay(
              steps: _simulationSteps,
              currentStepIndex: _sparkyStep,
              blockedKeys: [
                _pauseBtnKey,
                _sliderKey,
                _completionKey,
              ],
              onNext: () {
                if (_sparkyStep < _simulationSteps.length - 1) {
                  setState(() {
                    _sparkyStep++;
                  });
                } else {
                  _completeTutorial();
                }
              },
              onSkip: _skipTutorial,
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A),
        title: Text('Level ${level.level} — ${level.title}',
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          const Center(child: LevelHUD()),
          const SizedBox(width: 8),
          IconButton(
            key: _pauseBtnKey,
            icon: const Icon(Icons.pause_circle_outline, color: Colors.white70),
            tooltip: 'Pause',
            onPressed: _showPauseMenu,
          ),
        ],
      ),
      body: Stack(
        children: [
          bodyContent,
          // Mistakes red screen flash overlay
          if (_showFlash)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  color: Colors.redAccent.withValues(alpha: 0.35),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Level 1 UI ────────────────────────────────────────────────────
  Widget _buildLevel1Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Blinking Warning Lamp',
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          AnimatedContainer(
            key: _lampKey,
            duration: const Duration(milliseconds: 150),
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _ledOn ? Colors.red : const Color(0xFF3A0000),
              boxShadow: _ledOn
                  ? [const BoxShadow(color: Colors.red, blurRadius: 40, spreadRadius: 15)]
                  : [],
            ),
            child: Center(
              child: Icon(
                Icons.lightbulb,
                size: 70,
                color: _ledOn ? Colors.yellow : Colors.red.shade900,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _ledOn ? '● ON' : '○ OFF',
            style: TextStyle(
              color: _ledOn ? Colors.red : Colors.grey,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          const Text('Blink Speed', style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            key: _sliderKey,
            value: _blinkSpeed,
            min: 0.2,
            max: 3.0,
            activeColor: Colors.red,
            onChanged: (v) {
              setState(() {
                _blinkSpeed = v;
                if (v > 1.2 && !_l1ChallengeCompleted) {
                  _l1ChallengeCompleted = true;
                  if (GameState.instance.soundEnabled) {
                    AudioService.play('success.mp3');
                  }
                }
              });
              _startBlinking();
              if (_showTutorial && _sparkyStep == 2) {
                setState(() {
                  _sparkyStep = 3;
                });
              }
            },
          ),
          Text(
            '${_blinkSpeed.toStringAsFixed(1)} sec',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 24),
           const SizedBox.shrink(),
          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── LED Connection (LED module · Stage 1 · Level 1) ───────────────
  // Steady-ON LED simulation: the LED + 1k resistor is wired to a digital
  // GPIO and turned HIGH. No blink timer.
  Widget _buildLedConnectionBody() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'LED Connection',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your LED is wired and turned ON',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 140,
            height: 140,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.red,
              boxShadow: [
                BoxShadow(color: Colors.red, blurRadius: 40, spreadRadius: 15),
              ],
            ),
            child: const Center(
              child: Icon(Icons.lightbulb, size: 70, color: Colors.yellow),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '● ON',
            style: TextStyle(
              color: Colors.red,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 24),
          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Blink LED (LED module · Stage 1 · Level 2) ───────────────────
  // Reuses the _ledOn / _blinkTimer / _blinkSpeed state (same as Level 1),
  // started in initState / _resume for levelIndex == 23.
  Widget _buildBlinkLedBody() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Blink LED',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your LED blinks ON and OFF via a digital GPIO',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          AnimatedContainer(
            key: _lampKey,
            duration: const Duration(milliseconds: 150),
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _ledOn ? Colors.red : const Color(0xFF3A0000),
              boxShadow: _ledOn
                  ? [const BoxShadow(color: Colors.red, blurRadius: 40, spreadRadius: 15)]
                  : [],
            ),
            child: Center(
              child: Icon(
                Icons.lightbulb,
                size: 70,
                color: _ledOn ? Colors.yellow : Colors.red.shade900,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _ledOn ? '● ON' : '○ OFF',
            style: TextStyle(
              color: _ledOn ? Colors.red : Colors.grey,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          const Text('Blink Speed',
              style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            key: _sliderKey,
            value: _blinkSpeed,
            min: 0.2,
            max: 3.0,
            activeColor: Colors.redAccent,
            onChanged: (v) {
              setState(() => _blinkSpeed = v);
              _startBlinking();
            },
          ),
          Text(
            '${_blinkSpeed.toStringAsFixed(1)} sec',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 24),
          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Opposite Blink (LED module · Stage 3 · Level 2) ─────────────
  // LED 1 & LED 2 blink in sync; LED 3 is always the inverse.
  Widget _buildOppositBlinkBody() {
    final bool pairOn = _l27PairOn;
    final bool led3On = !pairOn;
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Opposite Blink',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'LED 1 & LED 2 blink together — LED 3 is always opposite',
            style: TextStyle(color: Colors.white70, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _oppositeLedBulb(pairOn, Colors.cyanAccent,        'LED 1'),
              _oppositeLedBulb(pairOn, Colors.cyanAccent,        'LED 2'),
              _oppositeLedBulb(led3On, Colors.deepOrangeAccent,  'LED 3'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text(pairOn ? '● ON' : '○ OFF',
                  style: TextStyle(
                      color: pairOn ? Colors.cyanAccent : Colors.white38,
                      fontSize: 13, fontWeight: FontWeight.bold)),
              Text(pairOn ? '● ON' : '○ OFF',
                  style: TextStyle(
                      color: pairOn ? Colors.cyanAccent : Colors.white38,
                      fontSize: 13, fontWeight: FontWeight.bold)),
              Text(led3On ? '● ON' : '○ OFF',
                  style: TextStyle(
                      color: led3On ? Colors.deepOrangeAccent : Colors.white38,
                      fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Blink Speed',
              style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            value: _l27BlinkSpeed,
            min: 0.2,
            max: 3.0,
            activeColor: Colors.tealAccent,
            onChanged: (v) {
              setState(() => _l27BlinkSpeed = v);
              _startOppositeBlink();
            },
          ),
          Text('${_l27BlinkSpeed.toStringAsFixed(1)} sec',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 16),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _oppositeLedBulb(bool on, Color glowColor, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on
                ? glowColor.withValues(alpha: 0.85)
                : const Color(0xFF1A1A2E),
            boxShadow: on
                ? [BoxShadow(color: glowColor, blurRadius: 28, spreadRadius: 8)]
                : [],
            border: Border.all(
                color: on ? glowColor : Colors.white12, width: 1.5),
          ),
          child: Center(
            child: Icon(Icons.lightbulb,
                size: 42,
                color: on ? Colors.yellowAccent : Colors.white12),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                color: on ? glowColor : Colors.white38,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ── Debugging the Circuit (LED module · Stage 3 · Level 1) ─────────
  // After the user fixes the three bugs and validation passes, all 3 LEDs
  // are correctly wired and show as lit (steady ON).
  Widget _buildDebugCircuitBody() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Circuit Fixed!',
            style: TextStyle(
                color: Colors.greenAccent,
                fontSize: 26,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'All three bugs are corrected — every LED is ON',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _debugLedBulb(Colors.red,    Colors.redAccent,         'RED'),
              _debugLedBulb(Colors.yellow, Colors.yellowAccent,      'YELLOW'),
              _debugLedBulb(Colors.green,  Colors.lightGreenAccent,  'GREEN'),
            ],
          ),
          const SizedBox(height: 28),
          // Summary of what was fixed
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                _debugFixRow(Icons.check_circle_rounded, Colors.greenAccent,
                    '🔴 RED LED', 'Polarity corrected — anode (+) now faces resistor'),
                const SizedBox(height: 10),
                _debugFixRow(Icons.check_circle_rounded, Colors.greenAccent,
                    '🟡 YELLOW LED', 'Moved from ADC-only pin 34 to a digital GPIO'),
                const SizedBox(height: 10),
                _debugFixRow(Icons.check_circle_rounded, Colors.greenAccent,
                    '🟢 GREEN LED', 'Connected to a digital GPIO through a resistor'),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _debugLedBulb(Color bodyColor, Color glowColor, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bodyColor,
            boxShadow: [
              BoxShadow(color: glowColor, blurRadius: 30, spreadRadius: 10),
            ],
          ),
          child: Center(
            child: Icon(Icons.lightbulb,
                size: 44, color: Colors.yellowAccent),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                color: glowColor,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _debugFixRow(IconData icon, Color color, String title, String detail) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                Text(detail,
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Blink 2 LEDs Simultaneously (LED module · Stage 2 · Level 1) ──
  Widget _buildBlink2LedsBody() {    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Blink 2 LEDs Simultaneously',
            style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Both LEDs blink in sync on two digital GPIOs',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _led2LedBulb(_l25Led1On, 'LED 1'),
              _led2LedBulb(_l25Led2On, 'LED 2'),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            _l25Led1On ? '● Both ON' : '○ Both OFF',
            style: TextStyle(
              color: _l25Led1On ? Colors.lightGreenAccent : Colors.grey,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          const Text('Blink Speed',
              style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            value: _l25BlinkSpeed,
            min: 0.2,
            max: 3.0,
            activeColor: Colors.lightGreenAccent,
            onChanged: (v) {
              setState(() => _l25BlinkSpeed = v);
              _startBlink2Leds();
            },
          ),
          Text(
            '${_l25BlinkSpeed.toStringAsFixed(1)} sec',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _led2LedBulb(bool on, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? Colors.lightGreen : const Color(0xFF003300),
            boxShadow: on
                ? [
                    BoxShadow(
                        color: Colors.lightGreenAccent,
                        blurRadius: 30,
                        spreadRadius: 10),
                  ]
                : [],
          ),
          child: Center(
            child: Icon(Icons.lightbulb,
                size: 50,
                color: on ? Colors.yellowAccent : Colors.green.shade900),
          ),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: TextStyle(
                color: on ? Colors.lightGreenAccent : Colors.white38,
                fontSize: 13,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ── Traffic Light (LED module · Stage 2 · Level 2) ─────────────────
  // Reuses the complete traffic light state (_trafficPhase, _trafficTimer,
  // _trafficCars, _trafficDuration, _carController) that was started
  // in initState / _resume for levelIndex == 25.
  Widget _buildTrafficLightModuleBody() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Traffic Light Simulation',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_phaseLabel(),
              style: TextStyle(
                  color: _phaseColor(),
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          SizedBox(
            height: 260,
            child: Stack(children: [
              // Sky gradient
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1A2A4A), Color(0xFF0A1428)]),
                  ),
                ),
              ),
              // Road
              Positioned(
                left: 0, right: 0, bottom: 0, height: 110,
                child: Container(
                  color: const Color(0xFF2A2A2A),
                  child: Column(children: [
                    const SizedBox(height: 48),
                    Row(
                      children: List.generate(
                        20,
                        (i) => Expanded(
                          child: Container(
                            height: 6,
                            margin:
                                const EdgeInsets.symmetric(horizontal: 6),
                            color: i.isEven
                                ? Colors.yellow
                                : Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              // Traffic light widget
              Positioned(
                  right: 80, bottom: 80, child: _buildTrafficLightWidget()),
              // Cars
              ..._trafficCars.map((car) {
                return Positioned(
                  left: car.x,
                  bottom: 60,
                  child: SizedBox(
                    width: 120,
                    height: 52,
                    child: CustomPaint(
                      painter: _CarPainter(
                        braking: car.isBraking,
                        color: car.color,
                      ),
                    ),
                  ),
                );
              }),
              // Phase dots
              Positioned(
                top: 16, left: 0, right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (i) => Container(
                      width: 12, height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _trafficPhase
                            ? _phaseColor()
                            : Colors.white12,
                        border: Border.all(
                          color: i == _trafficPhase
                              ? _phaseColor()
                              : Colors.white24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Cycle Speed',
              style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            value: _trafficDuration,
            min: 1.0,
            max: 6.0,
            activeColor: Colors.deepOrangeAccent,
            onChanged: (v) {
              setState(() => _trafficDuration = v);
              _startTrafficLight();
            },
          ),
          Text(
            '${_trafficDuration.toStringAsFixed(1)} sec per phase',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Debug: Light Sensitive LED — fixed result (Stage 3 · Level 1) ───
  // After the user corrects VCC→3V3 and AO→ADC GPIO, validation passes.
  // Show the circuit working: light slider controls LED brightness.
  Widget _buildLdrDebugFixedBody() {
    return _buildLightSensitiveLedBody(); // same visual — bugs fixed
  }

  // ── Dual LDR Block Code (Stage 3 · Level 2) ──────────────────────
  // Circuit is locked. Show both sensor outputs live so the user can
  // verify their block-code logic.
  Widget _buildDualLdrBody() {
    final bool   doHigh  = _l32DoHigh;
    final int    aoValue = _l32AoValue;
    final double light   = _l32LightLevel;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Dual LDR Sensor Output',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            doHigh ? '🌑  Dark conditions' : '☀️  Bright conditions',
            style: TextStyle(
                color: doHigh ? Colors.tealAccent : Colors.yellowAccent,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── Sensor tiles ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // LDR Sensor 1 — AO
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.yellowAccent.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.yellowAccent.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('LDR SENSOR 1',
                            style: TextStyle(
                                color: Colors.yellowAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1)),
                        const SizedBox(height: 4),
                        const Text('AO → GPIO 34',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 10)),
                        const SizedBox(height: 10),
                        Text(
                          '$aoValue',
                          style: const TextStyle(
                              color: Colors.yellowAccent,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace'),
                        ),
                        const Text('analogRead(34)',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // LDR Sensor 2 — DO
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.tealAccent.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.tealAccent.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('LDR SENSOR 2',
                            style: TextStyle(
                                color: Colors.tealAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1)),
                        const SizedBox(height: 4),
                        const Text('DO → GPIO 18',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 10)),
                        const SizedBox(height: 10),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: doHigh
                                ? Colors.tealAccent.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: doHigh
                                    ? Colors.tealAccent
                                    : Colors.white12),
                          ),
                          child: Text(
                            doHigh ? 'HIGH (1)' : 'LOW  (0)',
                            style: TextStyle(
                                color: doHigh
                                    ? Colors.tealAccent
                                    : Colors.white38,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace'),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text('digitalRead(18)',
                            style: TextStyle(
                                color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          // Light slider
          const Text('Light Level',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          Slider(
            value: light,
            min: 0,
            max: 100,
            activeColor: Colors.yellowAccent,
            inactiveColor: Colors.white12,
            onChanged: (v) => setState(() => _l32LightLevel = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Padding(
                padding: EdgeInsets.only(left: 24),
                child: Text('🌑 Dark',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 10)),
              ),
              Padding(
                padding: EdgeInsets.only(right: 24),
                child: Text('☀️ Bright',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 10)),
              ),
            ],
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Light Sensitive LED (LDR module · Stage 2 · Level 2) ───────────
  // LED brightness follows the ambient light: bright room → bright LED.
  // ldrValue = analogRead(AO) → 0–4095
  // pwmValue = ldrValue / 16  → 0–255
  // analogWrite(LED, pwmValue)
  Widget _buildLightSensitiveLedBody() {
    final double light      = _l30LightLevel;
    final int    ldrValue   = _l30LdrValue;
    final int    pwmValue   = _l30PwmValue;
    final double brightness = _l30LedBrightness;

    final Color ledColor = Color.lerp(
        const Color(0xFF1A1A2E), Colors.amber, brightness)!;
    final Color glowColor = Colors.amber.withValues(alpha: brightness * 0.8);

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Light Sensitive LED',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'LED brightness = $pwmValue / 255  (${(brightness * 100).round()}%)',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // ── LED bulb (fades with brightness) ────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ledColor,
              boxShadow: brightness > 0.05
                  ? [
                      BoxShadow(
                          color: glowColor,
                          blurRadius: 20 + brightness * 40,
                          spreadRadius: brightness * 18),
                    ]
                  : [],
              border: Border.all(
                  color: Colors.amber.withValues(alpha: 0.3 + brightness * 0.5),
                  width: 1.5),
            ),
            child: Center(
              child: Icon(Icons.lightbulb,
                  size: 62,
                  color: brightness > 0.05
                      ? Colors.yellowAccent.withValues(alpha: brightness)
                      : Colors.white12),
            ),
          ),

          const SizedBox(height: 24),

          // ── Light level slider ───────────────────────────────────
          const Text('Light Level (AO input)',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          Slider(
            value: light,
            min: 0,
            max: 100,
            activeColor: Colors.amberAccent,
            inactiveColor: Colors.white12,
            onChanged: (v) => setState(() => _l30LightLevel = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Padding(
                padding: EdgeInsets.only(left: 24),
                child: Text('Dark  (AO=0)',
                    style: TextStyle(color: Colors.white38, fontSize: 10)),
              ),
              Padding(
                padding: EdgeInsets.only(right: 24),
                child: Text('Bright  (AO=4095)',
                    style: TextStyle(color: Colors.white38, fontSize: 10)),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Value readout card ───────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.amberAccent.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.terminal,
                      color: Colors.amberAccent, size: 16),
                  const SizedBox(width: 8),
                  const Text('Value trace',
                      style: TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ]),
                const Divider(color: Colors.white10),
                const SizedBox(height: 4),
                _valueRow('ldrValue', ldrValue.toString(),
                    'analogRead(34)  — raw 0–4095',
                    Colors.yellowAccent),
                const SizedBox(height: 6),
                _valueRow('pwmValue', pwmValue.toString(),
                    'ldrValue / 16   — scaled 0–255',
                    Colors.orangeAccent),
                const SizedBox(height: 6),
                _valueRow('analogWrite', '$pwmValue',
                    'LED brightness on GPIO 2',
                    Colors.amberAccent),
              ],
            ),
          ),

          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _valueRow(String label, String value, String hint, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Text(
            '$label = $value',
            style: TextStyle(
                color: color,
                fontSize: 12,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(hint,
              style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ),
      ],
    );
  }

  // ── Night Lamp (LDR module · Stage 2 · Level 1) ─────────────────
  // Drag the light slider: dark → DO HIGH → LED ON, bright → DO LOW → LED OFF.
  Widget _buildNightLampBody() {
    final bool isDark  = _l29DoHigh;
    final bool ledOn   = _l29LedOn;
    final double light = _l29LightLevel;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Night Lamp',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            isDark ? '🌑  Dark — LED is ON' : '☀️  Bright — LED is OFF',
            style: TextStyle(
                color: isDark ? Colors.indigoAccent : Colors.yellowAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── Scene: sky + LED ────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 140,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Color.lerp(const Color(0xFF020210),
                      const Color(0xFF5BBCFF), light / 100)!,
                  Color.lerp(const Color(0xFF050520),
                      const Color(0xFF0A66C2), light / 100)!,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Sun / Moon
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Icon(
                        isDark ? Icons.nightlight_round : Icons.wb_sunny,
                        key: ValueKey(isDark),
                        color: isDark
                            ? Colors.blueGrey.shade200
                            : Colors.yellowAccent,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(isDark ? 'Night' : 'Day',
                        style: TextStyle(
                            color: isDark
                                ? Colors.blueGrey.shade300
                                : Colors.yellowAccent,
                            fontSize: 11)),
                  ],
                ),
                // LED bulb
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: ledOn
                            ? Colors.amber.withValues(alpha: 0.9)
                            : const Color(0xFF1A1A2E),
                        boxShadow: ledOn
                            ? [
                                BoxShadow(
                                    color: Colors.amber,
                                    blurRadius: 30,
                                    spreadRadius: 8),
                              ]
                            : [],
                        border: Border.all(
                            color: ledOn ? Colors.amber : Colors.white12,
                            width: 1.5),
                      ),
                      child: Icon(Icons.lightbulb,
                          size: 36,
                          color: ledOn ? Colors.white : Colors.white12),
                    ),
                    const SizedBox(height: 4),
                    Text(ledOn ? '● ON' : '○ OFF',
                        style: TextStyle(
                            color: ledOn ? Colors.amber : Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                // LDR DO status
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark
                            ? Colors.indigoAccent.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                            color: isDark
                                ? Colors.indigoAccent
                                : Colors.white12),
                      ),
                      child: Center(
                        child: Text(
                          isDark ? 'HIGH' : 'LOW',
                          style: TextStyle(
                              color: isDark
                                  ? Colors.indigoAccent
                                  : Colors.white38,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('DO pin',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          // Light slider
          const Text('Light Level',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          Slider(
            value: light,
            min: 0,
            max: 100,
            activeColor: Colors.yellowAccent,
            inactiveColor: Colors.white12,
            onChanged: (v) => setState(() => _l29LightLevel = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Padding(
                padding: EdgeInsets.only(left: 24),
                child: Text('🌑 Dark  (DO=HIGH, LED ON)',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 10)),
              ),
              Padding(
                padding: EdgeInsets.only(right: 24),
                child: Text('☀️ Bright  (DO=LOW, LED OFF)',
                    style:
                        TextStyle(color: Colors.white38, fontSize: 10)),
              ),
            ],
          ),

          const SizedBox(height: 12),
          // Logic info card
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Colors.indigoAccent, size: 18),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'IF digitalRead(DO) == HIGH → LED ON\n'
                    'ELSE → LED OFF',
                    style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        height: 1.5),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── LDR Sensor Reading (Module 3 · Stage 1 · Level 2) ────────────
  // Interactive simulation: drag a sun/cloud slider to change light level.
  // DO output: HIGH when dark, LOW when bright.
  // AO output: 0-4095 (inversely proportional to light).
  Widget _buildLdrReadingBody() {
    final bool isDark   = _l28DoHigh;
    final int  aoValue  = _l28AoValue;
    final double light  = _l28LightLevel; // 0=dark, 100=bright

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'LDR Sensor Values',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            isDark ? '🌑  Dark detected' : '☀️  Bright light detected',
            style: TextStyle(
                color: isDark ? Colors.blueGrey : Colors.yellowAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── Sun / cloud scene ────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Color.lerp(const Color(0xFF0A0A2A),
                      const Color(0xFF87CEEB), light / 100)!,
                  Color.lerp(const Color(0xFF0A0A2A),
                      const Color(0xFF1E90FF), light / 100)!,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Sun
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40 + light * 0.4,
                  height: 40 + light * 0.4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.yellowAccent.withValues(alpha: light / 100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.yellowAccent
                            .withValues(alpha: light / 200),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(Icons.wb_sunny,
                      color: Colors.orange
                          .withValues(alpha: (light / 100).clamp(0.1, 1.0)),
                      size: 36),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          // Light slider
          const Text('Light Level',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          Slider(
            value: light,
            min: 0,
            max: 100,
            activeColor: Colors.yellowAccent,
            inactiveColor: Colors.white12,
            onChanged: (v) => setState(() => _l28LightLevel = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Padding(
                padding: EdgeInsets.only(left: 24),
                child: Text('🌑 Dark',
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
              ),
              Padding(
                padding: EdgeInsets.only(right: 24),
                child: Text('☀️ Bright',
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Serial Monitor output ─────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.terminal, color: Colors.greenAccent, size: 16),
                  const SizedBox(width: 8),
                  const Text('Serial Monitor',
                      style: TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ]),
                const Divider(color: Colors.white10),
                const SizedBox(height: 4),
                // DO row
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.red.withValues(alpha: 0.2)
                          : Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: isDark ? Colors.redAccent : Colors.greenAccent),
                    ),
                    child: Text(
                      'DO: ${isDark ? "HIGH (1)" : "LOW  (0)"}',
                      style: TextStyle(
                          color: isDark ? Colors.redAccent : Colors.greenAccent,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isDark ? '← dark detected' : '← bright detected',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ]),
                const SizedBox(height: 8),
                // AO row
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.yellowAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: Colors.yellowAccent.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'AO: $aoValue',
                      style: const TextStyle(
                          color: Colors.yellowAccent,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '← 0–4095  (${(aoValue / 4095 * 100).round()}% of max)',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ]),
              ],
            ),
          ),

          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── OLED Hello World (OLED Display module · Stage 1 · Level 2) ────
  Widget _buildOledHelloWorldBody() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('OLED Hello World',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            _l37OledInitialized ? '✅ Display Ready' : '⚙️ Display Initializing...',
            style: TextStyle(
                color: _l37OledInitialized ? Colors.cyanAccent : Colors.white54,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── OLED Display Visualization ───────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D1A),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4), width: 2),
              boxShadow: [
                BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.15),
                    blurRadius: 20,
                    spreadRadius: 2),
              ],
            ),
            child: Column(
              children: [
                // OLED Screen
                Container(
                  width: 256,
                  height: 128,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade800, width: 3),
                  ),
                  child: Center(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 500),
                      opacity: _l37OledInitialized ? 1.0 : 0.0,
                      child: const Text(
                        'Hello World',
                        style: TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Screen info
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '128×64 OLED Display • I2C (0x3C)',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ── Initialize Button ─────────────────────────────────────
          if (!_l37OledInitialized)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() => _l37OledInitialized = true);
                  if (GameState.instance.soundEnabled) {
                    AudioService.play('success.mp3');
                  }
                },
                icon: const Icon(Icons.power_settings_new),
                label: const Text('Initialize Display'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

          const SizedBox(height: 16),

          // ── I2C Connection Info ───────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.cable_rounded, color: Colors.cyanAccent, size: 18),
                    SizedBox(width: 8),
                    Text('I2C Connections',
                        style: TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 10),
                _buildPinRow('VCC', 'Power (3.3V)', Colors.redAccent),
                const SizedBox(height: 6),
                _buildPinRow('GND', 'Ground', Colors.grey),
                const SizedBox(height: 6),
                _buildPinRow('SDA', 'GPIO 21 (Data)', Colors.greenAccent),
                const SizedBox(height: 6),
                _buildPinRow('SCL', 'GPIO 22 (Clock)', Colors.blueAccent),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Code Flow Info ────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, color: Colors.cyanAccent, size: 15),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'begin() → clear() → setCursor() → setTextSize() → print() → display()',
                  style: TextStyle(
                      color: Colors.white60, fontSize: 10, height: 1.4),
                ),
              ),
            ]),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPinRow(String pin, String desc, Color color) {
    return Row(
      children: [
        Container(
          width: 50,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Text(
            pin,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(desc,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ),
      ],
    );
  }

  // ── Day/Night Display (OLED Display module · Stage 2 · Level 1) ────
  Widget _buildDayNightDisplayBody() {
    final bool isDay = _l38IsDay;
    
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Day/Night Display',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            isDay ? '☀️ Daytime Detected' : '🌙 Nighttime Detected',
            style: TextStyle(
                color: isDay ? Colors.orangeAccent : Colors.blueAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'LDR DO: ${isDay ? "LOW (Light)" : "HIGH (Dark)"}',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 20),

          // ── Scene with LDR and OLED ──────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDay
                    ? [
                        Colors.orange.withValues(alpha: 0.08),
                        const Color(0xFF0D0D1A),
                      ]
                    : [
                        Colors.blue.withValues(alpha: 0.08),
                        const Color(0xFF0D0D1A),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: isDay
                      ? Colors.orangeAccent.withValues(alpha: 0.4)
                      : Colors.blueAccent.withValues(alpha: 0.4),
                  width: 2),
            ),
            child: Column(
              children: [
                // LDR Sensor
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.light_mode_rounded,
                        size: 40,
                        color: isDay ? Colors.orangeAccent : Colors.grey),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('LDR SENSOR',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                        Text(
                          isDay ? 'Light Detected' : 'Darkness Detected',
                          style: TextStyle(
                              color: isDay
                                  ? Colors.orangeAccent
                                  : Colors.blueAccent,
                              fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // OLED Display showing DAY/NIGHT
                Container(
                  width: 200,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade800, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      isDay ? 'DAY' : 'NIGHT',
                      style: TextStyle(
                          color: isDay
                              ? Colors.orangeAccent
                              : Colors.blueAccent,
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'OLED Display',
                  style: TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ── Toggle Day/Night Button ──────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() => _l38IsDay = !_l38IsDay);
              },
              icon: Icon(isDay ? Icons.nightlight_round : Icons.wb_sunny),
              label: Text(isDay ? 'Simulate Night' : 'Simulate Day'),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDay ? Colors.blueAccent : Colors.orangeAccent,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // ── Logic Info ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline,
                  color: Colors.cyanAccent, size: 15),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'LDR DO = LOW → Display "DAY" | LDR DO = HIGH → Display "NIGHT"',
                  style: TextStyle(
                      color: Colors.white60, fontSize: 10, height: 1.4),
                ),
              ),
            ]),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Car Parking Warning Display (OLED Display · Stage 2 · Level 2) ─
  Widget _buildParkingWarningDisplayBody() {
    final double distance = _l39CarDistance;
    final bool tooClose = _l39TooClose;
    final bool buzzerOn = _l39BuzzerOn;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Car Parking Warning Display',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            tooClose ? '⚠️ TOO CLOSE!' : '✅ Safe Distance',
            style: TextStyle(
                color: tooClose ? Colors.redAccent : Colors.greenAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Distance: ${distance.toInt()} cm',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 20),

          // ── Parking Scene with OLED and Buzzer ───────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tooClose
                    ? [
                        Colors.red.withValues(alpha: 0.12),
                        const Color(0xFF0D0D1A),
                      ]
                    : [
                        Colors.green.withValues(alpha: 0.08),
                        const Color(0xFF0D0D1A),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: tooClose
                      ? Colors.redAccent.withValues(alpha: 0.5)
                      : Colors.greenAccent.withValues(alpha: 0.3),
                  width: 2),
            ),
            child: Column(
              children: [
                // OLED Display showing STOP/SAFE
                Container(
                  width: 200,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade800, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      tooClose ? 'STOP' : 'SAFE',
                      style: TextStyle(
                          color: tooClose
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'OLED Display',
                  style: TextStyle(color: Colors.white38, fontSize: 10),
                ),
                const SizedBox(height: 16),

                // Buzzer Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: buzzerOn
                            ? Colors.deepOrange.withValues(alpha: 0.9)
                            : const Color(0xFF1A1A1A),
                        boxShadow: buzzerOn
                            ? [
                                const BoxShadow(
                                    color: Colors.deepOrangeAccent,
                                    blurRadius: 20,
                                    spreadRadius: 4),
                              ]
                            : [],
                        border: Border.all(
                            color: buzzerOn
                                ? Colors.deepOrangeAccent
                                : Colors.white12),
                      ),
                      child: Icon(
                        buzzerOn ? Icons.campaign : Icons.campaign_outlined,
                        size: 26,
                        color: buzzerOn ? Colors.white : Colors.white24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          buzzerOn ? '🔊 BUZZER ON' : '🔇 BUZZER OFF',
                          style: TextStyle(
                              color: buzzerOn
                                  ? Colors.deepOrangeAccent
                                  : Colors.white54,
                              fontSize: 13,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          buzzerOn ? 'GPIO 26 = HIGH' : 'GPIO 26 = LOW',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ── Distance Slider ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Row(
                  children: const [
                    Icon(Icons.straighten, color: Colors.cyanAccent, size: 18),
                    SizedBox(width: 8),
                    Text('Car Distance Control',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('Far',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                    Expanded(
                      child: Slider(
                        value: distance,
                        min: 0,
                        max: 100,
                        divisions: 100,
                        activeColor: tooClose
                            ? Colors.redAccent
                            : Colors.greenAccent,
                        inactiveColor: Colors.white12,
                        onChanged: (v) => setState(() => _l39CarDistance = v),
                      ),
                    ),
                    const Text('Close',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Logic Info ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, color: Colors.redAccent, size: 15),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Distance < 30 cm → IR OUT LOW → OLED shows "STOP" + Buzzer ON',
                  style: TextStyle(
                      color: Colors.white60, fontSize: 10, height: 1.4),
                ),
              ),
            ]),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Combined Display System (OLED Display module · Stage 3 · Level 1) ───
  Widget _buildCombinedDisplayBody() {
    final double lightLevel = _l40LightLevel;
    final double distance = _l40CarDistance;
    final bool isDay = _l40IsDay;
    final bool tooClose = _l40TooClose;
    final bool buzzerOn = _l40BuzzerOn;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Combined Display System',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            '${isDay ? "☀️ DAY" : "🌙 NIGHT"} · ${tooClose ? "⚠️ STOP" : "✅ SAFE"}',
            style: TextStyle(
                color: tooClose ? Colors.redAccent : Colors.greenAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── OLED Display showing both outputs ───────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tooClose
                    ? [
                        Colors.red.withValues(alpha: 0.12),
                        const Color(0xFF0D0D1A),
                      ]
                    : [
                        Colors.green.withValues(alpha: 0.08),
                        const Color(0xFF0D0D1A),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: tooClose
                      ? Colors.redAccent.withValues(alpha: 0.5)
                      : Colors.greenAccent.withValues(alpha: 0.3),
                  width: 2),
            ),
            child: Column(
              children: [
                // OLED Display
                Container(
                  width: 220,
                  height: 110,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade800, width: 3),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isDay ? 'DAY' : 'NIGHT',
                        style: TextStyle(
                            color: isDay ? Colors.yellowAccent : Colors.blueAccent,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tooClose ? 'STOP' : 'SAFE',
                        style: TextStyle(
                            color: tooClose
                                ? Colors.redAccent
                                : Colors.greenAccent,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'OLED Display',
                  style: TextStyle(color: Colors.white38, fontSize: 10),
                ),
                const SizedBox(height: 16),

                // Buzzer Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: buzzerOn
                            ? Colors.redAccent.withValues(alpha: 0.3)
                            : Colors.grey.shade900,
                        border: Border.all(
                            color: buzzerOn ? Colors.redAccent : Colors.grey,
                            width: 2),
                      ),
                      child: Center(
                        child: Icon(
                          buzzerOn ? Icons.volume_up : Icons.volume_off,
                          color: buzzerOn ? Colors.redAccent : Colors.grey,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      buzzerOn ? 'BUZZER ON' : 'BUZZER OFF',
                      style: TextStyle(
                          color: buzzerOn ? Colors.redAccent : Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Light Level Slider ────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      isDay ? Icons.wb_sunny : Icons.nights_stay,
                      color: isDay ? Colors.yellowAccent : Colors.blueAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Light Level: ${lightLevel.toInt()}%',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Dark',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                    Expanded(
                      child: Slider(
                        value: lightLevel,
                        min: 0,
                        max: 100,
                        divisions: 100,
                        activeColor: isDay
                            ? Colors.yellowAccent
                            : Colors.blueAccent,
                        inactiveColor: Colors.white12,
                        onChanged: (v) => setState(() => _l40LightLevel = v),
                      ),
                    ),
                    const Text('Bright',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Distance Slider ───────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.straighten,
                      color: tooClose ? Colors.redAccent : Colors.greenAccent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Car Distance: ${distance.toInt()} cm',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Far',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                    Expanded(
                      child: Slider(
                        value: distance,
                        min: 0,
                        max: 100,
                        divisions: 100,
                        activeColor: tooClose
                            ? Colors.redAccent
                            : Colors.greenAccent,
                        inactiveColor: Colors.white12,
                        onChanged: (v) => setState(() => _l40CarDistance = v),
                      ),
                    ),
                    const Text('Close',
                        style:
                            TextStyle(color: Colors.white38, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Logic Info ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.info_outline, color: Colors.cyanAccent, size: 15),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This level combines both Stage 2 features:',
                      style: TextStyle(
                          color: Colors.white60, fontSize: 10, height: 1.4),
                    ),
                  ),
                ]),
                const SizedBox(height: 4),
                const Text(
                  '• Light > 50% → LDR DO LOW → Display "DAY"',
                  style: TextStyle(
                      color: Colors.white54, fontSize: 9, height: 1.4),
                ),
                const Text(
                  '• Distance < 30 cm → IR OUT LOW → Display "STOP" + Buzzer ON',
                  style: TextStyle(
                      color: Colors.white54, fontSize: 9, height: 1.4),
                ),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Reading Ultrasonic Sensor (Ultrasonic module · Stage 1 · Level 2) ───
  Widget _buildUltrasonicReadingBody() {
    final double distance = _l41Distance;
    final int durationUs = (distance * 58).round();
    final bool inRange = distance >= 2.0 && distance <= 400.0;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Reading Ultrasonic Sensor',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'Distance: ${distance.toStringAsFixed(1)} cm • Pulse: $durationUs µs',
            style: const TextStyle(
                color: Colors.indigoAccent,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // ── Wave / Scene visualization ───────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            height: 180,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.indigo.withValues(alpha: 0.16),
                  const Color(0xFF0F172A),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.indigoAccent.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                // Sensor illustration
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.indigoAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.indigoAccent),
                      ),
                      child: const Icon(Icons.sensors_rounded,
                          color: Colors.indigoAccent, size: 36),
                    ),
                    const SizedBox(height: 6),
                    const Text('HC-SR04',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                    const Text('TRIG: 5 • ECHO: 18',
                        style: TextStyle(color: Colors.white38, fontSize: 8)),
                  ],
                ),
                const SizedBox(width: 14),

                // Dynamic Sound wave & distance indicator
                Expanded(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Sound wave pulses
                      Positioned.fill(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            5,
                            (i) => Icon(
                              Icons.wifi_rounded,
                              size: 16.0 + i * 4,
                              color: Colors.indigoAccent.withValues(
                                alpha: ((i + 1) / 5) * (inRange ? 0.8 : 0.2),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Target Obstacle
                      Align(
                        alignment: Alignment(
                          ((distance - 2) / (100 - 2) * 2 - 1).clamp(-1.0, 1.0),
                          0.0,
                        ),
                        child: Container(
                          width: 44,
                          height: 70,
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amberAccent.withValues(alpha: 0.4),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.crop_portrait_rounded,
                                color: Color(0xFF1E1E2E), size: 28),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Metrics Row ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('DISTANCE',
                            style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text('${distance.toStringAsFixed(1)} cm',
                            style: const TextStyle(color: Colors.cyanAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('ECHO TIME',
                            style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text('$durationUs µs',
                            style: const TextStyle(color: Colors.amberAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('FORMULA',
                            style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        const Text('µs ÷ 58',
                            style: TextStyle(color: Colors.greenAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Distance Slider ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Adjust Object Distance',
                        style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Text('${distance.toStringAsFixed(1)} cm',
                        style: const TextStyle(color: Colors.indigoAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: Colors.indigoAccent,
                    inactiveTrackColor: Colors.white12,
                    thumbColor: Colors.indigoAccent,
                    overlayColor: Colors.indigoAccent.withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: distance,
                    min: 2.0,
                    max: 100.0,
                    onChanged: (v) {
                      setState(() {
                        _l41Distance = v;
                      });
                      _triggerChallengeCompletion();
                    },
                  ),
                ),
              ],
            ),
          ),

          // ── Serial Monitor Output ─────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF060913),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.indigoAccent.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.terminal_rounded, color: Colors.greenAccent, size: 14),
                    SizedBox(width: 6),
                    Text('SERIAL MONITOR (115200 baud)',
                        style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '> TRIG 10µs pulse emitted...\n'
                  '> ECHO pulseIn() duration = $durationUs µs\n'
                  '> Distance = $durationUs / 58 = ${distance.toStringAsFixed(1)} cm',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.4),
                ),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Ultrasonic Parking Distance Alarm with OLED (Ultrasonic module · Stage 2 · Level 1) ───
  Widget _buildUltrasonicParkingAlarmBody() {
    final double distance = _l42CarDistance;
    final bool tooClose = _l42TooClose;
    final bool buzzerOn = _l42BuzzerOn;
    final int durationUs = (distance * 58).round();
    final double carProgress = ((100.0 - distance) / 95.0).clamp(0.0, 1.0);

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Parking Distance Alarm',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'HC-SR04 Ultrasonic Sensor + 128×64 OLED + Warning Buzzer',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 12),

          // ── Status Banner ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: tooClose
                  ? Colors.red.withValues(alpha: 0.18)
                  : Colors.green.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: tooClose
                    ? Colors.redAccent.withValues(alpha: 0.7)
                    : Colors.greenAccent.withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: tooClose
                  ? [
                      BoxShadow(
                        color: Colors.redAccent.withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
            child: Row(
              children: [
                Icon(
                  tooClose ? Icons.warning_rounded : Icons.check_circle_rounded,
                  color: tooClose ? Colors.redAccent : Colors.greenAccent,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tooClose ? '⚠️ STOP! OBJECT IN RANGE (≤ 30 cm)' : '✅ SAFE DISTANCE • REVERSING',
                        style: TextStyle(
                          color: tooClose ? Colors.redAccent : Colors.greenAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tooClose
                            ? 'Distance ${distance.toStringAsFixed(1)} cm ≤ 30 cm → Buzzer ON (GPIO 26) & OLED "STOP"'
                            : 'Distance ${distance.toStringAsFixed(1)} cm > 30 cm → Buzzer OFF & OLED "SAFE"',
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Interactive Parking Bay Scene ──
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 170,
            decoration: BoxDecoration(
              color: const Color(0xFF0A0F1D),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tooClose
                    ? Colors.redAccent.withValues(alpha: 0.6)
                    : Colors.cyanAccent.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                children: [
                  // Parking Bay Floor Grid & Caution Markings
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ParkingFloorPainter(
                        tooClose: tooClose,
                        carProgress: carProgress,
                        distanceCm: distance,
                      ),
                    ),
                  ),

                  // Stop Threshold Line at 30 cm
                  Positioned(
                    right: 90,
                    top: 15,
                    bottom: 15,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            '30 cm STOP',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Container(
                            width: 2,
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Barrier Wall on the Right
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 32,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF334155),
                            Color(0xFF1E293B),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        border: Border(
                          left: BorderSide(color: Color(0xFF64748B), width: 3),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(
                          6,
                          (i) => Container(
                            height: 10,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            color: (i.isEven ^ tooClose)
                                ? (tooClose ? Colors.redAccent : Colors.amberAccent)
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Reversing Car
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 100),
                    left: 20 + carProgress * 120,
                    top: 36,
                    child: _buildReversingCarWidget(tooClose: tooClose, buzzerOn: buzzerOn),
                  ),

                  // Distance readout badge
                  Positioned(
                    top: 8,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.straighten_rounded, color: Colors.cyanAccent, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'DISTANCE: ${distance.toStringAsFixed(1)} cm',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── OLED Display & Buzzer Side-by-Side ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 128×64 OLED Display Screen
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1E293B)),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'OLED DISPLAY (128×64 • 0x3C)',
                              style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                            Icon(Icons.screenshot_monitor_rounded, color: Colors.cyanAccent, size: 12),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Monospaced Pixel Screen
                        Container(
                          width: double.infinity,
                          height: 82,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: tooClose ? Colors.redAccent.withValues(alpha: 0.8) : const Color(0xFF00E5FF).withValues(alpha: 0.6),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: tooClose
                                    ? Colors.redAccent.withValues(alpha: 0.25)
                                    : const Color(0xFF00E5FF).withValues(alpha: 0.15),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'DIST: ${distance.toInt()} CM',
                                    style: const TextStyle(
                                      color: Color(0xFF00E5FF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  Text(
                                    tooClose ? '[STOP]' : '[SAFE]',
                                    style: TextStyle(
                                      color: tooClose ? Colors.redAccent : Colors.greenAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                              Center(
                                child: Text(
                                  tooClose ? 'STOP' : 'SAFE',
                                  style: TextStyle(
                                    color: tooClose ? Colors.redAccent : Colors.greenAccent,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tooClose ? '!!! CAUTION !!!' : 'CLEAR TO REVERSE',
                                    style: TextStyle(
                                      color: tooClose ? Colors.amberAccent : Colors.white54,
                                      fontSize: 8,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  Text(
                                    '${(distance * 58).toInt()} µs',
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 8,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // Buzzer Status Widget
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 122,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: buzzerOn
                            ? Colors.redAccent.withValues(alpha: 0.5)
                            : const Color(0xFF1E293B),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: buzzerOn ? Colors.redAccent : const Color(0xFF1E293B),
                            boxShadow: buzzerOn
                                ? [
                                    BoxShadow(
                                      color: Colors.redAccent.withValues(alpha: 0.6),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Icon(
                            buzzerOn ? Icons.campaign_rounded : Icons.campaign_outlined,
                            color: buzzerOn ? Colors.white : Colors.white38,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          buzzerOn ? 'BUZZER ON' : 'BUZZER OFF',
                          style: TextStyle(
                            color: buzzerOn ? Colors.redAccent : Colors.white54,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          buzzerOn ? 'GPIO 26 = HIGH' : 'GPIO 26 = LOW',
                          style: const TextStyle(color: Colors.white38, fontSize: 8),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Distance Slider ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Car Distance Control (HC-SR04)',
                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${distance.toStringAsFixed(1)} cm',
                      style: TextStyle(
                        color: tooClose ? Colors.redAccent : Colors.cyanAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: tooClose ? Colors.redAccent : Colors.cyanAccent,
                    inactiveTrackColor: Colors.white12,
                    thumbColor: tooClose ? Colors.redAccent : Colors.cyanAccent,
                    overlayColor: (tooClose ? Colors.redAccent : Colors.cyanAccent).withValues(alpha: 0.2),
                  ),
                  child: Slider(
                    value: distance,
                    min: 5.0,
                    max: 100.0,
                    onChanged: (v) {
                      setState(() {
                        _l42CarDistance = v;
                      });
                      _triggerChallengeCompletion();
                    },
                  ),
                ),
                // Preset Test Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildDistancePresetBtn('15 cm (STOP)', 15.0, Colors.redAccent),
                    _buildDistancePresetBtn('30 cm (Limit)', 30.0, Colors.amberAccent),
                    _buildDistancePresetBtn('55 cm (Approach)', 55.0, Colors.cyanAccent),
                    _buildDistancePresetBtn('85 cm (Safe)', 85.0, Colors.greenAccent),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Pin Status Grid ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('TRIG (PIN 5)', 'OUTPUT', Colors.indigoAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('ECHO (PIN 18)', '$durationUs µs', Colors.cyanAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('OLED (21/22)', tooClose ? 'STOP' : 'SAFE', tooClose ? Colors.redAccent : Colors.greenAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('BUZZER (26)', buzzerOn ? 'HIGH' : 'LOW', buzzerOn ? Colors.deepOrangeAccent : Colors.white38),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildDistancePresetBtn(String label, double val, Color col) {
    final bool isSelected = (_l42CarDistance - val).abs() < 1.0;
    return InkWell(
      onTap: () {
        setState(() {
          _l42CarDistance = val;
        });
        _triggerChallengeCompletion();
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? col.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? col : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? col : Colors.white60,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildMiniPinCard(String pin, String val, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Text(pin, style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(val, style: TextStyle(color: col, fontSize: 10, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildReversingCarWidget({required bool tooClose, required bool buzzerOn}) {
    return SizedBox(
      width: 140,
      height: 90,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Ultrasonic sound wave arcs radiating rightwards from rear bumper
          Positioned(
            right: -25,
            top: 25,
            child: Row(
              children: List.generate(
                3,
                (i) => Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18.0 + i * 4,
                    color: (tooClose ? Colors.redAccent : Colors.cyanAccent).withValues(alpha: 0.35 + i * 0.25),
                  ),
                ),
              ),
            ),
          ),

          // Car Body
          Positioned(
            left: 0,
            top: 15,
            width: 120,
            height: 60,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF1E3A8A),
                    Color(0xFF2563EB),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                  bottomRight: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Car Cabin / Windows
                  Positioned(
                    left: 20,
                    top: 6,
                    width: 70,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF93C5FD).withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  // Rear Tail Lights (Brake lights glowing red)
                  Positioned(
                    right: 2,
                    top: 14,
                    width: 6,
                    height: 18,
                    child: Container(
                      decoration: BoxDecoration(
                        color: tooClose ? Colors.redAccent : const Color(0xFF991B1B),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: tooClose
                            ? const [
                                BoxShadow(
                                  color: Colors.redAccent,
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ]
                            : [],
                      ),
                    ),
                  ),
                  // Mini HC-SR04 mounted on rear bumper
                  Positioned(
                    right: -4,
                    top: 36,
                    child: Container(
                      width: 12,
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1D4ED8),
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: Colors.white70, width: 0.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Wheels
          Positioned(
            left: 18,
            bottom: 5,
            child: _buildCarWheel(),
          ),
          Positioned(
            left: 82,
            bottom: 5,
            child: _buildCarWheel(),
          ),
        ],
      ),
    );
  }

  Widget _buildCarWheel() {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0F172A),
        border: Border.all(color: const Color(0xFF475569), width: 3),
      ),
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }

  // ── Ultrasonic Sensor module (Stage 2 · Level 2) ─────────────────────────
  // Object Counter in a conveyor belt using HC-SR04 ultrasonic sensor and OLED display.
  Widget _buildUltrasonicConveyorCounterBody() {
    final int count = _l43ObjectCount;
    final double distance = _l43Distance;
    final bool objectDetected = _l43BeamInterrupted;
    final bool running = _l43ConveyorRunning;
    final int echoUs = (distance * 58).round();

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 14),
          Text(
            widget.levelIndex == 44 ? 'Debug: Object Counter' : 'Conveyor Belt Object Counter',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.levelIndex == 44
                ? 'Circuit Debugged Successfully! • HC-SR04 + OLED Live Telemetry'
                : 'HC-SR04 Ultrasonic Sensor + 128×64 OLED Display (I2C)',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 10),

          // ── Status Banner ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: objectDetected
                  ? Colors.cyan.withValues(alpha: 0.18)
                  : Colors.indigo.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: objectDetected
                    ? Colors.cyanAccent.withValues(alpha: 0.8)
                    : Colors.white12,
                width: 1.5,
              ),
              boxShadow: objectDetected
                  ? [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.25),
                        blurRadius: 14,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
            child: Row(
              children: [
                Icon(
                  objectDetected ? Icons.all_inbox_rounded : Icons.sync_rounded,
                  color: objectDetected ? Colors.cyanAccent : Colors.white60,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        objectDetected
                            ? '📦 PARCEL DETECTED (DIST < 20 cm) • TALLY INCREMENTED'
                            : (running ? '🟢 CONVEYOR ACTIVE • SCANNING PARCELS' : '⏸️ CONVEYOR PAUSED'),
                        style: TextStyle(
                          color: objectDetected ? Colors.cyanAccent : Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Measured Distance: ${distance.toStringAsFixed(0)} cm • Total Count: $count parcels',
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Interactive Conveyor & Ultrasonic Scene ──
          Container(
            height: 220,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0F1D),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: objectDetected
                    ? Colors.cyanAccent.withValues(alpha: 0.6)
                    : Colors.white12,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _UltrasonicConveyorScene(
                    objectCount: count,
                    distance: distance,
                    objectDetected: objectDetected,
                    parcels: _l43Parcels,
                    beltOffset: _l43BeltOffset,
                    tick: _fanController.value,
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Interactive Action Controls ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: running ? const Color(0xFF1E293B) : Colors.green.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _l43ToggleConveyor,
                  icon: Icon(running ? Icons.pause_circle_outline : Icons.play_circle_outline, size: 16),
                  label: Text(running ? 'Pause Belt' : 'Run Belt', style: const TextStyle(fontSize: 11)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _l43ManualSendParcel,
                  icon: const Icon(Icons.add_box_rounded, size: 16),
                  label: const Text('Pass Parcel', style: const TextStyle(fontSize: 11)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF334155),
                    foregroundColor: Colors.white70,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _l43ResetCount,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Reset', style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Hardware Pin Status Cards ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('TRIG (PIN 5)', 'OUTPUT 10µs', Colors.indigoAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('ECHO (PIN 18)', '$echoUs µs', Colors.cyanAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('I2C OLED (21/22)', 'COUNT: $count', Colors.greenAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('DIST < 20', objectDetected ? 'DETECTED' : 'CLEAR', objectDetected ? Colors.amberAccent : Colors.white38),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  // ── Relay DC Motor Control (Actuators · Stage 1 · Level 2) ─────────────────
  Widget _buildRelayDcMotorBody() {
    final bool active = _l45RelayActive;
    final double rpm = _l45MotorRpm;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Relay DC Motor Control',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ESP32 GPIO 23 ➔ Relay Module (COM & NO) ➔ 9V DC Motor',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  active ? 'RELAY: ENERGIZED (CLOSED)' : 'RELAY: DE-ENERGIZED (OPEN)',
                  active ? const Color(0xFF10B981) : const Color(0xFF64748B),
                  active ? Icons.toggle_on : Icons.toggle_off,
                ),
                _buildStatusPill(
                  active ? 'MOTOR: SPINNING (${rpm.toStringAsFixed(0)} RPM)' : 'MOTOR: STOPPED',
                  active ? const Color(0xFF06B6D4) : const Color(0xFF475569),
                  active ? Icons.rotate_right : Icons.stop_circle_outlined,
                ),
                _buildStatusPill(
                  'CIRCUIT: 9V ISOLATED',
                  const Color(0xFF8B5CF6),
                  Icons.shield_outlined,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Center Interactive Circuit Canvas
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 230,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active ? const Color(0xFF10B981).withValues(alpha: 0.6) : const Color(0xFF334155),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: active ? const Color(0xFF10B981).withValues(alpha: 0.2) : Colors.black38,
                    blurRadius: 16,
                    spreadRadius: active ? 2 : 0,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _RelayMotorPainter(
                    relayActive: active,
                    motorAngle: _l45MotorAngle,
                    motorRpm: rpm,
                    tick: _l45CycleTimer,
                  ),
                  size: const Size(double.infinity, 230),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Control Action Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: active ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    setState(() {
                      _l45AutoPulse = false;
                      _l45RelayActive = !_l45RelayActive;
                    });
                    if (GameState.instance.soundEnabled) {
                      AudioService.play('click.mp3');
                    }
                  },
                  icon: Icon(active ? Icons.power_settings_new : Icons.flash_on, size: 18),
                  label: Text(
                    active ? 'Set GPIO 23: LOW (Cut Power)' : 'Set GPIO 23: HIGH (Energize Relay)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _l45AutoPulse ? const Color(0xFF3B82F6) : const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    side: BorderSide(color: _l45AutoPulse ? const Color(0xFF60A5FA) : const Color(0xFF475569)),
                  ),
                  onPressed: () {
                    setState(() {
                      _l45AutoPulse = !_l45AutoPulse;
                    });
                    if (GameState.instance.soundEnabled) {
                      AudioService.play('click.mp3');
                    }
                  },
                  icon: Icon(_l45AutoPulse ? Icons.sync : Icons.sync_disabled, size: 16),
                  label: Text(_l45AutoPulse ? 'Auto-Pulse ON (2.5s)' : 'Auto-Pulse OFF', style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('GPIO 23 (IN)', active ? 'HIGH (3.3V)' : 'LOW (0V)', active ? Colors.greenAccent : Colors.white38),
                const SizedBox(width: 6),
                _buildMiniPinCard('COIL STATE', active ? 'MAGNETIZED' : 'OFF', active ? Colors.amberAccent : Colors.white38),
                const SizedBox(width: 6),
                _buildMiniPinCard('CONTACTS', active ? 'COM ➔ NO' : 'COM ➔ NC', active ? Colors.cyanAccent : Colors.white38),
                const SizedBox(width: 6),
                _buildMiniPinCard('MOTOR PWR', active ? '9.0V LIVE' : '0.0V (SAFE)', active ? Colors.tealAccent : Colors.white38),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Info Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF38BDF8), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Why a Relay? The ESP32 operates at 3.3V and cannot power heavy inductive DC motors. The relay acts as an electrically isolated switch connecting the external 9V battery circuit!',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Servo Motor 0° to 90° Sweep (Actuators · Stage 2 · Level 2) ───────────
  Widget _buildServoSweepBody() {
    final double angle = _l46ServoAngle;
    final double pulse = _l46PwmPulseWidth;
    final bool autoSweep = _l46AutoSweep;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Servo Motor 0° to 90° Sweep',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ESP32 GPIO 18 (PWM 50Hz) ➔ SG90 Micro Servo Angular Sweep',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  'ANGLE: ${angle.toStringAsFixed(1)}°',
                  const Color(0xFF06B6D4),
                  Icons.explore,
                ),
                _buildStatusPill(
                  'PULSE: ${pulse.toStringAsFixed(0)} µs',
                  const Color(0xFFF59E0B),
                  Icons.waves,
                ),
                _buildStatusPill(
                  autoSweep ? 'AUTO SWEEP: ACTIVE (0° ↔ 90°)' : 'MANUAL CONTROL',
                  autoSweep ? const Color(0xFF10B981) : const Color(0xFF8B5CF6),
                  autoSweep ? Icons.sync : Icons.pan_tool_alt,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Center Interactive Servo Graphic
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _ServoMotorPainter(
                    servoAngle: angle,
                    pwmPulseWidth: pulse,
                  ),
                  size: const Size(double.infinity, 240),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Interactive Servo Slider & Preset Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('0°', style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Slider(
                        value: angle.clamp(0.0, 90.0),
                        min: 0.0,
                        max: 90.0,
                        activeColor: const Color(0xFF06B6D4),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l46AutoSweep = false;
                            _l46TargetAngle = v;
                            _l46ServoAngle = v;
                            _l46PwmPulseWidth = 500.0 + (_l46ServoAngle / 180.0) * 2000.0;
                          });
                        },
                      ),
                    ),
                    const Text('90°', style: TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: angle <= 2 ? const Color(0xFF06B6D4) : Colors.white24),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: angle <= 2 ? const Color(0xFF06B6D4).withValues(alpha: 0.2) : Colors.transparent,
                      ),
                      onPressed: () {
                        setState(() {
                          _l46AutoSweep = false;
                          _l46TargetAngle = 0.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      child: const Text('Move to 0° (500µs)', style: TextStyle(fontSize: 11)),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: (angle >= 43 && angle <= 47) ? const Color(0xFF06B6D4) : Colors.white24),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: (angle >= 43 && angle <= 47) ? const Color(0xFF06B6D4).withValues(alpha: 0.2) : Colors.transparent,
                      ),
                      onPressed: () {
                        setState(() {
                          _l46AutoSweep = false;
                          _l46TargetAngle = 45.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      child: const Text('Move to 45° (1000µs)', style: TextStyle(fontSize: 11)),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: angle >= 88 ? const Color(0xFF06B6D4) : Colors.white24),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: angle >= 88 ? const Color(0xFF06B6D4).withValues(alpha: 0.2) : Colors.transparent,
                      ),
                      onPressed: () {
                        setState(() {
                          _l46AutoSweep = false;
                          _l46TargetAngle = 90.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      child: const Text('Move to 90° (1500µs)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: autoSweep ? const Color(0xFF10B981) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        side: BorderSide(color: autoSweep ? const Color(0xFF34D399) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l46AutoSweep = !_l46AutoSweep;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: Icon(autoSweep ? Icons.pause : Icons.play_arrow, size: 16),
                      label: Text(autoSweep ? 'Pause Sweep' : 'Auto Sweep (0°-90°)', style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('PIN 18 (PWM)', '50 Hz (20ms)', Colors.orangeAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('PULSE WIDTH', '${pulse.toStringAsFixed(0)} µs', Colors.amberAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('SERVO ANGLE', '${angle.toStringAsFixed(1)}°', Colors.cyanAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('DUTY CYCLE', '${((pulse / 20000.0) * 100).toStringAsFixed(1)}%', Colors.purpleAccent),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Note
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: Color(0xFFFACC15), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'PWM Servo Control: Servo position is dictated by the HIGH pulse width inside each 20ms period (500µs = 0°, 1000µs = 45°, 1500µs = 90°). An internal potentiometer provides closed-loop position feedback!',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── L298N Bidirectional Motor Control (Actuators · Stage 3 · Level 2) ──────
  Widget _buildL298nMotorDriverBody() {
    final int dir = _l47Direction;
    final double speed = _l47MotorSpeed;
    final double countdown = _l47Countdown;
    final int phase = _l47Phase;
    final bool autoCycle = _l47AutoSequence;

    String phaseText;
    Color phaseColor;
    IconData phaseIcon;
    if (dir == 1) {
      phaseText = 'CLOCKWISE (CW) — FORWARD';
      phaseColor = const Color(0xFF10B981);
      phaseIcon = Icons.rotate_right;
    } else if (dir == -1) {
      phaseText = 'COUNTER-CLOCKWISE (CCW) — REVERSE';
      phaseColor = const Color(0xFFF97316);
      phaseIcon = Icons.rotate_left;
    } else {
      phaseText = 'MOTOR BRAKE / STOP';
      phaseColor = const Color(0xFFEF4444);
      phaseIcon = Icons.pan_tool;
    }

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'L298N Bidirectional Motor Control',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ESP32 (IN1: 18, IN2: 19, ENA: 5) ➔ L298N H-Bridge ➔ 5s CW & CCW',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  phaseText,
                  phaseColor,
                  phaseIcon,
                ),
                _buildStatusPill(
                  'COUNTDOWN: ${countdown.toStringAsFixed(1)}s',
                  const Color(0xFF06B6D4),
                  Icons.timer,
                ),
                _buildStatusPill(
                  'SPEED: ${speed.abs().toStringAsFixed(0)} RPM',
                  const Color(0xFF8B5CF6),
                  Icons.speed,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Center Interactive L298N Graphic
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: dir != 0 ? phaseColor.withValues(alpha: 0.6) : const Color(0xFF334155),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: phaseColor.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _L298nMotorPainter(
                    direction: dir,
                    speedPwm: _l47SpeedPwm,
                    motorAngle: _l47MotorAngle,
                    motorSpeed: speed,
                    phase: phase,
                    countdown: countdown,
                  ),
                  size: const Size(double.infinity, 240),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Controls & Speed Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Speed PWM: ', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Slider(
                        value: _l47SpeedPwm,
                        min: 0.3,
                        max: 1.0,
                        activeColor: const Color(0xFF06B6D4),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l47SpeedPwm = v;
                          });
                        },
                      ),
                    ),
                    Text('${(_l47SpeedPwm * 100).toStringAsFixed(0)}%', style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (dir == 1) ? const Color(0xFF10B981) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: (dir == 1) ? const Color(0xFF34D399) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l47AutoSequence = false;
                          _l47Direction = 1;
                          _l47Countdown = 5.0;
                          _l47Phase = 0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.rotate_right, size: 16),
                      label: const Text('Run CW (5s)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (dir == 0) ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: (dir == 0) ? const Color(0xFFF87171) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l47AutoSequence = false;
                          _l47Direction = 0;
                          _l47Countdown = 0.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.stop, size: 16),
                      label: const Text('Brake / Stop', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: (dir == -1) ? const Color(0xFFF97316) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: (dir == -1) ? const Color(0xFFFB923C) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l47AutoSequence = false;
                          _l47Direction = -1;
                          _l47Countdown = 5.0;
                          _l47Phase = 2;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.rotate_left, size: 16),
                      label: const Text('Run CCW (5s)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: autoCycle ? const Color(0xFF3B82F6) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: autoCycle ? const Color(0xFF60A5FA) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l47AutoSequence = true;
                          _l47Direction = 1;
                          _l47Countdown = 5.0;
                          _l47Phase = 0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.loop, size: 16),
                      label: const Text('Auto Cycle (5s CW ➔ CCW)', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('IN1 (PIN 18)', dir == 1 ? 'HIGH (1)' : 'LOW (0)', dir == 1 ? Colors.greenAccent : Colors.white38),
                const SizedBox(width: 6),
                _buildMiniPinCard('IN2 (PIN 19)', dir == -1 ? 'HIGH (1)' : 'LOW (0)', dir == -1 ? Colors.orangeAccent : Colors.white38),
                const SizedBox(width: 6),
                _buildMiniPinCard('ENA (PIN 5)', '${(_l47SpeedPwm * 255).round()} (PWM)', Colors.cyanAccent),
                const SizedBox(width: 6),
                _buildMiniPinCard('OUT1 / OUT2', dir == 1 ? '+12V / 0V' : dir == -1 ? '0V / +12V' : '0V / 0V (BRAKE)', dir != 0 ? Colors.tealAccent : Colors.white38),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Note
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.swap_horiz, color: Color(0xFF38BDF8), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'H-Bridge Mechanics: L298N contains 4 internal power transistors arranged in an "H" topology. Closing diagonal pairs switches current flow direction through the DC motor coils, reversing shaft rotation!',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Reading Temperature Sensor (Temperature Sensor · Stage 1 · Level 2) ──
  Widget _buildTemperatureReadingBody() {
    final double tempC = _l48Temperature;
    final double tempF = (tempC * 9 / 5) + 32.0;
    final double humidity = _l48Humidity;
    final bool autoDrift = _l48AutoFluctuate;

    final double heatIndexC = -8.784 + 1.611 * tempC + 2.338 * (humidity / 100.0) * tempC - 0.146 * tempC * (humidity / 100.0);

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Reading Temperature Sensor',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ESP32 (GPIO 4) ➔ DHT11 Digital Module (1-Wire Protocol) ➔ 40-Bit Frame',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  '${tempC.toStringAsFixed(1)} °C  /  ${tempF.toStringAsFixed(1)} °F',
                  const Color(0xFFF97316),
                  Icons.thermostat_rounded,
                ),
                _buildStatusPill(
                  'HUMIDITY: ${humidity.toStringAsFixed(1)}% RH',
                  const Color(0xFF06B6D4),
                  Icons.water_drop_rounded,
                ),
                _buildStatusPill(
                  'HEAT INDEX: ${heatIndexC.toStringAsFixed(1)} °C',
                  const Color(0xFF8B5CF6),
                  Icons.whatshot_rounded,
                ),
                _buildStatusPill(
                  'CHECKSUM: VALID (0x${(tempC.round() + humidity.round()).toRadixString(16).toUpperCase()})',
                  const Color(0xFF10B981),
                  Icons.verified_rounded,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Interactive Graphical Sensor Visualizer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFF97316).withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF97316).withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _TemperatureReadingPainter(
                    temperature: tempC,
                    humidity: humidity,
                    waveTick: _l48WaveTick,
                  ),
                  size: const Size(double.infinity, 240),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Controls & Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'Ambient Heat: ',
                      style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: Slider(
                        value: tempC,
                        min: 15.0,
                        max: 50.0,
                        activeColor: const Color(0xFFF97316),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l48AutoFluctuate = false;
                            _l48Temperature = v;
                          });
                        },
                      ),
                    ),
                    Text(
                      '${tempC.toStringAsFixed(1)} °C',
                      style: const TextStyle(color: Color(0xFFF97316), fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFFEF4444)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l48AutoFluctuate = false;
                          _l48Temperature = math.min(50.0, _l48Temperature + 3.0);
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.local_fire_department, size: 16),
                      label: const Text('Heater (+3°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l48AutoFluctuate = false;
                          _l48Temperature = math.max(15.0, _l48Temperature - 3.0);
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.ac_unit, size: 16),
                      label: const Text('Cooler (-3°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF64748B)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l48AutoFluctuate = false;
                          _l48Temperature = 26.5;
                          _l48Humidity = 54.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.restart_alt, size: 16),
                      label: const Text('Reset (26.5°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: autoDrift ? const Color(0xFFF97316) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: autoDrift ? const Color(0xFFFB923C) : const Color(0xFF475569)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l48AutoFluctuate = !_l48AutoFluctuate;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.waves, size: 16),
                      label: Text(autoDrift ? 'Auto Drift: ON' : 'Auto Drift: OFF', style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('GPIO 4 (DATA)', '1-WIRE BUS', const Color(0xFF38BDF8)),
                const SizedBox(width: 6),
                _buildMiniPinCard('PIN 3V3 (VCC)', '3.3V POWER', const Color(0xFFEF4444)),
                const SizedBox(width: 6),
                _buildMiniPinCard('PIN GND', '0V GROUND', const Color(0xFF94A3B8)),
                const SizedBox(width: 6),
                _buildMiniPinCard('DHT11 PACKET', '40 BITS OK', const Color(0xFF10B981)),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Note
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFFF97316), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '1-Wire Serial Framing: The DHT11 packs humidity (16-bit) and temperature (16-bit) into a 40-bit frame transmitted over a single digital line with a 4.7kΩ pull-up resistor. High-pulse duration distinguishes logic "0" (28µs) from logic "1" (70µs).',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Overheating Alarm (Temperature Sensor · Stage 2 · Level 1) ────────────
  Widget _buildOverheatingAlarmBody() {
    final double tempC = _l49Temperature;
    final double threshold = _l49Threshold;
    final bool buzzerOn = _l49BuzzerOn;
    final bool heatActive = _l49HeatSourceActive;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          Text(
            widget.levelIndex == 51 ? 'Debugged: Overheating Alarm' : 'Overheating Alarm',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.levelIndex == 51
                ? 'Circuit Debugged! ESP32 + DHT11 + Buzzer · Safety Threshold: 35.0 °C'
                : 'ESP32 + DHT11 Sensor + Piezo Buzzer · Safety Threshold: 35.0 °C',
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  buzzerOn ? 'CRITICAL OVERHEATING ALARM!' : 'STATUS: NORMAL / SAFE',
                  buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                  buzzerOn ? Icons.warning_rounded : Icons.verified_user_rounded,
                ),
                _buildStatusPill(
                  'TEMP: ${tempC.toStringAsFixed(1)} °C ${buzzerOn ? '(> 35°C)' : '(≤ 35°C)'}',
                  buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF06B6D4),
                  Icons.thermostat_rounded,
                ),
                _buildStatusPill(
                  buzzerOn ? 'BUZZER: SOUNDING (GPIO 26 HIGH)' : 'BUZZER: SILENT (GPIO 26 LOW)',
                  buzzerOn ? const Color(0xFFF97316) : const Color(0xFF64748B),
                  buzzerOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Center Graphic Container
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF334155),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: buzzerOn
                        ? const Color(0xFFEF4444).withValues(alpha: 0.25)
                        : Colors.transparent,
                    blurRadius: 18,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _OverheatingAlarmPainter(
                    temperature: tempC,
                    threshold: threshold,
                    buzzerOn: buzzerOn,
                    alarmPulse: _l49AlarmPulse,
                  ),
                  size: const Size(double.infinity, 240),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Temperature Slider & Heat Source Trigger
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Heat Probe: ', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Slider(
                        value: tempC,
                        min: 20.0,
                        max: 50.0,
                        activeColor: buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l49HeatSourceActive = false;
                            _l49Temperature = v;
                            final wasBuzzerOn = _l49BuzzerOn;
                            _l49BuzzerOn = _l49Temperature > _l49Threshold;
                            if (_l49BuzzerOn && !wasBuzzerOn) {
                              _triggerBuzzerSoundLoop();
                              _triggerChallengeCompletion();
                            }
                          });
                        },
                      ),
                    ),
                    Text(
                      '${tempC.toStringAsFixed(1)} °C',
                      style: TextStyle(
                        color: buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: heatActive ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: heatActive ? const Color(0xFFF87171) : const Color(0xFFEF4444)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l49HeatSourceActive = !_l49HeatSourceActive;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.whatshot, size: 16),
                      label: Text(
                        heatActive ? 'Heat Lamp: HEATING UP' : 'Apply Heat Lamp',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l49HeatSourceActive = false;
                          _l49Temperature = math.max(20.0, _l49Temperature - 5.0);
                          _l49BuzzerOn = _l49Temperature > _l49Threshold;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.mode_fan_off, size: 16),
                      label: const Text('Quick Cool (-5°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF10B981),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF10B981)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l49HeatSourceActive = false;
                          _l49Temperature = 28.0;
                          _l49BuzzerOn = false;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Set Safe (28°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFFF97316),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFFF97316)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l49HeatSourceActive = false;
                          _l49Temperature = 38.5;
                          _l49BuzzerOn = true;
                          _triggerBuzzerSoundLoop();
                          _triggerChallengeCompletion();
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.alarm, size: 16),
                      label: const Text('Trip Alarm (38.5°C)', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('GPIO 4 (DATA)', '${tempC.toStringAsFixed(1)} °C', const Color(0xFF38BDF8)),
                const SizedBox(width: 6),
                _buildMiniPinCard(
                  'GPIO 26 (BUZZER)',
                  buzzerOn ? 'HIGH (3.3V ON)' : 'LOW (0V OFF)',
                  buzzerOn ? const Color(0xFFEF4444) : Colors.white38,
                ),
                const SizedBox(width: 6),
                _buildMiniPinCard('THRESHOLD', '35.0 °C LIMIT', const Color(0xFFFBBF24)),
                const SizedBox(width: 6),
                _buildMiniPinCard(
                  'ALARM STATE',
                  buzzerOn ? 'EMERGENCY' : 'NORMAL',
                  buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Note
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: Color(0xFFEF4444), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Automated Safety Interlock: When temperature telemetry exceeds the 35°C setpoint, the conditional check triggers GPIO 26 HIGH, generating acoustic sound vibrations through the piezoelectric diaphragm to alert human operators.',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Automatic Cooling Fan (Temperature Sensor · Stage 2 · Level 2) ────────
  Widget _buildCoolingFanBody() {
    final double tempC = _l50Temperature;
    final double threshold = _l50Threshold;
    final bool relayActive = _l50RelayActive;
    final double fanRpm = _l50FanRpm;
    final bool heatActive = _l50HeatSourceActive;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Automatic Cooling Fan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Closed-Loop Thermal Regulation: DHT11 ➔ Relay (GPIO 23) ➔ DC Cooling Fan',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  relayActive ? 'COOLING FAN ACTIVE (>30°C)' : 'STANDBY / TARGET MET (≤30°C)',
                  relayActive ? const Color(0xFF10B981) : const Color(0xFF38BDF8),
                  relayActive ? Icons.toys : Icons.ac_unit,
                ),
                _buildStatusPill(
                  'TEMP: ${tempC.toStringAsFixed(1)} °C',
                  tempC > threshold ? const Color(0xFFF97316) : const Color(0xFF10B981),
                  Icons.thermostat_rounded,
                ),
                _buildStatusPill(
                  relayActive ? 'RELAY: COM ➔ NO (CLOSED)' : 'RELAY: COM ➔ NC (OPEN)',
                  relayActive ? const Color(0xFF06B6D4) : const Color(0xFF64748B),
                  Icons.electric_bolt_rounded,
                ),
                _buildStatusPill(
                  'FAN SPEED: ${fanRpm.toStringAsFixed(0)} RPM',
                  const Color(0xFF8B5CF6),
                  Icons.speed_rounded,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Center Graphic Container
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 240,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: relayActive ? const Color(0xFF10B981) : const Color(0xFF334155),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: relayActive
                        ? const Color(0xFF10B981).withValues(alpha: 0.2)
                        : Colors.transparent,
                    blurRadius: 16,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _CoolingFanCircuitPainter(
                    temperature: tempC,
                    threshold: threshold,
                    relayActive: relayActive,
                    fanAngle: _l50FanAngle,
                    fanRpm: fanRpm,
                    heatSourceActive: heatActive,
                  ),
                  size: const Size(double.infinity, 240),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Controls & Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Thermal Level: ', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Expanded(
                      child: Slider(
                        value: tempC,
                        min: 20.0,
                        max: 45.0,
                        activeColor: tempC > threshold ? const Color(0xFFF97316) : const Color(0xFF10B981),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l50Temperature = v;
                            _l50RelayActive = _l50Temperature > _l50Threshold;
                          });
                        },
                      ),
                    ),
                    Text(
                      '${tempC.toStringAsFixed(1)} °C',
                      style: TextStyle(
                        color: tempC > threshold ? const Color(0xFFF97316) : const Color(0xFF10B981),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: heatActive ? const Color(0xFFEF4444) : const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: heatActive ? const Color(0xFFF87171) : const Color(0xFFEF4444)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l50HeatSourceActive = !_l50HeatSourceActive;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.fireplace, size: 16),
                      label: Text(
                        heatActive ? 'CPU Thermal Load: ACTIVE' : 'CPU Thermal Load: OFF',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFFF97316),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFFF97316)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l50Temperature = math.min(45.0, _l50Temperature + 4.0);
                          _l50RelayActive = _l50Temperature > _l50Threshold;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.arrow_upward, size: 16),
                      label: const Text('Heat Pulse (+4°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l50Temperature = math.max(20.0, _l50Temperature - 4.0);
                          _l50RelayActive = _l50Temperature > _l50Threshold;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.arrow_downward, size: 16),
                      label: const Text('Cool Pulse (-4°C)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF64748B)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l50Temperature = 28.0;
                          _l50HeatSourceActive = false;
                          _l50RelayActive = false;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.restore, size: 16),
                      label: const Text('Reset Normal (28°C)', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Hardware Pin Cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildMiniPinCard('GPIO 4 (DATA)', '${tempC.toStringAsFixed(1)} °C', const Color(0xFF38BDF8)),
                const SizedBox(width: 6),
                _buildMiniPinCard(
                  'GPIO 23 (RELAY)',
                  relayActive ? 'HIGH (3.3V)' : 'LOW (0V)',
                  relayActive ? const Color(0xFF10B981) : Colors.white38,
                ),
                const SizedBox(width: 6),
                _buildMiniPinCard(
                  'RELAY CONTACT',
                  relayActive ? 'COM ➔ NO (CLOSED)' : 'COM ➔ NC (OPEN)',
                  relayActive ? const Color(0xFF06B6D4) : Colors.white38,
                ),
                const SizedBox(width: 6),
                _buildMiniPinCard(
                  'FAN MOTOR',
                  relayActive ? '+12V DC LIVE' : '0V ISOLATED',
                  relayActive ? const Color(0xFF8B5CF6) : Colors.white38,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Educational Note
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.autorenew_rounded, color: Color(0xFF10B981), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Closed-Loop Thermal Feedback: The ESP32 acts as an intelligent thermostat. Sensed heat exceeding 30°C triggers the relay to switch high-current battery power to the DC motor fan. Forced airflow dissipates heat until temperature drops back below setpoint!',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Connection of Hall Effect Sensor (Hall Effect · Stage 1 · Level 2) ───
  Widget _buildHallSensorReadingBody() {
    final double dist = _l52MagnetDistance;
    final double flux = _l52MagneticFlux;
    final bool isSouth = _l52IsSouthPole;
    final bool detected = _l52MagnetDetected;
    final bool autoSweep = _l52AutoSweep;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text(
            'Connection of Hall Effect Sensor',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'ESP32 digitalRead(GPIO 26) ➔ A3144 Digital Switch (Active LOW) ➔ Binary Magnet Trigger',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Digital State Banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: detected
                    ? const Color(0xFF10B981).withValues(alpha: 0.18)
                    : const Color(0xFF1E293B).withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: detected ? const Color(0xFF10B981) : const Color(0xFF475569),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    detected ? Icons.toggle_on_rounded : Icons.toggle_off_rounded,
                    color: detected ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    detected
                        ? 'DIGITAL LOGIC 0 (LOW) · MAGNET DETECTED (SWITCH CLOSED)'
                        : 'DIGITAL LOGIC 1 (HIGH) · NO MAGNET (SWITCH OPEN / PULL-UP)',
                    style: TextStyle(
                      color: detected ? const Color(0xFF34D399) : Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Status Badges
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildStatusPill(
                  'digitalRead(26): ${detected ? "0 (LOW)" : "1 (HIGH)"}',
                  detected ? const Color(0xFF10B981) : const Color(0xFF64748B),
                  detected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                ),
                _buildStatusPill(
                  'SENSOR: A3144 DIGITAL SWITCH',
                  const Color(0xFFA855F7),
                  Icons.memory_rounded,
                ),
                _buildStatusPill(
                  'SWITCH: ${detected ? "CLOSED (GND)" : "OPEN (PULL-UP)"}',
                  detected ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                  Icons.power_settings_new_rounded,
                ),
                _buildStatusPill(
                  'TRIP (Bop): ${detected ? "EXCEEDED (>18 mT)" : "BELOW TRIP (<12 mT)"}',
                  detected ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
                  Icons.speed_rounded,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Interactive Graphical Sensor Visualizer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 250,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: detected
                      ? const Color(0xFF10B981).withValues(alpha: 0.7)
                      : const Color(0xFFA855F7).withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (detected ? const Color(0xFF10B981) : const Color(0xFFA855F7))
                        .withValues(alpha: 0.18),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _HallSensorReadingPainter(
                    magnetDistance: dist,
                    isSouthPole: isSouth,
                    magneticFlux: flux,
                    magnetDetected: detected,
                    tick: _l52Tick,
                  ),
                  size: const Size(double.infinity, 250),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Controls & Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'Magnet Distance: ',
                      style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    Expanded(
                      child: Slider(
                        value: dist.clamp(6.0, 55.0),
                        min: 6.0,
                        max: 55.0,
                        activeColor: const Color(0xFFA855F7),
                        inactiveColor: const Color(0xFF334155),
                        onChanged: (v) {
                          setState(() {
                            _l52AutoSweep = false;
                            _l52MagnetDistance = v;
                          });
                        },
                      ),
                    ),
                    Text(
                      '${dist.toStringAsFixed(1)} mm',
                      style: const TextStyle(color: Color(0xFFA855F7), fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF10B981),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF10B981)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l52AutoSweep = false;
                          _l52MagnetDistance = 8.0;
                          _l52IsSouthPole = true;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.near_me_rounded, size: 16),
                      label: const Text('Bring Close (8mm)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: isSouth ? const Color(0xFFEF4444) : const Color(0xFF3B82F6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: BorderSide(color: isSouth ? const Color(0xFFEF4444) : const Color(0xFF3B82F6)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l52IsSouthPole = !_l52IsSouthPole;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.flip_camera_android_rounded, size: 16),
                      label: Text('Flip Pole (${isSouth ? "South" : "North"})', style: const TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFF94A3B8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFF64748B)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l52AutoSweep = false;
                          _l52MagnetDistance = 45.0;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: const Icon(Icons.pan_tool_rounded, size: 16),
                      label: const Text('Pull Away (45mm)', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: autoSweep
                            ? const Color(0xFFA855F7).withValues(alpha: 0.3)
                            : const Color(0xFF1E293B),
                        foregroundColor: const Color(0xFFA855F7),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        side: const BorderSide(color: Color(0xFFA855F7)),
                      ),
                      onPressed: () {
                        setState(() {
                          _l52AutoSweep = !_l52AutoSweep;
                        });
                        if (GameState.instance.soundEnabled) AudioService.play('click.mp3');
                      },
                      icon: Icon(autoSweep ? Icons.pause_circle_rounded : Icons.play_circle_rounded, size: 16),
                      label: Text('Auto-Sweep: ${autoSweep ? "ON" : "OFF"}', style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Digital Working Principle Callout Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lightbulb_rounded, color: Color(0xFFA855F7), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Digital Switch vs Analog Sensor: The A3144 is strictly a DIGITAL Hall switch! Inside, an integrated Schmitt trigger comparator monitors magnetic flux and snaps the output between binary Logic 1 (HIGH 3.3V) and Logic 0 (LOW 0V). Unlike analog sensors (e.g. SS49E) which output continuous voltages, the A3144 delivers clean, bounce-free digital pulses to the ESP32 via digitalRead()!',
                      style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Hand-Activated Toggle Lamp (IR Sensor module · Stage 3 · Level 1) ───
  // Draggable hand: drag across the IR sensor to toggle the lamp state (latches continuously until next pass).
  Widget _buildHandToggleLampBody() {
    final bool handPresent = _l36HandPresent;
    final bool ledOn       = _l36LedState;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 14),
          const Text(
            'Hand-Activated Toggle Lamp',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: ledOn
                  ? Colors.amber.withValues(alpha: 0.16)
                  : Colors.purple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: ledOn
                    ? Colors.amberAccent.withValues(alpha: 0.6)
                    : Colors.purpleAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ledOn ? Icons.lightbulb : Icons.lightbulb_outline,
                  size: 15,
                  color: ledOn ? Colors.amberAccent : Colors.white54,
                ),
                const SizedBox(width: 6),
                Text(
                  ledOn
                      ? '💡 Lamp LATCHED ON (Continuous) — GPIO 2 HIGH'
                      : '🌑 Lamp LATCHED OFF (Continuous) — GPIO 2 LOW',
                  style: TextStyle(
                    color: ledOn ? Colors.amberAccent : Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            handPresent
                ? '⚡ Hand currently reflecting IR beam — Edge detected!'
                : 'Drag the hand with mouse cursor across the IR sensor beam to toggle lamp',
            style: TextStyle(
              color: handPresent ? Colors.purpleAccent : Colors.white38,
              fontSize: 11,
              fontWeight: handPresent ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 12),

          // ── Interactive Simulation Arena ──────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 240,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFF0C0F17),
              border: Border.all(
                color: handPresent
                    ? Colors.purpleAccent.withValues(alpha: 0.6)
                    : (ledOn
                        ? Colors.amberAccent.withValues(alpha: 0.35)
                        : const Color(0xFF1E293B)),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: ledOn
                      ? Colors.amber.withValues(alpha: 0.12)
                      : Colors.black45,
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double arenaW = constraints.maxWidth;
                  const double arenaH = 240.0;
                  const double handW = 92.0;
                  const double handH = 82.0;

                  // IR Sensor position at left-center
                  final double sensorX = arenaW * 0.30;
                  final double sensorY = arenaH - 66.0;

                  // Detection zone: vertical beam column directly above the sensor
                  const double beamW = 100.0;
                  final double beamLeft = sensorX - (beamW / 2);
                  final double beamRight = sensorX + (beamW / 2);
                  const double beamTop = 10.0;
                  final double beamBottom = sensorY + 4.0;

                  // Desk Lamp fixture position on the right
                  final double lampX = arenaW * 0.76;
                  final double lampY = arenaH / 2 - 36.0;

                  if (!_l36PosInitialized) {
                    _l36HandPos = Offset(arenaW * 0.58, 36.0);
                    _l36PosInitialized = true;
                  }

                  // Check if draggable hand intersects the sensing beam
                  final double objLeft = _l36HandPos.dx;
                  final double objRight = _l36HandPos.dx + handW;
                  final double objTop = _l36HandPos.dy;
                  final double objBottom = _l36HandPos.dy + handH;

                  final bool overlaps = !(objRight < beamLeft ||
                      objLeft > beamRight ||
                      objBottom < beamTop ||
                      objTop > beamBottom);

                  // Edge-triggered latching logic:
                  // When hand enters beam (false -> true), toggle lamp state and increment count
                  if (overlaps != _l36HandPresent) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {
                          if (!_l36HandPresent && overlaps) {
                            // Rising edge: hand just entered beam -> toggle lamp!
                            _l36LedState = !_l36LedState;
                            _l36ToggleCount++;
                          }
                          _l36HandPresent = overlaps;
                        });
                      }
                    });
                  }

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) {
                      setState(() {
                        final targetX = (details.localPosition.dx - (handW / 2))
                            .clamp(8.0, arenaW - handW - 8.0);
                        final targetY = (details.localPosition.dy - (handH / 2))
                            .clamp(8.0, arenaH - handH - 8.0);
                        _l36HandPos = Offset(targetX, targetY);
                      });
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // ── Benchtop Grid Lines ─────────────────────
                        Positioned.fill(
                          child: CustomPaint(
                            painter: const _WorkbenchGridPainter(),
                          ),
                        ),

                        // ── Lamp Light Cone (when lit) ──────────────
                        if (ledOn)
                          Positioned(
                            left: lampX - 60,
                            top: lampY + 30,
                            width: 170,
                            height: arenaH - (lampY + 30),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amberAccent.withValues(alpha: 0.18),
                                    Colors.amber.withValues(alpha: 0.02),
                                    Colors.transparent,
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ),

                        // ── IR Sensing Beam Column (Upward from sensor) ──
                        Positioned(
                          left: beamLeft,
                          top: beamTop,
                          width: beamW,
                          height: beamBottom - beamTop,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: overlaps
                                    ? [
                                        Colors.purpleAccent.withValues(alpha: 0.35),
                                        Colors.purple.withValues(alpha: 0.12),
                                      ]
                                    : [
                                        Colors.deepOrangeAccent.withValues(alpha: 0.16),
                                        Colors.deepOrange.withValues(alpha: 0.04),
                                      ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: overlaps
                                    ? Colors.purpleAccent
                                    : Colors.deepOrangeAccent.withValues(alpha: 0.4),
                                width: overlaps ? 1.8 : 1.0,
                              ),
                              boxShadow: overlaps
                                  ? [
                                      BoxShadow(
                                        color: Colors.purpleAccent.withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (overlaps ? Colors.purpleAccent : Colors.deepOrangeAccent).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        overlaps ? Icons.radar : Icons.sensors,
                                        size: 11,
                                        color: overlaps ? Colors.purpleAccent : Colors.deepOrangeAccent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        overlaps ? 'BEAM REFLECTED' : 'IR SENSING BEAM',
                                        style: TextStyle(
                                          color: overlaps ? Colors.purpleAccent : Colors.deepOrangeAccent,
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Directional arrows
                                Column(
                                  children: [
                                    Icon(
                                      overlaps ? Icons.keyboard_double_arrow_down : Icons.keyboard_double_arrow_up,
                                      size: 20,
                                      color: overlaps
                                          ? Colors.purpleAccent.shade100
                                          : Colors.deepOrangeAccent.withValues(alpha: 0.4),
                                    ),
                                    Text(
                                      overlaps ? '⚡ ECHO TO Rx' : '↑ EMIT Tx ↑',
                                      style: TextStyle(
                                        color: overlaps ? Colors.purpleAccent : Colors.white24,
                                        fontSize: 7.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                        ),

                        // ── IR Sensor Hardware Module (bottom) ──────
                        Positioned(
                          left: sensorX - 44,
                          top: sensorY,
                          width: 88,
                          height: 58,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F3E6D),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: overlaps ? Colors.purpleAccent : const Color(0xFF1E5E9E),
                                width: overlaps ? 1.5 : 1.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black45,
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Optical Diodes (Tx & Rx) facing UP
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    // Tx Emitter
                                    Column(
                                      children: [
                                        Container(
                                          width: 11,
                                          height: 11,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.purple.shade200,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.purpleAccent.withValues(alpha: 0.8),
                                                blurRadius: 5,
                                              )
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        const Text('Tx', style: TextStyle(color: Colors.white70, fontSize: 6.5, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                    // Sensitivity Potentiometer
                                    Container(
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade800,
                                        borderRadius: BorderRadius.circular(2),
                                        border: Border.all(color: Colors.white24, width: 0.6),
                                      ),
                                      child: const Center(
                                        child: Text('+', style: TextStyle(color: Colors.white60, fontSize: 8, height: 1)),
                                      ),
                                    ),
                                    // Rx Photodiode
                                    Column(
                                      children: [
                                        Container(
                                          width: 11,
                                          height: 11,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: const Color(0xFF151515),
                                            border: Border.all(
                                              color: overlaps ? Colors.purpleAccent : Colors.white30,
                                              width: 1.0,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        const Text('Rx', style: TextStyle(color: Colors.white70, fontSize: 6.5, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ],
                                ),
                                // Status LED row & pin labels
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'IR SENSOR\nGPIO 15',
                                      style: TextStyle(color: Colors.white54, fontSize: 6.5, height: 1.1),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: overlaps
                                            ? Colors.purpleAccent.withValues(alpha: 0.3)
                                            : Colors.greenAccent.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        overlaps ? 'OUT: LOW' : 'OUT: HIGH',
                                        style: TextStyle(
                                          color: overlaps ? Colors.purpleAccent : Colors.greenAccent,
                                          fontSize: 6.5,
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

                        // ── Desk Lamp / LED Fixture (Right side) ─────
                        Positioned(
                          left: lampX - 35,
                          top: lampY,
                          width: 90,
                          height: 120,
                          child: Column(
                            children: [
                              // Glowing Bulb Dome
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ledOn
                                      ? Colors.amberAccent
                                      : const Color(0xFF22241C),
                                  boxShadow: ledOn
                                      ? [
                                          BoxShadow(
                                            color: Colors.amberAccent.withValues(alpha: 0.6),
                                            blurRadius: 35,
                                            spreadRadius: 8,
                                          ),
                                          BoxShadow(
                                            color: Colors.orangeAccent.withValues(alpha: 0.4),
                                            blurRadius: 18,
                                            spreadRadius: 3,
                                          ),
                                        ]
                                      : [],
                                  border: Border.all(
                                    color: ledOn
                                        ? Colors.amber
                                        : const Color(0xFF38382A),
                                    width: 2.0,
                                  ),
                                ),
                                child: Icon(
                                  ledOn ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
                                  size: 32,
                                  color: ledOn ? Colors.orange.shade900 : Colors.white24,
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Lamp Base Stand
                              Container(
                                width: 44,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF334155),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(height: 5),
                              // Lamp Status Badges
                              Text(
                                ledOn ? '● LAMP ON' : '○ LAMP OFF',
                                style: TextStyle(
                                  color: ledOn ? Colors.amberAccent : Colors.white38,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                ledOn ? 'GPIO 2 = HIGH' : 'GPIO 2 = LOW',
                                style: TextStyle(
                                  color: ledOn ? Colors.amber.shade200 : Colors.white24,
                                  fontSize: 8,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ── Reset Hand Button ────────────────────────
                        Positioned(
                          right: 10,
                          bottom: 8,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _l36HandPos = Offset(arenaW * 0.58, 36.0);
                              });
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.refresh, size: 11, color: Colors.white54),
                                  SizedBox(width: 4),
                                  Text(
                                    'Reset Hand',
                                    style: TextStyle(color: Colors.white54, fontSize: 9),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // ── Draggable Hand (Mouse cursor manipulation) ──
                        Positioned(
                          left: _l36HandPos.dx,
                          top: _l36HandPos.dy,
                          child: GestureDetector(
                            onPanStart: (_) => setState(() => _l36IsDragging = true),
                            onPanUpdate: (details) {
                              setState(() {
                                final nextX = (_l36HandPos.dx + details.delta.dx)
                                    .clamp(8.0, arenaW - handW - 8.0);
                                final nextY = (_l36HandPos.dy + details.delta.dy)
                                    .clamp(8.0, arenaH - handH - 8.0);
                                _l36HandPos = Offset(nextX, nextY);
                              });
                            },
                            onPanEnd: (_) => setState(() => _l36IsDragging = false),
                            child: MouseRegion(
                              cursor: _l36IsDragging
                                  ? SystemMouseCursors.grabbing
                                  : SystemMouseCursors.grab,
                              child: Container(
                                width: handW,
                                height: handH,
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: overlaps
                                      ? const Color(0xEE320F44)
                                      : const Color(0xDD1B162E),
                                  border: Border.all(
                                    color: overlaps
                                        ? Colors.purpleAccent
                                        : const Color(0xFFAB47BC).withValues(alpha: 0.7),
                                    width: overlaps ? 2.5 : 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: overlaps
                                          ? Colors.purpleAccent.withValues(alpha: 0.5)
                                          : Colors.black45,
                                      blurRadius: overlaps ? 16 : 8,
                                      spreadRadius: overlaps ? 2 : 0,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Grip Dots Handle
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: List.generate(
                                        4,
                                        (i) => Container(
                                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                          width: 3,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: overlaps ? Colors.purpleAccent : Colors.white30,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    // Hand Icon
                                    Icon(
                                      Icons.front_hand_rounded,
                                      size: 38,
                                      color: overlaps
                                          ? Colors.purpleAccent.shade100
                                          : const Color(0xFFCE93D8),
                                    ),
                                    const SizedBox(height: 2),
                                    // Hand Label
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        overlaps ? '⚡ IN BEAM' : '✋ DRAG ME',
                                        style: TextStyle(
                                          color: overlaps
                                              ? Colors.purpleAccent.shade100
                                              : Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Toggle Count & Latching Indicator ─────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.purpleAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.touch_app,
                  color: ledOn ? Colors.amberAccent : Colors.purpleAccent,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Toggle Count: $_l36ToggleCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: (ledOn ? Colors.amberAccent : Colors.white24).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              ledOn ? 'STATUS: CONTINUOUS ON' : 'STATUS: CONTINUOUS OFF',
                              style: TextStyle(
                                color: ledOn ? Colors.amberAccent : Colors.white70,
                                fontSize: 8.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Each pass over the IR sensor inverts state: 1st pass → ON, 2nd pass → OFF, 3rd pass → ON.\n'
                        'State remains latched continuously until the hand passes again!',
                        style: TextStyle(color: Colors.white60, fontSize: 10, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Logic explanation ─────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Colors.cyan, size: 15),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rising edge detection: prevOUT == HIGH && currentOUT == LOW → Toggle GPIO 2 state\n'
                    'Latching behavior: LED output is retained continuously across multiple loop cycles.',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
  // ── Object Detection LED (IR Sensor module · Stage 2 · Level 1) ───
  // Draggable object: move across the IR sensor above it to toggle LED ON/OFF.
  Widget _buildIrLedBody() {
    final bool detected = _l34ObjectDetected;
    final bool ledOn = _l34LedOn;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 14),
          const Text(
            'Object Detection LED',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: detected
                  ? Colors.redAccent.withValues(alpha: 0.15)
                  : Colors.greenAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: detected
                    ? Colors.redAccent.withValues(alpha: 0.5)
                    : Colors.greenAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  detected ? Icons.radar : Icons.check_circle_outline,
                  size: 14,
                  color: detected ? Colors.redAccent : Colors.greenAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  detected
                      ? '🔴  Object Detected Above Sensor — LED ON'
                      : '🟢  Beam Clear — No Obstacle Above Sensor — LED OFF',
                  style: TextStyle(
                    color: detected ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Interactive Simulation Arena ──────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 235,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFF0B0F1A),
              border: Border.all(
                color: detected
                    ? Colors.redAccent.withValues(alpha: 0.5)
                    : const Color(0xFF1E293B),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: detected
                      ? Colors.redAccent.withValues(alpha: 0.15)
                      : Colors.black38,
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double arenaW = constraints.maxWidth;
                  const double arenaH = 235.0;
                  const double objW = 98.0;
                  const double objH = 48.0;

                  // IR Sensor position at bottom-left/center
                  final double sensorX = arenaW * 0.32;
                  final double sensorY = arenaH - 64.0;

                  // Detection zone: vertical beam column directly above the sensor
                  const double beamW = 96.0;
                  final double beamLeft = sensorX - (beamW / 2);
                  final double beamRight = sensorX + (beamW / 2);
                  const double beamTop = 10.0;
                  final double beamBottom = sensorY + 4.0;

                  if (!_l34PosInitialized) {
                    _l34ObjectPos = Offset(arenaW * 0.62, 32.0);
                    _l34PosInitialized = true;
                  }

                  // Check if draggable object intersects the sensing beam above the sensor
                  final double objLeft = _l34ObjectPos.dx;
                  final double objRight = _l34ObjectPos.dx + objW;
                  final double objTop = _l34ObjectPos.dy;
                  final double objBottom = _l34ObjectPos.dy + objH;

                  final bool overlaps = !(objRight < beamLeft ||
                      objLeft > beamRight ||
                      objBottom < beamTop ||
                      objTop > beamBottom);

                  // Keep detection state synchronized
                  if (overlaps != _l34ObjectDetected) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() => _l34ObjectDetected = overlaps);
                      }
                    });
                  }

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) {
                      setState(() {
                        final targetX = (details.localPosition.dx - (objW / 2))
                            .clamp(8.0, arenaW - objW - 8.0);
                        final targetY = (details.localPosition.dy - (objH / 2))
                            .clamp(8.0, arenaH - objH - 8.0);
                        _l34ObjectPos = Offset(targetX, targetY);
                        final bool newOverlaps = !(
                            (targetX + objW) < beamLeft ||
                            targetX > beamRight ||
                            (targetY + objH) < beamTop ||
                            targetY > beamBottom);
                        _l34ObjectDetected = newOverlaps;
                      });
                    },
                    child: Stack(
                      children: [
                        // 1. Upward IR Sensing Beam (Detection zone above sensor)
                        Positioned(
                          left: beamLeft,
                          top: beamTop,
                          width: beamW,
                          height: beamBottom - beamTop,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: detected
                                    ? [
                                        Colors.redAccent.withValues(alpha: 0.35),
                                        Colors.red.withValues(alpha: 0.10),
                                      ]
                                    : [
                                        Colors.amber.withValues(alpha: 0.12),
                                        Colors.orangeAccent.withValues(alpha: 0.02),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: detected
                                    ? Colors.redAccent.withValues(alpha: 0.8)
                                    : Colors.orangeAccent.withValues(alpha: 0.3),
                                width: detected ? 1.8 : 1.2,
                              ),
                              boxShadow: detected
                                  ? [
                                      BoxShadow(
                                        color: Colors.redAccent.withValues(alpha: 0.3),
                                        blurRadius: 16,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        detected ? Icons.warning_amber_rounded : Icons.sensors,
                                        size: 13,
                                        color: detected ? Colors.redAccent : Colors.orangeAccent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        detected ? 'BEAM BLOCKED' : 'IR SENSING ZONE',
                                        style: TextStyle(
                                          color: detected ? Colors.redAccent : Colors.orangeAccent,
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (detected)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 4),
                                    child: Text(
                                      '⚡ REFLECTING TO RX ⚡',
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 14,
                                    color: detected
                                        ? Colors.redAccent.withValues(alpha: 0.7)
                                        : Colors.orangeAccent.withValues(alpha: 0.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 2. Logic Wire Trace: Sensor to LED
                        Positioned(
                          left: sensorX + 42,
                          top: sensorY + 22,
                          right: arenaW * 0.10 + 28,
                          height: 2,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: detected
                                  ? Colors.redAccent
                                  : const Color(0xFF1E293B),
                              boxShadow: detected
                                  ? [
                                      const BoxShadow(
                                        color: Colors.redAccent,
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [],
                            ),
                          ),
                        ),

                        // 3. IR Sensor Module at bottom
                        Positioned(
                          left: sensorX - 44,
                          top: sensorY,
                          width: 88,
                          height: 52,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF131D38),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: detected
                                    ? Colors.redAccent.withValues(alpha: 0.7)
                                    : const Color(0xFF334155),
                                width: 1.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // IR Emitter (Tx) and Receiver (Rx) protruding upwards
                                Positioned(
                                  top: -10,
                                  left: 14,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF7C3AED),
                                      border: Border.all(
                                        color: Colors.purpleAccent,
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.purpleAccent.withValues(alpha: 0.6),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Tx',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 7,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: -10,
                                  right: 14,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: detected ? Colors.redAccent : const Color(0xFF0F172A),
                                      border: Border.all(
                                        color: detected ? Colors.red : Colors.blueGrey,
                                        width: 1.2,
                                      ),
                                      boxShadow: detected
                                          ? [
                                              const BoxShadow(
                                                color: Colors.redAccent,
                                                blurRadius: 8,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Rx',
                                        style: TextStyle(
                                          color: detected ? Colors.white : Colors.white60,
                                          fontSize: 7,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Module Details & Indicator LED
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(height: 4),
                                      const Text(
                                        'IR SENSOR',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: detected ? const Color(0xFF22C55E) : Colors.black45,
                                              boxShadow: detected
                                                  ? [
                                                      const BoxShadow(
                                                        color: Color(0xFF22C55E),
                                                        blurRadius: 6,
                                                        spreadRadius: 1,
                                                      ),
                                                    ]
                                                  : [],
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            detected ? 'OUT: LOW' : 'OUT: HIGH',
                                            style: TextStyle(
                                              color: detected ? const Color(0xFF4ADE80) : Colors.white38,
                                              fontSize: 7.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 4. LED Actuator on the right
                        Positioned(
                          right: arenaW * 0.10,
                          top: (arenaH - 96) / 2,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ledOn ? const Color(0xFFFF1E46) : const Color(0xFF330505),
                                  border: Border.all(
                                    color: ledOn ? Colors.redAccent : const Color(0xFF4A0A0A),
                                    width: 2.0,
                                  ),
                                  boxShadow: ledOn
                                      ? [
                                          const BoxShadow(
                                            color: Color(0xFFFF1E46),
                                            blurRadius: 28,
                                            spreadRadius: 8,
                                          ),
                                          const BoxShadow(
                                            color: Colors.yellowAccent,
                                            blurRadius: 10,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : [],
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.lightbulb,
                                    size: 30,
                                    color: ledOn ? Colors.yellowAccent : Colors.red.shade900,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ledOn
                                      ? const Color(0xFF330505)
                                      : const Color(0xFF141824),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: ledOn ? Colors.redAccent : Colors.white12,
                                  ),
                                ),
                                child: Text(
                                  ledOn ? '● LED: HIGH (ON)' : '○ LED: LOW (OFF)',
                                  style: TextStyle(
                                    color: ledOn ? Colors.redAccent : Colors.white38,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 5. Draggable Object (The Obstacle)
                        Positioned(
                          left: _l34ObjectPos.dx,
                          top: _l34ObjectPos.dy,
                          child: GestureDetector(
                            onPanStart: (_) => setState(() => _l34IsDragging = true),
                            onPanUpdate: (details) {
                              setState(() {
                                final newX = (_l34ObjectPos.dx + details.delta.dx)
                                    .clamp(8.0, arenaW - objW - 8.0);
                                final newY = (_l34ObjectPos.dy + details.delta.dy)
                                    .clamp(8.0, arenaH - objH - 8.0);
                                _l34ObjectPos = Offset(newX, newY);
                                final bool isInside = !(
                                    (newX + objW) < beamLeft ||
                                    newX > beamRight ||
                                    (newY + objH) < beamTop ||
                                    newY > beamBottom);
                                _l34ObjectDetected = isInside;
                              });
                            },
                            onPanEnd: (_) => setState(() => _l34IsDragging = false),
                            onPanCancel: () => setState(() => _l34IsDragging = false),
                            child: MouseRegion(
                              cursor: _l34IsDragging
                                  ? SystemMouseCursors.grabbing
                                  : SystemMouseCursors.grab,
                              child: AnimatedScale(
                                scale: _l34IsDragging ? 1.05 : 1.0,
                                duration: const Duration(milliseconds: 100),
                                child: Container(
                                  width: objW,
                                  height: objH,
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: overlaps
                                        ? const Color(0xFF3B1219)
                                        : const Color(0xFF1E2638),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: overlaps
                                          ? Colors.redAccent
                                          : (_l34IsDragging ? Colors.cyanAccent : const Color(0xFF475569)),
                                      width: overlaps ? 2.0 : 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: overlaps
                                            ? Colors.redAccent.withValues(alpha: 0.4)
                                            : (_l34IsDragging
                                                ? Colors.cyanAccent.withValues(alpha: 0.3)
                                                : Colors.black45),
                                        blurRadius: _l34IsDragging ? 14 : 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        overlaps
                                            ? Icons.front_hand_rounded
                                            : Icons.pan_tool_rounded,
                                        size: 19,
                                        color: overlaps ? Colors.redAccent : Colors.cyanAccent,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                overlaps ? 'IN BEAM' : 'OBSTACLE',
                                                style: TextStyle(
                                                  color: overlaps ? Colors.redAccent : Colors.white,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.bold,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                _l34IsDragging ? 'Moving...' : 'Drag me',
                                                style: TextStyle(
                                                  color: overlaps ? Colors.red.shade200 : const Color(0xFF94A3B8),
                                                  fontSize: 8.0,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),

          // ── Instruction & Reset controls ──────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.touch_app_rounded, color: Colors.cyanAccent, size: 14),
                    SizedBox(width: 6),
                    Text(
                      'Drag the obstacle with mouse cursor across the IR sensor above it to toggle LED',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _l34PosInitialized = false;
                      _l34ObjectDetected = false;
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.refresh_rounded, size: 12, color: Colors.white70),
                        SizedBox(width: 4),
                        Text(
                          'Reset Object',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Logic info ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.greenAccent, size: 16),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'OUT = LOW (obstacle above sensor reflects beam) → GPIO 2 HIGH → LED ON\n'
                    'OUT = HIGH (clear path, beam unreflected)       → GPIO 2 LOW  → LED OFF',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── Car Parking Alarm (IR Sensor module · Stage 2 · Level 2) ───────
  // Car moves towards wall based on slider or direct drag. IR waves animate. Buzzer when close.
  Widget _buildParkingAlarmBody() {
    final double distance = _l35CarDistance.clamp(0.0, 100.0); // 0=close to sensor wall, 100=far
    final bool detected   = _l35ObjectDetected; // < 30
    final bool buzzerOn   = _l35BuzzerOn;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 18),
          const Text(
            'Car Parking Alarm',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: detected
                  ? Colors.red.withValues(alpha: 0.16)
                  : Colors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: detected
                    ? Colors.redAccent.withValues(alpha: 0.6)
                    : Colors.greenAccent.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  detected ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                  size: 15,
                  color: detected ? Colors.redAccent : Colors.greenAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  detected
                      ? '⚠️ Obstacle Detected (< 30 cm) — Buzzer ACTIVE'
                      : '✅ Path Clear (≥ 30 cm) — Buzzer OFF',
                  style: TextStyle(
                    color: detected ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Distance: ${distance.toInt()} cm${detected ? "  (⚠️ STOP ZONE)" : "  (Safe approach)"}',
            style: TextStyle(
              color: detected ? Colors.redAccent : Colors.white60,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // ── Parking Scene ─────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            height: 190,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: detected
                    ? [
                        const Color(0xFF26080C),
                        const Color(0xFF0F0B12),
                      ]
                    : [
                        const Color(0xFF090E17),
                        const Color(0xFF0D141C),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: detected
                    ? Colors.redAccent.withValues(alpha: 0.7)
                    : Colors.white12,
                width: 2,
              ),
              boxShadow: detected
                  ? [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.25),
                        blurRadius: 18,
                        spreadRadius: 2,
                      )
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 10,
                      )
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double arenaW = constraints.maxWidth;
                  final double arenaH = constraints.maxHeight;
                  const double wallW = 76.0;
                  const double carW = 116.0;
                  const double carH = 58.0;
                  const double minCarLeft = 16.0;
                  final double maxCarLeft = (arenaW - wallW - carW - 14.0).clamp(minCarLeft, double.infinity);
                  // closeness: 0.0 when distance=100 (far left), 1.0 when distance=0 (right next to wall)
                  final double closeness = ((100.0 - distance) / 100.0).clamp(0.0, 1.0);
                  final double carLeftPos = minCarLeft + (maxCarLeft - minCarLeft) * closeness;
                  final double carTopPos = (arenaH - carH) / 2 - 8.0;
                  final double carFrontX = carLeftPos + carW;
                  final double sensorX = arenaW - wallW;
                  final double centerY = arenaH / 2;
                  // Stop threshold line at 30 cm
                  final double hazardCloseness = ((100.0 - 30.0) / 100.0).clamp(0.0, 1.0);
                  final double hazardX = minCarLeft + (maxCarLeft - minCarLeft) * hazardCloseness + carW;

                  return Stack(
                    children: [
                      // ── Parking Bay Asphalt & Markings ────────────
                      // Top parking stall yellow boundary
                      Positioned(
                        left: 10,
                        right: wallW + 8,
                        top: 20,
                        height: 2,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                      // Bottom parking stall yellow boundary
                      Positioned(
                        left: 10,
                        right: wallW + 8,
                        bottom: 20,
                        height: 2,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),

                      // Distance ticks & labels on floor (100 cm, 75 cm, 50 cm)
                      for (final tickCm in [100, 75, 50]) ...[
                        Positioned(
                          left: minCarLeft + (maxCarLeft - minCarLeft) * ((100.0 - tickCm) / 100.0) + carW / 2 - 16,
                          bottom: 5,
                          child: Text(
                            '$tickCm cm',
                            style: const TextStyle(color: Colors.white24, fontSize: 8),
                          ),
                        ),
                      ],

                      // 30 cm Hazard Stop Line
                      Positioned(
                        left: hazardX - 1,
                        top: 22,
                        bottom: 22,
                        width: 2,
                        child: Container(
                          decoration: BoxDecoration(
                            color: detected
                                ? Colors.redAccent
                                : Colors.amberAccent.withValues(alpha: 0.5),
                            boxShadow: detected
                                ? [
                                    BoxShadow(
                                      color: Colors.redAccent.withValues(alpha: 0.8),
                                      blurRadius: 6,
                                    )
                                  ]
                                : [],
                          ),
                        ),
                      ),
                      // 30 cm Hazard Badge
                      Positioned(
                        left: hazardX - 26,
                        bottom: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: (detected ? Colors.redAccent : Colors.amber.shade800).withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                              color: (detected ? Colors.redAccent : Colors.amberAccent).withValues(alpha: 0.5),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '30cm STOP',
                            style: TextStyle(
                              color: detected ? Colors.redAccent : Colors.amberAccent,
                              fontSize: 7.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      // ── IR Sensor Beam & Waves (Concentric Arcs & Cone) ──
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _IRParkingWavePainter(
                            distance: distance,
                            detected: detected,
                            carFrontX: carFrontX,
                            sensorX: sensorX,
                            centerY: centerY,
                          ),
                        ),
                      ),

                      // ── Wall with IR Sensor (right side) ───────────────
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: wallW,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF131822),
                            borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(14),
                              bottomRight: Radius.circular(14),
                            ),
                            border: Border(
                              left: BorderSide(
                                color: detected
                                    ? Colors.redAccent
                                    : const Color(0xFF38434F),
                                width: 3.0,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 8,
                                offset: const Offset(-2, 0),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.sensors,
                                size: 26,
                                color: detected
                                    ? Colors.redAccent
                                    : Colors.deepOrangeAccent,
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'IR SENSOR',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const Text(
                                'GPIO 15',
                                style: TextStyle(color: Colors.white38, fontSize: 7.5),
                              ),
                              const SizedBox(height: 6),

                              // Realistic IR Sensor Module PCB
                              Container(
                                width: 50,
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F3E6D),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: const Color(0xFF1E5E9E), width: 1),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        // Tx (Emitter)
                                        Column(
                                          children: [
                                            Container(
                                              width: 9,
                                              height: 9,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.purple.shade200,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.purpleAccent.withValues(alpha: 0.8),
                                                    blurRadius: 4,
                                                  )
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            const Text('Tx', style: TextStyle(color: Colors.white54, fontSize: 6)),
                                          ],
                                        ),
                                        // Rx (Receiver)
                                        Column(
                                          children: [
                                            Container(
                                              width: 9,
                                              height: 9,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF1A1A1A),
                                                border: Border.fromBorderSide(BorderSide(color: Colors.white24, width: 0.8)),
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            const Text('Rx', style: TextStyle(color: Colors.white54, fontSize: 6)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    // OUT Indicator LED
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: detected ? Colors.redAccent : Colors.greenAccent,
                                            boxShadow: [
                                              BoxShadow(
                                                color: (detected ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.8),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          detected ? 'OUT: LOW' : 'OUT: HIGH',
                                          style: TextStyle(
                                            color: detected ? Colors.redAccent : Colors.greenAccent,
                                            fontSize: 6,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: detected
                                      ? Colors.redAccent.withValues(alpha: 0.2)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  detected ? 'DETECT' : 'CLEAR',
                                  style: TextStyle(
                                    color: detected ? Colors.redAccent : Colors.white38,
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Sleek Interactive Car (Draggable by Mouse) ──────
                      AnimatedPositioned(
                        duration: _l35IsDraggingCar ? Duration.zero : const Duration(milliseconds: 140),
                        curve: Curves.easeOutQuad,
                        left: carLeftPos,
                        top: carTopPos,
                        width: carW,
                        height: carH + 26,
                        child: GestureDetector(
                          onHorizontalDragStart: (_) {
                            setState(() => _l35IsDraggingCar = true);
                          },
                          onHorizontalDragUpdate: (details) {
                            final double travelRange = maxCarLeft - minCarLeft;
                            if (travelRange > 1) {
                              final double deltaCloseness = details.delta.dx / travelRange;
                              final double newCloseness = (closeness + deltaCloseness).clamp(0.0, 1.0);
                              setState(() {
                                _l35CarDistance = (100.0 * (1.0 - newCloseness)).clamp(0.0, 100.0);
                              });
                            }
                          },
                          onHorizontalDragEnd: (_) {
                            setState(() => _l35IsDraggingCar = false);
                          },
                          child: MouseRegion(
                            cursor: _l35IsDraggingCar ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Floating Distance HUD badge
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: detected
                                        ? const Color(0xEE4A0E13)
                                        : const Color(0xDD0D1B2A),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: detected
                                          ? Colors.redAccent
                                          : Colors.cyanAccent.withValues(alpha: 0.6),
                                      width: detected ? 1.4 : 1.0,
                                    ),
                                    boxShadow: detected
                                        ? [
                                            BoxShadow(
                                              color: Colors.redAccent.withValues(alpha: 0.5),
                                              blurRadius: 8,
                                            )
                                          ]
                                        : [],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        detected ? Icons.warning_amber_rounded : Icons.directions_car,
                                        size: 11,
                                        color: detected ? Colors.redAccent : Colors.cyanAccent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        detected
                                            ? 'STOP! ${distance.toInt()} cm'
                                            : '${distance.toInt()} cm',
                                        style: TextStyle(
                                          color: detected ? Colors.redAccent : Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 3),
                                // Sleek Car Body (facing right towards IR wall)
                                SizedBox(
                                  width: carW,
                                  height: carH,
                                  child: CustomPaint(
                                    painter: _SleekCarPainter(
                                      detected: detected,
                                      distance: distance,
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
            ),
          ),

          // Drag / Slider Hint
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.touch_app, size: 12, color: Colors.white38),
                SizedBox(width: 4),
                Text(
                  'Drag the car directly or use the slider below to control distance',
                  style: TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Distance Slider (Far on Left → Close on Right) ────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune, color: Colors.deepOrangeAccent, size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'Car Distance Control',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${distance.toInt()} cm',
                      style: TextStyle(
                        color: detected ? Colors.redAccent : Colors.deepOrangeAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.arrow_back, size: 11, color: Colors.white38),
                        SizedBox(width: 3),
                        Text(
                          'Far (100 cm)',
                          style: TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                        ),
                        child: Slider(
                          value: (100.0 - distance).clamp(0.0, 100.0),
                          min: 0,
                          max: 100,
                          divisions: 100,
                          activeColor: detected
                              ? Colors.redAccent
                              : Colors.deepOrangeAccent,
                          inactiveColor: Colors.white12,
                          onChanged: (newApproach) {
                            setState(() {
                              _l35CarDistance = (100.0 - newApproach).clamp(0.0, 100.0);
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Close (0 cm)',
                          style: TextStyle(
                            color: detected ? Colors.redAccent : Colors.white38,
                            fontSize: 10,
                            fontWeight: detected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          detected ? Icons.warning_amber_rounded : Icons.arrow_forward,
                          size: 11,
                          color: detected ? Colors.redAccent : Colors.white38,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Buzzer indicator ──────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: buzzerOn
                  ? Colors.red.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: buzzerOn
                    ? Colors.redAccent.withValues(alpha: 0.8)
                    : Colors.white10,
              ),
              boxShadow: buzzerOn
                  ? [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.2),
                        blurRadius: 12,
                      )
                    ]
                  : [],
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: buzzerOn
                        ? Colors.redAccent
                        : const Color(0xFF1A1A1A),
                    boxShadow: buzzerOn
                        ? [
                            const BoxShadow(
                              color: Colors.redAccent,
                              blurRadius: 18,
                              spreadRadius: 3,
                            ),
                          ]
                        : [],
                    border: Border.all(
                      color: buzzerOn
                          ? Colors.redAccent
                          : Colors.white12,
                    ),
                  ),
                  child: Icon(
                    buzzerOn ? Icons.campaign : Icons.campaign_outlined,
                    size: 24,
                    color: buzzerOn ? Colors.white : Colors.white24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        buzzerOn ? '🔊 BUZZER BEEPING (ALARM ACTIVE)' : '🔇 BUZZER OFF (SILENT)',
                        style: TextStyle(
                          color: buzzerOn
                              ? Colors.redAccent
                              : Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        buzzerOn
                            ? 'GPIO 26 = HIGH  •  Obstacle within 30 cm (< 30 cm)'
                            : 'GPIO 26 = LOW   •  Safe distance (≥ 30 cm)',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ── Logic info ────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: const [
                Icon(
                  Icons.info_outline,
                  color: Colors.deepOrangeAccent,
                  size: 15,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Distance < 30 cm → OUT = LOW (IR reflected) → GPIO 26 HIGH → Buzzer ON\n'
                    'Distance ≥ 30 cm → OUT = HIGH (path clear)  → GPIO 26 LOW  → Buzzer OFF',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ── IR Sensor Reading (IR Sensor module · Stage 1 · Level 2) ─────
  // Tap the workspace to toggle object detected / clear.
  Widget _buildIrReadingBody() {
    final bool detected = _l33ObjectDetected;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('IR Sensor Output',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            detected ? '🔴  Object Detected!' : '🟢  No Object — Clear',
            style: TextStyle(
                color: detected ? Colors.redAccent : Colors.greenAccent,
                fontSize: 15,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 28),

          // ── IR scene ─────────────────────────────────────────────
          GestureDetector(
            onTap: () => setState(() => _l33ObjectDetected = !_l33ObjectDetected),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF0D0D1A),
                border: Border.all(
                    color: detected
                        ? Colors.redAccent.withValues(alpha: 0.6)
                        : Colors.greenAccent.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // IR sensor icon
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sensors,
                          size: 52,
                          color: detected
                              ? Colors.redAccent
                              : Colors.deepOrangeAccent),
                      const SizedBox(height: 4),
                      const Text('IR SENSOR',
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),

                  // IR beam
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 80,
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: detected
                              ? Colors.redAccent.withValues(alpha: 0.8)
                              : Colors.deepOrangeAccent.withValues(alpha: 0.5),
                          boxShadow: [
                            BoxShadow(
                              color: detected
                                  ? Colors.redAccent
                                  : Colors.deepOrangeAccent,
                              blurRadius: detected ? 12 : 6,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        detected ? '← reflected' : '→ no reflection',
                        style: TextStyle(
                            color: detected
                                ? Colors.redAccent
                                : Colors.white38,
                            fontSize: 10),
                      ),
                    ],
                  ),

                  // Object / nothing
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: detected
                        ? Column(
                            key: const ValueKey('obj'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.shade700,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: Colors.blueGrey.shade400),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text('Object',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 10)),
                            ],
                          )
                        : Column(
                            key: const ValueKey('clear'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.blur_off,
                                  size: 36, color: Colors.white12),
                              SizedBox(height: 4),
                              Text('None',
                                  style: TextStyle(
                                      color: Colors.white24, fontSize: 10)),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),
          const Text('Tap the scene to toggle an object',
              style: TextStyle(color: Colors.white38, fontSize: 11)),

          const SizedBox(height: 18),

          // ── Serial Monitor card ───────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0D),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.deepOrangeAccent.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.terminal,
                      color: Colors.deepOrangeAccent, size: 16),
                  const SizedBox(width: 8),
                  const Text('Serial Monitor',
                      style: TextStyle(
                          color: Colors.deepOrangeAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ]),
                const Divider(color: Colors.white10),
                Row(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: detected
                          ? Colors.redAccent.withValues(alpha: 0.15)
                          : Colors.greenAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: detected
                              ? Colors.redAccent
                              : Colors.greenAccent),
                    ),
                    child: Text(
                      'IR: ${detected ? "DETECTED" : "CLEAR   "}',
                      style: TextStyle(
                          color: detected
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          fontSize: 14,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'digitalRead(18) = ${detected ? "LOW (0)" : "HIGH (1)"}',
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ]),
              ],
            ),
          ),

          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildChallengeCard() {
    EducationalFlow? flow;
    try {
      flow = educationalFlows.firstWhere((f) => f.levelIndex == widget.levelIndex);
    } catch (_) {}

    if (flow == null) return const SizedBox.shrink();

    final bool isCompleted = _isChallengeCompleted;
    final challengePrompt = flow.optionalChallengePrompt;
    final challengeSuccess = flow.optionalChallengeSuccessText;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCompleted 
            ? Colors.green.withValues(alpha: 0.1) 
            : const Color(0xFF1E1E38),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted 
              ? Colors.green.withValues(alpha: 0.5) 
              : Colors.purpleAccent.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isCompleted ? Icons.workspace_premium : Icons.stars,
                color: isCompleted ? Colors.green : Colors.purpleAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isCompleted ? 'CHALLENGE COMPLETED' : 'OPTIONAL CHALLENGE',
                  style: TextStyle(
                    color: isCompleted ? Colors.green : Colors.purpleAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isCompleted ? challengeSuccess : challengePrompt,
            style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  void _showSuccessExplanationDialog(EducationalFlow flow) {
    if (_shownSuccessExplanationLevels.contains(widget.levelIndex)) return;
    _shownSuccessExplanationLevels.add(widget.levelIndex);

    final String title = widget.levelIndex == 0 ? 'YOU MADE A BLINKING LED!' :
                         widget.levelIndex == 1 ? 'YOU MADE A TRAFFIC LIGHT!' :
                         'LEVEL COMPLETED SUCCESS!';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF12122A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.greenAccent, width: 1.5),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.greenAccent, size: 56),
              const SizedBox(height: 16),
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const Divider(color: Colors.white12, height: 24),
              Text(
                flow.successExplanation,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _checkChallengeStatus() {
    final int idx = widget.levelIndex;
    if (idx == 2) {
      if (_l3LedOn) _triggerChallengeCompletion();
    } else if (idx == 3) {
      if (_l4LampOn) _triggerChallengeCompletion();
    } else if (idx == 4) {
      if (_l5SunProgress > 0.8) _triggerChallengeCompletion();
    } else if (idx == 5) {
      if (_l6Temperature > 32.0) _triggerChallengeCompletion();
    } else if (idx == 6) {
      if (_l7Temperature > 32.0) _triggerChallengeCompletion();
    } else if (idx == 7) {
      if (_l8BatteryVoltage < 3.2) _triggerChallengeCompletion();
    } else if (idx == 8) {
      if (_l8Distance < 20.0) _triggerChallengeCompletion();
    } else if (idx == 9) {
      if (_l9ObjectCount >= 3) _triggerChallengeCompletion();
    } else if (idx == 10) {
      if (_l10Moisture < 30.0) _triggerChallengeCompletion();
    } else if (idx == 11) {
      if (_l11RainIntensity > 40.0) _triggerChallengeCompletion();
    } else if (idx == 12) {
      if (_l12Altitude > 2000.0) _triggerChallengeCompletion();
    } else if (idx == 13) {
      if (_l13Acceleration > 25000.0 || _l13Acceleration < 12000.0) _triggerChallengeCompletion();
    } else if (idx == 14) {
      if (_l14Rpm > 120.0) _triggerChallengeCompletion();
    } else if (idx == 15) {
      if (_l15PersonDistance < 2.0 || _l15ServoAngle > 45.0) _triggerChallengeCompletion();
    } else if (idx == 16) {
      if (_l16SpeedValue > 200.0) _triggerChallengeCompletion();
    } else if (idx == 17) {
      if (_l17GasLevel > 40.0) _triggerChallengeCompletion();
    } else if (idx == 18) {
      if (_l18OpenPage) _triggerChallengeCompletion();
    } else if (idx == 19) {
      if (_l19ReactionTime > 0) _triggerChallengeCompletion();
    } else if (idx == 20) {
      if (_l20DiceValue > 0) _triggerChallengeCompletion();
    } else if (idx == 21) {
      if (_l21ActiveChannel > 0 || _l21RoomLight.contains(true)) _triggerChallengeCompletion();
    }
  }

  // ── Level 2 UI ────────────────────────────────────────────────────
  Widget _buildLevel2Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Traffic Light Simulation',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_phaseLabel(),
              style: TextStyle(color: _phaseColor(), fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          SizedBox(
            height: 260,
            child: Stack(children: [
              Positioned.fill(child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Color(0xFF1A2A4A), Color(0xFF0A1428)]),
                ),
              )),
              Positioned(left: 0, right: 0, bottom: 0, height: 110,
                child: Container(color: const Color(0xFF2A2A2A), child: Column(children: [
                  const SizedBox(height: 48),
                  Row(children: List.generate(20, (i) => Expanded(
                    child: Container(height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: i.isEven ? Colors.yellow : Colors.transparent),
                  ))),
                ]))),
              Positioned(right: 80, bottom: 80, child: _buildTrafficLightWidget()),
              ..._trafficCars.map((car) {
                return Positioned(
                  left: car.x,
                  bottom: 60,
                  child: SizedBox(
                    width: 120,
                    height: 52,
                    child: CustomPaint(
                      painter: _CarPainter(
                        braking: car.isBraking,
                        color: car.color,
                      ),
                    ),
                  ),
                );
              }),
              Positioned(top: 16, left: 0, right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => Container(
                    width: 12, height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _trafficPhase ? _phaseColor() : Colors.white12,
                      border: Border.all(color: i == _trafficPhase ? _phaseColor() : Colors.white24),
                    ),
                  )))),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('Cycle Speed', style: TextStyle(color: Colors.white70, fontSize: 15)),
          Slider(
            value: _trafficDuration,
            min: 1.0,
            max: 6.0,
            activeColor: Colors.amber,
            onChanged: (v) {
              setState(() {
                _trafficDuration = v;
                if (v < 2.5 && !_l2ChallengeCompleted) {
                  _l2ChallengeCompleted = true;
                  if (GameState.instance.soundEnabled) {
                    AudioService.play('success.mp3');
                  }
                }
              });
              _startTrafficLight();
            },
          ),
          Text(
            '${_trafficDuration.toStringAsFixed(1)} sec per phase',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 24),
          const SizedBox.shrink(),
          const Spacer(),
          const SizedBox(height: 12),
          _completionRow(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildTrafficLightWidget() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 52, padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.black, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)]),
        child: Column(children: [
          _trafficBulb(Colors.red, 0),
          const SizedBox(height: 6),
          _trafficBulb(Colors.yellow, 1),
          const SizedBox(height: 6),
          _trafficBulb(Colors.green, 2),
        ]),
      ),
      Container(width: 8, height: 60, color: const Color(0xFF555555)),
      Container(width: 40, height: 10,
          decoration: BoxDecoration(color: const Color(0xFF444444),
              borderRadius: BorderRadius.circular(4))),
    ]);
  }

  Widget _trafficBulb(Color color, int phase) {
    final bool active = _trafficPhase == phase;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 36, height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? color : color.withValues(alpha: 0.12),
        boxShadow: active ? [BoxShadow(color: color, blurRadius: 18, spreadRadius: 4)] : [],
        border: Border.all(color: Colors.black38, width: 1.5),
      ),
    );
  }

  String _phaseLabel() {
    switch (_trafficPhase) {
      case 0: return '🔴  RED — Stop';
      case 1: return '🟡  YELLOW — Ready';
      case 2: return '🟢  GREEN — Go';
      default: return '';
    }
  }

  Color _phaseColor() {
    switch (_trafficPhase) {
      case 0: return Colors.red;
      case 1: return Colors.yellow;
      case 2: return Colors.green;
      default: return Colors.white;
    }
  }

  // ── Level 3 UI ────────────────────────────────────────────────────
  Widget _buildLevel3Body() {
    return _LevelBodyWrapper(
      child: Column(children: [
        const SizedBox(height: 30),
        const Text('Push Button LED Control',
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'GPIO 21 reads button  •  GPIO 27 controls LED',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
          ),
        ),
        const SizedBox(height: 40),
        Row(mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [_buildButtonWidget(), const SizedBox(width: 60), _buildL3LedWidget()]),
        const SizedBox(height: 50),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _statusBadge(icon: Icons.radio_button_checked,
              label: _buttonPressed ? 'GPIO 21 HIGH' : 'GPIO 21 LOW',
              color: _buttonPressed ? Colors.cyanAccent : Colors.white24,
              active: _buttonPressed),
          const SizedBox(width: 20),
          _statusBadge(icon: Icons.lightbulb,
              label: _l3LedOn ? 'GPIO 27 HIGH' : 'GPIO 27 LOW',
              color: _l3LedOn ? Colors.yellow : Colors.white24,
              active: _l3LedOn),
        ]),
        const SizedBox(height: 40),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
          child: const Row(children: [
            Icon(Icons.info_outline, color: Colors.white38, size: 16),
            SizedBox(width: 10),
            Expanded(child: Text(
              'Press and hold the button to turn the LED ON. Release to turn it OFF.',
              style: TextStyle(color: Colors.white54, fontSize: 13))),
          ]),
        ),
        const Spacer(),
        _completionRow(),
        const SizedBox(height: 30),
      ]),
    );
  }

  // ── Level 4 UI ────────────────────────────────────────────────────
  Widget _buildLevel4Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('Touch Controlled Lamp',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 4 reads touch sensor  •  GPIO 5 controls Relay Lamp',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          // Interactive Bedside scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: AnimatedBuilder(
              animation: _fanController,
              builder: (context, child) {
                return _BedroomScene(
                  touchPressed: _l4TouchPressed,
                  lampOn: _l4LampOn,
                  tick: _fanController.value,
                  onTouchChanged: (pressed) {
                    setState(() {
                      _l4TouchPressed = pressed;
                      if (pressed) {
                        _l4LampOn = !_l4LampOn; // toggle the lamp
                      }
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _statusBadge(icon: Icons.touch_app,
                label: _l4TouchPressed ? 'GPIO 4 HIGH (Touch)' : 'GPIO 4 LOW (Release)',
                color: _l4TouchPressed ? Colors.orangeAccent : Colors.white24,
                active: _l4TouchPressed),
            const SizedBox(width: 20),
            _statusBadge(icon: Icons.power,
                label: _l4LampOn ? 'GPIO 5 HIGH (ON)' : 'GPIO 5 LOW (OFF)',
                color: _l4LampOn ? Colors.blueAccent : Colors.white24,
                active: _l4LampOn),
          ]),
          const SizedBox(height: 20),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Colors.amberAccent, size: 18),
              SizedBox(width: 12),
              Expanded(child: Text(
                'Tap and hold the metal Touch Pad on the nightstand to send a digital HIGH signal to GPIO 4. '
                'The ESP32 reads this touch input and toggles the output on GPIO 5. This energizes the relay coil, '
                'mechanically closing the AC mains switch to toggle the bedside lamp ON and OFF.',
                style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4))),
            ]),
          ),
          const SizedBox(height: 16),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════
  //  Level 5 UI — Auto Street Light (LDR + Relay)
  // ══════════════════════════════════════════════════════════════════
  Widget _buildLevel5Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 16),
          const Text('Auto Street Light',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 18 reads LDR (DO)  •  GPIO 33 controls Relay',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45), fontSize: 12),
            ),
          ),
          const SizedBox(height: 10),

          // ── Street scene ──────────────────────────────────────────
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  return _StreetScene(
                    sunProgress: _l5SunProgress,
                    lampOn: _l5LampOn,
                    isDragging: _l5IsDragging,
                    onDragUpdate: (delta, maxW) {
                      setState(() {
                        _l5IsDragging = true;
                        _l5SunProgress =
                            (_l5SunProgress - delta / maxW).clamp(0.0, 1.0);
                      });
                    },
                    onDragEnd: () => setState(() => _l5IsDragging = false),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Status badges ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _statusBadge(
                  icon: Icons.wb_sunny_outlined,
                  label: _l5IsNight ? 'GPIO 18 HIGH (Dark)' : 'GPIO 18 LOW (Bright)',
                  color: _l5IsNight ? Colors.yellowAccent : Colors.white24,
                  active: _l5IsNight,
                ),
                const SizedBox(width: 16),
                _statusBadge(
                  icon: Icons.power,
                  label: _l5LampOn ? 'GPIO 33 HIGH (ON)' : 'GPIO 33 LOW (OFF)',
                  color: _l5LampOn ? Colors.amberAccent : Colors.white24,
                  active: _l5LampOn,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          // Hint
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Colors.white38, size: 14),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Drag the sun leftward to simulate nightfall. '
                  'The LDR senses darkness → lamp turns ON. '
                  'Drag back to restore daylight.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
            ]),
          ),

          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel6Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Temperature Monitor',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'DHT11 (DATA) → digital I/O  •  Relay (IN) → digital I/O',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Thermometer & Slider Column
              _buildThermometerCard(),
              const SizedBox(width: 40),
              // Table Fan Column
              _buildFanCard(),
            ],
          ),
          const SizedBox(height: 40),
          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.thermostat,
                label: 'DHT11 Temp: ${_l6Temperature.toStringAsFixed(1)}°C',
                color: Colors.tealAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.power,
                label: _l6FanOn ? 'Relay (IN) HIGH (Relay ON)' : 'Relay (IN) LOW (Relay OFF)',
                color: _l6FanOn ? Colors.tealAccent : Colors.white24,
                active: _l6FanOn,
              ),
            ],
          ),
          const SizedBox(height: 30),
          // Connection/Logic Description
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 16),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Drag the temperature slider above 30°C. '
                    'The DHT11 sensor readings trigger the ESP32 code logic '
                    'to activate the relay input, turning the relay ON and spinning the table fan.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildLevel7Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Smart Home Temp Display',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'DHT11 (DATA) → digital I/O  •  OLED SCL/SDA → ESP32 SCL/SDA  •  Relay (IN) → digital I/O',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45), fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive drawing room container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: AnimatedBuilder(
              animation: _fanController,
              builder: (context, child) {
                return _DrawingRoomScene(
                  temperature: _l7Temperature,
                  fanOn: _l7FanOn,
                  fanAngle: _fanController.value * 2 * math.pi,
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Temperature Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('DHT11 Temperature Sensor:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_l7Temperature.toStringAsFixed(1)} °C',
                      style: const TextStyle(
                        color: Colors.tealAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l7Temperature,
                  min: 15.0,
                  max: 45.0,
                  activeColor: Colors.tealAccent,
                  inactiveColor: Colors.tealAccent.withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      _l7Temperature = val;
                      _updateFanAnimation();
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.screenshot_monitor,
                label: 'OLED: Temp Displayed',
                color: Colors.cyanAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.power,
                label: _l7FanOn ? 'Relay (IN) HIGH (Fan ON)' : 'Relay (IN) LOW (Fan OFF)',
                color: _l7FanOn ? Colors.tealAccent : Colors.white24,
                active: _l7FanOn,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Adjust the temp slider. The temperature updates live on the wall-mounted OLED screen. '
                    'If the temperature goes above 30°C, the fan automatically spins.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevelBatteryBody() {
    final double pinVoltage = _l8BatteryVoltage / 2;
    final int adcValue = ((pinVoltage / 3.3) * 4095).clamp(0, 4095).toInt();
    final double measuredVoltage = (adcValue * 3.3 / 4095) * 2;
    final double percentage = ((_l8BatteryVoltage - 3.0) / 1.2 * 100).clamp(0, 100);
    
    Color batteryColor;
    if (percentage > 50) {
      batteryColor = Colors.greenAccent;
    } else if (percentage > 20) {
      batteryColor = Colors.orangeAccent;
    } else {
      batteryColor = Colors.redAccent;
    }

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Battery Voltage Detection',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 34 ADC  •  I2C OLED (21, 22)  •  10k/10k Divider',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0x80FFFFFF), fontSize: 13),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 280,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: Card(
                    color: const Color(0xFF1E1E2F),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 70,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white30, width: 2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 4,
                                  top: 4,
                                  bottom: 4,
                                  right: 4 + (128 * (1.0 - percentage / 100)),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: batteryColor,
                                      borderRadius: BorderRadius.circular(4),
                                      gradient: LinearGradient(
                                        colors: [batteryColor, batteryColor.withValues(alpha: 0.7)],
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    '${percentage.toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      shadows: [
                                        Shadow(color: Color(0x80000000), blurRadius: 4),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Simulated Battery: ${_l8BatteryVoltage.toStringAsFixed(2)}V',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.blueAccent,
                              thumbColor: Colors.blueAccent,
                              overlayColor: Colors.blueAccent.withValues(alpha: 0.2),
                            ),
                            child: Slider(
                              value: _l8BatteryVoltage,
                              min: 3.0,
                              max: 4.2,
                              onChanged: (val) {
                                setState(() {
                                  _l8BatteryVoltage = val;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildInfoText('V_bat', '${_l8BatteryVoltage.toStringAsFixed(2)}V'),
                              _buildInfoText('V_pin34 (ADC)', '${pinVoltage.toStringAsFixed(2)}V'),
                              _buildInfoText('ADC Raw', '$adcValue'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 3,
                  child: Card(
                    color: const Color(0xFF1E1E2F),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'VIRTUAL OLED',
                            style: TextStyle(color: Color(0x80FFFFFF), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: 160,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              border: Border.all(color: const Color(0xFF3A3A5E), width: 3),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Battery",
                                  style: TextStyle(
                                    color: const Color(0xFF00E5FF),
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                    shadows: [
                                      Shadow(color: const Color(0xFF00E5FF).withValues(alpha: 0.5), blurRadius: 3),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "${measuredVoltage.toStringAsFixed(2)}V",
                                  style: TextStyle(
                                    color: const Color(0xFF00E5FF),
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                    shadows: [
                                      Shadow(color: const Color(0xFF00E5FF).withValues(alpha: 0.5), blurRadius: 3),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoText(String label, String val) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12)),
        const SizedBox(height: 2),
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildLevel8Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Reverse Parking Sensor',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 5 TRIG  •  GPIO 18 ECHO  •  GPIO 26 BUZZER',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive garage scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _GarageScene(
                    distance: _l8Distance,
                    buzzerOn: _l8BuzzerOn,
                    tick: _fanController.value,
                    onDistanceChanged: (val) {
                      setState(() {
                        final bool wasBuzzerOn = _l8BuzzerOn;
                        _l8Distance = val;
                        if (_l8BuzzerOn && !wasBuzzerOn) {
                          _triggerBuzzerSoundLoop();
                        } else if (!_l8BuzzerOn) {
                          _buzzerSoundTimer?.cancel();
                          _buzzerSoundTimer = null;
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Distance Slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Ultrasonic Sensor Distance:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_l8Distance.toStringAsFixed(1)} cm',
                      style: TextStyle(
                        color: _l8BuzzerOn ? Colors.redAccent : Colors.greenAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l8Distance,
                  min: 5.0,
                  max: 80.0,
                  activeColor: _l8BuzzerOn ? Colors.redAccent : Colors.greenAccent,
                  inactiveColor: (_l8BuzzerOn ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      final bool wasBuzzerOn = _l8BuzzerOn;
                      _l8Distance = val;
                      if (_l8BuzzerOn && !wasBuzzerOn) {
                        _triggerBuzzerSoundLoop();
                      } else if (!_l8BuzzerOn) {
                        _buzzerSoundTimer?.cancel();
                        _buzzerSoundTimer = null;
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.sensors,
                label: 'HC-SR04: ${_l8Distance.toStringAsFixed(0)} cm',
                color: Colors.purpleAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.campaign,
                label: _l8BuzzerOn ? 'GPIO 26 HIGH (Buzzer ON)' : 'GPIO 26 LOW (Buzzer OFF)',
                color: _l8BuzzerOn ? Colors.redAccent : Colors.white24,
                active: _l8BuzzerOn,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Slide the distance bar to simulate the car reversing towards the garage wall. '
                    'If the distance drops below 20.0 cm, the Buzzer alerts the driver.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel9Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Automated Parcel Counter',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 22/21 OLED  •  GPIO 25 OUT (IR Sensor)',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive conveyor scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: AnimatedBuilder(
              animation: _fanController,
              builder: (context, child) {
                return _ConveyorScene(
                  objectCount: _l9ObjectCount,
                  parcels: _l9Parcels,
                  tick: _fanController.value,
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Controls (Reset Count button)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Counter Control:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigoAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _l9ObjectCount = 0;
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset Count'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.screenshot_monitor,
                label: 'OLED Display: Active',
                color: Colors.cyanAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.radar,
                label: 'IR Sensor: Ready',
                color: Colors.indigoAccent,
                active: true,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Parcels move along the conveyor belt. When a parcel passes under the IR sensor, '
                    'the infrared beam breaks, incrementing the object counter displayed on the OLED screen.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel10Body() {
    final bool pumpActive = _l10PumpActive;
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Automated Plant Watering',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 2 reads Soil sensor DO  •  GPIO 35 controls Relay Pump',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Bonsai scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: AnimatedBuilder(
              animation: _fanController,
              builder: (context, child) {
                return _BonsaiScene(
                  moisture: _l10Moisture,
                  pumpActive: pumpActive,
                  tick: _fanController.value,
                  sunTemp: _l10SunTemp,
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Sliders Row: Sun Temp and Soil Moisture
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // Sun Temperature Slider
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.02),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Sun Temp:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(
                              '${_l10SunTemp.toStringAsFixed(1)} °C',
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _l10SunTemp,
                          min: 15.0,
                          max: 45.0,
                          activeColor: Colors.orangeAccent,
                          inactiveColor: Colors.orangeAccent.withValues(alpha: 0.2),
                          onChanged: (val) {
                            setState(() {
                              _l10SunTemp = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Soil Moisture Slider
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.02),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Soil Moisture:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(
                              '${_l10Moisture.toStringAsFixed(0)} %',
                              style: TextStyle(
                                color: pumpActive ? Colors.redAccent : Colors.greenAccent,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _l10Moisture,
                          min: 10.0,
                          max: 80.0,
                          activeColor: pumpActive ? Colors.redAccent : Colors.greenAccent,
                          inactiveColor: (pumpActive ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.2),
                          onChanged: (val) {
                            setState(() {
                              _l10Moisture = val;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.grass,
                label: 'Sensor DO: ${pumpActive ? "HIGH (Dry)" : "LOW (Wet)"}',
                color: pumpActive ? Colors.redAccent : Colors.greenAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.water_drop,
                label: 'GPIO 35: ${pumpActive ? "HIGH (Pump ON)" : "LOW (Pump OFF)"}',
                color: pumpActive ? Colors.blueAccent : Colors.white24,
                active: pumpActive,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Slide the moisture bar below 30% to simulate dry soil. '
                    'The Soil Moisture Sensor DO pin goes HIGH, triggering the relay (GPIO 35 HIGH) '
                    'to turn the water pump ON, watering the bonsai tree and showing active status on OLED.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel11Body() {
    final bool buzzerActive = _l11RainIntensity > 15.0;
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Rain Warning System',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 15 reads Rain sensor DO  •  GPIO 27 controls Buzzer',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Rain scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _RainScene(
                    rainIntensity: _l11RainIntensity,
                    buzzerActive: buzzerActive,
                    tick: _fanController.value,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Rain intensity slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Rain Intensity:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      _l11RainIntensity == 0.0
                          ? 'None'
                          : _l11RainIntensity <= 15.0
                              ? 'Light Drizzle (${_l11RainIntensity.toStringAsFixed(0)}%)'
                              : _l11RainIntensity <= 50.0
                                  ? 'Moderate Rain (${_l11RainIntensity.toStringAsFixed(0)}%)'
                                  : 'Heavy Storm (${_l11RainIntensity.toStringAsFixed(0)}%)',
                      style: TextStyle(
                        color: buzzerActive ? Colors.redAccent : Colors.lightBlueAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l11RainIntensity,
                  min: 0.0,
                  max: 100.0,
                  activeColor: buzzerActive ? Colors.redAccent : Colors.lightBlueAccent,
                  inactiveColor: (buzzerActive ? Colors.redAccent : Colors.lightBlueAccent).withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      final bool wasBuzzerOn = _l11BuzzerOn;
                      _l11RainIntensity = val;
                      if (_l11BuzzerOn && !wasBuzzerOn) {
                        _triggerBuzzerSoundLoop();
                      } else if (!_l11BuzzerOn) {
                        _buzzerSoundTimer?.cancel();
                        _buzzerSoundTimer = null;
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.umbrella,
                label: 'Sensor DO: ${buzzerActive ? "HIGH (Rain)" : "LOW (Dry)"}',
                color: buzzerActive ? Colors.redAccent : Colors.lightBlueAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.campaign,
                label: 'GPIO 27: ${buzzerActive ? "HIGH (Buzzer ON)" : "LOW (Buzzer OFF)"}',
                color: buzzerActive ? Colors.redAccent : Colors.white24,
                active: buzzerActive,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white38, size: 14),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Slide the intensity bar above 15% to simulate rain. '
                    'The Rain Sensor DO pin goes HIGH, triggering the warning buzzer (GPIO 27 HIGH) '
                    'with pulsing alerts and visual sound waves.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildThermometerCard() {
    return Container(
      width: 160,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.tealAccent.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.tealAccent.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'TEMPERATURE',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          // Visual thermometer tube
          SizedBox(
            height: 180,
            width: 50,
            child: CustomPaint(
              painter: _ThermometerPainter(
                temperature: _l6Temperature,
                minTemp: 15.0,
                maxTemp: 45.0,
                threshold: 30.0,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Temperature slider
          Slider(
            value: _l6Temperature,
            min: 15.0,
            max: 45.0,
            activeColor: Colors.tealAccent,
            inactiveColor: Colors.tealAccent.withValues(alpha: 0.2),
            onChanged: (val) {
              setState(() {
                _l6Temperature = val;
                _updateFanAnimation();
              });
            },
          ),
          Text(
            '${_l6Temperature.toStringAsFixed(1)} °C',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFanCard() {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF12122A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _l6FanOn
              ? Colors.tealAccent.withValues(alpha: 0.6)
              : Colors.tealAccent.withValues(alpha: 0.15),
          width: 1.5,
        ),
        boxShadow: _l6FanOn
            ? [
                BoxShadow(
                  color: Colors.tealAccent.withValues(alpha: 0.2),
                  blurRadius: 15,
                  spreadRadius: 2,
                )
              ]
            : [],
      ),
      child: Column(
        children: [
          const Text(
            'TABLE FAN',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 20),
          // Animated Fan Widget
          SizedBox(
            width: 120,
            height: 120,
            child: AnimatedBuilder(
              animation: _fanController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _SimulatedFanPainter(
                    angle: _l6FanOn ? _fanController.value * 2 * math.pi : 0.0,
                    isActive: _l6FanOn,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _l6FanOn ? 'SPINNING' : 'IDLE',
            style: TextStyle(
              color: _l6FanOn ? Colors.tealAccent : Colors.white38,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtonWidget() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
        onTapDown: (_) => setState(() { _buttonPressed = true; _l3LedOn = true; }),
        onTapUp: (_) => setState(() { _buttonPressed = false; _l3LedOn = false; }),
        onTapCancel: () => setState(() { _buttonPressed = false; _l3LedOn = false; }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: _buttonPressed ? const Color(0xFF2A3A4A) : const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: _buttonPressed ? Colors.cyanAccent : Colors.white24,
                width: _buttonPressed ? 2 : 1),
            boxShadow: _buttonPressed
                ? [BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.3),
                    blurRadius: 16, spreadRadius: 4)]
                : [],
          ),
          child: Center(child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            width: 44, height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _buttonPressed ? Colors.blueGrey.shade400 : Colors.blueGrey.shade700,
              boxShadow: _buttonPressed ? [] : [BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4), blurRadius: 6, offset: const Offset(0, 3))],
            ),
          )),
        ),
      ),
      const SizedBox(height: 10),
      Text(_buttonPressed ? 'PRESSED' : 'PUSH',
          style: TextStyle(color: _buttonPressed ? Colors.cyanAccent : Colors.white54,
              fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    ]);
  }

  Widget _buildL3LedWidget() {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 80, height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _l3LedOn ? Colors.red : const Color(0xFF2A0000),
          border: Border.all(color: _l3LedOn ? Colors.red.shade300 : Colors.white12, width: 2),
          boxShadow: _l3LedOn
              ? [BoxShadow(color: Colors.red.withValues(alpha: 0.6), blurRadius: 30, spreadRadius: 12)]
              : [],
        ),
        child: Center(child: Icon(Icons.lightbulb, size: 40,
            color: _l3LedOn ? Colors.yellow : Colors.red.shade900)),
      ),
      const SizedBox(height: 10),
      Text(_l3LedOn ? 'LED ON' : 'LED OFF',
          style: TextStyle(color: _l3LedOn ? Colors.red : Colors.white38,
              fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    ]);
  }

  Widget _statusBadge({required IconData icon, required String label,
      required Color color, required bool active}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: active ? color.withValues(alpha: 0.6) : Colors.white12),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: active ? color : Colors.white24, size: 15),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: active ? color : Colors.white38,
            fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  // ── Completion row ────────────────────────────────────────────────
  /// Saves progress then shows Next Level / Main Menu / Module Menu buttons.
  Widget _completionRow() {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return const SizedBox();
    final level      = levels[widget.levelIndex];
    final gs         = GameState.instance;
    final stars      = gs.calculateStars(gs.currentLives, gs.secondsRemaining, gs.hintUsedThisSession);

    // Identify if the current level belongs to a Learning Module
    ModuleModel? moduleForCurrentLevel;
    for (final m in modules) {
      for (final s in m.stages) {
        for (final l in s.levels) {
          if (l.levelIndex == widget.levelIndex) {
            moduleForCurrentLevel = m;
            break;
          }
        }
        if (moduleForCurrentLevel != null) break;
      }
      if (moduleForCurrentLevel != null) break;
    }

    final int currentModuleIdx = moduleForCurrentLevel != null
        ? modules.indexOf(moduleForCurrentLevel)
        : -1;
    final bool hasNextModule = currentModuleIdx != -1 && currentModuleIdx + 1 < modules.length;
    final ModuleModel? nextModule = hasNextModule ? modules[currentModuleIdx + 1] : null;

    final moduleCircuitIndices = moduleForCurrentLevel != null
        ? [for (final s in moduleForCurrentLevel.stages) for (final l in s.levels) l.levelIndex]
        : <int>[];
    final bool isLastLevelOfModule = moduleCircuitIndices.isNotEmpty &&
        moduleCircuitIndices.last == widget.levelIndex;
    final int currentPosInModule = moduleCircuitIndices.indexOf(widget.levelIndex);
    final bool hasNextInModule = currentPosInModule != -1 &&
        currentPosInModule + 1 < moduleCircuitIndices.length;
    final int? nextModuleLevelIndex = hasNextInModule
        ? moduleCircuitIndices[currentPosInModule + 1]
        : null;

    final bool isCampaign = moduleForCurrentLevel == null;
    final bool hasNextCampaign = isCampaign && widget.levelIndex + 1 < 22;
    final int nextCampaignIndex = widget.levelIndex + 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildChallengeCard(),
        const SizedBox(height: 24),
        FutureBuilder(
          future: Future.value(), // triggers rebuild frame
          builder: (ctx, _) {
            return Container(
              key: _completionKey,
              child: Column(children: [
                if (isLastLevelOfModule) ...[
                  // ── Module Completed Header ────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: moduleForCurrentLevel!.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: moduleForCurrentLevel.color.withValues(alpha: 0.6),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.emoji_events_rounded,
                            color: moduleForCurrentLevel.color, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          '${moduleForCurrentLevel.title.toUpperCase()} MODULE COMPLETED!',
                          style: TextStyle(
                            color: moduleForCurrentLevel.color,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'MODULE COMPLETED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Congratulations! You have completed all levels in the ${moduleForCurrentLevel.title} module!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Module Completed Options: Next Module, Main Menu, Back ──
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      // Next Module button
                      if (hasNextModule && nextModule != null)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: nextModule.color,
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 4,
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                            if (_showTutorial) {
                              await _completeTutorial();
                            }
                            nav.popUntil((r) => r.isFirst);
                            nav.push(MaterialPageRoute(
                              settings: const RouteSettings(name: 'ModuleScreen'),
                              builder: (_) => ModuleScreen(module: nextModule),
                            ));
                          },
                          icon: const Icon(Icons.skip_next_rounded, size: 20),
                          label: Text(
                            'Next Module (${nextModule.title})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),

                      // Main Menu button
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                          if (_showTutorial) {
                            await _completeTutorial();
                          }
                          nav.popUntil((r) => r.isFirst);
                        },
                        icon: const Icon(Icons.home_outlined, size: 18),
                        label: const Text('Main Menu'),
                      ),

                      // Back button (returns to current module screen)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: moduleForCurrentLevel.color,
                          side: BorderSide(color: moduleForCurrentLevel.color.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                          if (_showTutorial) {
                            await _completeTutorial();
                          }
                          bool poppedToModule = false;
                          nav.popUntil((route) {
                            if (route.settings.name == 'ModuleScreen') {
                              poppedToModule = true;
                              return true;
                            }
                            return route.isFirst;
                          });
                          if (!poppedToModule) {
                            nav.push(MaterialPageRoute(
                              settings: const RouteSettings(name: 'ModuleScreen'),
                              builder: (_) => ModuleScreen(module: moduleForCurrentLevel!),
                            ));
                          }
                        },
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Back'),
                      ),
                    ],
                  ),
                ] else if (moduleForCurrentLevel != null) ...[
                  // ── Intermediate Module Level Completed ────────────
                  Text(
                    'Level Completed!',
                    style: TextStyle(
                      color: moduleForCurrentLevel.color,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${moduleForCurrentLevel.title} · Level ${currentPosInModule + 1} of ${moduleCircuitIndices.length}',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      // Next Level button
                      if (hasNextInModule)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                            if (_showTutorial) {
                              await _completeTutorial();
                            }
                            nav.popUntil((r) => r.isFirst);
                            nav.push(MaterialPageRoute(
                              builder: (_) => WorkspaceScreen(levelIndex: nextModuleLevelIndex!),
                            ));
                          },
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text('Next Level',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),

                      // Main Menu button
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                          if (_showTutorial) {
                            await _completeTutorial();
                          }
                          nav.popUntil((r) => r.isFirst);
                        },
                        icon: const Icon(Icons.home_outlined, size: 18),
                        label: const Text('Main Menu'),
                      ),

                      // Back button (returns to current module screen)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: moduleForCurrentLevel.color,
                          side: BorderSide(color: moduleForCurrentLevel.color.withValues(alpha: 0.5)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                          if (_showTutorial) {
                            await _completeTutorial();
                          }
                          bool poppedToModule = false;
                          nav.popUntil((route) {
                            if (route.settings.name == 'ModuleScreen') {
                              poppedToModule = true;
                              return true;
                            }
                            return route.isFirst;
                          });
                          if (!poppedToModule) {
                            nav.push(MaterialPageRoute(
                              settings: const RouteSettings(name: 'ModuleScreen'),
                              builder: (_) => ModuleScreen(module: moduleForCurrentLevel!),
                            ));
                          }
                        },
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Back'),
                      ),
                    ],
                  ),
                ] else ...[
                  // ── Campaign / Puzzle Level Completed ──────────────
                  const Text(
                    'Level Completed!',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      // Next Level
                      if (hasNextCampaign)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                            if (_showTutorial) {
                              await _completeTutorial();
                            }
                            nav.popUntil((r) => r.isFirst);
                            nav.push(MaterialPageRoute(
                              builder: (_) => WorkspaceScreen(levelIndex: nextCampaignIndex),
                            ));
                          },
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text('Next Level',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),

                      // Main Menu
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          await GameState.instance.completeLevel(widget.levelIndex, level.reward, stars: stars);
                          if (_showTutorial) {
                            await _completeTutorial();
                          }
                          nav.popUntil((r) => r.isFirst);
                        },
                        icon: const Icon(Icons.home_outlined, size: 18),
                        label: const Text('Main Menu'),
                      ),
                    ],
                  ),
                ],
              ]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildLevel12Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Altitude Pressure Meter',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 22/21 I2C OLED & BMP280 Sensor',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Mountain scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _MountainScene(
                    altitude: _l12Altitude,
                    pressure: _l12Pressure,
                    tick: _fanController.value,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Altitude slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Climber Altitude:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_l12Altitude.toStringAsFixed(0)} m',
                      style: const TextStyle(
                        color: Colors.purpleAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l12Altitude,
                  min: 0.0,
                  max: 4000.0,
                  activeColor: Colors.purpleAccent,
                  inactiveColor: Colors.purpleAccent.withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      _l12Altitude = val;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.air,
                label: 'Pressure: ${_l12Pressure.toStringAsFixed(1)} hPa',
                color: Colors.purpleAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.screenshot_monitor,
                label: 'OLED Display: Active',
                color: Colors.blueAccent,
                active: true,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.purpleAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Slide the altitude bar up to 4000m to make the climber scale the summit. '
                    'The barometric pressure drops automatically as altitude increases. '
                    'Observe the real-time readings update on the watch HUD and OLED screen.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel13Body() {
    final bool buzzerActive = _l13BuzzerOn;
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Fall Detection Warning',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 22/21 I2C MPU6050  •  GPIO 15 controls Buzzer',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Fall Scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _FallScene(
                    acceleration: _l13Acceleration,
                    buzzerActive: _l13BuzzerOn,
                    tick: _fanController.value,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Acceleration Display (No Slider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Simulated Acceleration (a):', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Colors.tealAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.3)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.autorenew, color: Colors.tealAccent, size: 10),
                              SizedBox(width: 4),
                              Text(
                                'AUTO-DETECT ACTIVE',
                                style: TextStyle(color: Colors.tealAccent, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _l13Acceleration.toStringAsFixed(0),
                          style: TextStyle(
                            color: buzzerActive ? Colors.redAccent : Colors.tealAccent,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Animated progress bar of the walk/fall cycle
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 4,
                    child: LinearProgressIndicator(
                      value: (_l13Acceleration / 40000.0).clamp(0.0, 1.0),
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        buzzerActive ? Colors.redAccent : Colors.tealAccent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.screen_rotation,
                label: 'MPU6050: ${buzzerActive ? "FALL RANGE" : "NORMAL"}',
                color: buzzerActive ? Colors.redAccent : Colors.tealAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.campaign,
                label: 'GPIO 15: ${buzzerActive ? "HIGH (Buzzer ON)" : "LOW (Buzzer OFF)"}',
                color: buzzerActive ? Colors.redAccent : Colors.white24,
                active: buzzerActive,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.tealAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Slide the acceleration bar below 10000 (free fall) or above 30000 (impact/shake) '
                    'to simulate a fall event. This triggers the buzzer warning (GPIO 15 HIGH) '
                    'and causes the hiker to fall flat while the stick drops to the ground.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel14Body() {
    final double targetAngle = math.atan2(-58.0, -25.0) % (2 * math.pi);
    double diff = (_l14Angle - targetAngle).abs();
    if (diff > math.pi) {
      diff = 2 * math.pi - diff;
    }
    final bool magnetClose = _l14Rpm > 0 && diff < 0.22;

    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Bicycle Speedometer',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 22/21 I2C OLED Display  •  GPIO 26 reads Hall Effect OUT',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Bicycle Scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _BicycleScene(
                angle: _l14Angle,
                rpm: _l14Rpm,
                magnetClose: magnetClose,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // RPM slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Simulated Wheel Speed:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_l14Rpm.toStringAsFixed(0)} RPM',
                      style: TextStyle(
                        color: magnetClose ? Colors.lightGreenAccent : Colors.tealAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l14Rpm,
                  min: 0.0,
                  max: 120.0,
                  activeColor: Colors.lightGreenAccent,
                  inactiveColor: Colors.lightGreenAccent.withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      _l14Rpm = val;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.settings_input_hdmi,
                label: 'HALL: ${magnetClose ? "DETECTED (PULSE)" : "WAITING"}',
                color: magnetClose ? Colors.lightGreenAccent : Colors.white24,
                active: magnetClose,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.screenshot_monitor,
                label: 'OLED: ${_l14Rpm.toStringAsFixed(0)} RPM',
                color: _l14Rpm > 0 ? Colors.blueAccent : Colors.white24,
                active: _l14Rpm > 0,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.lightGreenAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Adjust the wheel speed using the slider. When the magnet on the front wheel rim passes the Hall sensor '
                    '(GPIO 26 OUT), the sensor flashes red, sending a pulse to the ESP32. The OLED displays the calculated speed '
                    'in real-time, while the stickman pedals smoothly.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel15Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Smart Door Entrance',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 25 reads IR Sensor  •  GPIO 18 controls Servo Motor',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Door Scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _DoorScene(
                personDistance: _l15PersonDistance,
                servoAngle: _l15ServoAngle,
                humanDetected: _l15HumanDetected,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Distance slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text('Human Distance:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _l15AutoWalk = !_l15AutoWalk;
                              if (_l15AutoWalk) {
                                _l15WalkingForward = true;
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _l15AutoWalk ? Colors.lightGreenAccent.withValues(alpha: 0.15) : Colors.white10,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _l15AutoWalk ? Colors.lightGreenAccent.withValues(alpha: 0.5) : Colors.white24,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _l15AutoWalk ? Icons.directions_walk : Icons.accessibility,
                                  size: 12,
                                  color: _l15AutoWalk ? Colors.lightGreenAccent : Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _l15AutoWalk ? 'Auto Walking' : 'Manual',
                                  style: TextStyle(
                                    color: _l15AutoWalk ? Colors.lightGreenAccent : Colors.white70,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${_l15PersonDistance.toStringAsFixed(1)} Meters',
                      style: TextStyle(
                        color: _l15HumanDetected ? Colors.lightGreenAccent : Colors.tealAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l15PersonDistance,
                  min: 0.0,
                  max: 10.0,
                  activeColor: Colors.lightGreenAccent,
                  inactiveColor: Colors.lightGreenAccent.withValues(alpha: 0.2),
                  onChanged: (val) {
                    setState(() {
                      _l15PersonDistance = val;
                      _l15AutoWalk = false; // Pause auto-walk on manual drag
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              _statusBadge(
                icon: Icons.radar,
                label: 'IR: ${_l15HumanDetected ? "LOW (DETECTED)" : "HIGH (NORMAL)"}',
                color: _l15HumanDetected ? Colors.redAccent : Colors.white24,
                active: _l15HumanDetected,
              ),
              _statusBadge(
                icon: Icons.rotate_right,
                label: 'SERVO: ${_l15ServoAngle.toStringAsFixed(0)}°',
                color: _l15ServoAngle > 5.0 ? Colors.pinkAccent : Colors.white24,
                active: _l15ServoAngle > 5.0,
              ),
              _statusBadge(
                icon: Icons.door_sliding,
                label: _l15OpenTimer > 0.0
                    ? 'TIMER: ${_l15OpenTimer.toStringAsFixed(1)}s'
                    : (_l15DetectCooldown > 0.0 ? 'COOLDOWN' : 'WAITING'),
                color: _l15OpenTimer > 0.0 ? Colors.cyanAccent : Colors.white24,
                active: _l15OpenTimer > 0.0,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.lightGreenAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Adjust the slider to bring the person closer. Below 3m, the IR sensor detects the person '
                    '(GPIO 25 goes LOW), which triggers the servo motor (GPIO 18) to rotate to 90° and open the door. '
                    'The door stays open for 5 seconds and then closes automatically, with a 1-second cooldown delay.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel16Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Speed Controlled Table Fan',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Rotary Encoder CLK/DT/SW (32/33/25)  •  L298N ENA/IN1/IN2 (14/26/27)',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Fan Scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _FanScene(
                speedValue: _l16SpeedValue,
                encoderAngle: _l16EncoderAngle,
                fanAngle: _l16FanAngle,
                onRotateLeft: () {
                  setState(() {
                    _l16EncoderAngle = (_l16EncoderAngle - 0.4) % (2 * math.pi);
                    _l16SpeedValue = (_l16SpeedValue - 10.0).clamp(0.0, 255.0);
                  });
                },
                onRotateRight: () {
                  setState(() {
                    _l16EncoderAngle = (_l16EncoderAngle + 0.4) % (2 * math.pi);
                    _l16SpeedValue = (_l16SpeedValue + 10.0).clamp(0.0, 255.0);
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Speed info and manual control
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Target Fan Speed:', style: TextStyle(color: Colors.white70, fontSize: 14)),
                Text(
                  '${((_l16SpeedValue / 255.0) * 100.0).toStringAsFixed(0)}% (${_l16SpeedValue.toStringAsFixed(0)} PWM)',
                  style: const TextStyle(
                    color: Colors.pinkAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Rotary Encoder dial knob controller
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: _RotaryDialKnob(
                value: _l16SpeedValue / 255.0,
                onChanged: (val) {
                  setState(() {
                    _l16SpeedValue = val * 255.0;
                    _l16EncoderAngle = val * (1.5 * math.pi);
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 15),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.settings_backup_restore,
                label: 'ENCODER: ${_l16SpeedValue.toStringAsFixed(0)} PWM',
                color: Colors.pinkAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.toys,
                label: 'FAN: ${_l16SpeedValue > 0.0 ? "SPINNING (${((_l16SpeedValue/255)*100).toStringAsFixed(0)}%)" : "IDLE"}',
                color: _l16SpeedValue > 0.0 ? Colors.cyanAccent : Colors.white24,
                active: _l16SpeedValue > 0.0,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.pinkAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Turn the pink Rotary Dial Knob below or swipe horizontally on the encoder breakout board to turn the knob. '
                    'Turning it clockwise increases the speedValue variable (up to 255 PWM), '
                    'while counter-clockwise decreases it (down to 0). The ESP32 sends the PWM signal '
                    'to the ENA pin of the L298N driver, controlling the BO motor fan speed accordingly.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel17Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Gas Leakage Detection',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'GPIO 34 reads MQ-2 DO  •  GPIO 25 controls Buzzer',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Kitchen scene container
          Container(
            height: 260,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AnimatedBuilder(
                animation: _fanController,
                builder: (context, child) {
                  return _KitchenScene(
                    gasLevel: _l17GasLevel,
                    gasDetected: _l17GasDetected,
                    tick: _fanController.value,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Gas concentration level slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('LPG Gas Concentration:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(
                      '${_l17GasLevel.toStringAsFixed(0)} %',
                      style: TextStyle(
                        color: _l17GasDetected ? Colors.redAccent : Colors.greenAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _l17GasLevel,
                  min: 10.0,
                  max: 90.0,
                  activeColor: _l17GasDetected ? Colors.redAccent : Colors.greenAccent,
                  inactiveColor: (_l17GasDetected ? Colors.redAccent : Colors.greenAccent).withValues(alpha: 0.2),
                  onChanged: (val) {
                    final wasDetected = _l17GasDetected;
                    setState(() {
                      _l17GasLevel = val;
                    });
                    if (_l17GasDetected && !wasDetected) {
                      _triggerBuzzerSoundLoop();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Status badges
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _statusBadge(
                icon: Icons.co2,
                label: 'MQ-2 DO: ${_l17GasDetected ? "LOW (Leak!)" : "HIGH (Clean)"}',
                color: _l17GasDetected ? Colors.redAccent : Colors.greenAccent,
                active: true,
              ),
              const SizedBox(width: 16),
              _statusBadge(
                icon: Icons.campaign,
                label: 'Buzzer (GPIO 25): ${_l17BuzzerOn ? "HIGH (ON)" : "LOW (OFF)"}',
                color: _l17BuzzerOn ? Colors.redAccent : Colors.white24,
                active: _l17BuzzerOn,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Info box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.tealAccent, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'The MQ-2 Gas Sensor outputs a LOW digital signal on its DO pin when LPG concentration exceeds the threshold. '
                    'Slide the Gas Concentration controller to trigger a simulated leak. When DO goes LOW, the ESP32 reads it on GPIO 34 '
                    'and immediately sounds the alarm by driving GPIO 25 HIGH to activate the warning buzzer.',
                    style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel18Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Joystick Controlled Panel',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'VRX/VRY/SW (34/35/32) • OLED Display • DHT11 • BMP280 • LED',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),

          // Interactive Joystick scene container
          Container(
            height: 280,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _JoystickScene(
                menu: _l18Menu,
                openPage: _l18OpenPage,
                ledOn: _l18LedOn,
                temp: _l18Temp,
                pressure: _l18Pressure,
                joystickX: _l18JoystickX,
                joystickY: _l18JoystickY,
                sw: _l18SW,
                onJoystickMove: _moveL18Joystick,
                onSwitchPress: _pressL18Switch,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Spacer(),

          // Completion row
          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLevel19Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Reaction Time Game',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Press the push button as soon as the Red LED lights up!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 30),

          SizedBox(
            height: 220,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildL19OledDisplay(),
                    const SizedBox(width: 32),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildL19LedModule(),
                        const SizedBox(height: 24),
                        _buildL19ButtonWidget(),
                      ],
                    ),
                    const SizedBox(width: 32),
                    _buildL19BuzzerWidget(),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Spacer(),

          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildL19OledDisplay() {
    Color getOledColor() {
      if (_l19State == 'active') return Colors.cyanAccent;
      if (_l19State == 'success') return Colors.greenAccent;
      if (_l19State == 'too_early') return Colors.redAccent;
      return Colors.amberAccent;
    }

    return Container(
      width: 190,
      height: 140,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF37474F), width: 4.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                height: 24,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFA000), Color(0xFFFF6F00)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  "REACTION TIME GAME",
                  style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
              Expanded(
                child: Container(
                  color: getOledColor().withValues(alpha: 0.05),
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: Text(
                      _l19Status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: getOledColor(),
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        height: 1.4,
                        shadows: [
                          Shadow(
                            color: getOledColor().withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildL19LedModule() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.35),
              radius: 0.8,
              colors: _l19LedOn
                  ? [const Color(0xFFFF8A80), const Color(0xFFD50000), const Color(0xFF800000)]
                  : [const Color(0xFF880E4F), const Color(0xFF5D001E), const Color(0xFF31000B)],
            ),
            border: Border.all(color: const Color(0xFF455A64), width: 3),
            boxShadow: _l19LedOn
                ? [
                    BoxShadow(
                      color: Colors.redAccent.withValues(alpha: 0.8),
                      blurRadius: 24,
                      spreadRadius: 6,
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Icon(
              Icons.lightbulb,
              color: _l19LedOn ? Colors.white : Colors.white24,
              size: 22,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "RED LED",
          style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildL19ButtonWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (_) => _pressL19Button(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 50),
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.red.shade700,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "PUSH BUTTON",
          style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildL19BuzzerWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2F),
            shape: BoxShape.circle,
            border: Border.all(
              color: _l19BuzzerOn ? Colors.amberAccent : Colors.white24,
              width: 2,
            ),
            boxShadow: _l19BuzzerOn
                ? [
                    BoxShadow(
                      color: Colors.amberAccent.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
          child: Icon(
            _l19BuzzerOn ? Icons.volume_up : Icons.volume_down,
            color: _l19BuzzerOn ? Colors.amberAccent : Colors.white30,
            size: 26,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "BUZZER",
          style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildLevel20Body() {
    return _LevelBodyWrapper(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Electronic Dice Roller',
            style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Press the push button to roll the virtual dice!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          const SizedBox(height: 30),

          SizedBox(
            height: 220,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildL20OledDisplay(),
                    const SizedBox(width: 32),
                    _buildL20ButtonWidget(),
                    const SizedBox(width: 32),
                    _buildL20BuzzerWidget(),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Spacer(),

          _completionRow(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildL20OledDisplay() {
    Color getOledColor() {
      if (_l20IsRolling) return Colors.cyanAccent;
      if (_l20DiceValue > 0) return Colors.greenAccent;
      return Colors.amberAccent;
    }

    return Container(
      width: 190,
      height: 140,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF37474F), width: 4.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                height: 24,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFA000), Color(0xFFFF6F00)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  "ELECTRONIC DICE",
                  style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
              Expanded(
                child: Container(
                  color: getOledColor().withValues(alpha: 0.05),
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: _l20IsRolling
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "ROLLING: $_l20DiceValue",
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : (_l20DiceValue > 0
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E1E2F),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.greenAccent, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.greenAccent.withValues(alpha: 0.3),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        "$_l20DiceValue",
                                        style: const TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    "ROLLED!",
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                "PRESS BUTTON\nTO ROLL DICE!",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.amberAccent,
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  height: 1.4,
                                ),
                              )),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildL20ButtonWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (_) => _rollL20Dice(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 50),
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.shade700,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "ROLL BUTTON",
          style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildL20BuzzerWidget() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2F),
            shape: BoxShape.circle,
            border: Border.all(
              color: _l20BuzzerOn ? Colors.amberAccent : Colors.white24,
              width: 2,
            ),
            boxShadow: _l20BuzzerOn
                ? [
                    BoxShadow(
                      color: Colors.amberAccent.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
          child: Icon(
            _l20BuzzerOn ? Icons.volume_up : Icons.volume_down,
            color: _l20BuzzerOn ? Colors.amberAccent : Colors.white30,
            size: 26,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "BUZZER",
          style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  // ── Level 21 Simulation Body & Helpers ─────────────────────────────
  Widget _buildLevel21Body() {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double cardWidth = (screenWidth - 32 - 16) / 2;
    final bool isWide = screenWidth > 582;

    return _LevelBodyWrapper(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            const Text(
              'Smart Building Light System',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Simulate room ambient light and watch the multiplexer read each sensor.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ),
            const SizedBox(height: 16),

            // ── Rows of Rooms ──
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: List.generate(4, (i) => _buildL21RoomCard(i, cardWidth)),
            ),
            const SizedBox(height: 24),
            // ── MUX Visualizer & Virtual OLED ──
            isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildL21MuxVisualizer()),
                      const SizedBox(width: 24),
                      SizedBox(width: 200, child: _buildL21VirtualOled()),
                    ],
                  )
                : Column(
                    children: [
                      _buildL21MuxVisualizer(),
                      const SizedBox(height: 16),
                      _buildL21VirtualOled(),
                    ],
                  ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  int _getL21SensorValue(int index) {
    final String sun = _l21Sunlight[index];
    final math.Random rand = math.Random(index + _l21ActiveChannel);
    final int noise = rand.nextInt(20) - 10;
    if (sun == 'LOW') {
      return 950 + noise;
    } else if (sun == 'HIGH') {
      return 85 + noise;
    } else {
      return 420 + noise;
    }
  }

  Widget _buildL21RoomCard(int index, double width) {
    final String sun = _l21Sunlight[index];
    final bool lightOn = _l21RoomLight[index];
    final int value = _getL21SensorValue(index);

    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _l21ActiveChannel == index ? Colors.cyanAccent.withValues(alpha: 0.5) : Colors.white10,
          width: _l21ActiveChannel == index ? 2 : 1.5,
        ),
        boxShadow: _l21ActiveChannel == index
            ? [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "ROOM ${index + 1}",
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              ),
              if (_l21ActiveChannel == index)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    "SCANNING",
                    style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Bulb + Light indicator
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: lightOn ? Colors.yellow.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.24),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Icon(
                    Icons.lightbulb,
                    color: lightOn ? Colors.yellow : Colors.grey,
                    size: 26,
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Light: ${lightOn ? 'ON' : 'OFF'}",
                      style: TextStyle(color: lightOn ? Colors.yellow : Colors.white60, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "LDR: $value",
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Sunlight Level:",
            style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _buildSunlightButton(index, "LOW", Colors.blue),
              const SizedBox(width: 4),
              _buildSunlightButton(index, "NORMAL", Colors.amber),
              const SizedBox(width: 4),
              _buildSunlightButton(index, "HIGH", Colors.deepOrange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSunlightButton(int roomIndex, String label, Color color) {
    final bool active = _l21Sunlight[roomIndex] == label;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _l21Sunlight[roomIndex] = label;
            if (label == 'LOW') {
              _l21RoomLight[roomIndex] = true;
            } else if (label == 'HIGH') {
              _l21RoomLight[roomIndex] = false;
            }
          });
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.25) : const Color(0xFF131324),
            border: Border.all(
              color: active ? color : Colors.white10,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? color : Colors.white30,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildL21MuxVisualizer() {
    return Container(
      height: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF131324),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          const Text(
            "MULTIPLEXING PATH",
            style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _L21MuxVisualizerPainter(_l21ActiveChannel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildL21VirtualOled() {
    final int value = _getL21SensorValue(_l21ActiveChannel);
    final bool lightOn = _l21RoomLight[_l21ActiveChannel];
    return Container(
      height: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111116),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 1,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            "VIRTUAL OLED",
            style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Text(
            "LDR ${_l21ActiveChannel + 1}",
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "Status: ${lightOn ? 'ON' : 'OFF'}",
            style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'monospace'),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              final active = i == _l21ActiveChannel;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? Colors.cyanAccent : Colors.white24,
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _L21MuxVisualizerPainter extends CustomPainter {
  final int activeChannel;
  _L21MuxVisualizerPainter(this.activeChannel);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Rect chipRect = Rect.fromLTWH(w / 2 - 40, h / 2 - 50, 80, 100);
    final Paint chipPaint = Paint()..color = const Color(0xFF2C1940);
    final Paint borderPaint = Paint()
      ..color = Colors.purpleAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(RRect.fromRectAndRadius(chipRect, const Radius.circular(8)), chipPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(chipRect, const Radius.circular(8)), borderPaint);

    final tp = TextPainter(
      text: const TextSpan(
        text: 'CD4051\nMUX',
        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(w / 2 - tp.width / 2, h / 2 - tp.height / 2));

    final List<Offset> yPositions = List.generate(4, (i) {
      return Offset(w / 2 - 40, h / 2 - 35 + i * 20);
    });

    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 4; i++) {
      final bool isActive = i == activeChannel;
      final Color strokeCol = isActive ? Colors.cyanAccent : Colors.white12;
      linePaint.color = strokeCol;

      canvas.drawLine(Offset(20, yPositions[i].dy), yPositions[i], linePaint);
      
      final tpY = TextPainter(
        text: TextSpan(
          text: 'Y$i',
          style: TextStyle(color: strokeCol, fontSize: 10, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tpY.paint(canvas, Offset(24, yPositions[i].dy - 12));

      if (isActive) {
        canvas.drawCircle(Offset(20, yPositions[i].dy), 4, Paint()..color = Colors.cyanAccent);
      }
    }

    final List<Offset> sPositions = List.generate(3, (i) {
      return Offset(w / 2 - 20 + i * 20, h / 2 + 50);
    });

    for (int i = 0; i < 3; i++) {
      int bitVal = 0;
      if (i == 0) bitVal = activeChannel & 1;
      if (i == 1) bitVal = (activeChannel & 2) >> 1;

      final bool isHigh = bitVal == 1;
      final Color sCol = isHigh ? Colors.greenAccent : Colors.white24;
      final Paint sPaint = Paint()
        ..color = sCol
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawLine(sPositions[i], Offset(sPositions[i].dx, h - 20), sPaint);

      final tpS = TextPainter(
        text: TextSpan(
          text: 'S$i: ${isHigh ? "H" : "L"}',
          style: TextStyle(color: sCol, fontSize: 9, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tpS.paint(canvas, Offset(sPositions[i].dx - 10, h - 16));
    }

    final Offset zPos = Offset(w / 2 + 40, h / 2);
    final Paint zPaint = Paint()
      ..color = Colors.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawLine(zPos, Offset(w - 20, h / 2), zPaint);

    final tpZ = TextPainter(
      text: const TextSpan(
        text: 'Z (ADC)',
        style: TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpZ.paint(canvas, Offset(w - 60, h / 2 - 14));

    final Paint pathPaint = Paint()
      ..color = Colors.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawLine(yPositions[activeChannel], zPos, pathPaint);
  }

  @override
  bool shouldRepaint(covariant _L21MuxVisualizerPainter oldDelegate) {
    return oldDelegate.activeChannel != activeChannel;
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  _FallScene & _FallPainter for Level 13 Simulation
// ════════════════════════════════════════════════════════════════════════════
class _FallScene extends StatelessWidget {
  final double acceleration;
  final bool buzzerActive;
  final double tick;

  const _FallScene({
    required this.acceleration,
    required this.buzzerActive,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _FallPainter(
            acceleration: acceleration,
            buzzerActive: buzzerActive,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _FallPainter extends CustomPainter {
  final double acceleration;
  final bool buzzerActive;
  final double tick;

  const _FallPainter({
    required this.acceleration,
    required this.buzzerActive,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Sky/Background (Twilight blue gradient)
    final Rect skyRect = Rect.fromLTWH(0, 0, w, h);
    final Paint skyBgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyBgPaint);

    // Floor line
    final double floorY = h * 0.8;
    canvas.drawRect(
      Rect.fromLTWH(0, floorY, w, h - floorY),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
        ).createShader(Rect.fromLTWH(0, floorY, w, h - floorY)),
    );
    canvas.drawLine(Offset(0, floorY), Offset(w, floorY), Paint()..color = const Color(0xFF475569)..strokeWidth = 3);

    // Small path stones/mountains in background for depth
    final Paint pathStonePaint = Paint()..color = Colors.white.withValues(alpha: 0.03);
    for (int i = 0; i < 6; i++) {
      final double sx = (i * 120 + 30) % w;
      final double sy = floorY - 10;
      canvas.drawCircle(Offset(sx, sy), 15 + (i % 3) * 5, pathStonePaint);
    }

    // 2. Dynamic Fall and Walk calculations
    final int timeMs = DateTime.now().millisecondsSinceEpoch;
    final double cycleProgress = (timeMs % 8000) / 8000.0;

    double hikerX;
    double targetFallAngle;
    double stickRotateAngle;
    bool isWalking = false;
    bool isFallen = false;

    // Define coordinates
    final double startX = w * 0.15;
    final double endX = w * 0.55;

    if (cycleProgress < 0.5) {
      // Walking phase (0.0 to 4.0s)
      isWalking = true;
      isFallen = false;
      hikerX = startX + (endX - startX) * (cycleProgress / 0.5);
      targetFallAngle = 0.0;
      // Walking stick swings with arms
      stickRotateAngle = -math.pi / 12 + math.sin(tick * 2 * math.pi) * 0.15;
    } else if (cycleProgress < 0.8) {
      // Fallen / slipped phase (4.0s to 6.4s)
      isWalking = false;
      isFallen = true;
      hikerX = endX;
      targetFallAngle = math.pi / 2.2;
      stickRotateAngle = math.pi / 2.1;
    } else {
      // Recovering phase: teleport back to startX and prepare to walk
      isWalking = false;
      isFallen = false;
      hikerX = startX;
      targetFallAngle = 0.0;
      stickRotateAngle = -math.pi / 12;
    }

    final double hikerY = floorY;

    // Draw banana peel on floor near hiker's slip point
    final double peelX = endX;
    final double peelY = floorY;
    
    final Paint bananaPaint = Paint()
      ..color = Colors.yellowAccent
      ..strokeWidth = 1.5
      ..style = PaintingStyle.fill;
      
    canvas.drawPath(
      Path()
        ..moveTo(peelX - 12, peelY)
        ..quadraticBezierTo(peelX - 18, peelY - 6, peelX - 20, peelY - 1)
        ..quadraticBezierTo(peelX - 16, peelY + 2, peelX - 12, peelY)
        ..close(),
      bananaPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(peelX - 8, peelY)
        ..quadraticBezierTo(peelX - 6, peelY - 10, peelX - 1, peelY - 11)
        ..quadraticBezierTo(peelX - 3, peelY, peelX - 8, peelY)
        ..close(),
      bananaPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(peelX - 4, peelY)
        ..quadraticBezierTo(peelX + 4, peelY - 6, peelX + 6, peelY - 1)
        ..quadraticBezierTo(peelX + 2, peelY + 2, peelX - 4, peelY)
        ..close(),
      bananaPaint,
    );
    // Small brown tip
    canvas.drawCircle(Offset(peelX - 8, peelY - 1.5), 1.2, Paint()..color = Colors.brown.shade800);

    // 3. Draw Buzzer Component (mounted on screen, right side)
    final double buzzerX = w * 0.75;
    final double buzzerY = floorY - 60;
    canvas.drawCircle(Offset(buzzerX, buzzerY), 24, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(buzzerX, buzzerY), 24, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawCircle(Offset(buzzerX, buzzerY), 12, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(buzzerX, buzzerY), 6, Paint()..color = const Color(0xFF0F172A));

    // Sound ripples
    if (buzzerActive) {
      final double wavePulse = (tick * 4) % 1.0;
      final Paint wave1 = Paint()
        ..color = Colors.redAccent.withValues(alpha: 1.0 - wavePulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(buzzerX, buzzerY), 24 + wavePulse * 50, wave1);
      
      final double wavePulse2 = (tick * 4 + 0.5) % 1.0;
      final Paint wave2 = Paint()
        ..color = Colors.redAccent.withValues(alpha: 1.0 - wavePulse2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(buzzerX, buzzerY), 24 + wavePulse2 * 50, wave2);
    }

    // 4. Draw Hiker
    canvas.save();
    canvas.translate(hikerX, hikerY);
    canvas.rotate(targetFallAngle);

    final Color hikerColor = isFallen ? Colors.redAccent : Colors.tealAccent;
    final Paint bodyPaint = Paint()
      ..color = hikerColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final Paint headPaint = Paint()..color = hikerColor;

    // A. Draw Backpack (drawn behind the torso/arms)
    final Paint packPaint = Paint()..color = const Color(0xFFC2410C); // Hiking Orange
    final Paint packOutline = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final Rect packRect = Rect.fromLTWH(-15, -48, 12, 22);
    canvas.drawRRect(RRect.fromRectAndRadius(packRect, const Radius.circular(4)), packPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(packRect, const Radius.circular(4)), packOutline);
    // Backpack pocket line
    canvas.drawLine(const Offset(-15, -36), const Offset(-3, -36), packOutline);

    // B. Draw Torso & Head
    canvas.drawCircle(const Offset(0, -60), 7.0, headPaint);
    canvas.drawLine(const Offset(0, -53), const Offset(0, -25), bodyPaint);

    // C. Draw Hiking Cap
    final Paint capPaint = Paint()..color = const Color(0xFF0F172A); // Dark slate cap
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, -64), width: 14, height: 10),
      math.pi, math.pi, true,
      capPaint
    );
    // Cap brim pointing forward (to the right)
    canvas.drawLine(const Offset(0, -64), const Offset(9, -62), Paint()..color = const Color(0xFF0F172A)..strokeWidth = 2.0);

    // D. Draw Limbs
    final Paint bootPaint = Paint()..color = const Color(0xFF451A03); // Brown boots

    if (isFallen) {
      // Fallen posture legs and arms
      // Left leg bent
      canvas.drawLine(const Offset(0, -25), const Offset(-10, -12), bodyPaint);
      canvas.drawLine(const Offset(-10, -12), const Offset(-18, 0), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(-22, -2, 8, 4), bootPaint); // left boot

      // Right leg straight-ish
      canvas.drawLine(const Offset(0, -25), const Offset(12, -15), bodyPaint);
      canvas.drawLine(const Offset(12, -15), const Offset(20, -5), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(16, -7, 8, 4), bootPaint); // right boot

      // Arms thrown back/defending
      canvas.drawLine(const Offset(0, -48), const Offset(-15, -45), bodyPaint);
      canvas.drawLine(const Offset(0, -48), const Offset(15, -35), bodyPaint);
      // Hands
      canvas.drawCircle(const Offset(-15, -45), 2.5, headPaint);
      canvas.drawCircle(const Offset(15, -35), 2.5, headPaint);

      // --- Funny Elements ---
      // 1. Dizzy stars above head
      final double starAngle = tick * 2 * math.pi * 3.0; // spin fast
      final double rx = 12.0;
      final double ry = 4.0;
      final Paint dizzyPaint = Paint()
        ..color = Colors.amberAccent
        ..style = PaintingStyle.fill;
      for (int k = 0; k < 3; k++) {
        final double a = starAngle + (k * 2 * math.pi / 3);
        final double sx = rx * math.cos(a);
        final double sy = -74.0 + ry * math.sin(a);
        canvas.drawLine(Offset(sx - 3, sy), Offset(sx + 3, sy), Paint()..color = Colors.amberAccent..strokeWidth = 1.2);
        canvas.drawLine(Offset(sx, sy - 3), Offset(sx, sy + 3), Paint()..color = Colors.amberAccent..strokeWidth = 1.2);
        canvas.drawCircle(Offset(sx, sy), 1.0, dizzyPaint);
      }

      // 2. Cartoon speech bubble
      final String bubbleText = (tick * 0.4).toInt() % 3 == 0 
          ? "OOF!" 
          : (tick * 0.4).toInt() % 3 == 1 
              ? "My back!" 
              : "Slipped! 🍌";
      
      final double bubbleX = 18.0;
      final double bubbleY = -92.0;
      final double bubbleW = 82.0;
      final double bubbleH = 22.0;
      
      final Rect bubbleRect = Rect.fromLTWH(bubbleX, bubbleY, bubbleW, bubbleH);
      final RRect bubbleRRect = RRect.fromRectAndRadius(bubbleRect, const Radius.circular(6));
      
      canvas.drawRRect(bubbleRRect.shift(const Offset(2, 2)), Paint()..color = Colors.black45);
      canvas.drawRRect(bubbleRRect, Paint()..color = Colors.white);
      canvas.drawRRect(bubbleRRect, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1.2);
      
      final Path pointerPath = Path()
        ..moveTo(bubbleX + 6, bubbleY + bubbleH)
        ..lineTo(5, -60)
        ..lineTo(bubbleX + 18, bubbleY + bubbleH)
        ..close();
      canvas.drawPath(pointerPath, Paint()..color = Colors.white);
      canvas.drawPath(pointerPath, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1.2);
      canvas.drawPath(pointerPath, Paint()..color = Colors.white);
      
      _drawLabel(canvas, bubbleText, Offset(bubbleX + 8, bubbleY + 5), 8.0, Colors.black);
    } else if (isWalking) {
      // Walking leg swing calculations
      final double leftFootX = -6.0 + math.sin(tick * 2 * math.pi) * 8.0;
      final double leftFootY = math.cos(tick * 2 * math.pi).abs() * -3.0;
      canvas.drawLine(const Offset(0, -25), Offset(-4, -12 + leftFootY / 2), bodyPaint);
      canvas.drawLine(Offset(-4, -12 + leftFootY / 2), Offset(leftFootX, leftFootY), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(leftFootX - 4, leftFootY - 2, 8, 4), bootPaint);

      final double rightFootX = 6.0 - math.sin(tick * 2 * math.pi) * 8.0;
      final double rightFootY = math.cos(tick * 2 * math.pi + math.pi).abs() * -3.0;
      canvas.drawLine(const Offset(0, -25), Offset(4, -12 + rightFootY / 2), bodyPaint);
      canvas.drawLine(Offset(4, -12 + rightFootY / 2), Offset(rightFootX, rightFootY), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(rightFootX - 4, rightFootY - 2, 8, 4), bootPaint);

      // Arms swinging
      final double armSwing = math.sin(tick * 2 * math.pi) * 12.0;
      canvas.drawLine(const Offset(0, -48), Offset(-12 - armSwing, -35), bodyPaint);
      canvas.drawLine(const Offset(0, -48), Offset(12 + armSwing, -35), bodyPaint);
      // Hands
      canvas.drawCircle(Offset(-12 - armSwing, -35), 2.5, headPaint);
      canvas.drawCircle(Offset(12 + armSwing, -35), 2.5, headPaint);
    } else {
      // Normal standing posture
      // Left leg
      canvas.drawLine(const Offset(0, -25), const Offset(-8, -12), bodyPaint);
      canvas.drawLine(const Offset(-8, -12), const Offset(-8, 0), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(-12, -2, 8, 4), bootPaint); // left boot

      // Right leg (moving slightly with tick to simulate breathing/standing)
      final double rightLegOffset = math.sin(tick * 2 * math.pi) * 1.5;
      canvas.drawLine(const Offset(0, -25), Offset(8, -12), bodyPaint);
      canvas.drawLine(Offset(8, -12), Offset(8 + rightLegOffset, 0), bodyPaint);
      canvas.drawOval(Rect.fromLTWH(8 + rightLegOffset - 2, -2, 8, 4), bootPaint); // right boot

      // Arms
      canvas.drawLine(const Offset(0, -48), const Offset(-12, -35), bodyPaint);
      canvas.drawLine(const Offset(0, -48), const Offset(12, -35), bodyPaint);
      // Hands
      canvas.drawCircle(const Offset(-12, -35), 2.5, headPaint);
      canvas.drawCircle(const Offset(12, -35), 2.5, headPaint);
    }

    canvas.restore();

    // 5. Draw Walking Stick
    canvas.save();
    if (isFallen) {
      canvas.translate(hikerX + 45, hikerY - 4);
    } else if (isWalking) {
      final double armSwing = math.sin(tick * 2 * math.pi) * 12.0;
      canvas.translate(hikerX + 12 + armSwing, hikerY - 35);
    } else {
      canvas.translate(hikerX + 12, hikerY - 35);
    }
    canvas.rotate(stickRotateAngle);

    final Paint stickPaint = Paint()
      ..color = Colors.amber.shade700
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, -25), const Offset(0, 25), stickPaint);
    canvas.drawCircle(const Offset(0, -25), 3.0, Paint()..color = Colors.black);
    canvas.restore();

    // 6. Draw wall mounted OLED Display (just like other levels)
    final double oledX = 25.0;
    final double oledY = 25.0;
    final double oledW = 145.0;
    final double oledH = 70.0;
    final Rect oledRect = Rect.fromLTWH(oledX, oledY, oledW, oledH);
    
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(8)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(8)), Paint()..color = const Color(0xFF00E5FF)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    
    final Rect screen = Rect.fromLTWH(oledX + 6, oledY + 6, oledW - 12, oledH - 12);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = Colors.black);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.08));
    
    final Path screenGlare = Path()
      ..moveTo(oledX + 6, oledY + 6)
      ..lineTo(oledX + 80, oledY + 6)
      ..lineTo(oledX + 50, oledY + 62)
      ..lineTo(oledX + 6, oledY + 62)
      ..close();
    canvas.drawPath(screenGlare, Paint()..color = Colors.white.withValues(alpha: 0.03));
    
    _drawLabel(canvas, 'MPU6050 MONITOR', Offset(oledX + 12, oledY + 12), 7.5, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'ACCEL: ${acceleration.toStringAsFixed(0)}', Offset(oledX + 12, oledY + 26), 8.5, const Color(0xFF00E5FF));
    
    final bool flashText = (tick * 2).toInt() % 2 == 0;
    _drawLabel(
      canvas, 
      buzzerActive ? 'FALL DETECTED!' : 'STATUS: NORMAL', 
      Offset(oledX + 12, oledY + 38), 8.0, 
      buzzerActive ? (flashText ? Colors.redAccent : Colors.red) : Colors.greenAccent
    );

    final Paint linePaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.3)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(oledX + 12, oledY + 54), Offset(oledX + 112, oledY + 54), linePaint);
    final double signalX = oledX + 12 + (100 * ((tick * 1.5) % 1.0));
    canvas.drawCircle(Offset(signalX, oledY + 54), 2.0, Paint()..color = const Color(0xFF00E5FF));
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_FallPainter old) => true;
}

// ════════════════════════════════════════════════════════════════════════════
//  Pause Dialog  (shared across WorkspaceScreen, BlockCodeScreen, SimulationScreen)
// ════════════════════════════════════════════════════════════════════════════
class PauseDialog extends StatelessWidget {
  final VoidCallback onResume;
  final VoidCallback onMainMenu;
  final VoidCallback onExit;

  const PauseDialog({
    super.key,
    required this.onResume,
    required this.onMainMenu,
    required this.onExit,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1A1A2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.pause_circle_filled, color: Colors.cyanAccent, size: 48),
          const SizedBox(height: 12),
          const Text('PAUSED',
              style: TextStyle(color: Colors.white, fontSize: 22,
                  fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 28),

          // Resume
          _menuBtn(
            icon: Icons.play_arrow,
            label: 'Resume',
            color: Colors.green,
            onTap: onResume,
          ),
          const SizedBox(height: 12),

          // Main Menu
          _menuBtn(
            icon: Icons.home_outlined,
            label: 'Main Menu',
            color: Colors.cyanAccent,
            onTap: onMainMenu,
          ),
          const SizedBox(height: 12),

          // Exit
          _menuBtn(
            icon: Icons.exit_to_app,
            label: 'Exit',
            color: Colors.redAccent,
            onTap: onExit,
          ),
        ]),
      ),
    );
  }

  Widget _menuBtn({required IconData icon, required String label,
      required Color color, required VoidCallback onTap}) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Car Painter
// ════════════════════════════════════════════════════════════════════════════
class _SimulationCar {
  double x;
  final Color color;
  bool isBraking;
  _SimulationCar({required this.x, required this.color, this.isBraking = false});
}

class _CarPainter extends CustomPainter {
  final bool braking;
  final Color color;
  const _CarPainter({required this.braking, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width; final h = size.height;
    canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(0, h * 0.35, w, h * 0.55),
        topLeft: const Radius.circular(6), topRight: const Radius.circular(6),
        bottomLeft: const Radius.circular(4), bottomRight: const Radius.circular(4)),
        Paint()..color = color);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.2, h * 0.05, w * 0.6, h * 0.35), const Radius.circular(6)),
        Paint()..color = Color.lerp(color, Colors.black, 0.15) ?? color);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.1, w * 0.5, h * 0.25), const Radius.circular(4)),
        Paint()..color = Colors.lightBlue.withValues(alpha: 0.6));
    final wp = Paint()..color = const Color(0xFF1A1A1A);
    final rp = Paint()..color = Colors.grey.shade400;
    for (final cx in [w * 0.2, w * 0.78]) {
      canvas.drawCircle(Offset(cx, h * 0.88), h * 0.14, wp);
      canvas.drawCircle(Offset(cx, h * 0.88), h * 0.07, rp);
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.92, h * 0.55), width: 14, height: 8),
        Paint()..color = Colors.yellowAccent);
    if (braking) {
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.06, h * 0.55), width: 12, height: 7),
          Paint()..color = Colors.red..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.06, h * 0.55), width: 8, height: 5),
          Paint()..color = Colors.red);
    }
  }

  @override
  bool shouldRepaint(_CarPainter old) => old.braking != braking || old.color != color;
}

// ════════════════════════════════════════════════════════════════════════════
//  _StreetScene — draggable day/night street simulation for Level 5
// ════════════════════════════════════════════════════════════════════════════
class _StreetScene extends StatelessWidget {
  final double   sunProgress;   // 0.0 = full day, 1.0 = full night
  final bool     lampOn;
  final bool     isDragging;
  final void Function(double delta, double maxW) onDragUpdate;
  final VoidCallback onDragEnd;

  const _StreetScene({
    required this.sunProgress,
    required this.lampOn,
    required this.isDragging,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      // Sun travels along an arc: progress=0 → top-right, progress=1 → gone left (moon appears)
      // Celestial body X: at progress=0 it's at x = 0.75*w, slides to x = 0.15*w at progress=1
      final double celX  = w * (0.78 - sunProgress * 0.60);
      final double celY  = h * (0.18 + sunProgress * 0.05); // slight vertical drift
      final bool   night = sunProgress > 0.5;

      return GestureDetector(
        // Only start drag if pointer is near the celestial body
        onHorizontalDragUpdate: (d) => onDragUpdate(d.delta.dx, w),
        onHorizontalDragEnd:    (_) => onDragEnd(),
        child: ClipRect(
          child: CustomPaint(
            painter: _StreetPainter(
              sunProgress: sunProgress,
              lampOn: lampOn,
              celX: celX,
              celY: celY,
              night: night,
            ),
            size: Size(w, h),
            child: Stack(
              children: [
                // Draggable celestial body hit area
                Positioned(
                  left:  celX - 30,
                  top:   celY - 30,
                  child: GestureDetector(
                    onHorizontalDragUpdate: (d) => onDragUpdate(d.delta.dx, w),
                    onHorizontalDragEnd:    (_) => onDragEnd(),
                    child: Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        border: isDragging
                            ? Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.5)
                            : null,
                      ),
                      child: Center(
                        child: Icon(
                          night ? Icons.nightlight_round : Icons.wb_sunny,
                          color: Colors.transparent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),

                // Day/Night label
                Positioned(
                  top: 8, left: 0, right: 0,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      child: Text(
                        night ? '🌙  Night — LDR: DARK' : '☀️  Day — LDR: BRIGHT',
                        key: ValueKey(night),
                        style: TextStyle(
                          color: night ? Colors.yellowAccent : Colors.orange,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                // Drag hint arrow
                Positioned(
                  bottom: 8, left: 0, right: 0,
                  child: Center(
                    child: Text(
                      night ? '← drag sun back for daylight' : 'drag sun → to simulate night',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ── Street painter ────────────────────────────────────────────────────────
class _StreetPainter extends CustomPainter {
  final double sunProgress;
  final bool   lampOn;
  final double celX;
  final double celY;
  final bool   night;

  const _StreetPainter({
    required this.sunProgress,
    required this.lampOn,
    required this.celX,
    required this.celY,
    required this.night,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // ── 1. Sky gradient (blends day→night with sunProgress) ──────────────
    final Color skyTop    = Color.lerp(const Color(0xFF87CEEB), const Color(0xFF0A0A2A), sunProgress)!;
    final Color skyBottom = Color.lerp(const Color(0xFFB0E0FF), const Color(0xFF1A1A4A), sunProgress)!;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.72),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end:   Alignment.bottomCenter,
          colors: [skyTop, skyBottom],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.72)),
    );

    // ── 2. Stars (visible at night) ───────────────────────────────────────
    if (sunProgress > 0.4) {
      final double starAlpha = ((sunProgress - 0.4) / 0.6).clamp(0.0, 1.0);
      final Paint starPaint  = Paint()..color = Colors.white.withValues(alpha: starAlpha);
      final List<Offset> stars = [
        Offset(w * 0.10, h * 0.06), Offset(w * 0.22, h * 0.12),
        Offset(w * 0.38, h * 0.05), Offset(w * 0.50, h * 0.10),
        Offset(w * 0.62, h * 0.04), Offset(w * 0.73, h * 0.13),
        Offset(w * 0.85, h * 0.07), Offset(w * 0.92, h * 0.16),
        Offset(w * 0.15, h * 0.20), Offset(w * 0.45, h * 0.18),
        Offset(w * 0.68, h * 0.22), Offset(w * 0.30, h * 0.25),
      ];
      for (final s in stars) {
        canvas.drawCircle(s, 1.5, starPaint);
      }
    }

    // ── 3. Sun or Moon ───────────────────────────────────────────────────
    if (!night) {
      // Sun with rays
      final Paint sunPaint = Paint()..color = Colors.yellow.shade600;
      canvas.drawCircle(Offset(celX, celY), 26, sunPaint);
      canvas.drawCircle(Offset(celX, celY), 26,
          Paint()..color = Colors.orange..style = PaintingStyle.stroke..strokeWidth = 2);
      // rays
      final Paint rayPaint = Paint()
        ..color = Colors.yellow.shade300
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 8; i++) {
        final double angle = i * 3.14159 / 4;
        canvas.drawLine(
          Offset(celX + math.cos(angle) * 30, celY + math.sin(angle) * 30),
          Offset(celX + math.cos(angle) * 40, celY + math.sin(angle) * 40),
          rayPaint,
        );
      }
    } else {
      // Moon
      final Paint moonPaint = Paint()..color = const Color(0xFFE8E4C0);
      canvas.drawCircle(Offset(celX, celY), 22, moonPaint);
      // Crescent shadow
      canvas.drawCircle(
        Offset(celX + 8, celY - 4), 18,
        Paint()..color = skyTop,
      );
      // Moon glow
      canvas.drawCircle(Offset(celX, celY), 30,
          Paint()
            ..color = const Color(0xFFE8E4C0).withValues(alpha: 0.15)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    }

    // ── 4. Distant buildings silhouette ───────────────────────────────────
    final Color buildingColor = Color.lerp(
        const Color(0xFF8AAABB), const Color(0xFF111128), sunProgress)!;
    final Paint buildPaint = Paint()..color = buildingColor;
    final List<List<double>> buildings = [
      [0,    h*0.42, w*0.08, h*0.30],
      [w*0.07, h*0.38, w*0.07, h*0.34],
      [w*0.13, h*0.44, w*0.05, h*0.28],
      [w*0.65, h*0.40, w*0.07, h*0.32],
      [w*0.71, h*0.35, w*0.05, h*0.37],
      [w*0.76, h*0.43, w*0.08, h*0.29],
      [w*0.84, h*0.38, w*0.06, h*0.34],
      [w*0.90, h*0.42, w*0.10, h*0.30],
    ];
    for (final b in buildings) {
      canvas.drawRect(Rect.fromLTWH(b[0], b[1], b[2], b[3]), buildPaint);
      // windows (lit at night)
      if (sunProgress > 0.5) {
        final Paint winPaint = Paint()
          ..color = Colors.yellow.withValues(alpha: 0.45);
        for (double wx = b[0] + 4; wx < b[0] + b[2] - 4; wx += 8) {
          for (double wy = b[1] + 4; wy < b[1] + b[3] - 4; wy += 10) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 4, 5), winPaint);
          }
        }
      }
    }

    // ── 5. Road ───────────────────────────────────────────────────────────
    final Color roadColor = Color.lerp(const Color(0xFF555555), const Color(0xFF2A2A2A), sunProgress)!;
    canvas.drawRect(Rect.fromLTWH(0, h * 0.72, w, h * 0.28), Paint()..color = roadColor);

    // Road markings (dashes)
    final Paint dashPaint = Paint()
      ..color = Colors.yellow.withValues(alpha: 0.5)
      ..strokeWidth = 3;
    for (double dx = 0; dx < w; dx += 40) {
      canvas.drawLine(Offset(dx, h * 0.82), Offset(dx + 22, h * 0.82), dashPaint);
    }

    // Pavement / kerb
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.72, w, 6),
      Paint()..color = Color.lerp(const Color(0xFF888888), const Color(0xFF333333), sunProgress)!,
    );

    // ── 6. Street lamp post ───────────────────────────────────────────────
    final double postX = w * 0.45;
    // Post
    canvas.drawRect(
      Rect.fromLTWH(postX - 3, h * 0.38, 6, h * 0.34),
      Paint()..color = const Color(0xFF888888),
    );
    // Arm
    canvas.drawRect(
      Rect.fromLTWH(postX - 3, h * 0.38, 30, 5),
      Paint()..color = const Color(0xFF888888),
    );

    // Lamp housing
    final Offset lampCenter = Offset(postX + 27, h * 0.38 + 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: lampCenter, width: 32, height: 14),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF555555),
    );

    // Lamp glow (when ON)
    if (lampOn) {
      // Glow halo
      canvas.drawCircle(lampCenter, 40,
          Paint()
            ..color = Colors.amber.withValues(alpha: 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30));
      // Cone of light
      final Path cone = Path()
        ..moveTo(lampCenter.dx - 14, lampCenter.dy + 7)
        ..lineTo(lampCenter.dx + 14, lampCenter.dy + 7)
        ..lineTo(lampCenter.dx + 40, h * 0.72)
        ..lineTo(lampCenter.dx - 40, h * 0.72)
        ..close();
      canvas.drawPath(cone,
          Paint()..color = Colors.amber.withValues(alpha: 0.12));
      // Bright centre
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: lampCenter, width: 28, height: 10),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.amber.shade100,
      );
    } else {
      // Lamp off — dark housing fill
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: lampCenter, width: 28, height: 10),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF333333),
      );
    }

    // ── 7. LDR sensor label on post ───────────────────────────────────────
    final tp = TextPainter(
      text: TextSpan(
        text: 'LDR',
        style: TextStyle(
          color: Colors.yellowAccent.withValues(alpha: 0.8),
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(postX - 3, h * 0.37 - 14));
  }

  @override
  bool shouldRepaint(_StreetPainter old) =>
      old.sunProgress != sunProgress ||
      old.lampOn      != lampOn      ||
      old.celX        != celX        ||
      old.celY        != celY;
}

// ════════════════════════════════════════════════════════════════════════════
//  _DrawingRoomScene — cyberpunk drawing room simulation for Level 7
// ════════════════════════════════════════════════════════════════════════════
class _DrawingRoomScene extends StatelessWidget {
  final double temperature;
  final bool fanOn;
  final double fanAngle;

  const _DrawingRoomScene({
    required this.temperature,
    required this.fanOn,
    required this.fanAngle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _DrawingRoomPainter(
            temperature: temperature,
            fanOn: fanOn,
            fanAngle: fanAngle,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _DrawingRoomPainter extends CustomPainter {
  final double temperature;
  final bool fanOn;
  final double fanAngle;

  const _DrawingRoomPainter({
    required this.temperature,
    required this.fanOn,
    required this.fanAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Normalized temperature factor (0.0 at 15C, 1.0 at 45C)
    final double tempFactor = ((temperature - 15.0) / 30.0).clamp(0.0, 1.0);
    
    // 1. Draw wall background (Cool navy-blue to Warm purple-crimson glow)
    final Color wallColor1 = Color.lerp(const Color(0xFF070B19), const Color(0xFF2D081E), tempFactor)!;
    final Color wallColor2 = Color.lerp(const Color(0xFF0F172A), const Color(0xFF450A1A), tempFactor)!;

    final Paint wallPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [wallColor1, wallColor2],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), wallPaint);

    // Decorative wall grid/stripe lines (neon blue/cyan to neon pink/magenta)
    final Color gridColor = Color.lerp(const Color(0xFF06B6D4), const Color(0xFFEC4899), tempFactor)!;
    final Paint stripePaint = Paint()
      ..color = gridColor.withValues(alpha: 0.12 + 0.04 * math.sin(fanAngle).abs())
      ..strokeWidth = 1.2;
    for (double x = 40; x < w; x += 80) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), stripePaint);
    }
    for (double y = 40; y < h; y += 80) {
      canvas.drawLine(Offset(0, y), Offset(w, y), stripePaint);
    }

    // 2. Draw Window on Left Wall (moved to center-left)
    final double centerX = w / 2;
    final double winX = centerX - 130.0;
    final double winDx = winX - 25.0;
    final Rect winRect = Rect.fromLTWH(winX, 25.0, 110.0, 90.0);
    // Window glass/sky background
    final Paint skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF03001C), Color(0xFF301E67)],
      ).createShader(winRect);
    canvas.drawRRect(RRect.fromRectAndRadius(winRect, const Radius.circular(6)), skyPaint);

    // Star dots in window (twinkle based on controller progress)
    final Paint starPaint = Paint();
    final List<Offset> stars = [
      Offset(45 + winDx, 40), Offset(80 + winDx, 35), Offset(115 + winDx, 45),
      Offset(60 + winDx, 65), Offset(95 + winDx, 75), Offset(120 + winDx, 85),
      Offset(70 + winDx, 95)
    ];
    for (int i = 0; i < stars.length; i++) {
      final double twinkle = 0.2 + 0.8 * math.sin(fanAngle * 2.0 + i * 1.5).abs();
      canvas.drawCircle(stars[i], 1.2, starPaint..color = Colors.white.withValues(alpha: twinkle));
    }

    // Shooting star (sweeps across window sky periodically)
    final double sweepProgress = (fanAngle / (4 * math.pi)) % 2.0;
    if (sweepProgress < 1.0) {
      final double sxStart = 30.0 + winDx;
      final double syStart = 35.0;
      final double sx = sxStart + sweepProgress * 90.0;
      final double sy = syStart + sweepProgress * 45.0;
      final Paint shootPaint = Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: 0.8), Colors.white.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTRB(sx - 15, sy - 7.5, sx, sy));
      canvas.drawLine(Offset(sx - 15, sy - 7.5), Offset(sx, sy), shootPaint..strokeWidth = 1.5);
    }

    // Glowing moon
    canvas.drawCircle(Offset(110 + winDx, 40), 8, Paint()..color = const Color(0xFFFDE047));
    canvas.drawCircle(Offset(114 + winDx, 37), 8, Paint()..color = const Color(0xFF03001C)); // moon bite

    // Window frame (neon border)
    final Paint framePaint = Paint()
      ..color = const Color(0xFF6366F1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(RRect.fromRectAndRadius(winRect, const Radius.circular(6)), framePaint);

    // Window grid lines
    final Paint gridPaint = Paint()
      ..color = const Color(0xFF6366F1).withValues(alpha: 0.5)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(winX + 55, 25), Offset(winX + 55, 115), gridPaint);
    canvas.drawLine(Offset(winX, 25 + 45), Offset(winX + 110, 25 + 45), gridPaint);

    // 3. Draw Bookcase on Left (under window)
    final Rect caseRect = Rect.fromLTWH(20.0 + winDx, 125.0, 120.0, 75.0);
    canvas.drawRRect(RRect.fromRectAndRadius(caseRect, const Radius.circular(4)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(caseRect, const Radius.circular(4)), Paint()
      ..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    // Shelf divider
    canvas.drawLine(Offset(20 + winDx, 125 + 37), Offset(140 + winDx, 125 + 37), Paint()..color = const Color(0xFF475569)..strokeWidth = 2);

    // Books!
    final Paint bookPaint = Paint()..style = PaintingStyle.fill;
    final List<Map<String, dynamic>> books = [
      // Top shelf books
      {'x': 25.0 + winDx, 'w': 10.0, 'h': 26.0, 'color': const Color(0xFFEC4899), 'y': 125.0 + 35.0},
      {'x': 36.0 + winDx, 'w': 8.0, 'h': 30.0, 'color': const Color(0xFF06B6D4), 'y': 125.0 + 35.0},
      {'x': 45.0 + winDx, 'w': 12.0, 'h': 24.0, 'color': const Color(0xFFEAB308), 'y': 125.0 + 35.0},
      {'x': 60.0 + winDx, 'w': 9.0, 'h': 28.0, 'color': const Color(0xFF10B981), 'y': 125.0 + 35.0},
      // Bottom shelf books
      {'x': 25.0 + winDx, 'w': 11.0, 'h': 28.0, 'color': const Color(0xFFEAB308), 'y': 125.0 + 72.0},
      {'x': 38.0 + winDx, 'w': 10.0, 'h': 24.0, 'color': const Color(0xFFEC4899), 'y': 125.0 + 72.0},
      {'x': 50.0 + winDx, 'w': 8.0, 'h': 30.0, 'color': const Color(0xFF8B5CF6), 'y': 125.0 + 72.0},
      {'x': 60.0 + winDx, 'w': 12.0, 'h': 26.0, 'color': const Color(0xFF06B6D4), 'y': 125.0 + 72.0},
    ];
    for (final bk in books) {
      final double bx = bk['x'] as double;
      final double bw = bk['w'] as double;
      final double bh = bk['h'] as double;
      final Color bc = bk['color'] as Color;
      final double by = bk['y'] as double;
      canvas.drawRect(Rect.fromLTWH(bx, by - bh, bw, bh), bookPaint..color = bc);
      canvas.drawRect(Rect.fromLTWH(bx, by - bh, bw, bh), Paint()..color = Colors.black26..style = PaintingStyle.stroke);
    }

    // Modern neon plant on floor
    final double plantX = 145.0 + winDx;
    final double plantY = h - 10.0;
    // Draw pot
    final Path potPath = Path()
      ..moveTo(plantX - 10, plantY)
      ..lineTo(plantX + 10, plantY)
      ..lineTo(plantX + 14, plantY - 20)
      ..lineTo(plantX - 14, plantY - 20)
      ..close();
    canvas.drawPath(potPath, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(potPath, Paint()..color = const Color(0xFF64748B)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Leaf sway when fan is active
    final double sway = fanOn ? 0.08 * math.sin(fanAngle * 1.5) : 0.0;
    final Paint leafPaint = Paint()..style = PaintingStyle.fill;
    final Paint leafStroke = Paint()..color = const Color(0xFF047857)..style = PaintingStyle.stroke..strokeWidth = 0.8;

    // Leaf 1 (center)
    final Path leaf1 = Path()
      ..moveTo(plantX, plantY - 20)
      ..quadraticBezierTo(plantX - 7 + sway * 30, plantY - 50, plantX + sway * 40, plantY - 65)
      ..quadraticBezierTo(plantX + 7 + sway * 30, plantY - 50, plantX, plantY - 20);
    canvas.drawPath(leaf1, leafPaint..color = const Color(0xFF10B981));
    canvas.drawPath(leaf1, leafStroke);

    // Leaf 2 (left)
    final Path leaf2 = Path()
      ..moveTo(plantX - 5, plantY - 20)
      ..quadraticBezierTo(plantX - 18 + sway * 25, plantY - 42, plantX - 20 + sway * 35, plantY - 54)
      ..quadraticBezierTo(plantX - 8 + sway * 25, plantY - 38, plantX - 5, plantY - 20);
    canvas.drawPath(leaf2, leafPaint..color = const Color(0xFF059669));
    canvas.drawPath(leaf2, leafStroke);

    // Leaf 3 (right)
    final Path leaf3 = Path()
      ..moveTo(plantX + 5, plantY - 20)
      ..quadraticBezierTo(plantX + 18 + sway * 25, plantY - 42, plantX + 20 + sway * 35, plantY - 54)
      ..quadraticBezierTo(plantX + 8 + sway * 25, plantY - 38, plantX + 5, plantY - 20);
    canvas.drawPath(leaf3, leafPaint..color = const Color(0xFF34D399));
    canvas.drawPath(leaf3, leafStroke);

    // 4. Draw Floating Shelf on Right (moved to center-right)
    final double shelfX = centerX + 10.0;
    final double shelfY = h - 60.0;
    final Rect shelfRect = Rect.fromLTWH(shelfX, shelfY, 150.0, 8.0);
    // Glow under shelf
    canvas.drawRRect(
      RRect.fromRectAndRadius(shelfRect.translate(0, 4), const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFF06B6D4).withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(shelfRect, const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
    canvas.drawRRect(RRect.fromRectAndRadius(shelfRect, const Radius.circular(4)), Paint()
      ..color = const Color(0xFF06B6D4)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // 5. Draw Table Fan on Shelf
    final double fanX = shelfX + 75.0; // Center fan on shelf
    final double fanY = shelfY - 45.0; // 45px above shelf bottom
    _paintFan(canvas, Offset(fanX, fanY), fanOn ? fanAngle : 0.0, fanOn);

    // Wind Blowing Currents and Particles when Fan is active
    if (fanOn) {
      final Paint windPaint = Paint()
        ..color = const Color(0xFF22D3EE).withValues(alpha: 0.18)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 3; i++) {
        final double waveProgress = ((fanAngle / (2 * math.pi)) + (i / 3.0)) % 1.0;
        final Path windPath = Path();
        final double startX = fanX - 35.0 - (waveProgress * 110.0);
        final double startY = fanY - 20.0 + (i * 20.0);
        
        windPath.moveTo(startX, startY);
        // Soft wave drift
        windPath.quadraticBezierTo(
          startX - 20.0, startY + 8.0 * math.sin(fanAngle * 2.0 + i),
          startX - 40.0, startY
        );
        canvas.drawPath(windPath, windPaint);
      }

      // Floating wind particles
      final Paint particlePaint = Paint()..style = PaintingStyle.fill;
      for (int i = 0; i < 6; i++) {
        final double t = ((fanAngle / (2 * math.pi)) + (i / 6.0)) % 1.0;
        final double px = fanX - 35.0 - (t * 220.0);
        final double py = fanY - 25.0 + (i * 10.0) + 6.0 * math.sin(fanAngle * 3.0 + i);
        final double pOpacity = (1.0 - t).clamp(0.0, 1.0);
        
        canvas.drawCircle(
          Offset(px, py),
          2.0 + (1.0 - t) * 2.0,
          particlePaint..color = const Color(0xFF22D3EE).withValues(alpha: pOpacity * 0.4),
        );
      }
    }

    // 6. Draw Wall-Mounted Smart Box (Right wall center)
    final double boxX = w - 180.0;
    final double boxY = 25.0;
    final Rect smartBoxRect = Rect.fromLTWH(boxX, boxY, 160.0, 100.0);
    
    // Draw outer box frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(smartBoxRect, const Radius.circular(10)),
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.fill,
    );
    // Glowing neon border
    canvas.drawRRect(
      RRect.fromRectAndRadius(smartBoxRect, const Radius.circular(10)),
      Paint()
        ..color = const Color(0xFF818CF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Dynamic PCB traces around the box
    final Paint tracePaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final Path tracePath = Path()
      ..moveTo(boxX + 20, boxY + 100)
      ..lineTo(boxX + 20, boxY + 115)
      ..lineTo(boxX - 30, boxY + 115)
      ..lineTo(boxX - 30, shelfY - 10)
      ..lineTo(shelfX + 20, shelfY - 10)
      ..lineTo(shelfX + 20, shelfY);

    // Draw main copper trace with glow
    final Paint traceGlowPaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.08)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(tracePath, traceGlowPaint);
    canvas.drawPath(tracePath, tracePaint);

    // Parallel blue bus line (GND / Signal)
    final Path blueTracePath = Path()
      ..moveTo(boxX + 26, boxY + 100)
      ..lineTo(boxX + 26, boxY + 119)
      ..lineTo(boxX - 26, boxY + 119)
      ..lineTo(boxX - 26, shelfY - 6)
      ..lineTo(shelfX + 26, shelfY - 6)
      ..lineTo(shelfX + 26, shelfY);
    final Paint blueTracePaint = Paint()
      ..color = const Color(0xFF06B6D4).withValues(alpha: 0.2)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(blueTracePath, blueTracePaint);

    // Trace from DHT11 mini mockup to the processor
    final Path dhtTracePath = Path()
      ..moveTo(boxX + 120, boxY + 22)
      ..lineTo(boxX + 105, boxY + 22)
      ..lineTo(boxX + 105, boxY + 50)
      ..lineTo(boxX + 90, boxY + 50);
    canvas.drawPath(dhtTracePath, Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.35)..strokeWidth = 1.2..style = PaintingStyle.stroke);

    // Moving orange packet on main trace (Active only when fan is ON)
    if (fanOn) {
      final List<Offset> tracePoints = [
        Offset(boxX + 20, boxY + 100),
        Offset(boxX + 20, boxY + 115),
        Offset(boxX - 30, boxY + 115),
        Offset(boxX - 30, shelfY - 10),
        Offset(shelfX + 20, shelfY - 10),
        Offset(shelfX + 20, shelfY),
      ];
      final double progress = (fanAngle / (2 * math.pi)) % 1.0;
      final Offset packetPos = _getPositionOnPath(tracePoints, progress);
      canvas.drawCircle(packetPos, 3.5, Paint()..color = const Color(0xFFF59E0B));
      canvas.drawCircle(packetPos, 7.5, Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }

    // Moving blue packet on the blue trace
    final double blueProgress = (fanAngle * 0.4) % 1.0;
    final Offset bluePacketPos = _getPositionOnPath([
      Offset(boxX + 26, boxY + 100),
      Offset(boxX + 26, boxY + 119),
      Offset(boxX - 26, boxY + 119),
      Offset(boxX - 26, shelfY - 6),
      Offset(shelfX + 26, shelfY - 6),
      Offset(shelfX + 26, shelfY),
    ], blueProgress);
    canvas.drawCircle(bluePacketPos, 2.0, Paint()..color = const Color(0xFF06B6D4));

    // Moving cyan data pulse from DHT11 to Processor
    final double dhtProgress = (fanAngle * 0.6) % 1.0;
    final Offset dhtPacketPos = _getPositionOnPath([
      Offset(boxX + 120, boxY + 22),
      Offset(boxX + 105, boxY + 22),
      Offset(boxX + 105, boxY + 50),
      Offset(boxX + 90, boxY + 50),
    ], dhtProgress);
    canvas.drawCircle(dhtPacketPos, 2.0, Paint()..color = const Color(0xFF60A5FA));

    // Draw blinking status LED on the smart box
    final bool statusLedOn = (fanAngle % (2 * math.pi)) > math.pi;
    final Color statusLedColor = statusLedOn ? Colors.greenAccent : Colors.green.shade800;
    canvas.drawCircle(Offset(boxX + 15, boxY + 15), 4, Paint()..color = statusLedColor);
    if (statusLedOn) {
      canvas.drawCircle(Offset(boxX + 15, boxY + 15), 8, Paint()
        ..color = Colors.greenAccent.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }

    // DHT11 sensor miniature mockup inside smart box (top-right side)
    final Rect dhtMiniRect = Rect.fromLTWH(boxX + 120.0, boxY + 12.0, 28.0, 20.0);
    canvas.drawRRect(RRect.fromRectAndRadius(dhtMiniRect, const Radius.circular(3)), Paint()..color = const Color(0xFF3B82F6));
    // Mini grid on it
    final miniGridPaint = Paint()..color = const Color(0xFF1D4ED8)..strokeWidth = 1;
    canvas.drawLine(Offset(boxX + 127, boxY + 12), Offset(boxX + 127, boxY + 32), miniGridPaint);
    canvas.drawLine(Offset(boxX + 134, boxY + 12), Offset(boxX + 134, boxY + 32), miniGridPaint);
    canvas.drawLine(Offset(boxX + 141, boxY + 12), Offset(boxX + 141, boxY + 32), miniGridPaint);

    // 7. Draw OLED Screen inside Smart Box
    final Rect oledScreenRect = Rect.fromLTWH(boxX + 15.0, boxY + 40.0, 130.0, 50.0);
    canvas.drawRRect(RRect.fromRectAndRadius(oledScreenRect, const Radius.circular(4)), Paint()..color = Colors.black);
    // Screen glow tint
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledScreenRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.1),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledScreenRect, const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Draw glossy glass glare overlay
    final Path reflectionPath = Path()
      ..moveTo(boxX + 15, boxY + 40)
      ..lineTo(boxX + 85, boxY + 40)
      ..lineTo(boxX + 50, boxY + 90)
      ..lineTo(boxX + 15, boxY + 90)
      ..close();
    canvas.drawPath(reflectionPath, Paint()..color = Colors.white.withValues(alpha: 0.04));

    // Flashing colon state
    final bool blinkOn = (fanAngle % math.pi) > (math.pi / 2);
    final String colon = blinkOn ? ':' : ' ';

    // Print text on OLED screen
    _drawLabel(canvas, 'DHT11 TEMP$colon ${temperature.toStringAsFixed(1)} C', Offset(boxX + 22, boxY + 44), 7.2, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'FAN STATUS$colon ${fanOn ? "ACTIVE" : "STANDBY"}', Offset(boxX + 22, boxY + 58), 7.2, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'SYS$colon RUNNING', Offset(boxX + 22, boxY + 70), 6.8, Colors.greenAccent);
    _drawLabel(canvas, 'I2C ADDR: 0x3C', Offset(boxX + 22, boxY + 80), 6.2, Colors.white38);

    // Draw temperature bar gauge
    final double tempPercent = ((temperature - 15.0) / 30.0).clamp(0.0, 1.0);
    final double barW = 40.0;
    final double fillW = barW * tempPercent;
    final double barX = boxX + 22.0;
    final double barY = boxY + 52.0;
    canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 2.0), Paint()..color = Colors.white12);
    canvas.drawRect(Rect.fromLTWH(barX, barY, fillW, 2.0), Paint()..color = temperature > 30 ? Colors.redAccent : const Color(0xFF00E5FF));

    // Draw scrolling telemetry wave graph on OLED right side
    final Paint oledGridPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.1)
      ..strokeWidth = 0.5;
    for (double gx = boxX + 105; gx <= boxX + 140; gx += 7) {
      canvas.drawLine(Offset(gx, boxY + 68), Offset(gx, boxY + 88), oledGridPaint);
    }
    for (double gy = boxY + 68; gy <= boxY + 88; gy += 5) {
      canvas.drawLine(Offset(boxX + 105, gy), Offset(boxX + 140, gy), oledGridPaint);
    }

    final Path wavePath = Path();
    wavePath.moveTo(boxX + 105, boxY + 78);
    for (double wx = 0; wx <= 35; wx += 2) {
      final double phase = (wx / 5.0) - fanAngle * 1.5;
      final double amp = 3.0 + (temperature > 30 ? 4.0 : 1.5);
      final double wy = boxY + 78.0 + math.sin(phase) * amp;
      wavePath.lineTo(boxX + 105 + wx, wy);
    }
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Draw mini spinning propeller icon on OLED
    final double iconCx = boxX + 128.0;
    final double iconCy = boxY + 50.0;
    canvas.drawCircle(Offset(iconCx, iconCy), 4.5, Paint()..color = fanOn ? const Color(0xFF00E5FF).withValues(alpha: 0.25) : Colors.white12..style = PaintingStyle.stroke..strokeWidth = 0.6);
    final double miniAngle = fanOn ? fanAngle * 2.5 : 0.0;
    final Paint miniBladePaint = Paint()..color = fanOn ? const Color(0xFF00E5FF) : Colors.white30..strokeWidth = 1.0;
    for (int k = 0; k < 3; k++) {
      final double a = miniAngle + (k * 2 * math.pi / 3);
      canvas.drawLine(Offset(iconCx, iconCy), Offset(iconCx + math.cos(a) * 3.5, iconCy + math.sin(a) * 3.5), miniBladePaint);
    }

    // Subtle moving CRT scanline down the screen
    final double scanProgress = (fanAngle / (2 * math.pi)) % 1.0;
    final double scanY = boxY + 40.0 + scanProgress * 50.0;
    canvas.drawLine(
      Offset(boxX + 15, scanY),
      Offset(boxX + 145, scanY),
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.12)
        ..strokeWidth = 1.0,
    );
  }

  Offset _getPositionOnPath(List<Offset> points, double t) {
    if (points.isEmpty) return Offset.zero;
    if (points.length == 1) return points.first;
    
    double totalLen = 0.0;
    final List<double> lens = [];
    for (int i = 0; i < points.length - 1; i++) {
      final double d = (points[i+1] - points[i]).distance;
      totalLen += d;
      lens.add(d);
    }
    
    double targetDist = t * totalLen;
    double accum = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      if (accum + lens[i] >= targetDist) {
        final double segmentT = (targetDist - accum) / lens[i];
        return Offset.lerp(points[i], points[i+1], segmentT)!;
      }
      accum += lens[i];
    }
    return points.last;
  }

  void _paintFan(Canvas canvas, Offset center, double angle, bool active) {
    final double cx = center.dx;
    final double cy = center.dy;

    // Draw stand
    final Paint standPaint = Paint()..color = const Color(0xFF475569)..strokeWidth = 4;
    canvas.drawLine(Offset(cx, cy), Offset(cx, cy + 45), standPaint);
    canvas.drawPath(
      Path()
        ..moveTo(cx - 15, cy + 45)
        ..lineTo(cx + 15, cy + 45)
        ..lineTo(cx + 10, cy + 41)
        ..lineTo(cx - 10, cy + 41)
        ..close(),
      Paint()..color = const Color(0xFF334155),
    );

    // Fan outer cage
    const double radius = 30.0;
    canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = active ? const Color(0xFF22D3EE) : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Glow if active
    if (active) {
      canvas.drawCircle(
        Offset(cx, cy),
        radius,
        Paint()
          ..color = const Color(0xFF22D3EE).withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // Motion blur background disc for active rotation
      canvas.drawCircle(
        Offset(cx, cy),
        radius * 0.9,
        Paint()
          ..color = const Color(0xFF06B6D4).withValues(alpha: 0.15)
          ..style = PaintingStyle.fill,
      );
    }

    // Grill lines
    final Paint grillPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 0.8;
    for (int i = 0; i < 6; i++) {
      final double rot = i * math.pi / 3;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + math.cos(rot) * radius, cy + math.sin(rot) * radius),
        grillPaint,
      );
    }

    // Blades (4 curves)
    final Paint bladePaint = Paint()
      ..color = active ? const Color(0xFF06B6D4) : const Color(0xFF475569)
      ..style = PaintingStyle.fill;
    for (int i = 0; i < 4; i++) {
      final double baseAngle = angle + (i * math.pi / 2);
      final Path bladePath = Path();
      bladePath.moveTo(cx, cy);
      bladePath.quadraticBezierTo(
        cx + math.cos(baseAngle + 0.3) * radius * 0.8,
        cy + math.sin(baseAngle + 0.3) * radius * 0.8,
        cx + math.cos(baseAngle) * radius * 0.95,
        cy + math.sin(baseAngle) * radius * 0.95,
      );
      bladePath.quadraticBezierTo(
        cx + math.cos(baseAngle - 0.2) * radius * 0.6,
        cy + math.sin(baseAngle - 0.2) * radius * 0.6,
        cx, cy,
      );
      canvas.drawPath(bladePath, bladePaint);
    }

    // Cap
    canvas.drawCircle(Offset(cx, cy), 5, Paint()..color = const Color(0xFFF1F5F9));
  }

  static void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_DrawingRoomPainter old) =>
      old.temperature != temperature || old.fanOn != fanOn || old.fanAngle != fanAngle;
}

// ════════════════════════════════════════════════════════════════════════════
//  Level Select Screen
// ════════════════════════════════════════════════════════════════════════════
class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, _) {
        final int totalCoins = gs.totalCoins;
        final int completed  = gs.completedLevels.length;

        return Scaffold(
          backgroundColor: const Color(0xFF0A0A1A),
          body: SafeArea(child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 20, 24, 20),
              decoration: BoxDecoration(
                color: const Color(0xFF0F0F20).withValues(alpha: 0.85),
                border: const Border(bottom: BorderSide(color: Colors.cyanAccent, width: 1.5)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(children: [
                // ── Back button ──────────────────────────────────────
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white70, size: 20),
                  tooltip: 'Back to Main Menu',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 4),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ESP32',
                      style: TextStyle(color: Colors.cyanAccent, fontSize: 13,
                          fontWeight: FontWeight.bold, letterSpacing: 3)),
                  const Text('Puzzle Lab',
                      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('$completed / ${levels.length} levels completed',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 13)),
                ])),
              ]),
            ),

            // ── Level list (Learning Modules entries + puzzle levels) ─
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                itemCount: levels.length + modules.length,
                itemBuilder: (context, i) {
                  return TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 400),
                    tween: Tween(begin: 0.0, end: 1.0),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, child) {
                      return Opacity(
                        opacity: val,
                        child: Transform.translate(
                          offset: Offset(0, 30 * (1.0 - val)),
                          child: child,
                        ),
                      );
                    },
                    child: i < modules.length
                        ? _ModulesEntryCard(module: modules[i])
                        : Builder(builder: (context) {
                            final levelIndex = i - modules.length;
                            return _LevelCard(
                              index: levelIndex,
                              unlocked: gs.isUnlocked(levelIndex),
                              completed: gs.isCompleted(levelIndex),
                            );
                          }),
                  );
                },
              ),
            ),
          ])),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Learning Modules entry card (shown above the puzzle level list)
// ════════════════════════════════════════════════════════════════════════════
class _ModulesEntryCard extends StatefulWidget {
  final ModuleModel module;
  const _ModulesEntryCard({required this.module});

  @override
  State<_ModulesEntryCard> createState() => _ModulesEntryCardState();
}

class _ModulesEntryCardState extends State<_ModulesEntryCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final module = widget.module;
    return Consumer<GameState>(
      builder: (context, gs, _) {
        // Progress is counted differently for educational vs circuit modules.
        final int totalCount;
        final int completedCount;
        if (module.isMixed) {
          // Both educational + circuit — count everything
          final allCircuit = [for (final s in module.stages) for (final l in s.levels) l];
          totalCount    = module.levels.length + allCircuit.length;
          completedCount = gs.completedModuleLevelCount(module.id)
              + allCircuit.where((l) => gs.isCompleted(l.levelIndex)).length;
        } else if (module.isCircuit) {
          final allCircuit  = [for (final s in module.stages) for (final l in s.levels) l];
          final allStageEdu = [for (final s in module.stages) for (final l in s.educationalLevels) l];
          totalCount     = allCircuit.length + allStageEdu.length;
          completedCount = allCircuit.where((l) => gs.isCompleted(l.levelIndex)).length
              + allStageEdu.where((l) => gs.isModuleLevelCompleted(module.id, l.level)).length;
        } else {
          totalCount     = module.levels.length;
          completedCount = gs.completedModuleLevelCount(module.id);
        }        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: GestureDetector(
              onTapDown: (_) => setState(() => _isPressed = true),
              onTapUp: (_) => setState(() => _isPressed = false),
              onTapCancel: () => setState(() => _isPressed = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                transform: Matrix4.diagonal3Values(
                  _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
                  _isPressed ? 0.98 : (_isHovered ? 1.02 : 1.0),
                  1.0,
                ),
                transformAlignment: Alignment.center,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      AudioService.play('click.mp3');
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          settings: const RouteSettings(name: 'ModuleScreen'),
                          builder: (_) => ModuleScreen(module: module),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            module.color.withValues(alpha: _isPressed ? 0.28 : 0.14),
                            module.color.withValues(alpha: _isPressed ? 0.20 : 0.06),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: module.color.withValues(alpha: _isHovered ? 0.8 : 0.5),
                          width: _isHovered ? 2.0 : 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: module.color.withValues(alpha: 0.28),
                            blurRadius: _isHovered ? 28 : 18,
                            spreadRadius: _isHovered ? 3 : 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: module.color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: module.color.withValues(alpha: 0.55)),
                            ),
                            child: Icon(module.icon, color: module.color, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(module.isCircuit ? Icons.memory_rounded : Icons.school_rounded,
                                        color: module.color, size: 12),
                                    const SizedBox(width: 4),
                                    Text(module.isCircuit ? 'CIRCUIT MODULE' : 'LEARNING MODULE',
                                        style: TextStyle(
                                            color: module.color,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.5)),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(module.title,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 5),
                                Text(
                                  '$completedCount / $totalCount completed · tap to start',
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_forward_ios,
                              color: module.color, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Level Card
// ════════════════════════════════════════════════════════════════════════════
class _LevelCard extends StatefulWidget {
  final int  index;
  final bool unlocked;
  final bool completed;
  const _LevelCard({required this.index, required this.unlocked,
      required this.completed});

  @override
  State<_LevelCard> createState() => _LevelCardState();
}

class _LevelCardState extends State<_LevelCard> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    if (widget.index < 0 || widget.index >= levels.length) return const SizedBox();
    final level = levels[widget.index];

    final List<Color> gradients = [
      const Color(0xFF1A3A6A),
      const Color(0xFF2A1A5A),
      const Color(0xFF1A3A2A),
      const Color(0xFF3E281A),
      const Color(0xFF1A3A3A),
      const Color(0xFF1A3A3F), // teal-ish for DHT11/Fan
      const Color(0xFF1E293B), // slate for Level 7 Display
      const Color(0xFF2E1A47), // dark violet for Level 8 Distance
      const Color(0xFF1A1F45), // dark indigo for Level 9 Counter
      const Color(0xFF1E3A1A), // dark forest green for Level 10 Moisture
      const Color(0xFF2C3E50), // steel blue for Level 11 Rain
      const Color(0xFF4A0E4E), // deep purple/magenta for Level 12 Altitude
      const Color(0xFF3B2E2A), // Level 13: Fall detection (brown/grey)
      const Color(0xFF0F172A), // Level 14: Speedometer (slate)
      const Color(0xFF064E3B), // Level 15: Smart Door (teal)
      const Color(0xFF4C1D95), // Level 16: Speed Controlled Fan (indigo/purple)
    ];
    final List<Color> accents = [
      Colors.cyanAccent,
      Colors.amberAccent,
      Colors.greenAccent,
      Colors.orangeAccent,
      Colors.yellowAccent,
      Colors.tealAccent, // teal for level 6
      Colors.blueAccent, // blue for Level 7 OLED
      Colors.purpleAccent, // purple for Level 8 Distance
      Colors.indigoAccent, // indigo for Level 9 Counter
      Colors.greenAccent, // green for Level 10
      Colors.lightBlueAccent, // light blue for Level 11
      Colors.purpleAccent, // purple for Level 12
      Colors.orangeAccent,       // Level 13 accent
      Colors.lightGreenAccent,  // Level 14 accent
      Colors.cyanAccent,        // Level 15 accent
      Colors.pinkAccent,        // Level 16 accent
    ];
    final List<IconData> icons = [
      Icons.lightbulb_outline,
      Icons.traffic,
      Icons.radio_button_checked,
      Icons.touch_app,
      Icons.wb_sunny_outlined,
      Icons.thermostat, // thermometer icon for Level 6
      Icons.screenshot_monitor, // OLED icon for Level 7
      Icons.sensors, // ultrasonic sensor icon for Level 8
      Icons.radar, // sensor/radar icon for Level 9 Counter
      Icons.grass, // grass icon for Level 10
      Icons.umbrella, // umbrella icon for Level 11
      Icons.terrain, // mountain terrain icon for Level 12
      Icons.screen_rotation,     // Level 13 icon
      Icons.directions_bike,     // Level 14 icon
      Icons.door_sliding,        // Level 15 icon
      Icons.toys,               // Level 16 icon
    ];

    final Color accent = accents[widget.index % accents.length];
    final Color grad   = gradients[widget.index % gradients.length];

    // Locked overlay colour
    final Color lockedGrad = const Color(0xFF1A1A1A);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: MouseRegion(
        onEnter: widget.unlocked ? (_) => setState(() => _isHovered = true) : null,
        onExit: widget.unlocked ? (_) => setState(() => _isHovered = false) : null,
        child: GestureDetector(
          onTapDown: widget.unlocked ? (_) => setState(() => _isPressed = true) : null,
          onTapUp: widget.unlocked ? (_) => setState(() => _isPressed = false) : null,
          onTapCancel: widget.unlocked ? () => setState(() => _isPressed = false) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            transform: Matrix4.diagonal3Values(
              _isPressed ? 0.97 : (_isHovered ? 1.03 : 1.0),
              _isPressed ? 0.97 : (_isHovered ? 1.03 : 1.0),
              1.0,
            ),
            transformAlignment: Alignment.center,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.unlocked
                    ? () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => WorkspaceScreen(levelIndex: widget.index)))
                    : () => _showLockedSnackbar(context),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.unlocked
                          ? [grad, grad.withValues(alpha: _isHovered ? 0.8 : 0.6)]
                          : [lockedGrad, lockedGrad],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: widget.unlocked
                            ? accent.withValues(alpha: _isHovered ? 0.75 : 0.45)
                            : Colors.white10,
                        width: _isHovered ? 2.0 : 1.5),
                    boxShadow: widget.unlocked
                        ? [BoxShadow(
                            color: accent.withValues(alpha: _isPressed ? 0.15 : (_isHovered ? 0.38 : 0.25)),
                            blurRadius: _isPressed ? 10 : (_isHovered ? 28 : 20),
                            spreadRadius: _isPressed ? 1 : (_isHovered ? 3 : 2),
                            offset: const Offset(0, 4),
                          )]
                        : [],
                  ),
                child: Row(children: [
                  // Icon / lock
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      gradient: widget.unlocked
                          ? LinearGradient(
                              colors: [accent.withValues(alpha: 0.25), accent.withValues(alpha: 0.05)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: widget.unlocked ? null : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: widget.unlocked ? accent.withValues(alpha: 0.5) : Colors.white12),
                    ),
                    child: Icon(
                      widget.unlocked ? icons[widget.index % icons.length] : Icons.lock_outline,
                      color: widget.unlocked ? accent : Colors.white38,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Info
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('LEVEL ${level.level}',
                        style: TextStyle(
                          color: widget.unlocked ? accent : Colors.white38,
                          fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5,
                        )),
                    const SizedBox(height: 2),
                    Text(level.title,
                        style: TextStyle(
                          color: widget.unlocked ? Colors.white : Colors.white38,
                          fontSize: 18, fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 6),
                    if (widget.unlocked)
                      Wrap(spacing: 6, children: level.requiredComponents.map((c) =>
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                          ),
                          child: Text(c,
                              style: const TextStyle(color: Colors.white70, fontSize: 10)),
                        ),
                      ).toList())
                    else
                      Text('Complete Level ${level.level - 1} to unlock',
                          style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ])),

                  // Status checkmark, arrow, or lock
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.completed)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check, color: Colors.greenAccent, size: 12),
                              SizedBox(width: 3),
                              Text('Done',
                                  style: TextStyle(color: Colors.greenAccent,
                                      fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      else
                        Icon(
                          widget.unlocked ? Icons.arrow_forward_ios : Icons.lock_outline,
                          color: widget.unlocked ? Colors.white54 : Colors.white24,
                          size: 16,
                        ),
                    ],
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

  void _showLockedSnackbar(BuildContext context) {
    if (widget.index < 0 || widget.index >= levels.length) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF1E1E2E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
      content: Row(children: [
        const Icon(Icons.lock_outline, color: Colors.white54, size: 18),
        const SizedBox(width: 10),
        Text('Complete Level ${levels[widget.index].level - 1} first to unlock this level',
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ]),
    ));
  }
}

// ══════════════════════════════//  _GarageScene & _GaragePainter for Level 8 Simulation
// ════════════════════════════════════════════════════════════════════════════
class _GarageScene extends StatefulWidget {
  final double distance;
  final bool buzzerOn;
  final double tick;
  final ValueChanged<double> onDistanceChanged;

  const _GarageScene({
    required this.distance,
    required this.buzzerOn,
    required this.tick,
    required this.onDistanceChanged,
  });

  @override
  State<_GarageScene> createState() => _GarageSceneState();
}

class _GarageSceneState extends State<_GarageScene> {
  double? _dragStartX;
  double? _dragStartDistance;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;
      final double floorY = h * 0.75;
      final double wallWidth = 60.0;
      final double wallX = w - wallWidth;
      final double carW = 140.0;
      final double carH = 65.0;
      final double minSep = 15.0;
      final double maxSep = w - wallWidth - carW - 20;

      final double sep = minSep + ((widget.distance - 5.0) / 75.0) * (maxSep - minSep);
      final double carRight = wallX - sep;
      final double carLeft = carRight - carW;
      final double carTop = floorY - carH;

      return GestureDetector(
        onHorizontalDragStart: (details) {
          final localX = details.localPosition.dx;
          final localY = details.localPosition.dy;
          if (localX >= carLeft && localX <= carRight && localY >= carTop && localY <= floorY) {
            _dragStartX = localX;
            _dragStartDistance = widget.distance;
          } else {
            _dragStartX = null;
          }
        },
        onHorizontalDragUpdate: (details) {
          if (_dragStartX == null || _dragStartDistance == null) return;
          final double deltaX = details.localPosition.dx - _dragStartX!;
          if (maxSep > minSep) {
            final double distanceChange = (-deltaX / (maxSep - minSep)) * 75.0;
            final double newDistance = (_dragStartDistance! + distanceChange).clamp(5.0, 80.0);
            widget.onDistanceChanged(newDistance);
          }
        },
        onHorizontalDragEnd: (_) {
          _dragStartX = null;
          _dragStartDistance = null;
        },
        child: ClipRect(
          child: CustomPaint(
            painter: _GaragePainter(
              distance: widget.distance,
              buzzerOn: widget.buzzerOn,
              tick: widget.tick,
            ),
            size: Size(w, h),
          ),
        ),
      );
    });
  }
}

class _GaragePainter extends CustomPainter {
  final double distance;
  final bool buzzerOn;
  final double tick;

  const _GaragePainter({
    required this.distance,
    required this.buzzerOn,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Wall background with metallic panel details
    final Rect wallBgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(wallBgRect);
    canvas.drawRect(wallBgRect, bgPaint);

    // Red pulsing alert background when warning buzzer is active
    if (buzzerOn) {
      final double pulse = 0.04 + 0.08 * math.sin(tick * 2 * math.pi).abs();
      canvas.drawRect(
        wallBgRect,
        Paint()..color = Colors.redAccent.withValues(alpha: pulse),
      );
    }

    // Wall panels / steel grid lines
    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;
    for (double y = 0; y < h; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(w, y), linePaint);
    }
    for (double x = 0; x < w; x += 80) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), linePaint);
    }

    // 2. Concrete floor at bottom
    final double floorY = h * 0.75;
    final Rect floorRect = Rect.fromLTWH(0, floorY, w, h - floorY);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF273548), Color(0xFF131C28)],
        ).createShader(floorRect),
    );
    canvas.drawLine(
      Offset(0, floorY),
      Offset(w, floorY),
      Paint()..color = const Color(0xFF475569)..strokeWidth = 3,
    );

    // 3. Garage wall on the right side
    final double wallWidth = 60.0;
    final double wallX = w - wallWidth;
    final Rect wallRect = Rect.fromLTWH(wallX, 0, wallWidth, floorY);
    canvas.drawRect(
      wallRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
        ).createShader(wallRect),
    );
    
    // Wall shadow
    canvas.drawRect(
      Rect.fromLTWH(wallX - 10, 0, 10, floorY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft, end: Alignment.centerRight,
          colors: [Colors.black.withValues(alpha: 0.4), Colors.transparent],
        ).createShader(Rect.fromLTWH(wallX - 10, 0, 10, floorY)),
    );

    // Hazard warning stripes
    final Paint stripePaint = Paint()..style = PaintingStyle.fill;
    final double stripeStep = 24.0;
    for (double sy = 0; sy < floorY; sy += stripeStep) {
      final Path stripePath = Path()
        ..moveTo(wallX, sy)
        ..lineTo(wallX + 15, sy)
        ..lineTo(wallX + wallWidth, sy + 15)
        ..lineTo(wallX + wallWidth, sy + 30)
        ..lineTo(wallX, sy + 15)
        ..close();
      canvas.drawPath(stripePath, stripePaint..color = const Color(0xFFF59E0B));
    }

    canvas.drawLine(
      Offset(wallX, 0),
      Offset(wallX, floorY),
      Paint()..color = Colors.black..strokeWidth = 2,
    );

    // 4. Car positioning calculations
    final double carW = 140.0;
    final double carH = 65.0;
    final double minSep = 15.0;
    final double maxSep = w - wallWidth - carW - 20;
    final double sep = minSep + ((distance - 5.0) / 75.0) * (maxSep - minSep);
    
    final double carRight = wallX - sep;
    final double carLeft = carRight - carW;
    final double carTop = floorY - carH;

    // Skid tracks on concrete floor
    final Paint skidPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.20)
      ..strokeWidth = 3.5;
    canvas.drawLine(Offset(40, floorY + 4), Offset(wallX - 30, floorY + 4), skidPaint);
    canvas.drawLine(Offset(60, floorY + 8), Offset(wallX - 45, floorY + 8), skidPaint);

    // Distance ticks ruler
    final Paint rulerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 1.0;
    final double rulerY = floorY + 16.0;
    canvas.drawLine(Offset(40, rulerY), Offset(wallX - 5, rulerY), rulerPaint);
    for (double rx = 40; rx <= wallX - 5; rx += 40) {
      final double markH = (rx - 40) % 120 == 0 ? 8.0 : 4.0;
      canvas.drawLine(Offset(rx, rulerY - markH / 2), Offset(rx, rulerY + markH / 2), rulerPaint);
      if (markH == 8.0 && rx < wallX - 40 && maxSep > minSep) {
        final double currentSep = wallX - rx;
        final double cmVal = 5.0 + ((currentSep - minSep) / (maxSep - minSep)) * 75.0;
        if (cmVal >= 5.0 && cmVal <= 80.0) {
          _drawLabel(
            canvas,
            '${cmVal.toStringAsFixed(0)}cm',
            Offset(rx, rulerY + 6.0),
            8.0,
            Colors.white.withValues(alpha: 0.4),
            align: TextAlign.center,
          );
        }
      }
    }

    // Exhaust pipe at rear bottom
    final Paint exhaustPipePaint = Paint()
      ..color = Colors.grey.shade600
      ..strokeWidth = 3.0;
    canvas.drawLine(
      Offset(carRight - 15.0, floorY - 14.0),
      Offset(carRight - 2.0, floorY - 14.0),
      exhaustPipePaint,
    );
    canvas.drawCircle(Offset(carRight - 2.0, floorY - 14.0), 2.5, Paint()..color = Colors.black87);

    // Exhaust smoke particle drift (repositioned to rear exhaust pipe)
    final Paint smokePaint = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (int i = 0; i < 3; i++) {
      final double sp = ((tick + i / 3.0) % 1.0);
      final double sx = math.min(carRight - 2.0 + sp * 24.0, wallX - 5.0);
      final double sy = floorY - 14.0 - sp * 8.0;
      canvas.drawCircle(Offset(sx, sy), 3.0 + sp * 6.0, smokePaint);
    }

    // 5. Sensor beam (outgoing and incoming echoing waves) from car rear bumper to wall
    final double sensorY = carTop + carH * 0.65;
    final Color beamColor = buzzerOn
        ? (tick > 0.5 ? Colors.redAccent : Colors.redAccent.withValues(alpha: 0.3))
        : Colors.greenAccent.withValues(alpha: 0.4);

    final double wavesCount = 5;
    for (int i = 0; i < wavesCount; i++) {
      final double waveProgress = (i + tick) / wavesCount;
      final double waveX = carRight + waveProgress * sep * 1.5;
      
      if (waveX <= wallX) {
        // Outgoing wave
        final double outRatio = (waveX - carRight) / sep;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(waveX, sensorY),
            width: 12 + waveProgress * 18,
            height: 20 + waveProgress * 28,
          ),
          -math.pi / 4,
          math.pi / 2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = beamColor.withValues(alpha: (1.0 - outRatio).clamp(0.0, 1.0))
            ..strokeWidth = 2.0 - waveProgress * 1.2,
        );
      } else {
        // Echo reflected back from the wall
        final double reflectedX = wallX - (waveX - wallX);
        if (reflectedX >= carRight) {
          final double returnRatio = (wallX - reflectedX) / sep;
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(reflectedX, sensorY),
              width: 30 - returnRatio * 15,
              height: 48 - returnRatio * 24,
            ),
            math.pi * 3 / 4,
            math.pi / 2,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = Colors.cyanAccent.withValues(alpha: (0.4 * (1.0 - returnRatio)).clamp(0.0, 1.0))
              ..strokeWidth = 1.2,
          );
        }
      }
    }

    // 6. Draw the Car
    // Shadow under car
    canvas.drawOval(
      Rect.fromLTWH(carLeft + 10, floorY - 6, carW - 20, 10),
      Paint()..color = Colors.black.withValues(alpha: 0.65)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Car Body path
    final Path carBody = Path();
    carBody.moveTo(carLeft, floorY - 14);
    carBody.quadraticBezierTo(carLeft + 8, carTop + carH * 0.45, carLeft + 30, carTop + carH * 0.45);
    carBody.lineTo(carLeft + 52, carTop + 4);
    carBody.lineTo(carLeft + 98, carTop + 4);
    carBody.quadraticBezierTo(carLeft + 115, carTop + carH * 0.3, carLeft + 125, carTop + carH * 0.35);
    carBody.lineTo(carLeft + carW - 4, carTop + carH * 0.35);
    carBody.quadraticBezierTo(carLeft + carW, carTop + carH * 0.4, carLeft + carW, floorY - 14);
    carBody.lineTo(carLeft, floorY - 14);
    carBody.close();

    final Color carColorMain = buzzerOn ? const Color(0xFFD946EF) : const Color(0xFF06B6D4);

    final Paint carBodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [carColorMain.withValues(alpha: 0.85), carColorMain.withValues(alpha: 0.6)],
      ).createShader(Rect.fromLTWH(carLeft, carTop, carW, carH));
    canvas.drawPath(carBody, carBodyPaint);

    canvas.drawPath(
      carBody,
      Paint()
        ..color = carColorMain.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Wheels
    final double wheelRadius = 14.0;
    final Paint wheelPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.grey.shade800, Colors.black],
      ).createShader(Rect.fromCircle(center: Offset(carLeft + 30, floorY - 6), radius: wheelRadius));
    
    // Draw wheels
    canvas.drawCircle(Offset(carLeft + 30, floorY - 6), wheelRadius, wheelPaint);
    canvas.drawCircle(Offset(carLeft + 30, floorY - 6), wheelRadius - 5, Paint()..color = Colors.grey.shade400);
    // Draw wheel spokes
    final Paint spokePaint = Paint()..color = Colors.black87..strokeWidth = 1.5;
    for (int i = 0; i < 4; i++) {
      final double angle = i * math.pi / 4 + (tick * 0.2);
      canvas.drawLine(
        Offset(carLeft + 30 - math.cos(angle) * (wheelRadius - 5), floorY - 6 - math.sin(angle) * (wheelRadius - 5)),
        Offset(carLeft + 30 + math.cos(angle) * (wheelRadius - 5), floorY - 6 + math.sin(angle) * (wheelRadius - 5)),
        spokePaint,
      );
    }

    canvas.drawCircle(Offset(carLeft + 105, floorY - 6), wheelRadius, wheelPaint);
    canvas.drawCircle(Offset(carLeft + 105, floorY - 6), wheelRadius - 5, Paint()..color = Colors.grey.shade400);
    for (int i = 0; i < 4; i++) {
      final double angle = i * math.pi / 4 + (tick * 0.2);
      canvas.drawLine(
        Offset(carLeft + 105 - math.cos(angle) * (wheelRadius - 5), floorY - 6 - math.sin(angle) * (wheelRadius - 5)),
        Offset(carLeft + 105 + math.cos(angle) * (wheelRadius - 5), floorY - 6 + math.sin(angle) * (wheelRadius - 5)),
        spokePaint,
      );
    }

    // Windows
    final Path windows = Path()
      ..moveTo(carLeft + 36, carTop + carH * 0.45 + 2)
      ..lineTo(carLeft + 54, carTop + 8)
      ..lineTo(carLeft + 72, carTop + 8)
      ..lineTo(carLeft + 72, carTop + carH * 0.45 + 2)
      ..close();
    final Path rearWindow = Path()
      ..moveTo(carLeft + 76, carTop + 8)
      ..lineTo(carLeft + 96, carTop + 8)
      ..lineTo(carLeft + 105, carTop + carH * 0.35 + 2)
      ..lineTo(carLeft + 76, carTop + carH * 0.45 + 2)
      ..close();
    final Paint winPaint = Paint()..color = const Color(0xFFE0F7FA).withValues(alpha: 0.5);
    canvas.drawPath(windows, winPaint);
    canvas.drawPath(rearWindow, winPaint);

    // Taillight
    final Color taillightColor = buzzerOn
        ? (tick > 0.5 ? Colors.redAccent : Colors.red.shade900)
        : Colors.red.shade800;
    final Paint tailPaint = Paint()
      ..color = taillightColor
      ..style = PaintingStyle.fill;
    
    final Rect tailRect = Rect.fromLTWH(carRight - 8, carTop + carH * 0.35 + 4, 8, 12);
    canvas.drawRRect(RRect.fromRectAndRadius(tailRect, const Radius.circular(2)), tailPaint);
    
    if (buzzerOn && tick > 0.5) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(tailRect.inflate(4), const Radius.circular(4)),
        Paint()
          ..color = Colors.redAccent.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // Reverse light (white glow)
    final Offset revLightPos = Offset(carRight - 2, carTop + carH * 0.35 + 16);
    canvas.drawRect(
      Rect.fromLTWH(revLightPos.dx - 2, revLightPos.dy - 2, 4, 4),
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      revLightPos,
      6.0,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

    // Taillight beam casting right towards the wall when braking/reversing close
    if (buzzerOn) {
      final Offset taillightPos = Offset(carRight, carTop + carH * 0.35 + 10);
      final Path redLightCone = Path()
        ..moveTo(taillightPos.dx, taillightPos.dy - 4)
        ..lineTo(wallX, taillightPos.dy - 22)
        ..lineTo(wallX, taillightPos.dy + 22)
        ..lineTo(taillightPos.dx, taillightPos.dy + 4)
        ..close();
      canvas.drawPath(
        redLightCone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.redAccent.withValues(alpha: 0.35 * (1.0 - tick)),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTRB(taillightPos.dx, taillightPos.dy - 22, wallX, taillightPos.dy + 22)),
      );
    }

    // Headlight (front left side)
    final Offset headlightPos = Offset(carLeft + 4, carTop + carH * 0.55);
    canvas.drawCircle(headlightPos, 5, Paint()..color = const Color(0xFFFFFDE7));
    // Soft yellow glow casting left
    final Path lightCone = Path()
      ..moveTo(headlightPos.dx, headlightPos.dy - 3)
      ..lineTo(headlightPos.dx - 40, headlightPos.dy - 20)
      ..lineTo(headlightPos.dx - 40, headlightPos.dy + 20)
      ..lineTo(headlightPos.dx, headlightPos.dy + 3)
      ..close();
    canvas.drawPath(
      lightCone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Colors.yellow.withValues(alpha: 0.35), Colors.transparent],
        ).createShader(Rect.fromLTRB(headlightPos.dx - 40, headlightPos.dy - 20, headlightPos.dx, headlightPos.dy + 20)),
    );

    // ── MINI HC-SR04 SENSOR MOUNTED ON REAR BUMPER ──
    final double sensorSizeY = 14.0;
    final Rect sensorPcb = Rect.fromLTWH(carRight - 2.0, sensorY - sensorSizeY / 2, 2.5, sensorSizeY);
    canvas.drawRect(sensorPcb, Paint()..color = const Color(0xFF0F3D7A));
    final Paint metalBarrelPaint = Paint()..color = const Color(0xFFB8B8B8);
    final Paint innerHolePaint = Paint()..color = Colors.black87;
    
    // Top transducer
    canvas.drawRect(Rect.fromLTWH(carRight, sensorY - 5.5, 4.5, 3.5), metalBarrelPaint);
    canvas.drawCircle(Offset(carRight + 4.5, sensorY - 3.75), 1.5, innerHolePaint);
    // Bottom transducer
    canvas.drawRect(Rect.fromLTWH(carRight, sensorY + 2.0, 4.5, 3.5), metalBarrelPaint);
    canvas.drawCircle(Offset(carRight + 4.5, sensorY + 3.75), 1.5, innerHolePaint);

    // ── DETAILED BUZZER ON CEILING ──
    final double buzzerSize = 34.0;
    final Offset buzzerCenter = Offset(wallX - 45.0, 35.0);
    
    // Draw ceiling bracket/mounting tabs
    canvas.drawRect(Rect.fromCenter(center: Offset(buzzerCenter.dx, buzzerCenter.dy - 10), width: buzzerSize + 8, height: 4), Paint()..color = const Color(0xFF475569));
    
    final Paint buzzerBodyPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.grey.shade700, Colors.black],
      ).createShader(Rect.fromCircle(center: buzzerCenter, radius: buzzerSize / 2));
    canvas.drawCircle(buzzerCenter, buzzerSize / 2, buzzerBodyPaint);
    canvas.drawCircle(buzzerCenter, buzzerSize / 2, Paint()..color = Colors.grey.shade900..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawCircle(buzzerCenter, buzzerSize / 8, Paint()..color = Colors.black);

    // Blinking status LED on the buzzer body
    final bool buzzerLedOn = buzzerOn && (tick > 0.5);
    canvas.drawCircle(Offset(buzzerCenter.dx - 10, buzzerCenter.dy - 6), 2.0, Paint()..color = buzzerLedOn ? Colors.redAccent : const Color(0xFF500F0F));

    if (buzzerOn) {
      final Paint wavePaint = Paint()
        ..color = Colors.redAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      final double waveRadius = (buzzerSize / 2) + 6.0 + (tick * 14.0);
      canvas.drawArc(
        Rect.fromCircle(center: buzzerCenter, radius: waveRadius),
        math.pi * 0.7,
        math.pi * 0.6,
        false,
        wavePaint..color = Colors.redAccent.withValues(alpha: 1.0 - tick),
      );
      canvas.drawArc(
        Rect.fromCircle(center: buzzerCenter, radius: waveRadius + 8),
        math.pi * 0.7,
        math.pi * 0.6,
        false,
        wavePaint..color = Colors.redAccent.withValues(alpha: (1.0 - tick) * 0.5),
      );

      _drawLabel(canvas, 'BEEP! BEEP!', Offset(buzzerCenter.dx, buzzerCenter.dy + buzzerSize / 2 + 10), 10, Colors.redAccent, align: TextAlign.center);
    } else {
      _drawLabel(canvas, 'MUTED', Offset(buzzerCenter.dx, buzzerCenter.dy + buzzerSize / 2 + 10), 8, Colors.white38, align: TextAlign.center);
    }

    // ── SLEEK HUD DIGITAL DISTANCE BANNER ──
    final double hudW = w * 0.54;
    final double hudH = 46.0;
    final Rect hudRect = Rect.fromLTWH((w - hudW) / 2, 20.0, hudW, hudH);
    
    // Glassmorphic panel background
    canvas.drawRRect(
      RRect.fromRectAndRadius(hudRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.75),
    );
    // Glowing border (Green when safe, pulsing Red when warning)
    final Color borderGlowColor = buzzerOn ? Colors.redAccent : const Color(0xFF10B981);
    canvas.drawRRect(
      RRect.fromRectAndRadius(hudRect, const Radius.circular(8)),
      Paint()
        ..color = borderGlowColor.withValues(alpha: buzzerOn && (tick > 0.5) ? 0.9 : 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = buzzerOn && (tick > 0.5) ? 2.0 : 1.0,
    );

    // Left Side: glowing distance readout
    final String distStr = '${distance.toStringAsFixed(1)} cm';
    final Color readoutColor = buzzerOn ? const Color(0xFFF43F5E) : const Color(0xFF10B981);
    _drawLabel(canvas, 'DISTANCE:', Offset(hudRect.left + 15, hudRect.top + 16), 9.0, Colors.white60);
    _drawLabel(canvas, distStr, Offset(hudRect.left + 85, hudRect.top + 13), 16.0, readoutColor);

    // Right Side: Horizontal distance visualizer bar
    final double barLeft = hudRect.left + 185;
    final double barWidth = hudW - 200;
    final double barTop = hudRect.top + 18;
    final double barHeight = 10.0;
    final Rect progressBox = Rect.fromLTWH(barLeft, barTop, barWidth, barHeight);
    
    // Grey track background
    canvas.drawRRect(RRect.fromRectAndRadius(progressBox, const Radius.circular(3)), Paint()..color = const Color(0xFF334155));

    // Progress fill: green/yellow/red gradient
    final double fillRatio = ((distance - 5.0) / 75.0).clamp(0.0, 1.0);
    if (fillRatio > 0.0) {
      final double fillW = barWidth * fillRatio;
      final Rect fillRect = Rect.fromLTWH(barLeft, barTop, fillW, barHeight);
      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981)],
          stops: const [0.2, 0.5, 0.8],
        ).createShader(fillRect);
      canvas.drawRRect(RRect.fromRectAndRadius(fillRect, const Radius.circular(3)), fillPaint);
    }
    
    // Glowing thumb slider handle showing current position
    final double sliderX = barLeft + barWidth * fillRatio;
    canvas.drawCircle(Offset(sliderX, barTop + barHeight / 2), 7.0, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(sliderX, barTop + barHeight / 2),
      11.0,
      Paint()
        ..color = borderGlowColor.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color,
      {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(_GaragePainter old) =>
      old.distance != distance || old.buzzerOn != buzzerOn || old.tick != tick;
}

// ════════════════════════════════════════════════════════════════════════════
//  _ConveyorScene & _ConveyorPainter for Level 9 Simulation
// ════════════════════════════════════════════════════════════════════════════
class _ConveyorScene extends StatelessWidget {
  final int objectCount;
  final List<double> parcels;
  final double tick;

  const _ConveyorScene({
    required this.objectCount,
    required this.parcels,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _ConveyorPainter(
            objectCount: objectCount,
            parcels: parcels,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _ConveyorPainter extends CustomPainter {
  final int objectCount;
  final List<double> parcels;
  final double tick;

  const _ConveyorPainter({
    required this.objectCount,
    required this.parcels,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Draw warehouse wall background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Warm ceiling lights (yellow cones)
    final Paint lightConePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.amber.withValues(alpha: 0.15), Colors.transparent],
      ).createShader(Rect.fromLTWH(w * 0.2, 0, w * 0.4, h * 0.6));
    
    final Path cone1 = Path()
      ..moveTo(w * 0.35, 0)
      ..lineTo(w * 0.45, 0)
      ..lineTo(w * 0.65, h * 0.6)
      ..lineTo(w * 0.15, h * 0.6)
      ..close();
    canvas.drawPath(cone1, lightConePaint);

    // Wall structure lines for industrial depth
    final Paint structurePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 3;
    for (double x = 80; x < w; x += 160) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), structurePaint);
      canvas.drawRect(Rect.fromLTWH(x - 10, 0, 20, h), Paint()..color = Colors.black.withValues(alpha: 0.05));
    }

    // Concrete floor at the bottom
    final double floorY = h * 0.85;
    final Rect floorRect = Rect.fromLTWH(0, floorY, w, h - floorY);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
        ).createShader(floorRect),
    );
    canvas.drawLine(Offset(0, floorY), Offset(w, floorY), Paint()..color = const Color(0xFF475569)..strokeWidth = 3);

    // 2. Conveyor Belt Setup
    final double beltY = h * 0.65;
    final double beltW = w * 0.70;
    final double beltH = 14.0;
    final Rect beltRect = Rect.fromLTWH(0, beltY, beltW, beltH);
    
    // Conveyor belt body (dark carbon texture)
    canvas.drawRRect(
      RRect.fromRectAndCorners(beltRect, topRight: const Radius.circular(7), bottomRight: const Radius.circular(7)),
      Paint()..color = const Color(0xFF1E293B),
    );
    
    // Moving belt grooves
    final Paint groovePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..strokeWidth = 2.0;
    final double grooveSpacing = 16.0;
    final double offset = (tick * grooveSpacing) % grooveSpacing;
    for (double gx = offset; gx < beltW; gx += grooveSpacing) {
      canvas.drawLine(Offset(gx, beltY), Offset(gx, beltY + beltH), groovePaint);
    }
    // Belt metal borders
    canvas.drawLine(Offset(0, beltY), Offset(beltW, beltY), Paint()..color = const Color(0xFF64748B)..strokeWidth = 1.5);
    canvas.drawLine(Offset(0, beltY + beltH), Offset(beltW, beltY + beltH), Paint()..color = const Color(0xFF64748B)..strokeWidth = 1.5);

    // Spin rollers under the belt
    final double rollerRadius = 8.0;
    final Paint rollerPaint = Paint()..color = const Color(0xFF475569);
    final Paint rollerCenter = Paint()..color = Colors.black.withValues(alpha: 0.8);
    for (double rx = w * 0.1; rx < beltW; rx += w * 0.15) {
      final Offset rCenter = Offset(rx, beltY + beltH + rollerRadius);
      canvas.drawCircle(rCenter, rollerRadius, rollerPaint);
      canvas.drawCircle(rCenter, rollerRadius, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 1.0);
      
      // Roller spokes (rotating)
      final double rotAngle = tick * 2 * math.pi;
      final Paint spokePaint = Paint()..color = const Color(0xFF1E293B)..strokeWidth = 1.2;
      for (int k = 0; k < 3; k++) {
        final double a = rotAngle + (k * 2 * math.pi / 3);
        canvas.drawLine(rCenter, Offset(rCenter.dx + math.cos(a) * rollerRadius, rCenter.dy + math.sin(a) * rollerRadius), spokePaint);
      }
      canvas.drawCircle(rCenter, 2.5, rollerCenter);
    }

    // 3. Truck on the right side
    final double truckX = w * 0.74;
    final double truckY = floorY - 5;
    // Truck tyres
    canvas.drawCircle(Offset(truckX + 35, truckY), 16, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(truckX + 35, truckY), 7, Paint()..color = Colors.grey.shade500);
    canvas.drawCircle(Offset(truckX + 115, truckY), 16, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(truckX + 115, truckY), 7, Paint()..color = Colors.grey.shade500);
    
    // Truck cabin
    final Path cabinPath = Path()
      ..moveTo(truckX + 100, truckY - 12)
      ..lineTo(truckX + 140, truckY - 12)
      ..lineTo(truckX + 140, truckY - 32)
      ..quadraticBezierTo(truckX + 135, truckY - 58, truckX + 122, truckY - 58)
      ..lineTo(truckX + 100, truckY - 58)
      ..close();
    canvas.drawPath(cabinPath, Paint()..color = const Color(0xFF1E3A8A)); // Deep blue cab
    canvas.drawPath(cabinPath, Paint()..color = const Color(0xFF3B82F6)..style = PaintingStyle.stroke..strokeWidth = 2);
    // Cabin window
    final Path winPath = Path()
      ..moveTo(truckX + 112, truckY - 32)
      ..lineTo(truckX + 132, truckY - 32)
      ..lineTo(truckX + 125, truckY - 52)
      ..lineTo(truckX + 112, truckY - 52)
      ..close();
    canvas.drawPath(winPath, Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.6));
    
    // Truck cargo container
    final double cargoW = 100.0;
    final double cargoH = 75.0;
    final Rect cargoRect = Rect.fromLTWH(truckX - 5, truckY - cargoH - 12, cargoW, cargoH);
    canvas.drawRRect(RRect.fromRectAndRadius(cargoRect, const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
    canvas.drawRRect(RRect.fromRectAndRadius(cargoRect, const Radius.circular(4)), Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 2);

    // Stacking boxes inside the truck
    final int boxesInTruckCount = objectCount % 7;
    final double boxW = 26.0;
    final double boxH = 20.0;
    final List<Offset> boxOffsets = [
      Offset(truckX + 10, truckY - 12 - boxH),
      Offset(truckX + 10 + boxW + 4, truckY - 12 - boxH),
      Offset(truckX + 10 + 2 * (boxW + 4), truckY - 12 - boxH),
      Offset(truckX + 18, truckY - 12 - 2 * boxH - 2),
      Offset(truckX + 18 + boxW + 4, truckY - 12 - 2 * boxH - 2),
      Offset(truckX + 32, truckY - 12 - 3 * boxH - 4),
    ];
    for (int k = 0; k < boxesInTruckCount; k++) {
      if (k < boxOffsets.length) {
        final Offset bPos = boxOffsets[k];
        _drawParcelBox(canvas, bPos, boxW, boxH, 0.0);
      }
    }

    // 4. Draw IR Sensor module hanging from ceiling
    final double irX = w * 0.65;
    final double irY = beltY - 60.0;
    canvas.drawLine(Offset(irX, 0), Offset(irX, irY), Paint()..color = const Color(0xFF64748B)..strokeWidth = 2.0);
    
    final Rect irRect = Rect.fromCenter(center: Offset(irX, irY + 12), width: 18, height: 24);
    canvas.drawRect(irRect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRect(irRect, Paint()..color = const Color(0xFF6366F1)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.drawRect(Rect.fromLTWH(irX - 7, irY + 24, 4, 6), Paint()..color = Colors.lightBlueAccent);
    canvas.drawRect(Rect.fromLTWH(irX + 3, irY + 24, 4, 6), Paint()..color = const Color(0xFF111111));

    bool beamBroken = false;
    double brokenY = beltY;

    // 5. Draw Parcels and trace collision with IR Beam
    final double pSize = 28.0;
    for (final double pxProgress in parcels) {
      double px = 0.0;
      double py = 0.0;
      double rotation = 0.0;

      if (pxProgress < 0.75) {
        final double xRatio = pxProgress / 0.75;
        px = beltW * xRatio;
        py = beltY - pSize;
      } else {
        final double t = (pxProgress - 0.75) / 0.25;
        final double startX = beltW;
        final double startY = beltY - pSize;
        final double endX = truckX + 30.0;
        final double endY = truckY - 12.0 - pSize;

        px = startX + t * (endX - startX);
        py = startY + t * t * (endY - startY);
        rotation = t * math.pi / 3;
      }

      if (pxProgress < 0.75 && px <= irX && (px + pSize) >= irX) {
        beamBroken = true;
        brokenY = py;
      }

      _drawParcelBox(canvas, Offset(px, py), pSize, pSize, rotation);
    }

    // Draw IR Beam
    final Paint laserPaint = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 1.5;
    if (beamBroken) {
      canvas.drawLine(Offset(irX, irY + 30.0), Offset(irX, brokenY), laserPaint);
      canvas.drawCircle(Offset(irX, brokenY), 4, Paint()..color = Colors.redAccent);
      canvas.drawCircle(Offset(irX, brokenY), 8, Paint()..color = Colors.redAccent.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    } else {
      canvas.drawLine(Offset(irX, irY + 30.0), Offset(irX, beltY), laserPaint);
    }
    
    // Status indicator LED on IR sensor board
    canvas.drawCircle(Offset(irX, irY + 6), 2.5, Paint()..color = beamBroken ? Colors.greenAccent : Colors.redAccent);
    if (beamBroken) {
      canvas.drawCircle(Offset(irX, irY + 6), 5, Paint()..color = Colors.greenAccent.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }

    // 6. Draw wall mounted OLED display
    final double oledX = 25.0;
    final double oledY = 25.0;
    final double oledW = 120.0;
    final double oledH = 65.0;
    final Rect oledRect = Rect.fromLTWH(oledX, oledY, oledW, oledH);
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(6)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(6)), Paint()..color = const Color(0xFF00E5FF)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    
    final Rect screenGlass = Rect.fromLTWH(oledX + 6, oledY + 6, oledW - 12, oledH - 12);
    canvas.drawRRect(RRect.fromRectAndRadius(screenGlass, const Radius.circular(3)), Paint()..color = Colors.black);
    canvas.drawRRect(RRect.fromRectAndRadius(screenGlass, const Radius.circular(3)), Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.08));

    final String countStr = objectCount.toString().padLeft(3, '0');
    _drawLabel(canvas, 'PARCEL COUNTER', Offset(oledX + 12, oledY + 12), 7.0, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'COUNT: $countStr', Offset(oledX + 12, oledY + 26), 9.0, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'IR: ${beamBroken ? "DETECTED" : "READY"}', Offset(oledX + 12, oledY + 42), 6.5, beamBroken ? Colors.greenAccent : const Color(0xFF00E5FF).withValues(alpha: 0.7));
  }

  void _drawParcelBox(Canvas canvas, Offset pos, double w, double h, double rot) {
    canvas.save();
    canvas.translate(pos.dx + w / 2, pos.dy + h / 2);
    canvas.rotate(rot);

    final Rect rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final Paint boxPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
      ).createShader(rect);
    canvas.drawRect(rect, boxPaint);
    canvas.drawRect(rect, Paint()..color = const Color(0xFF854D0E)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    canvas.drawRect(Rect.fromLTWH(-w / 2, -2.5, w, 5), Paint()..color = const Color(0xFF854D0E).withValues(alpha: 0.6));

    final Rect label = Rect.fromLTWH(-w / 2 + 3, -h / 2 + 3, w * 0.45, h * 0.35);
    canvas.drawRect(label, Paint()..color = Colors.white);
    
    final Paint linePaint = Paint()..color = Colors.black..strokeWidth = 1.0;
    canvas.drawLine(Offset(-w / 2 + 5, -h / 2 + 5), Offset(-w / 2 + 10, -h / 2 + 5), linePaint);
    canvas.drawLine(Offset(-w / 2 + 5, -h / 2 + 8), Offset(-w / 2 + 8, -h / 2 + 8), linePaint);

    canvas.restore();
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color,
      {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(_ConveyorPainter old) =>
      old.objectCount != objectCount || old.parcels != parcels || old.tick != tick;
}

class _BonsaiScene extends StatelessWidget {
  final double moisture;
  final bool pumpActive;
  final double tick;
  final double sunTemp;

  const _BonsaiScene({
    required this.moisture,
    required this.pumpActive,
    required this.tick,
    required this.sunTemp,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _BonsaiPainter(
            moisture: moisture,
            pumpActive: pumpActive,
            tick: tick,
            sunTemp: sunTemp,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _BonsaiPainter extends CustomPainter {
  final double moisture;
  final bool pumpActive;
  final double tick;
  final double sunTemp;

  const _BonsaiPainter({
    required this.moisture,
    required this.pumpActive,
    required this.tick,
    required this.sunTemp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Draw wall background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // ── GLOWING SUN (Dynamic based on sunTemp) ──
    final double tempRatio = ((sunTemp - 15.0) / 30.0).clamp(0.0, 1.0);
    final double sunRadius = 12.0 + tempRatio * 10.0;
    final double glowRadius = sunRadius + 15.0 + tempRatio * 55.0;
    final Offset sunCenter = Offset(w * 0.15, h * 0.22);

    final Color sunColorInner = Color.lerp(Colors.yellow.shade100, Colors.amberAccent, tempRatio) ?? Colors.yellow;
    final Color sunColorOuter = Color.lerp(Colors.amber.shade700, Colors.redAccent, tempRatio) ?? Colors.orange;

    // Ambient warm glow on background based on sun intensity
    if (tempRatio > 0.0) {
      canvas.drawRect(
        bgRect,
        Paint()..color = const Color(0xFFFBBF24).withValues(alpha: tempRatio * 0.08),
      );
    }

    // Dynamic glowing sun aura
    canvas.drawCircle(
      sunCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            sunColorOuter.withValues(alpha: 0.50 * (0.8 + 0.2 * math.sin(tick * 2 * math.pi))),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: glowRadius)),
    );

    // Main Sun body
    canvas.drawCircle(
      sunCenter,
      sunRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [sunColorInner, sunColorOuter],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius)),
    );

    // Sun rays
    final Paint rayPaint = Paint()
      ..color = sunColorOuter.withValues(alpha: 0.35 + tempRatio * 0.40)
      ..strokeWidth = 1.5 + tempRatio * 2.5
      ..strokeCap = StrokeCap.round;
    const int rayCount = 8;
    for (int r = 0; r < rayCount; r++) {
      final double angle = r * (2 * math.pi / rayCount) + (tick * 0.1 * math.pi);
      final double innerD = sunRadius + 4.0;
      final double outerD = innerD + 8.0 + tempRatio * 22.0;
      canvas.drawLine(
        Offset(sunCenter.dx + math.cos(angle) * innerD, sunCenter.dy + math.sin(angle) * innerD),
        Offset(sunCenter.dx + math.cos(angle) * outerD, sunCenter.dy + math.sin(angle) * outerD),
        rayPaint,
      );
    }

    // Sunlight beams casting down from sun to the plant pot
    final Path lightBeams = Path()
      ..moveTo(sunCenter.dx, sunCenter.dy)
      ..lineTo(w * 0.30, h * 0.72)
      ..lineTo(w * 0.70, h * 0.72)
      ..close();
    canvas.drawPath(
      lightBeams,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            sunColorOuter.withValues(alpha: 0.10 + tempRatio * 0.10),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTRB(sunCenter.dx, sunCenter.dy, w * 0.5, h * 0.72)),
    );

    // Wall lines
    final Paint structurePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 2.5;
    for (double x = 60; x < w; x += 120) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), structurePaint);
    }

    // 2. Table/shelf
    final double tableY = h * 0.82;
    final Rect tableRect = Rect.fromLTWH(0, tableY, w, h - tableY);
    final Paint tablePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF451A03), Color(0xFF78350F)],
      ).createShader(tableRect);
    canvas.drawRect(tableRect, tablePaint);
    canvas.drawLine(Offset(0, tableY), Offset(w, tableY), Paint()..color = const Color(0xFFD97706)..strokeWidth = 2.5);

    // 3. Terracotta Pot
    final double potW = w * 0.20;
    final double potH = 34.0;
    final double potX = w * 0.50 - potW / 2;
    final double potY = tableY - potH;

    final Color potColor = const Color(0xFFD96B43);
    final Color potShadow = const Color(0xFFB84A39);

    // Pot Rim
    final Rect rimRect = Rect.fromLTWH(potX - 4, potY, potW + 8, 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rimRect, const Radius.circular(4)),
      Paint()..color = potColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rimRect, const Radius.circular(4)),
      Paint()
        ..color = potShadow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Pot Body (trapezoid shape)
    final Path potBodyPath = Path()
      ..moveTo(potX, potY + 12)
      ..lineTo(potX + potW, potY + 12)
      ..lineTo(potX + potW - 10, potY + potH)
      ..lineTo(potX + 10, potY + potH)
      ..close();
    canvas.drawPath(potBodyPath, Paint()..color = potColor);
    canvas.drawPath(
      potBodyPath,
      Paint()
        ..color = potShadow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 3D Shading on the pot body
    final Path potShading = Path()
      ..moveTo(potX + potW / 2, potY + 12)
      ..lineTo(potX + potW, potY + 12)
      ..lineTo(potX + potW - 10, potY + potH)
      ..lineTo(potX + potW / 2, potY + potH)
      ..close();
    canvas.drawPath(potShading, Paint()..color = Colors.black.withValues(alpha: 0.08));

    // Soil inside the pot rim
    final Paint soilPaint = Paint()
      ..color = moisture < 30.0 ? const Color(0xFF5C2D16) : const Color(0xFF2E150B); // Lighter brown when dry, darker when wet
    canvas.drawRect(Rect.fromLTWH(potX + 2, potY + 2, potW - 4, 8), soilPaint);

    // Blue Water Puddle on top of the soil (if moisture >= 30%)
    if (moisture >= 30.0) {
      final Paint puddlePaint = Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.85);
      final Path puddlePath = Path()
        ..moveTo(potX + 6, potY + 5)
        ..cubicTo(potX + potW * 0.25, potY + 1, potX + potW * 0.35, potY + 8, potX + potW * 0.5, potY + 5)
        ..cubicTo(potX + potW * 0.65, potY + 1, potX + potW * 0.75, potY + 8, potX + potW - 6, potY + 5)
        ..lineTo(potX + potW - 8, potY + 9)
        ..cubicTo(potX + potW * 0.75, potY + 11, potX + potW * 0.25, potY + 11, potX + 8, potY + 9)
        ..close();
      canvas.drawPath(puddlePath, puddlePaint);

      // Light blue water highlight curves
      final Paint puddleHighlight = Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.9);
      canvas.drawOval(Rect.fromLTWH(potX + 12, potY + 6, potW * 0.3, 1.5), puddleHighlight);
      canvas.drawOval(Rect.fromLTWH(potX + potW * 0.6, potY + 6, potW * 0.25, 2.0), puddleHighlight);
    }

    // 4. Yellow Flower
    final double flowerCx = w * 0.50;

    // Stem
    final Paint stemPaint = Paint()
      ..color = const Color(0xFF10B981) // bright green stem
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final Path stemPath = Path()
      ..moveTo(flowerCx, potY + 3)
      ..quadraticBezierTo(flowerCx + 6, potY - 20, flowerCx - 4, potY - 45);
    canvas.drawPath(stemPath, stemPaint);

    // Leaves branching off the stem
    final Paint leafPaint = Paint()
      ..color = const Color(0xFF059669) // green leaf fill
      ..style = PaintingStyle.fill;

    // Left Leaf
    canvas.save();
    canvas.translate(flowerCx + 2, potY - 15);
    canvas.rotate(-math.pi / 4);
    canvas.drawOval(const Rect.fromLTWH(-12, -4, 15, 8), leafPaint);
    canvas.restore();

    // Right Leaf
    canvas.save();
    canvas.translate(flowerCx + 1, potY - 30);
    canvas.rotate(math.pi / 6);
    canvas.drawOval(const Rect.fromLTWH(0, -4, 14, 7), leafPaint);
    canvas.restore();

    // Flower Head center coordinates
    final Offset headCenter = Offset(flowerCx - 4, potY - 45);

    // Yellow Petals (7 petals arranged around the hub center)
    final Paint petalPaint = Paint()
      ..color = const Color(0xFFFBBF24) // bright yellow
      ..style = PaintingStyle.fill;

    final Paint petalBorderPaint = Paint()
      ..color = const Color(0xFFD97706) // orange-yellow petal outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const int petalCount = 7;
    for (int p = 0; p < petalCount; p++) {
      final double angle = p * (2 * math.pi / petalCount) + (tick * 0.05 * math.pi); // gentle wiggle animation
      final double pDist = 8.0;
      final Offset petalPos = Offset(
        headCenter.dx + math.cos(angle) * pDist,
        headCenter.dy + math.sin(angle) * pDist,
      );

      canvas.save();
      canvas.translate(petalPos.dx, petalPos.dy);
      canvas.rotate(angle);
      canvas.drawOval(const Rect.fromLTWH(-6.5, -10, 13, 20), petalPaint);
      canvas.drawOval(const Rect.fromLTWH(-6.5, -10, 13, 20), petalBorderPaint);
      canvas.restore();
    }

    // Flower Center Orange Hub
    canvas.drawCircle(headCenter, 7.5, Paint()..color = const Color(0xFFEA580C));
    canvas.drawCircle(
      headCenter,
      7.5,
      Paint()
        ..color = const Color(0xFFB45309)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05,
    );

    // 5. Soil Moisture Sensor (Insert probe in pot)
    final double probeX = flowerCx + potW * 0.28;
    final double probeY = potY + 4;

    // Sensor PCB Board (Dark Slate/Black)
    canvas.drawRect(Rect.fromLTWH(probeX - 3.5, probeY - 16, 7, 16), Paint()..color = const Color(0xFF1E293B));

    // PCB Outlines / Solder track graphics
    canvas.drawRect(Rect.fromLTWH(probeX - 2.2, probeY - 12, 1.0, 16), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(probeX + 1.2, probeY - 12, 1.0, 16), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(probeX - 2.0, probeY - 20, 4, 4), Paint()..color = const Color(0xFF475569));

    // Wires running from sensor head back to telemetry board area
    final Path wirePath = Path()
      ..moveTo(probeX, probeY - 20)
      ..cubicTo(probeX + 25, probeY - 60, w * 0.72, potY - 80, w * 0.85, 0);
    canvas.drawPath(
      wirePath,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 7. Metallic Rigid Water Pipe running from the left wall overhead to pot
    final double nozzleX = flowerCx - 18;
    final double nozzleY = potY - 25;

    final Paint pipePaint = Paint()
      ..color = const Color(0xFF94A3B8) // silver/grey metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    final Paint pipeOutlinePaint = Paint()
      ..color = const Color(0xFF475569) // darker metal outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round;

    final Path pipePath = Path()
      ..moveTo(0, potY - 38) // starts at the left wall boundary
      ..lineTo(nozzleX - 15, potY - 38) // horizontal pipe run
      ..quadraticBezierTo(nozzleX, potY - 38, nozzleX, potY - 30) // bend down
      ..lineTo(nozzleX, nozzleY); // end pointing directly at soil

    // Draw pipe shadow/outline
    canvas.drawPath(pipePath, pipeOutlinePaint);
    // Draw pipe center
    canvas.drawPath(pipePath, pipePaint);
    // Metallic highlight line
    canvas.drawPath(
      pipePath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    // Brass nozzle connector at tip
    canvas.drawRect(
      Rect.fromCenter(center: Offset(nozzleX, nozzleY + 1.5), width: 7, height: 3),
      Paint()..color = const Color(0xFFD97706),
    );

    // 8. Continuous Flowing Water Stream & Splash
    if (pumpActive) {
      final double streamTop = nozzleY + 3;
      final double streamBottom = potY + 4;

      final Paint streamPaint = Paint()
        ..color = const Color(0xFF3B82F6).withValues(alpha: 0.75) // bright blue water
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round;

      final Paint streamCorePaint = Paint()
        ..color = const Color(0xFF93C5FD).withValues(alpha: 0.95) // light blue center core
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      // Flow wave calculation
      final Path waterStreamPath = Path()
        ..moveTo(nozzleX, streamTop)
        ..quadraticBezierTo(
          nozzleX + 1.8 * math.sin(tick * 4 * math.pi),
          (streamTop + streamBottom) / 2,
          nozzleX,
          streamBottom,
        );

      canvas.drawPath(waterStreamPath, streamPaint);
      canvas.drawPath(waterStreamPath, streamCorePaint);

      // Splash ripples on impact point
      final double splashT = (tick * 4) % 1.0;
      final Paint splashPaint = Paint()
        ..color = const Color(0xFF60A5FA).withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      canvas.drawArc(
        Rect.fromCenter(center: Offset(nozzleX, streamBottom), width: 12 * splashT, height: 4.5 * splashT),
        math.pi,
        math.pi,
        false,
        splashPaint,
      );

      // Extra spray particles
      final Paint particlePaint = Paint()..color = const Color(0xFF93C5FD);
      for (int s = 0; s < 3; s++) {
        final double pOffset = (tick + s * 0.33) % 1.0;
        final double px = nozzleX + (s - 1) * 5 * pOffset;
        final double py = streamBottom - 8 * pOffset * (1.0 - pOffset);
        canvas.drawCircle(Offset(px, py), 1.2 * (1.0 - pOffset), particlePaint);
      }
    }

    // 9. Wall Telemetry OLED Display
    final double oledX = w - 165.0;
    final double oledY = 25.0;
    final double oledW = 140.0;
    final double oledH = 68.0;
    final Rect oledRect = Rect.fromLTWH(oledX, oledY, oledW, oledH);

    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(8)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final Rect screen = Rect.fromLTWH(oledX + 6, oledY + 6, oledW - 12, oledH - 12);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = Colors.black);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.08));

    final Path screenGlare = Path()
      ..moveTo(oledX + 6, oledY + 6)
      ..lineTo(oledX + 90, oledY + 6)
      ..lineTo(oledX + 55, oledY + 62)
      ..lineTo(oledX + 6, oledY + 62)
      ..close();
    canvas.drawPath(screenGlare, Paint()..color = Colors.white.withValues(alpha: 0.03));

    final bool flash = (tick * 2).toInt() % 2 == 0;
    _drawLabel(canvas, 'CROP TELEMETRY', Offset(oledX + 12, oledY + 12), 7.5, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'MOISTURE: ${moisture.toStringAsFixed(0)}%', Offset(oledX + 12, oledY + 26), 8.5, const Color(0xFF00E5FF));
    _drawLabel(canvas, moisture < 30.0 ? '[DRY]' : '[WET]', Offset(oledX + 12, oledY + 38), 8.5, moisture < 30.0 ? (flash ? Colors.redAccent : Colors.red) : Colors.greenAccent);
    _drawLabel(canvas, 'PUMP: ${pumpActive ? "ACTIVE" : "STANDBY"}', Offset(oledX + 12, oledY + 50), 7.2, pumpActive ? Colors.greenAccent : Colors.white38);
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_BonsaiPainter old) =>
      old.moisture != moisture || old.pumpActive != pumpActive || old.tick != tick || old.sunTemp != sunTemp;
}

class _RainScene extends StatelessWidget {
  final double rainIntensity;
  final bool buzzerActive;
  final double tick;

  const _RainScene({
    required this.rainIntensity,
    required this.buzzerActive,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _RainPainter(
            rainIntensity: rainIntensity,
            buzzerActive: buzzerActive,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _RainPainter extends CustomPainter {
  final double rainIntensity;
  final bool buzzerActive;
  final double tick;

  const _RainPainter({
    required this.rainIntensity,
    required this.buzzerActive,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double splitX = w * 0.52;

    // 1. Draw Outdoor Background (Stormy Sky)
    final Rect outdoorRect = Rect.fromLTWH(0, 0, splitX, h);
    final Paint outdoorBgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(outdoorRect);
    canvas.drawRect(outdoorRect, outdoorBgPaint);

    // 2. Draw Indoor Background (Cosy Dark Interior)
    final Rect indoorRect = Rect.fromLTWH(splitX, 0, w - splitX, h);
    final Paint indoorBgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF111118), Color(0xFF181822)],
      ).createShader(indoorRect);
    canvas.drawRect(indoorRect, indoorBgPaint);

    // Wall lines for indoor side
    final Paint wallPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.015)
      ..strokeWidth = 2.0;
    for (double y = 40; y < h; y += 80) {
      canvas.drawLine(Offset(splitX, y), Offset(w, y), wallPaint);
    }

    // 3. Draw Outdoor Ground (Tarmac) and Indoor Shelf (Wood)
    final double groundY = h * 0.75;
    final Rect groundRect = Rect.fromLTWH(0, groundY, splitX, h - groundY);
    canvas.drawRect(groundRect, Paint()..color = const Color(0xFF334155));
    canvas.drawLine(Offset(0, groundY), Offset(splitX, groundY), Paint()..color = const Color(0xFF475569)..strokeWidth = 2.0);

    final double shelfY = h * 0.68;
    final Rect shelfRect = Rect.fromLTWH(splitX, shelfY, w - splitX, h - shelfY);
    final Paint shelfPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3E1F0B), Color(0xFF5C2D0F)],
      ).createShader(shelfRect);
    canvas.drawRect(shelfRect, shelfPaint);
    canvas.drawLine(Offset(splitX, shelfY), Offset(w, shelfY), Paint()..color = const Color(0xFFB45309)..strokeWidth = 2.0);

    // 4. Draw Window Frame separating Outdoor and Indoor
    final Rect frameRect = Rect.fromLTWH(splitX - 6, 0, 12, h);
    canvas.drawRect(frameRect, Paint()..color = const Color(0xFF475569)); // Frame vertical
    canvas.drawLine(Offset(splitX - 6, h * 0.4), Offset(splitX + 6, h * 0.4), Paint()..color = const Color(0xFF334155)..strokeWidth = 3.0); // Crossbar
    // Highlight edge
    canvas.drawLine(Offset(splitX - 6, 0), Offset(splitX - 6, h), Paint()..color = Colors.black26..strokeWidth = 1.0);
    canvas.drawLine(Offset(splitX + 6, 0), Offset(splitX + 6, h), Paint()..color = Colors.white10..strokeWidth = 1.0);

    // Glass glare line on the window frame (outdoor reflection)
    final Paint glarePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(splitX - 15, 0), Offset(splitX - 80, h), glarePaint);
    canvas.drawLine(Offset(splitX - 25, 0), Offset(splitX - 90, h), glarePaint);

    // 5. Draw Storm Clouds and Lightning Flash (Outdoor)
    // Overlapping cloud circles
    final Paint cloudPaint = Paint()..color = const Color(0xFF3B485D);
    canvas.drawCircle(Offset(w * 0.12, h * 0.15), 24, cloudPaint);
    canvas.drawCircle(Offset(w * 0.22, h * 0.12), 32, cloudPaint);
    canvas.drawCircle(Offset(w * 0.32, h * 0.16), 20, cloudPaint);
    canvas.drawCircle(Offset(w * 0.42, h * 0.14), 26, cloudPaint);
    
    // Highlight borders
    final Paint cloudHighlight = Paint()
      ..color = const Color(0xFF4C5D76)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.12, h * 0.15), radius: 24), -math.pi, math.pi, false, cloudHighlight);
    canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.22, h * 0.12), radius: 32), -math.pi, math.pi, false, cloudHighlight);
    canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.32, h * 0.16), radius: 20), -math.pi, math.pi, false, cloudHighlight);
    canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.42, h * 0.14), radius: 26), -math.pi, math.pi, false, cloudHighlight);

    // Lightning Flash
    final bool isFlash = buzzerActive && (tick * 10).toInt() % 16 == 0;
    if (isFlash) {
      canvas.drawRect(outdoorRect, Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.18));
      // Draw a simple zigzag lightning bolt
      final Path bolt = Path()
        ..moveTo(w * 0.25, h * 0.15)
        ..lineTo(w * 0.20, h * 0.38)
        ..lineTo(w * 0.27, h * 0.35)
        ..lineTo(w * 0.18, h * 0.62);
      canvas.drawPath(
        bolt,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }

    // 6. Draw Falling Rain Drops
    final int dropCount = (rainIntensity * 0.6).round().clamp(0, 60);
    final Paint rainDropPaint = Paint()
      ..color = Colors.lightBlueAccent.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    for (int i = 0; i < dropCount; i++) {
      final double seedX = (i * 47) % (splitX - 10);
      final double seedY = (i * 113) % groundY;
      final double y = (seedY + tick * 450) % groundY;
      final double x = seedX - (groundY - y) * 0.18;
      if (x > 4 && x < splitX - 10) {
        canvas.drawLine(Offset(x, y), Offset(x - 2, y + 10), rainDropPaint);
      }
    }

    // 7. Draw Rain Sensor Plate and Comparator Board (Outdoor)
    // Support Stand for PCB
    final double pcbX = w * 0.15;
    final double pcbY = groundY - 26;
    final double plateX = w * 0.28;
    final double plateY = groundY - 8;

    // Stand base/holder
    canvas.drawRect(Rect.fromLTWH(pcbX + 5, groundY - 12, 10, 12), Paint()..color = const Color(0xFF475569));
    canvas.drawRect(Rect.fromLTWH(plateX + 15, groundY - 6, 12, 6), Paint()..color = const Color(0xFF475569));

    // Green PCB board
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(pcbX, pcbY, 20, 26), const Radius.circular(2)), Paint()..color = const Color(0xFF0D5C3A));
    // Red indicator LED on PCB
    canvas.drawCircle(Offset(pcbX + 10, pcbY + 5), 1.5, Paint()..color = Colors.redAccent);
    // Green signal LED on PCB (active when raining)
    canvas.drawCircle(Offset(pcbX + 10, pcbY + 12), 1.5, Paint()..color = buzzerActive ? Colors.lightGreenAccent : Colors.lightGreenAccent.withValues(alpha: 0.1));

    // Dark grey comb plate flat on ground
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(plateX, plateY, 42, 8), const Radius.circular(2)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(plateX, plateY, 42, 8), const Radius.circular(2)), Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Silver parallel tracks
    final Paint silverPaint = Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1.0;
    for (double tx = plateX + 4; tx <= plateX + 38; tx += 6) {
      canvas.drawLine(Offset(tx, plateY + 1), Offset(tx + 2, plateY + 7), silverPaint);
    }

    // Connect wires from Plate to PCB
    final Path boardWire = Path()
      ..moveTo(plateX + 6, plateY + 1)
      ..cubicTo(plateX - 10, plateY - 15, pcbX + 25, pcbY + 18, pcbX + 20, pcbY + 18);
    canvas.drawPath(boardWire, Paint()..color = const Color(0xFF64748B)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Connect sensor wire running off-screen (implied connection to ESP32 board)
    final Path boardToESP = Path()
      ..moveTo(pcbX + 10, pcbY)
      ..cubicTo(pcbX + 15, pcbY - 40, splitX - 30, 20, splitX, 20);
    canvas.drawPath(boardToESP, Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 1.2);

    // Splash ripples on comb plate
    if (rainIntensity > 0) {
      final double rippleT = (tick * 3.5) % 1.0;
      final double rx = 14 * rippleT;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(plateX + 21, plateY + 2), width: rx, height: rx * 0.4),
        math.pi, math.pi, false,
        Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.7 - rippleT * 0.7)..style = PaintingStyle.stroke..strokeWidth = 1.0
      );
      
      final double rippleT2 = (tick * 3.5 + 0.5) % 1.0;
      final double rx2 = 14 * rippleT2;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(plateX + 30, plateY + 3), width: rx2, height: rx2 * 0.4),
        math.pi, math.pi, false,
        Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.7 - rippleT2 * 0.7)..style = PaintingStyle.stroke..strokeWidth = 1.0
      );
    }

    // 8. Draw Warning Buzzer (Indoor)
    final double buzzerX = splitX + (w - splitX) * 0.55;
    final double buzzerY = shelfY - 24;

    // Buzzer stand/bracket
    canvas.drawRect(Rect.fromLTWH(buzzerX - 6, shelfY - 6, 12, 6), Paint()..color = const Color(0xFF334155));

    // Circular buzzer body
    canvas.drawCircle(Offset(buzzerX, buzzerY), 22, Paint()..color = const Color(0xFF1E293B)); // Outer housing
    canvas.drawCircle(Offset(buzzerX, buzzerY), 22, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawCircle(Offset(buzzerX, buzzerY), 12, Paint()..color = Colors.black); // Inner cavity
    canvas.drawCircle(Offset(buzzerX, buzzerY), 6, Paint()..color = const Color(0xFF0F172A)); // Core peg

    // Connection wires from buzzer running off-screen
    final Path buzzerWires = Path()
      ..moveTo(buzzerX - 8, buzzerY + 20)
      ..cubicTo(buzzerX - 10, shelfY + 30, w * 0.9, shelfY + 10, w, shelfY + 10);
    canvas.drawPath(buzzerWires, Paint()..color = Colors.redAccent.withValues(alpha: 0.8)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    final Path buzzerGndWire = Path()
      ..moveTo(buzzerX + 8, buzzerY + 20)
      ..cubicTo(buzzerX + 10, shelfY + 35, w * 0.9, shelfY + 15, w, shelfY + 15);
    canvas.drawPath(buzzerGndWire, Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Red Concentric Sound Ripples (Active Warning)
    if (buzzerActive) {
      final double wavePulse = (tick * 4) % 1.0;
      final Paint wave1 = Paint()
        ..color = Colors.redAccent.withValues(alpha: 1.0 - wavePulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(buzzerX, buzzerY), 22 + wavePulse * 50, wave1);
      
      final double wavePulse2 = (tick * 4 + 0.5) % 1.0;
      final Paint wave2 = Paint()
        ..color = Colors.redAccent.withValues(alpha: 1.0 - wavePulse2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(buzzerX, buzzerY), 22 + wavePulse2 * 50, wave2);
    }

    // 9. Indoor Telemetry Display (OLED Panel mounted on the wall)
    final double oledX = w - 165.0;
    final double oledY = 25.0;
    final double oledW = 140.0;
    final double oledH = 68.0;
    final Rect oledRect = Rect.fromLTWH(oledX, oledY, oledW, oledH);
    
    // Draw outer panel
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(8)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(oledRect, const Radius.circular(8)), Paint()..color = const Color(0xFF38BDF8)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    
    // Draw active screen
    final Rect screen = Rect.fromLTWH(oledX + 6, oledY + 6, oledW - 12, oledH - 12);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = Colors.black);
    canvas.drawRRect(RRect.fromRectAndRadius(screen, const Radius.circular(4)), Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.08));
    
    // Glare shine
    final Path screenGlare = Path()
      ..moveTo(oledX + 6, oledY + 6)
      ..lineTo(oledX + 90, oledY + 6)
      ..lineTo(oledX + 55, oledY + 62)
      ..lineTo(oledX + 6, oledY + 62)
      ..close();
    canvas.drawPath(screenGlare, Paint()..color = Colors.white.withValues(alpha: 0.03));
    
    final bool flashText = (tick * 2).toInt() % 2 == 0;
    _drawLabel(canvas, 'ENVIRONMENT CTRL', Offset(oledX + 12, oledY + 12), 7.5, const Color(0xFF38BDF8));
    _drawLabel(canvas, 'RAIN LVL: ${rainIntensity.toStringAsFixed(0)}%', Offset(oledX + 12, oledY + 26), 8.5, const Color(0xFF38BDF8));
    _drawLabel(canvas, buzzerActive ? 'ALERT! STORMY' : 'STATUS: CLEAR', Offset(oledX + 12, oledY + 38), 8.5, buzzerActive ? (flashText ? Colors.redAccent : Colors.red) : Colors.greenAccent);
    _drawLabel(canvas, 'BUZZER: ${buzzerActive ? "WARNING" : "STANDBY"}', Offset(oledX + 12, oledY + 50), 7.2, buzzerActive ? Colors.redAccent : Colors.white38);
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_RainPainter old) =>
      old.rainIntensity != rainIntensity || old.buzzerActive != buzzerActive || old.tick != tick;
}

// ════════════════════════════════════════════════════════════════════════════
//  _MountainScene & _MountainPainter for Level 12 Simulation
// ════════════════════════════════════════════════════════════════════════════
class _MountainScene extends StatelessWidget {
  final double altitude;
  final double pressure;
  final double tick;

  const _MountainScene({
    required this.altitude,
    required this.pressure,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _MountainPainter(
            altitude: altitude,
            pressure: pressure,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _MountainPainter extends CustomPainter {
  final double altitude;
  final double pressure;
  final double tick;

  const _MountainPainter({
    required this.altitude,
    required this.pressure,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Sky Background (Twilight/Indigo gradient)
    final Rect skyRect = Rect.fromLTWH(0, 0, w, h);
    final Paint skyBgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyBgPaint);

    // Draw little stars in sky
    final Paint starPaint = Paint()..color = Colors.white54;
    for (int i = 0; i < 15; i++) {
      final double sx = (i * 73) % w;
      final double sy = (i * 41) % (h * 0.45);
      final double starRadius = 0.8 + ((i + tick * 10).toInt() % 3 == 0 ? 0.8 : 0.0);
      canvas.drawCircle(Offset(sx, sy), starRadius, starPaint);
    }

    // 2. Draw Mountains (Background and Foreground)
    final Path backMountain = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.25, h * 0.45)
      ..lineTo(w * 0.45, h * 0.6)
      ..lineTo(w * 0.7, h * 0.35)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(backMountain, Paint()..color = const Color(0xFF1E1B4B).withValues(alpha: 0.8));

    final Path foreMountain = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.15, h * 0.8)
      ..lineTo(w * 0.4, h * 0.4)
      ..lineTo(w * 0.7, h * 0.68)
      ..lineTo(w * 0.9, h * 0.5)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(foreMountain, Paint()..color = const Color(0xFF0F0F1A));

    // Snowy Cap on peaks
    final Path snowCap1 = Path()
      ..moveTo(w * 0.4 - 15, h * 0.4 + 12)
      ..lineTo(w * 0.4, h * 0.4)
      ..lineTo(w * 0.4 + 15, h * 0.4 + 12)
      ..quadraticBezierTo(w * 0.4, h * 0.4 + 18, w * 0.4 - 15, h * 0.4 + 12)
      ..close();
    canvas.drawPath(snowCap1, Paint()..color = const Color(0xFFF1F5F9));

    // 3. Draw Trail Path
    final double startX = w * 0.1;
    final double startY = h * 0.85;
    final double midX = w * 0.4;
    final double midY = h * 0.4;
    
    // We interpolate climber's position along the path:
    // Segment 1: from start to mid (0% to 100% of altitude)
    final double pct = (altitude / 4000.0).clamp(0.0, 1.0);
    final double cx = startX + (midX - startX) * pct;
    final double cy = startY + (midY - startY) * pct;

    final Paint trailPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(startX, startY), Offset(midX, midY), trailPaint);

    // 4. Draw Climber Character (stylized stick figure climber)
    final Paint bodyPaint = Paint()
      ..color = Colors.purpleAccent
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    
    // Head
    canvas.drawCircle(Offset(cx, cy - 14), 4.0, Paint()..color = Colors.purpleAccent);
    // Torso
    canvas.drawLine(Offset(cx, cy - 10), Offset(cx - 2, cy - 3), bodyPaint);
    // Left leg
    canvas.drawLine(Offset(cx - 2, cy - 3), Offset(cx - 6, cy + 2), bodyPaint);
    // Right leg
    canvas.drawLine(Offset(cx - 2, cy - 3), Offset(cx + 1, cy + 2), bodyPaint);
    // Arms holding ski poles / walking stick
    canvas.drawLine(Offset(cx - 1, cy - 8), Offset(cx - 7, cy - 12), bodyPaint);
    canvas.drawLine(Offset(cx - 1, cy - 8), Offset(cx + 4, cy - 6), bodyPaint);
    
    // Left wrist offset (near left arm end)
    final Offset wristPos = Offset(cx - 7, cy - 12);
    
    // 5. Draw Zoomed-in Wrist Watch Display (Circular overlay HUD)
    final double watchCx = w - 85.0;
    final double watchCy = 80.0;
    final double watchR = 48.0;

    // Draw dashed guideline from left wrist to the watch center
    final Paint dashPaint = Paint()
      ..color = Colors.purpleAccent.withValues(alpha: 0.3)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    final Path dashPath = Path()
      ..moveTo(wristPos.dx, wristPos.dy)
      ..lineTo(watchCx - watchR, watchCy);
    canvas.drawPath(dashPath, dashPaint);

    // Draw Watch Bezel (Outer ring)
    canvas.drawCircle(Offset(watchCx, watchCy), watchR, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(watchCx, watchCy), watchR, Paint()..color = Colors.purpleAccent..style = PaintingStyle.stroke..strokeWidth = 2.0);

    // Inner Watch Face
    canvas.drawCircle(Offset(watchCx, watchCy), watchR - 4, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(watchCx, watchCy), watchR - 4, Paint()..color = Colors.purple.withValues(alpha: 0.12));

    // Digital readout text on watch face
    _drawLabel(canvas, 'ALTITUDE', Offset(watchCx - 24, watchCy - 22), 6.5, Colors.purpleAccent);
    _drawLabel(canvas, '${altitude.toStringAsFixed(0)} m', Offset(watchCx - 24, watchCy - 12), 10.0, Colors.white);
    
    _drawLabel(canvas, 'BAROMETRIC', Offset(watchCx - 24, watchCy + 4), 6.0, Colors.purpleAccent);
    _drawLabel(canvas, '${pressure.toStringAsFixed(1)} hPa', Offset(watchCx - 24, watchCy + 13), 9.0, Colors.cyanAccent);  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_MountainPainter old) =>
      old.altitude != altitude || old.pressure != pressure || old.tick != tick;
}

class _BicycleScene extends StatelessWidget {
  final double angle;
  final double rpm;
  final bool magnetClose;

  const _BicycleScene({
    required this.angle,
    required this.rpm,
    required this.magnetClose,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;
      return ClipRect(
        child: CustomPaint(
          size: Size(w, h),
          painter: _BicyclePainter(
            angle: angle,
            rpm: rpm,
            magnetClose: magnetClose,
          ),
        ),
      );
    });
  }
}

class _BicyclePainter extends CustomPainter {
  final double angle;
  final double rpm;
  final bool magnetClose;

  _BicyclePainter({
    required this.angle,
    required this.rpm,
    required this.magnetClose,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // ── 1. Background (Gradient Cyberpunk Night Sky) ──
    final Paint skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0A021E), Color(0xFF1B073A), Color(0xFF2E0942)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Glowing Nebula
    final Paint nebulaPaint = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFF8B5CF6).withValues(alpha: 0.15), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.5, h * 0.3), radius: h * 0.5));
    canvas.drawCircle(Offset(w * 0.5, h * 0.3), h * 0.5, nebulaPaint);

    // Twinkling stars using sine waves of angle for dynamic opacities
    final double twinkle1 = (math.sin(angle * 4.0) + 1.0) / 2.0 * 0.6 + 0.4;
    final double twinkle2 = (math.cos(angle * 2.5) + 1.0) / 2.0 * 0.6 + 0.4;
    final double twinkle3 = (math.sin(angle * 3.2 + 1.0) + 1.0) / 2.0 * 0.6 + 0.4;

    canvas.drawCircle(Offset(w * 0.1, h * 0.15), 1.5, Paint()..color = Colors.white.withValues(alpha: twinkle1));
    canvas.drawCircle(Offset(w * 0.25, h * 0.08), 1.0, Paint()..color = Colors.white.withValues(alpha: twinkle2));
    canvas.drawCircle(Offset(w * 0.45, h * 0.12), 2.0, Paint()..color = Colors.yellowAccent.withValues(alpha: twinkle3));
    canvas.drawCircle(Offset(w * 0.6, h * 0.07), 1.5, Paint()..color = Colors.white.withValues(alpha: twinkle1));
    canvas.drawCircle(Offset(w * 0.8, h * 0.14), 1.0, Paint()..color = Colors.white.withValues(alpha: twinkle2));

    // A beautiful glowing crescent moon
    final Offset moonPos = Offset(w * 0.28, h * 0.2);
    canvas.drawCircle(moonPos, 16.0, Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.15)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    canvas.drawCircle(moonPos, 10.0, Paint()..color = const Color(0xFFFFFBEB));
    canvas.drawCircle(Offset(moonPos.dx + 4, moonPos.dy - 3), 9.0, Paint()..color = const Color(0xFF1B073A)); 

    final double roadTop = h * 0.72;

    // Parallax City Skyline (Back Layer)
    final double cityOffset = (angle * 10.0) % 320.0;
    final Paint buildingPaint = Paint()..color = const Color(0xFF130926);
    final Paint windowPaint = Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.18);
    for (double cx = -cityOffset; cx < w + 320; cx += 320.0) {
      // Building 1
      canvas.drawRect(Rect.fromLTRB(cx + 10, h * 0.42, cx + 55, roadTop), buildingPaint);
      for (double wy = h * 0.45; wy < roadTop - 10; wy += 15) {
        canvas.drawCircle(Offset(cx + 22, wy), 1.0, windowPaint);
        canvas.drawCircle(Offset(cx + 43, wy), 1.0, windowPaint);
      }
      
      // Building 2 (with spire)
      final Path b2 = Path()
        ..moveTo(cx + 70, roadTop)
        ..lineTo(cx + 70, h * 0.35)
        ..lineTo(cx + 90, h * 0.28) // spire top
        ..lineTo(cx + 90, h * 0.35)
        ..lineTo(cx + 110, h * 0.35)
        ..lineTo(cx + 110, roadTop)
        ..close();
      canvas.drawPath(b2, buildingPaint);
      canvas.drawCircle(Offset(cx + 90, h * 0.28), 1.5, Paint()..color = Colors.redAccent.withValues(alpha: twinkle1));
      
      // Building 3 (wide commercial)
      canvas.drawRect(Rect.fromLTRB(cx + 130, h * 0.48, cx + 220, roadTop), buildingPaint);
      for (double wx = cx + 150; wx < cx + 210; wx += 20) {
        for (double wy = h * 0.52; wy < roadTop - 10; wy += 14) {
          canvas.drawRect(Rect.fromCenter(center: Offset(wx, wy), width: 5.0, height: 3.0), windowPaint);
        }
      }

      // Building 4
      canvas.drawRect(Rect.fromLTRB(cx + 240, h * 0.38, cx + 285, roadTop), buildingPaint);
      for (double wy = h * 0.41; wy < roadTop - 10; wy += 18) {
        canvas.drawRect(Rect.fromCenter(center: Offset(cx + 262, wy), width: 12.0, height: 4.0), windowPaint);
      }
    }

    // Distant mountain silhouette layer
    final Path distantMountains = Path()
      ..moveTo(0, roadTop)
      ..lineTo(w * 0.2, h * 0.52)
      ..lineTo(w * 0.45, h * 0.62)
      ..lineTo(w * 0.75, h * 0.46)
      ..lineTo(w, roadTop)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(distantMountains, Paint()..color = const Color(0xFF1E0E34).withValues(alpha: 0.7));

    // Scrolling speed/wind lines
    if (rpm > 10.0) {
      final double speedLineOffset = (angle * 120.0) % w;
      final Paint speedLinePaint = Paint()
        ..color = Colors.white.withValues(alpha: (rpm / 120.0).clamp(0.0, 0.2))
        ..strokeWidth = 1.0;
      for (int i = 0; i < 4; i++) {
        final double sy = h * (0.25 + i * 0.1);
        final double sx = (speedLineOffset + i * 180.0) % w;
        canvas.drawLine(Offset(sx, sy), Offset(sx + 50.0, sy), speedLinePaint);
      }
    }

    // ── 2. Guardrail & Road ──
    // Draw Guardrail fence posts
    final Paint railPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(0, roadTop - 6), Offset(w, roadTop - 6), railPaint);
    for (double fx = 0; fx < w + 40; fx += 40.0) {
      canvas.drawLine(Offset(fx, roadTop - 6), Offset(fx, roadTop), railPaint);
    }

    // Asphalt Road at bottom with top border line
    final Paint roadPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF111116), Color(0xFF070709)],
      ).createShader(Rect.fromLTRB(0, roadTop, w, h));
    canvas.drawRect(Rect.fromLTRB(0, roadTop, w, h), roadPaint);
    canvas.drawLine(Offset(0, roadTop), Offset(w, roadTop), Paint()..color = const Color(0xFF334155)..strokeWidth = 2.0);

    // Dashed moving lane lines
    final Paint lanePaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.5)
      ..strokeWidth = 2.0;
    
    const double dashLen = 25.0;
    const double gapLen = 15.0;
    const double spacing = dashLen + gapLen;
    final double roadShift = spacing - ((angle * 32.0) % spacing);

    for (double rx = -spacing + roadShift; rx < w + spacing; rx += spacing) {
      canvas.drawLine(Offset(rx, roadTop + 24), Offset(rx + dashLen, roadTop + 24), lanePaint);
    }

    // ── 3. Bicycle layout dimensions ──
    final double bx = w * 0.42; 
    final double wheelY = roadTop - 32;
    final double wheelR = 32.0;

    final double rearX = bx - 60;
    final double frontX = bx + 60;

    final Offset rearCenter = Offset(rearX, wheelY);
    final Offset frontCenter = Offset(frontX, wheelY);

    // Frame nodes
    final Offset bottomBracket = Offset(bx - 12, wheelY); 
    final Offset seatJoint = Offset(bx - 22, wheelY - 45); 
    final Offset headTubeTop = Offset(bx + 35, wheelY - 58); 
    final Offset rearDrop = rearCenter;
    final Offset frontDrop = frontCenter;

    // Parallax Streetlights (scrolling in front of backdrop)
    final double lightSpacing = 220.0;
    final double lightOffset = (angle * 32.0) % lightSpacing;
    double lightIntensity = 0.0;
    for (double lx = -lightOffset; lx < w + lightSpacing; lx += lightSpacing) {
      final Paint polePaint = Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(lx, roadTop), Offset(lx - 4, roadTop - 50), polePaint);
      canvas.drawLine(Offset(lx - 4, roadTop - 50), Offset(lx + 6, roadTop - 52), polePaint);
      canvas.drawRect(Rect.fromCenter(center: Offset(lx + 6, roadTop - 52), width: 5, height: 2), Paint()..color = Colors.black);

      // Light beam cone
      final Path cone = Path()
        ..moveTo(lx + 6, roadTop - 52)
        ..lineTo(lx - 25, roadTop)
        ..lineTo(lx + 35, roadTop)
        ..close();
      
      final Paint conePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.yellow.withValues(alpha: 0.12),
            Colors.yellow.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTRB(lx - 25, roadTop - 52, lx + 35, roadTop));
      canvas.drawPath(cone, conePaint);

      // Track if rider is under streetlight beam
      final double dx = (lx + 6 - bx).abs();
      if (dx < 30.0) {
        lightIntensity = (1.0 - (dx / 30.0)) * 0.2;
      }
    }

    // Draw mudguards/fenders
    final Paint fenderPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(
      Rect.fromCircle(center: rearCenter, radius: wheelR + 2.5),
      math.pi, 
      math.pi * 0.75, 
      false,
      fenderPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: frontCenter, radius: wheelR + 2.5),
      -math.pi * 0.35, 
      math.pi * 0.45, 
      false,
      fenderPaint,
    );

    // Draw wheels (rims and spokes) with speed motion blur
    _drawWheel(canvas, rearCenter, wheelR, angle);
    _drawWheel(canvas, frontCenter, wheelR, angle);

    // Draw front wheel magnet
    final double magX = frontCenter.dx + wheelR * math.cos(angle);
    final double magY = frontCenter.dy + wheelR * math.sin(angle);
    canvas.drawCircle(Offset(magX, magY), 3.0, Paint()..color = const Color(0xFFF59E0B)); 

    // Draw Hall Effect Sensor module on the front fork
    final Offset forkUnit = (headTubeTop - frontCenter);
    final double forkLen = forkUnit.distance;
    final Offset forkDir = forkUnit / forkLen;
    final Offset sensorPos = frontCenter + forkDir * 32.0 + const Offset(-4.0, -1.0); 

    // Sensor board (black tiny PCB matching our component layout)
    final Paint sensorPcbPaint = Paint()..color = const Color(0xFF1E2022);
    canvas.drawRect(Rect.fromCenter(center: sensorPos, width: 8.0, height: 12.0), sensorPcbPaint);
    canvas.drawRect(
      Rect.fromCenter(center: sensorPos, width: 8.0, height: 12.0),
      Paint()..color = Colors.white.withValues(alpha: 0.15)..style = PaintingStyle.stroke..strokeWidth = 0.6,
    );

    // Transistor package (TO-92 sticking out)
    final Offset chipPos = sensorPos + const Offset(4.0, 0.0);
    canvas.drawRect(Rect.fromCenter(center: chipPos, width: 3.0, height: 4.0), Paint()..color = Colors.black);

    // Wire from sensor to frame/OLED
    final Paint sensorWirePaint = Paint()
      ..color = const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final Path sensorWire = Path()
      ..moveTo(sensorPos.dx, sensorPos.dy)
      ..lineTo(headTubeTop.dx, headTubeTop.dy);
    canvas.drawPath(sensorWire, sensorWirePaint);

    // Indicator power LED on sensor board
    final Paint ledPaint = Paint()
      ..color = magnetClose ? const Color(0xFF4ADE80) : const Color(0xFF1E293B);
    canvas.drawCircle(sensorPos + const Offset(0.0, -3.0), 1.0, ledPaint);

    if (magnetClose) {
      canvas.drawCircle(
        sensorPos + const Offset(0.0, -3.0),
        2.5,
        Paint()..color = const Color(0x664ADE80)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );

      // Pulse visual effects (concentric circles)
      final Paint pulsePaint = Paint()
        ..color = const Color(0xFF4ADE80).withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(sensorPos, 7.0, pulsePaint);
      canvas.drawCircle(
        sensorPos,
        13.0,
        Paint()
          ..color = const Color(0xFF4ADE80).withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      // Draw curved magnetic field lines between magnet and sensor
      final Path magLines = Path()
        ..moveTo(magX, magY)
        ..quadraticBezierTo((magX + sensorPos.dx) / 2.0 - 4.0, (magY + sensorPos.dy) / 2.0, sensorPos.dx, sensorPos.dy)
        ..moveTo(magX, magY)
        ..quadraticBezierTo((magX + sensorPos.dx) / 2.0 + 4.0, (magY + sensorPos.dy) / 2.0, sensorPos.dx, sensorPos.dy);
      canvas.drawPath(
        magLines,
        Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }

    // Neon frame paths
    final Path framePath = Path()
      ..moveTo(rearDrop.dx, rearDrop.dy) 
      ..lineTo(bottomBracket.dx, bottomBracket.dy) 
      ..lineTo(seatJoint.dx, seatJoint.dy) 
      ..lineTo(bottomBracket.dx, bottomBracket.dy) 
      ..lineTo(headTubeTop.dx, headTubeTop.dy)
      ..lineTo(seatJoint.dx, seatJoint.dy) 
      ..moveTo(rearDrop.dx, rearDrop.dy)
      ..lineTo(seatJoint.dx, seatJoint.dy); 

    // Neon Frame glow paint
    final Paint frameGlowPaint = Paint()
      ..color = const Color(0xFF06B6D4).withValues(alpha: 0.2)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(framePath, frameGlowPaint);
    canvas.drawLine(headTubeTop, frontDrop, frameGlowPaint);

    // Frame tubes (cyan)
    final Paint framePaint = Paint()
      ..color = const Color(0xFF0891B2)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(framePath, framePaint);
    canvas.drawLine(headTubeTop, frontDrop, framePaint);

    // Handlebars
    final Paint handlePaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(headTubeTop, Offset(headTubeTop.dx - 6, headTubeTop.dy - 5), handlePaint);
    canvas.drawLine(Offset(headTubeTop.dx - 6, headTubeTop.dy - 5), Offset(headTubeTop.dx + 4, headTubeTop.dy - 5), handlePaint);

    // Saddle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(seatJoint.dx - 10, seatJoint.dy - 4, 18, 4),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.black,
    );

    // Draw Crankset (Chain ring)
    canvas.drawCircle(bottomBracket, 7.0, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Draw chain
    final Paint chainPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(rearDrop.dx, rearDrop.dy - 5), Offset(bottomBracket.dx, bottomBracket.dy - 7), chainPaint);
    canvas.drawLine(Offset(rearDrop.dx, rearDrop.dy + 5), Offset(bottomBracket.dx, bottomBracket.dy + 7), chainPaint);

    // ── 4. Pedaling Stickman Legs ──
    final double bob = rpm > 0 ? 1.8 * math.sin(angle * 2.0) : 0.0;
    final Offset hip = Offset(seatJoint.dx, seatJoint.dy - 10 + bob);
    final double thighLen = 22.0;
    final double shinLen = 22.0;
    final double crankLen = 9.0;

    _drawLeg(canvas, hip, bottomBracket, angle, thighLen, shinLen, crankLen, isLeft: false);
    _drawLeg(canvas, hip, bottomBracket, angle + math.pi, thighLen, shinLen, crankLen, isLeft: true);

    // Stickman Body & Head
    final Paint bodyPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    
    final Offset shoulder = Offset(seatJoint.dx + 14, seatJoint.dy - 38 + bob * 0.7);
    canvas.drawLine(hip, shoulder, bodyPaint);
    final Offset head = Offset(shoulder.dx + 4, shoulder.dy - 10 + bob * 0.7);
    
    // Head with visor
    canvas.drawCircle(head, 5.0, Paint()..color = Colors.white);
    
    // Visor (Glowing cyan stripe)
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 5.5),
      -math.pi * 0.1,
      math.pi * 0.35,
      false,
      Paint()
        ..color = const Color(0xFF00E5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Helmet
    final Paint helmetPaint = Paint()..color = const Color(0xFF0891B2);
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 6.5),
      -math.pi,
      math.pi,
      true,
      helmetPaint,
    );
    canvas.drawLine(Offset(head.dx - 2, head.dy), Offset(head.dx, head.dy + 5), Paint()..color = Colors.black..strokeWidth = 0.8);

    // Backpack on stickman's back (orange-red)
    final Offset backpackCenter = Offset(shoulder.dx - 9, (shoulder.dy + hip.dy) / 2 - 1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: backpackCenter, width: 10, height: 20),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFEF4444),
    );

    final Offset handlebar = Offset(headTubeTop.dx - 2, headTubeTop.dy - 5);
    canvas.drawLine(shoulder, handlebar, Paint()..color = Colors.white..strokeWidth = 2.2..strokeCap = StrokeCap.round);

    // Draw ambient light highlight on the rider when passing under a streetlight
    if (lightIntensity > 0) {
      canvas.drawCircle(
        head,
        14.0,
        Paint()
          ..color = Colors.yellow.withValues(alpha: lightIntensity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawRect(
        Rect.fromCenter(center: backpackCenter + const Offset(10, 0), width: 24, height: 40),
        Paint()
          ..color = Colors.yellow.withValues(alpha: lightIntensity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }

    // ── 5. Glassmorphic OLED Display Card (Top Right) ──
    final double oledX = w - 165.0;
    final double oledY = 20.0;
    final Rect oledScreen = Rect.fromLTWH(oledX, oledY, 140.0, 75.0);

    // Glassmorphic border glow
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledScreen, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    
    // OLED screen background
    canvas.drawRRect(RRect.fromRectAndRadius(oledScreen, const Radius.circular(8)), Paint()
      ..color = const Color(0xFF0A0F1D));
    
    // Draw pixel grid lines for retro look
    final Paint gridPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.02)
      ..strokeWidth = 0.5;
    for (double gx = oledX; gx < oledX + 140; gx += 4.0) {
      canvas.drawLine(Offset(gx, oledY), Offset(gx, oledY + 75), gridPaint);
    }
    for (double gy = oledY; gy < oledY + 75; gy += 4.0) {
      canvas.drawLine(Offset(oledX, gy), Offset(oledX + 140, gy), gridPaint);
    }
    
    // Border glow
    canvas.drawRRect(RRect.fromRectAndRadius(oledScreen, const Radius.circular(8)), Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Title bar
    canvas.drawRect(Rect.fromLTWH(oledX, oledY, 140, 16), Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.15));
    _drawLabel(canvas, 'SSD1306 Speedometer', Offset(oledX + 6, oledY + 3), 7.0, const Color(0xFF00E5FF));

    // RPM and Speed readings
    _drawLabel(canvas, 'RPM: ${rpm.toStringAsFixed(0)}', Offset(oledX + 10, oledY + 22), 9.0, Colors.white);
    final double kmh = rpm * 0.1128;
    _drawLabel(canvas, 'SPEED: ${kmh.toStringAsFixed(1)} km/h', Offset(oledX + 10, oledY + 36), 9.5, const Color(0xFF00E5FF));

    // Rotating mini bicycle wheel icon in the top right corner of the OLED!
    final Offset iconCenter = Offset(oledX + 120, oledY + 30);
    canvas.drawCircle(iconCenter, 8.0, Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.3)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    for (int i = 0; i < 4; i++) {
      final double spAngle = angle + (i * math.pi / 2.0);
      canvas.drawLine(
        iconCenter,
        Offset(iconCenter.dx + 8.0 * math.cos(spAngle), iconCenter.dy + 8.0 * math.sin(spAngle)),
        Paint()..color = const Color(0xFF00E5FF)..strokeWidth = 0.8,
      );
    }

    // Scrollable pulse waveform graph
    final Paint pulseTrackPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.1)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(oledX + 10, oledY + 58), Offset(oledX + 130, oledY + 58), pulseTrackPaint);

    final Path wavePath = Path()..moveTo(oledX + 10, oledY + 58);
    for (double sx = oledX + 10; sx <= oledX + 130; sx += 2.0) {
      final double relativeX = (sx - (oledX + 10)) / 120.0;
      // We simulate a pulse waveform that scrolls from right to left!
      final double pulsePhase = (angle / (2 * math.pi));
      final double distToPulse = (relativeX - pulsePhase).abs();
      double waveY = 0.0;
      if (distToPulse < 0.06 && rpm > 0) {
        // High spike
        waveY = math.sin((relativeX - pulsePhase) * math.pi / 0.06) * 12.0;
      } else {
        // High frequency ripple when wheel is turning
        waveY = rpm > 0 ? math.sin(sx * 0.4 + angle * 8.0) * 1.0 : 0.0;
      }
      wavePath.lineTo(sx, oledY + 58 - waveY);
    }
    canvas.drawPath(wavePath, Paint()..color = const Color(0xFF00E5FF)..style = PaintingStyle.stroke..strokeWidth = 1.2);
  }

  void _drawWheel(Canvas canvas, Offset center, double radius, double rotation) {
    // Tire & Rim
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF1E293B)..style = PaintingStyle.stroke..strokeWidth = 3.5);
    canvas.drawCircle(center, radius - 1.5, Paint()..color = const Color(0xFF64748B)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.drawCircle(center, 3.0, Paint()..color = const Color(0xFF475569));

    // Spokes with motion blur at higher speeds
    final Paint spokePaint = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 0.6;
    if (rpm < 25.0) {
      // Draw 8 sharp spokes
      for (int i = 0; i < 8; i++) {
        final double spAngle = rotation + (i * math.pi / 4.0);
        final double sx = center.dx + (radius - 2) * math.cos(spAngle);
        final double sy = center.dy + (radius - 2) * math.sin(spAngle);
        canvas.drawLine(center, Offset(sx, sy), spokePaint);
      }
    } else if (rpm < 65.0) {
      // Draw 16 low-opacity spokes (simulates basic motion blur)
      final Paint blurSpoke = spokePaint..color = const Color(0xFFCBD5E1).withValues(alpha: 0.35);
      for (int i = 0; i < 16; i++) {
        final double spAngle = rotation + (i * math.pi / 8.0);
        final double sx = center.dx + (radius - 2) * math.cos(spAngle);
        final double sy = center.dy + (radius - 2) * math.sin(spAngle);
        canvas.drawLine(center, Offset(sx, sy), blurSpoke);
      }
    } else {
      // Draw motion blurred arcs
      final Paint arcPaint = Paint()
        ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius - 4.0;
      canvas.drawCircle(center, radius / 2.0, arcPaint);
      
      // Draw 4 faint rotational streak highlights
      for (int i = 0; i < 4; i++) {
        final double spAngle = rotation + (i * math.pi / 2.0);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - 6.0),
          spAngle,
          0.4,
          false,
          Paint()..color = Colors.white.withValues(alpha: 0.35)..style = PaintingStyle.stroke..strokeWidth = 1.0,
        );
      }
    }
  }

  void _drawLeg(Canvas canvas, Offset hip, Offset bottomBracket, double crankAngle,
      double thighLen, double shinLen, double crankLen, {required bool isLeft}) {
    final double pedalX = bottomBracket.dx + crankLen * math.cos(crankAngle);
    final double pedalY = bottomBracket.dy + crankLen * math.sin(crankAngle);
    final Offset pedal = Offset(pedalX, pedalY);

    final Paint crankPaint = Paint()
      ..color = isLeft ? Colors.grey.shade800 : const Color(0xFF64748B)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(bottomBracket, pedal, crankPaint);
    canvas.drawLine(Offset(pedal.dx - 3, pedal.dy), Offset(pedal.dx + 3, pedal.dy), Paint()..color = Colors.black..strokeWidth = 1.2);

    final Offset hp = pedal - hip;
    final double d = hp.distance;

    double kneeX, kneeY;
    if (d >= thighLen + shinLen) {
      final Offset dir = hp / d;
      final Offset knee = hip + dir * thighLen;
      kneeX = knee.dx;
      kneeY = knee.dy;
    } else {
      final double cosBeta = (thighLen * thighLen + d * d - shinLen * shinLen) / (2.0 * thighLen * d);
      final double beta = math.acos(cosBeta.clamp(-1.0, 1.0));
      final double alpha = math.atan2(hp.dy, hp.dx);

      final double kneeAngle = alpha - beta;
      kneeX = hip.dx + thighLen * math.cos(kneeAngle);
      kneeY = hip.dy + thighLen * math.sin(kneeAngle);
    }
    final Offset knee = Offset(kneeX, kneeY);

    final Paint legPaint = Paint()
      ..color = isLeft ? Colors.white60 : Colors.white
      ..strokeWidth = isLeft ? 2.0 : 2.8
      ..strokeCap = StrokeCap.round;
    
    canvas.drawLine(hip, knee, legPaint);
    canvas.drawLine(knee, pedal, legPaint);
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_BicyclePainter old) =>
      old.angle != angle || old.rpm != rpm || old.magnetClose != magnetClose;
}

class _DoorScene extends StatelessWidget {
  final double personDistance;
  final double servoAngle;
  final bool humanDetected;

  const _DoorScene({
    required this.personDistance,
    required this.servoAngle,
    required this.humanDetected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;
      return ClipRect(
        child: CustomPaint(
          size: Size(w, h),
          painter: _DoorPainter(
            personDistance: personDistance,
            servoAngle: servoAngle,
            humanDetected: humanDetected,
          ),
        ),
      );
    });
  }
}

class _DoorPainter extends CustomPainter {
  final double personDistance;
  final double servoAngle;
  final bool humanDetected;

  _DoorPainter({
    required this.personDistance,
    required this.servoAngle,
    required this.humanDetected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // ── 1. Background sky & mall wall gradient ──
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Grid floor pattern (mall tiling)
    final Paint floorGridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    final double floorY = h * 0.75;
    canvas.drawRect(Rect.fromLTRB(0, floorY, w, h), Paint()..color = const Color(0xFF0F172A));
    canvas.drawLine(Offset(0, floorY), Offset(w, floorY), Paint()..color = const Color(0xFF38BDF8)..strokeWidth = 2.0);

    for (double x = 0; x < w; x += 30.0) {
      canvas.drawLine(Offset(x, floorY), Offset(x + (x - w/2) * 0.5, h), floorGridPaint);
    }
    for (double y = floorY; y < h; y += 15.0) {
      canvas.drawLine(Offset(0, y), Offset(w, y), floorGridPaint);
    }

    // ── 2. Draw mall storefront / glass frames ──
    final Paint metalFramePaint = Paint()
      ..color = const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    
    // Left glass pane wall
    final double leftWallX = w * 0.35;
    canvas.drawRect(Rect.fromLTRB(w * 0.05, h * 0.15, leftWallX, floorY), Paint()..color = Colors.cyan.withValues(alpha: 0.05));
    canvas.drawRect(Rect.fromLTRB(w * 0.05, h * 0.15, leftWallX, floorY), metalFramePaint);
    // Vertical frame lines
    canvas.drawLine(Offset(w * 0.18, h * 0.15), Offset(w * 0.18, floorY), metalFramePaint);

    // Right glass pane wall
    final double rightWallX = w * 0.65;
    canvas.drawRect(Rect.fromLTRB(rightWallX, h * 0.15, w * 0.95, floorY), Paint()..color = Colors.cyan.withValues(alpha: 0.05));
    canvas.drawRect(Rect.fromLTRB(rightWallX, h * 0.15, w * 0.95, floorY), metalFramePaint);
    canvas.drawLine(Offset(w * 0.8, h * 0.15), Offset(w * 0.8, floorY), metalFramePaint);

    // Top metal header beam
    canvas.drawRect(Rect.fromLTRB(w * 0.05, h * 0.12, w * 0.95, h * 0.15), Paint()..color = const Color(0xFF334155));
    canvas.drawRect(Rect.fromLTRB(w * 0.05, h * 0.12, w * 0.95, h * 0.15), metalFramePaint);

    // ── 3. Draw Sliding Glass Door ──
    final double openAmt = servoAngle / 90.0;
    final double doorWidth = rightWallX - leftWallX;
    final double doorShift = openAmt * doorWidth * 0.9;
    
    final Rect doorRect = Rect.fromLTWH(leftWallX + doorShift, h * 0.16, doorWidth, floorY - h * 0.16);
    
    canvas.drawRect(doorRect, Paint()..color = Colors.cyanAccent.withValues(alpha: 0.12));
    final Paint doorFramePaint = Paint()
      ..color = const Color(0xFF0EA5E9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRect(doorRect, doorFramePaint);

    final Paint decalPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(doorRect.left + doorWidth * 0.2, doorRect.top), Offset(doorRect.left + doorWidth * 0.2, doorRect.bottom), decalPaint);
    canvas.drawLine(Offset(doorRect.left + doorWidth * 0.8, doorRect.top), Offset(doorRect.left + doorWidth * 0.8, doorRect.bottom), decalPaint);
    final Rect handleRect = Rect.fromLTWH(doorRect.left + 8, doorRect.top + (doorRect.height * 0.4), 6, doorRect.height * 0.2);
    canvas.drawRRect(RRect.fromRectAndRadius(handleRect, const Radius.circular(3)), Paint()..color = Colors.white70);

    // ── 4. Small Sensor Bulb (Mounted above the door header) ──
    final Offset bulbPos = Offset(w * 0.5, h * 0.10);
    canvas.drawRect(Rect.fromCenter(center: bulbPos + const Offset(0, 3.5), width: 8.0, height: 3.0), Paint()..color = const Color(0xFF64748B));
    
    final Color bulbColor = humanDetected ? const Color(0xFF22D3EE) : const Color(0xFF475569);
    canvas.drawCircle(bulbPos, 4.5, Paint()..color = bulbColor);
    
    if (humanDetected) {
      canvas.drawCircle(
        bulbPos,
        10.0,
        Paint()
          ..color = const Color(0xFF22D3EE).withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(bulbPos + const Offset(-1.5, -1.5), 1.0, Paint()..color = Colors.white.withValues(alpha: 0.6));

    if (humanDetected) {
      final Paint conePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF22D3EE).withValues(alpha: 0.2), Colors.transparent],
        ).createShader(Rect.fromLTRB(w * 0.35, bulbPos.dy, w * 0.65, floorY));
      
      final Path conePath = Path()
        ..moveTo(bulbPos.dx, bulbPos.dy)
        ..lineTo(w * 0.25, floorY)
        ..lineTo(w * 0.75, floorY)
        ..close();
      canvas.drawPath(conePath, conePaint);
    }

    // ── 5. Human Stickman (Walking shopper) ──
    final double humanX = w * 0.08 + (1.0 - (personDistance / 10.0)) * (leftWallX - w * 0.12);
    final double humanY = floorY - 35;
    
    final Paint stickmanBodyPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final Offset head = Offset(humanX, humanY - 26);
    final Offset neck = Offset(humanX, humanY - 20);
    final Offset hip = Offset(humanX, humanY - 8);

    canvas.drawCircle(head, 5, Paint()..color = Colors.white);
    canvas.drawLine(neck, hip, stickmanBodyPaint);

    // Draw animated legs walking (based on distance mod for swing)
    final double swing = math.sin((10.0 - personDistance) * 3.0);
    final Offset leftKnee = Offset(humanX - 5 + swing * 4, humanY + 4);
    final Offset leftFoot = Offset(humanX - 7 + swing * 6, floorY);
    
    final Offset rightKnee = Offset(humanX + 4 - swing * 4, humanY + 4);
    final Offset rightFoot = Offset(humanX + 6 - swing * 6, floorY);

    canvas.drawLine(hip, leftKnee, stickmanBodyPaint);
    canvas.drawLine(leftKnee, leftFoot, stickmanBodyPaint);

    canvas.drawLine(hip, rightKnee, stickmanBodyPaint);
    canvas.drawLine(rightKnee, rightFoot, stickmanBodyPaint);

    // Draw arms carrying shopping bags!
    final Offset shoulder = Offset(humanX, humanY - 18);
    // Left hand holding a bag
    final Offset leftHand = Offset(humanX - 10, humanY - 8);
    canvas.drawLine(shoulder, leftHand, stickmanBodyPaint);
    // Draw shopping bag A
    canvas.drawRect(Rect.fromLTWH(leftHand.dx - 4, leftHand.dy + 2, 8, 10), Paint()..color = Colors.amber);
    canvas.drawPath(
      Path()
        ..moveTo(leftHand.dx - 2, leftHand.dy + 2)
        ..quadraticBezierTo(leftHand.dx, leftHand.dy - 2, leftHand.dx + 2, leftHand.dy + 2),
      Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0,
    );

    // Right hand holding a bag
    final Offset rightHand = Offset(humanX + 10, humanY - 8);
    canvas.drawLine(shoulder, rightHand, stickmanBodyPaint);
    // Draw shopping bag B
    canvas.drawRect(Rect.fromLTWH(rightHand.dx - 4, rightHand.dy + 2, 8, 10), Paint()..color = Colors.redAccent);
    canvas.drawPath(
      Path()
        ..moveTo(rightHand.dx - 2, rightHand.dy + 2)
        ..quadraticBezierTo(rightHand.dx, rightHand.dy - 2, rightHand.dx + 2, rightHand.dy + 2),
      Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0,
    );

    // Draw welcome sign on left glass
    _drawLabel(canvas, 'WELCOME\nTO THE MALL', Offset(w * 0.18, h * 0.35), 7.5, Colors.cyanAccent.withValues(alpha: 0.7), align: TextAlign.center);
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color, {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    tp.paint(canvas, align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos);
  }

  @override
  bool shouldRepaint(_DoorPainter old) =>
      old.personDistance != personDistance ||
      old.servoAngle != servoAngle ||
      old.humanDetected != humanDetected;
}

// ════════════════════════════════════════════════════════════════════════════
//  _FanScene & _FanPainter for Level 16 Simulation
// ════════════════════════════════════════════════════════════════════════════
class _FanScene extends StatelessWidget {
  final double speedValue;
  final double encoderAngle;
  final double fanAngle;
  final VoidCallback onRotateLeft;
  final VoidCallback onRotateRight;

  const _FanScene({
    required this.speedValue,
    required this.encoderAngle,
    required this.fanAngle,
    required this.onRotateLeft,
    required this.onRotateRight,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return GestureDetector(
        onPanUpdate: (details) {
          if (details.localPosition.dx < w * 0.5) {
            if (details.delta.dx > 1.2) {
              onRotateRight();
            } else if (details.delta.dx < -1.2) {
              onRotateLeft();
            }
          }
        },
        child: ClipRect(
          child: CustomPaint(
            size: Size(w, h),
            painter: _FanPainter(
              speedValue: speedValue,
              encoderAngle: encoderAngle,
              fanAngle: fanAngle,
            ),
          ),
        ),
      );
    });
  }
}

class _FanPainter extends CustomPainter {
  final double speedValue;
  final double encoderAngle;
  final double fanAngle;

  const _FanPainter({
    required this.speedValue,
    required this.encoderAngle,
    required this.fanAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // ── 1. Background wall and floor ──
    final Paint wallPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), wallPaint);

    // Workbench table top
    final double floorY = h * 0.75;
    final Rect floorRect = Rect.fromLTRB(0, floorY, w, h);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ).createShader(floorRect),
    );
    // Draw wood border line
    canvas.drawLine(
      Offset(0, floorY),
      Offset(w, floorY),
      Paint()..color = const Color(0xFFEC4899)..strokeWidth = 2.5,
    );

    // ── 2. Component coordinates ──
    final double cx = w / 2;
    final double motorX = cx + 110.0;
    final double motorY = floorY - 60.0;
    final double encX = cx - 120.0;
    final double encY = floorY - 50.0;
    final Offset axlePos = Offset(14.0, 47.0);

    // ── 3. Draw Single Thick Connection Cable from Box to Fan ──
    final Path cablePath = Path()
      ..moveTo(cx + 40, floorY - 48) // exit right side of project box
      ..quadraticBezierTo(cx + 80, floorY - 20, motorX + axlePos.dx + 8, floorY - 12); // connect to stand base
    canvas.drawPath(
      cablePath,
      Paint()
        ..color = const Color(0xFF475569) // thick sleeve color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      cablePath,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // ── 4. Draw Project Box (Enclosure housing L298N, battery, and wiring) ──
    final Rect boxRect = Rect.fromLTWH(cx - 180, floorY - 90, 220, 85);
    // Draw box shadow
    canvas.drawRRect(RRect.fromRectAndRadius(boxRect.translate(0, 4), const Radius.circular(8)), Paint()..color = Colors.black45..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    // Draw brushed aluminum/dark grey box body
    final Shader boxShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0F172A)],
    ).createShader(boxRect);
    canvas.drawRRect(RRect.fromRectAndRadius(boxRect, const Radius.circular(8)), Paint()..shader = boxShader);
    // Silver border
    canvas.drawRRect(
      RRect.fromRectAndRadius(boxRect, const Radius.circular(8)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // ── 5. Draw Rotary Encoder Knob on Front Panel ──
    final Offset knobCenter = Offset(cx - 120, floorY - 48);
    final Paint dialMarkPaint = Paint()..color = Colors.white10..style = PaintingStyle.stroke..strokeWidth = 1.0;
    canvas.drawCircle(knobCenter, 22.0, dialMarkPaint);
    
    _drawLabel(canvas, 'MIN', knobCenter + const Offset(-25, 20), 6.0, Colors.white38);
    _drawLabel(canvas, 'MAX', knobCenter + const Offset(12, 20), 6.0, Colors.white38);
    _drawLabel(canvas, 'SPEED CTRL', knobCenter + const Offset(-30, -32), 6.5, Colors.white70);
    
    canvas.drawCircle(knobCenter, 16.0, Paint()..color = const Color(0xFF64748B));
    canvas.drawCircle(knobCenter, 16.0, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(knobCenter, 13.0, Paint()..color = const Color(0xFF1E293B));
    
    canvas.save();
    canvas.translate(knobCenter.dx, knobCenter.dy);
    canvas.rotate(encoderAngle);
    canvas.drawCircle(const Offset(0, -9.0), 2.0, Paint()..color = const Color(0xFFEC4899));
    canvas.restore();

    // ── 6. Draw Mini Status OLED screen on Front Panel ──
    final Rect dispRect = Rect.fromLTWH(cx - 58, floorY - 70, 75, 40);
    canvas.drawRRect(RRect.fromRectAndRadius(dispRect, const Radius.circular(4)), Paint()..color = const Color(0xFF060C14));
    canvas.drawRRect(
      RRect.fromRectAndRadius(dispRect, const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFFEC4899).withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    
    final double pct = (speedValue / 255.0) * 100;
    _drawLabel(canvas, 'OLED PANEL:', Offset(cx - 53, floorY - 65), 5.5, const Color(0xFFEC4899));
    _drawLabel(canvas, pct > 0 ? 'SPINNING' : 'IDLE', Offset(cx - 53, floorY - 55), 6.5, pct > 0 ? Colors.greenAccent : Colors.redAccent);
    _drawLabel(canvas, 'SPEED: ${pct.toStringAsFixed(0)}%', Offset(cx - 53, floorY - 44), 6.0, Colors.white70);

    // Power LED Indicator
    final Offset ledPos = Offset(cx + 26, floorY - 72);
    canvas.drawCircle(ledPos, 2.5, Paint()..color = Colors.greenAccent);
    canvas.drawCircle(ledPos, 5.0, Paint()..color = Colors.greenAccent.withValues(alpha: 0.3)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    _drawLabel(canvas, 'PWR', Offset(ledPos.dx - 18, ledPos.dy - 3), 5.5, Colors.white38);

    // ── 7. Draw Stand Base and Fan head cylinder (BO motor is inside) ──
    canvas.save();
    canvas.translate(motorX, motorY);

    final Rect motorCover = Rect.fromLTWH(axlePos.dx - 22, axlePos.dy - 12, 30, 24);
    canvas.drawRRect(RRect.fromRectAndRadius(motorCover, const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
    canvas.drawRRect(RRect.fromRectAndRadius(motorCover, const Radius.circular(4)), Paint()..color = const Color(0xFF1E293B)..style = PaintingStyle.stroke);



    // Silver axle shaft extending to the right
    canvas.drawRect(Rect.fromLTWH(axlePos.dx - 6, axlePos.dy - 3, 14, 6), Paint()..color = const Color(0xFF94A3B8));

    // Stand base for table fan
    final Paint standPaint = Paint()..color = const Color(0xFF475569)..strokeWidth = 6.0;
    canvas.drawLine(Offset(axlePos.dx + 8, axlePos.dy), Offset(axlePos.dx + 8, floorY - motorY - 6), standPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(axlePos.dx - 10, floorY - motorY - 8, 36, 8), const Radius.circular(2)),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Fan Blade visual center
    final Offset fanCx = Offset(axlePos.dx + 8, axlePos.dy);
    final double fanRadius = 45.0;

    // Safety cage back disc
    canvas.drawCircle(fanCx, fanRadius, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(
      fanCx,
      fanRadius,
      Paint()
        ..color = speedValue > 0 ? const Color(0xFFEC4899).withValues(alpha: 0.8) : const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Draw active motion blur disk
    if (speedValue > 0) {
      canvas.drawCircle(
        fanCx,
        fanRadius * 0.92,
        Paint()
          ..color = const Color(0xFFEC4899).withValues(alpha: 0.12 + 0.12 * (speedValue / 255.0))
          ..style = PaintingStyle.fill,
      );
    }

    // Static grill lines
    final Paint grillPaint = Paint()..color = const Color(0xFF334155)..strokeWidth = 0.8;
    for (int i = 0; i < 8; i++) {
      final double rot = i * math.pi / 4;
      canvas.drawLine(
        fanCx,
        Offset(fanCx.dx + math.cos(rot) * fanRadius, fanCx.dy + math.sin(rot) * fanRadius),
        grillPaint,
      );
    }

    // Save canvas, rotate around fanCx to draw blades
    canvas.save();
    canvas.translate(fanCx.dx, fanCx.dy);
    canvas.rotate(fanAngle);

    final Paint bladePaint = Paint()
      ..color = speedValue > 0 ? const Color(0xFFEC4899) : const Color(0xFF64748B)
      ..style = PaintingStyle.fill;

    // Draw 3 fan blades
    for (int i = 0; i < 3; i++) {
      final double baseAngle = i * (2 * math.pi / 3);
      final Path bladePath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(
          math.cos(baseAngle + 0.35) * fanRadius * 0.8,
          math.sin(baseAngle + 0.35) * fanRadius * 0.8,
          math.cos(baseAngle) * fanRadius * 0.95,
          math.sin(baseAngle) * fanRadius * 0.95,
        )
        ..quadraticBezierTo(
          math.cos(baseAngle - 0.25) * fanRadius * 0.6,
          math.sin(baseAngle - 0.25) * fanRadius * 0.6,
          0, 0,
        );
      canvas.drawPath(bladePath, bladePaint);
    }

    canvas.restore(); // restore from blade rotation

    // Front center cap of the fan
    canvas.drawCircle(fanCx, 6.0, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawCircle(fanCx, 6.0, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Wind Blowing Currents and Particles when Fan is active
    if (speedValue > 0) {
      final double speedRatio = speedValue / 255.0;
      final Paint windPaint = Paint()
        ..color = const Color(0xFF22D3EE).withValues(alpha: 0.08 + 0.15 * speedRatio)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 3; i++) {
        final double waveProgress = ((fanAngle / (2 * math.pi)) + (i / 3.0)) % 1.0;
        final Path windPath = Path();
        final double startX = fanCx.dx - 35.0 - (waveProgress * 110.0);
        final double startY = fanCx.dy - 20.0 + (i * 20.0);
        
        windPath.moveTo(startX, startY);
        // Soft wave drift
        windPath.quadraticBezierTo(
          startX - 20.0, startY + 6.0 * math.sin(fanAngle * 2.0 + i),
          startX - 40.0, startY
        );
        canvas.drawPath(windPath, windPaint);
      }

      // Floating wind particles
      final Paint particlePaint = Paint()..style = PaintingStyle.fill;
      for (int i = 0; i < 6; i++) {
        final double t = ((fanAngle / (2 * math.pi)) + (i / 6.0)) % 1.0;
        final double px = fanCx.dx - 35.0 - (t * 180.0);
        final double py = fanCx.dy - 25.0 + (i * 10.0) + 5.0 * math.sin(fanAngle * 3.0 + i);
        final double pOpacity = (1.0 - t).clamp(0.0, 1.0);
        
        canvas.drawCircle(
          Offset(px, py),
          1.5 + (1.0 - t) * 2.0,
          particlePaint..color = const Color(0xFF22D3EE).withValues(alpha: pOpacity * (0.1 + 0.3 * speedRatio)),
        );
      }
    }

    canvas.restore(); // restore from motor translate
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(_FanPainter old) =>
      old.speedValue != speedValue || old.encoderAngle != encoderAngle || old.fanAngle != fanAngle;
}

class _RotaryDialKnob extends StatefulWidget {
  final double value; // 0.0 to 1.0
  final ValueChanged<double> onChanged;
  const _RotaryDialKnob({required this.value, required this.onChanged});

  @override
  State<_RotaryDialKnob> createState() => _RotaryDialKnobState();
}

class _RotaryDialKnobState extends State<_RotaryDialKnob> {
  double _startAngle = 0.0;
  double _startValue = 0.0;

  @override
  Widget build(BuildContext context) {
    const double radius = 45.0; // 90px diameter
    return GestureDetector(
      onPanStart: (details) {
        const center = Offset(radius, radius);
        final pos = details.localPosition - center;
        _startAngle = math.atan2(pos.dy, pos.dx);
        _startValue = widget.value;
      },
      onPanUpdate: (details) {
        const center = Offset(radius, radius);
        final pos = details.localPosition - center;
        final currentAngle = math.atan2(pos.dy, pos.dx);
        
        double diff = currentAngle - _startAngle;
        while (diff < -math.pi) {
          diff += 2 * math.pi;
        }
        while (diff > math.pi) {
          diff -= 2 * math.pi;
        }

        const double sensitivity = 1.5 * math.pi;
        final double deltaValue = diff / sensitivity;
        final double newValue = (_startValue + deltaValue).clamp(0.0, 1.0);
        widget.onChanged(newValue);
      },
      child: CustomPaint(
        size: const Size(radius * 2, radius * 2),
        painter: _RotaryKnobPainter(value: widget.value),
      ),
    );
  }
}

class _RotaryKnobPainter extends CustomPainter {
  final double value; // 0.0 to 1.0
  const _RotaryKnobPainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double radius = size.width / 2;

    // Bevel
    canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = Colors.white10..style = PaintingStyle.stroke..strokeWidth = 2);

    // Active track
    final double startAngle = -math.pi * 1.25;
    final double sweepAngle = math.pi * 1.5;
    final Rect arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: radius - 5);
    canvas.drawArc(
      arcRect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      arcRect,
      startAngle,
      sweepAngle * value,
      false,
      Paint()
        ..color = const Color(0xFFEC4899)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2),
    );

    // Metallic face
    final Offset knobCenter = Offset(cx, cy);
    final double knobRadius = radius - 10;
    canvas.drawCircle(
      knobCenter,
      knobRadius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF475569), Color(0xFF0F172A)],
        ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius)),
    );

    // Pointer line
    final double currentAngle = startAngle + sweepAngle * value;
    final double px = cx + math.cos(currentAngle) * (knobRadius - 8);
    final double py = cy + math.sin(currentAngle) * (knobRadius - 8);
    canvas.drawLine(
      knobCenter,
      Offset(px, py),
      Paint()
        ..color = const Color(0xFFEC4899)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Silver cap
    canvas.drawCircle(knobCenter, 8, Paint()..color = const Color(0xFF94A3B8));
  }

  @override
  bool shouldRepaint(_RotaryKnobPainter old) => old.value != value;
}

class _KitchenScene extends StatelessWidget {
  final double gasLevel;
  final bool gasDetected;
  final double tick;

  const _KitchenScene({
    required this.gasLevel,
    required this.gasDetected,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _KitchenPainter(
            gasLevel: gasLevel,
            gasDetected: gasDetected,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _KitchenPainter extends CustomPainter {
  final double gasLevel;
  final bool gasDetected;
  final double tick;

  const _KitchenPainter({
    required this.gasLevel,
    required this.gasDetected,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Draw kitchen wall background (Dark evening slate kitchen)
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF2C3E50), Color(0xFF1A252F)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Subtle wall tile lines
    final Paint tilePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1.5;
    for (double x = 40; x < w; x += 60) {
      canvas.drawLine(Offset(x, 0), Offset(x, h * 0.70), tilePaint);
    }
    for (double y = 40; y < h * 0.70; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(w, y), tilePaint);
    }

    // 2. Stove Granite Countertop (Grey)
    final double counterY = h * 0.70;
    final Rect counterRect = Rect.fromLTWH(0, counterY, w, h - counterY);
    final Paint counterPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF334155), Color(0xFF1E293B)],
      ).createShader(counterRect);
    canvas.drawRect(counterRect, counterPaint);
    
    // Countertop top edge highlight
    canvas.drawLine(
      Offset(0, counterY),
      Offset(w, counterY),
      Paint()..color = const Color(0xFF64748B)..strokeWidth = 3,
    );

    // 3. LPG Gas Cylinder (Red/Orange steel cylinder standing on the left floor)
    final double cylinderW = 60.0;
    final double cylinderH = 110.0;
    final double cylinderX = w * 0.12;
    final double cylinderY = h - cylinderH - 10;
    final Rect cylinderRect = Rect.fromLTWH(cylinderX, cylinderY, cylinderW, cylinderH);

    // Cylinder body
    canvas.drawRRect(
      RRect.fromRectAndRadius(cylinderRect, const Radius.circular(16)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFEF4444), Color(0xFFB91C1C), Color(0xFF7F1D1D)],
        ).createShader(cylinderRect),
    );

    // Cylinder shroud / guard ring (Top)
    final Rect shroudRect = Rect.fromLTWH(cylinderX + 10, cylinderY - 14, cylinderW - 20, 14);
    canvas.drawRRect(
      RRect.fromRectAndCorners(shroudRect, topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
      Paint()..color = const Color(0xFF991B1B),
    );
    // Cutout in shroud
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cylinderX + 18, cylinderY - 10, cylinderW - 36, 6), const Radius.circular(2)),
      Paint()..color = const Color(0xFF1A252F),
    );

    // Cylinder base ring (Bottom)
    final Rect baseRingRect = Rect.fromLTWH(cylinderX + 6, cylinderY + cylinderH - 8, cylinderW - 12, 8);
    canvas.drawRRect(
      RRect.fromRectAndCorners(baseRingRect, bottomLeft: const Radius.circular(2), bottomRight: const Radius.circular(2)),
      Paint()..color = const Color(0xFF7F1D1D),
    );

    // Cylinder middle weld line
    canvas.drawLine(
      Offset(cylinderX, cylinderY + cylinderH * 0.5),
      Offset(cylinderX + cylinderW, cylinderY + cylinderH * 0.5),
      Paint()..color = const Color(0xFF991B1B)..strokeWidth = 2,
    );

    // LPG text stencil
    _drawLabel(canvas, 'L P G', Offset(cylinderX + cylinderW / 2, cylinderY + 35), 11, Colors.white30, align: TextAlign.center);
    _drawLabel(canvas, '14.2 kg', Offset(cylinderX + cylinderW / 2, cylinderY + 52), 7.5, Colors.white24, align: TextAlign.center);

    // Brass regulator valve at the top center
    final Offset regulatorPos = Offset(cylinderX + cylinderW / 2, cylinderY - 4);
    canvas.drawRect(Rect.fromCenter(center: regulatorPos, width: 14, height: 8), Paint()..color = const Color(0xFFD97706));
    canvas.drawCircle(regulatorPos - const Offset(0, 6), 5, Paint()..color = const Color(0xFFD97706));

    // 4. Gas Hose (Flexible gray tube from regulator going to the stove)
    final double stoveX = w * 0.45;
    final double stoveY = counterY - 10;
    
    final Path hosePath = Path()
      ..moveTo(regulatorPos.dx + 4, regulatorPos.dy - 4)
      ..cubicTo(
        regulatorPos.dx + 40, regulatorPos.dy - 10,
        stoveX - 60, stoveY + 30,
        stoveX - 10, stoveY + 10,
      );
    
    // Draw hose
    canvas.drawPath(
      hosePath,
      Paint()
        ..color = const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      hosePath,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // 5. Gas Stove (Modern black glass cooktop + burners)
    final double stoveW = w * 0.46;
    final double stoveH = 14.0;
    final Rect stoveRect = Rect.fromLTWH(stoveX, counterY - stoveH, stoveW, stoveH);
    
    // Glass top base
    canvas.drawRRect(
      RRect.fromRectAndCorners(stoveRect, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRect(
      Rect.fromLTWH(stoveX, counterY - 4, stoveW, 4),
      Paint()..color = const Color(0xFF0F172A),
    );

    // Small stove knobs on front panel
    final Paint knobPaint = Paint()..color = const Color(0xFF94A3B8);
    canvas.drawCircle(Offset(stoveX + stoveW * 0.3, counterY - 7), 3, knobPaint);
    canvas.drawCircle(Offset(stoveX + stoveW * 0.7, counterY - 7), 3, knobPaint);

    // Burners (Left & Right)
    final double leftBurnerCx = stoveX + stoveW * 0.3;
    final double rightBurnerCx = stoveX + stoveW * 0.7;
    final double burnerY = counterY - stoveH;

    void drawBurner(double bx) {
      canvas.drawRect(Rect.fromCenter(center: Offset(bx, burnerY - 3), width: 34, height: 6), Paint()..color = const Color(0xFF475569));
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(bx, burnerY - 8), width: 20, height: 4),
          topLeft: const Radius.circular(2), topRight: const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF0F172A),
      );
      canvas.drawRect(Rect.fromCenter(center: Offset(bx, burnerY - 6), width: 22, height: 2), Paint()..color = const Color(0xFFD97706));
    }
    
    drawBurner(leftBurnerCx);
    drawBurner(rightBurnerCx);

    // 6. Kitchen stove fire burner animation (Blue flames on left burner showing it is active)
    final double flameTick = (tick * 2 * math.pi);
    final RandomFlame randomFlame = RandomFlame(flameTick);
    
    final Paint flamePaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    final Paint flameCorePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.95)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 5; i++) {
      final double fx = leftBurnerCx - 14 + (i * 7.0);
      final double fHeight = 12.0 + randomFlame.nextHeight(i) * 6.0;
      final double fWidth = 4.0;
      final double fy = burnerY - 8;

      final Path fPath = Path()
        ..moveTo(fx - fWidth, fy)
        ..quadraticBezierTo(fx, fy - fHeight * 0.4, fx + randomFlame.nextSway(i) * 3, fy - fHeight)
        ..quadraticBezierTo(fx + fWidth * 0.5, fy - fHeight * 0.4, fx + fWidth, fy)
        ..close();
      canvas.drawPath(fPath, flamePaint);

      final Path fcPath = Path()
        ..moveTo(fx - fWidth * 0.4, fy)
        ..quadraticBezierTo(fx, fy - fHeight * 0.3, fx, fy - fHeight * 0.6)
        ..quadraticBezierTo(fx + fWidth * 0.2, fy - fHeight * 0.3, fx + fWidth * 0.4, fy)
        ..close();
      canvas.drawPath(fcPath, flameCorePaint);
    }

    // 7. MQ-2 Gas Sensor on the wall
    final double sensorX = w * 0.76;
    final double sensorY = h * 0.30;
    final double sensorW = 40.0;
    final double sensorH = 32.0;
    final Rect sensorRect = Rect.fromLTWH(sensorX, sensorY, sensorW, sensorH);

    // MQ-2 PCB (Steel Blue)
    canvas.drawRRect(
      RRect.fromRectAndRadius(sensorRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF0F2537),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sensorRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF1E293B)..style = PaintingStyle.stroke..strokeWidth = 1,
    );

    // Metal Dome Sensor in middle
    canvas.drawCircle(Offset(sensorX + sensorW - 12, sensorY + 16), 10, Paint()..color = const Color(0xFF64748B));
    canvas.drawCircle(Offset(sensorX + sensorW - 12, sensorY + 16), 8, Paint()..color = const Color(0xFF94A3B8));
    canvas.drawCircle(Offset(sensorX + sensorW - 12, sensorY + 16), 4, Paint()..color = const Color(0xFF475569));

    // Status LEDs on the sensor
    canvas.drawCircle(Offset(sensorX + 8, sensorY + 10), 1.8, Paint()..color = Colors.redAccent);
    canvas.drawCircle(
      Offset(sensorX + 8, sensorY + 22),
      1.8,
      Paint()
        ..color = gasDetected
            ? const Color(0xFF22C55E)
            : const Color(0xFF166534),
      );
    if (gasDetected) {
      canvas.drawCircle(
        Offset(sensorX + 8, sensorY + 22),
        3.5,
        Paint()
          ..color = const Color(0xFF22C55E).withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    
    _drawLabel(canvas, 'MQ-2', Offset(sensorX + 16, sensorY + 2), 5.5, Colors.white70);

    // 8. Warning Buzzer on the wall (Black round cylinder)
    final double buzzerCx = w * 0.88;
    final double buzzerCy = h * 0.30;
    final double buzzerR = 15.0;
    canvas.drawCircle(Offset(buzzerCx, buzzerCy), buzzerR, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(buzzerCx, buzzerCy), buzzerR, Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(Offset(buzzerCx, buzzerCy), 5, Paint()..color = Colors.black);
    _drawLabel(canvas, 'BUZZ', Offset(buzzerCx, buzzerCy + 18), 5.5, Colors.white38, align: TextAlign.center);

    // Sound ripples if gas detected
    if (gasDetected) {
      final Paint ripplePaint = Paint()
        ..color = Colors.redAccent.withValues(alpha: (1.0 - (tick % 1.0)).clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      
      final double r1 = buzzerR + (tick % 1.0) * 20.0;
      canvas.drawCircle(Offset(buzzerCx, buzzerCy), r1, ripplePaint);

      final double r2 = buzzerR + ((tick + 0.5) % 1.0) * 20.0;
      canvas.drawCircle(Offset(buzzerCx, buzzerCy), r2, ripplePaint);
    }

    // 9. Rising Gas Leak Cloud
    if (gasLevel > 40.0) {
      final double gasIntensity = (gasLevel - 40.0) / 50.0;
      
      final Paint smokePaint = Paint()
        ..color = const Color(0xFFA1A1AA).withValues(alpha: 0.15 * gasIntensity);
      
      final double baseLineY = regulatorPos.dy - 10;
      final double startX = regulatorPos.dx;

      for (int i = 0; i < 4; i++) {
        final double puffProgress = ((tick + (i * 0.25)) % 1.0);
        
        final double puffY = baseLineY - (puffProgress * 90.0);
        final double puffX = startX + math.sin(puffProgress * 3 * math.pi) * 15.0;
        final double puffRadius = 12.0 + (puffProgress * 16.0);

        canvas.drawCircle(Offset(puffX, puffY), puffRadius, smokePaint);
        canvas.drawCircle(Offset(puffX - 8, puffY + 4), puffRadius * 0.8, smokePaint);
        canvas.drawCircle(Offset(puffX + 8, puffY + 2), puffRadius * 0.8, smokePaint);
      }
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color,
      {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(_KitchenPainter old) =>
      old.gasLevel != gasLevel || old.gasDetected != gasDetected || old.tick != tick;
}

class RandomFlame {
  final double seed;
  RandomFlame(this.seed);

  double nextHeight(int index) {
    return (math.sin(seed + (index * 1.3)) + 1.0) / 2.0;
  }

  double nextSway(int index) {
    return math.cos(seed * 1.5 + (index * 0.8));
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  _BedroomScene & _BedroomPainter for Level 4 Simulation
// ════════════════════════════════════════════════════════════════════════════

class _BedroomScene extends StatelessWidget {
  final bool touchPressed;
  final bool lampOn;
  final ValueChanged<bool> onTouchChanged;
  final double tick;

  const _BedroomScene({
    required this.touchPressed,
    required this.lampOn,
    required this.onTouchChanged,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return GestureDetector(
        onTapDown: (details) {
          final localPos = details.localPosition;
          if (_isTouchPad(localPos, Size(w, h))) {
            onTouchChanged(true);
          }
        },
        onTapUp: (_) {
          onTouchChanged(false);
        },
        onTapCancel: () {
          onTouchChanged(false);
        },
        child: ClipRect(
          child: CustomPaint(
            painter: _BedroomPainter(
              touchPressed: touchPressed,
              lampOn: lampOn,
              tick: tick,
            ),
            size: Size(w, h),
          ),
        ),
      );
    });
  }

  bool _isTouchPad(Offset localPos, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double tableY = h * 0.68;
    final double tableLeft = w * 0.45;
    final double tableWidth = w * 0.90 - tableLeft;
    final double padX = tableLeft + tableWidth * 0.72; // EXACT matches painter placement
    final double padY = tableY - 5;
    
    // Very generous hitbox for easy touch on desktop/mobile (120x80)
    final Rect hitBox = Rect.fromCenter(center: Offset(padX, padY), width: 120, height: 80);
    return hitBox.contains(localPos);
  }
}

class _BedroomPainter extends CustomPainter {
  final bool touchPressed;
  final bool lampOn;
  final double tick;

  const _BedroomPainter({
    required this.touchPressed,
    required this.lampOn,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Draw cozy dark bedroom wall background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final double tableY = h * 0.68;
    final double lampCx = w * 0.65;
    final double bulbCy = tableY - 80;

    // If lamp is ON, draw a soft radial light splash on the wall behind
    if (lampOn) {
      final Paint ambientPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.amber.withValues(alpha: 0.22),
            Colors.amber.withValues(alpha: 0.05),
            Colors.transparent
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(lampCx, bulbCy), radius: w * 0.55));
      canvas.drawCircle(Offset(lampCx, bulbCy), w * 0.55, ambientPaint);
    }

    // 2. Draw Bed on the left side
    final double headboardW = w * 0.06;
    final double bedEndX = w * 0.38;
    
    // Headboard
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(4, tableY - 60, headboardW, h - (tableY - 60) + 10),
        topRight: const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF2E251E), // wood
    );
    // Headboard highlights
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(4, tableY - 60, headboardW, 6),
        topRight: const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF4E3D31),
    );

    // Bed base mattress structure
    final Rect bedRect = Rect.fromLTWH(4 + headboardW, tableY + 30, bedEndX - (4 + headboardW), h - (tableY + 30) + 10);
    canvas.drawRect(
      bedRect,
      Paint()..color = const Color(0xFF111827), // deep under bed shadow
    );

    // Teal Bed Sheets
    final Rect sheetRect = Rect.fromLTWH(4 + headboardW, tableY + 10, bedEndX - (4 + headboardW), h - (tableY + 10));
    final Paint sheetPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F766E), Color(0xFF115E59)],
      ).createShader(sheetRect);
    canvas.drawRRect(
      RRect.fromRectAndCorners(sheetRect, topLeft: const Radius.circular(10)),
      sheetPaint,
    );

    // Bed sheets illumination overlay when lamp is ON
    if (lampOn) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(sheetRect, topLeft: const Radius.circular(10)),
        Paint()
          ..shader = RadialGradient(
            colors: [Colors.amber.withValues(alpha: 0.15), Colors.transparent],
          ).createShader(Rect.fromCircle(center: Offset(lampCx, bulbCy), radius: w * 0.45)),
      );
    }

    // Pillow
    final RRect pillowRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(4 + headboardW + 12, tableY - 4, w * 0.14, 20),
      const Radius.circular(6),
    );
    canvas.drawRRect(pillowRRect, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawRRect(pillowRRect, Paint()..color = const Color(0xFFCBD5E1)..style = PaintingStyle.stroke..strokeWidth = 1);
    if (lampOn) {
      canvas.drawRRect(
        pillowRRect,
        Paint()..color = Colors.amber.withValues(alpha: 0.08),
      );
    }

    // 3. Draw Bedside Nightstand / Table
    final double tableLeft = w * 0.45;
    final double tableRight = w * 0.90;
    final double tableWidth = tableRight - tableLeft;
    final Rect tableTopRect = Rect.fromLTWH(tableLeft, tableY, tableWidth, 12);
    
    // Draw table top board
    canvas.drawRRect(
      RRect.fromRectAndRadius(tableTopRect, const Radius.circular(2)),
      Paint()..color = const Color(0xFF3E3227), // walnut wood top
    );
    // Highlight edge
    canvas.drawLine(
      Offset(tableLeft, tableY),
      Offset(tableRight, tableY),
      Paint()..color = const Color(0xFF5E4D3E)..strokeWidth = 2,
    );

    // Cabinet body under the table
    final Rect cabRect = Rect.fromLTWH(tableLeft + 12, tableY + 12, tableWidth - 24, h - (tableY + 12));
    canvas.drawRect(
      cabRect,
      Paint()..color = const Color(0xFF251C15), // cabinet body wood
    );

    // Drawer line
    final double drawerY = tableY + 12 + 40;
    canvas.drawLine(
      Offset(tableLeft + 12, drawerY),
      Offset(tableRight - 12, drawerY),
      Paint()..color = const Color(0xFF1E1510)..strokeWidth = 2,
    );
    // Drawer handles
    final Rect handleRect1 = Rect.fromLTWH(tableLeft + tableWidth / 2 - 12, tableY + 28, 24, 6);
    canvas.drawRRect(RRect.fromRectAndRadius(handleRect1, const Radius.circular(2)), Paint()..color = const Color(0xFFD97706)); // gold handle
    
    // Table legs
    canvas.drawRect(Rect.fromLTWH(tableLeft + 2, tableY + 12, 10, h - (tableY + 12)), Paint()..color = const Color(0xFF1E1510));
    canvas.drawRect(Rect.fromLTWH(tableRight - 12, tableY + 12, 10, h - (tableY + 12)), Paint()..color = const Color(0xFF1E1510));

    // 4. Draw Relay Module (Glassmorphic box on the wall)
    final double relayX = w * 0.16;
    final double relayY = tableY - 165;
    final double relayW = 100;
    final double relayH = 80;
    final Rect relayRect = Rect.fromLTWH(relayX, relayY, relayW, relayH);

    // Relay backboard shadow/glow
    if (lampOn) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(relayRect, const Radius.circular(10)),
        Paint()
          ..color = Colors.blueAccent.withValues(alpha: 0.15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    
    // Transparent glassmorphic PCB base
    canvas.drawRRect(
      RRect.fromRectAndRadius(relayRect, const Radius.circular(10)),
      Paint()..color = (lampOn ? const Color(0xFF0C2440) : const Color(0xFF1E293B)).withValues(alpha: 0.75),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(relayRect, const Radius.circular(10)),
      Paint()
        ..color = lampOn ? Colors.blueAccent.withValues(alpha: 0.8) : Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = lampOn ? 2.0 : 1.0,
    );

    // Label on Relay
    _drawLabel(canvas, 'RELAY (GPIO 5)', Offset(relayX + 8, relayY + 6), 6.5, Colors.white60);

    // Coil windings (Left side of relay)
    final double coilCx = relayX + 26;
    final double coilCy = relayY + 45;
    final double coilW = 22;
    final double coilH = 34;
    
    // Magnet core
    canvas.drawRect(
      Rect.fromCenter(center: Offset(coilCx, coilCy), width: 8, height: coilH + 4),
      Paint()..color = const Color(0xFF64748B),
    );
    // Copper coils
    final Paint coilWirePaint = Paint()
      ..color = const Color(0xFFD97706) // copper gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (int i = 0; i < 6; i++) {
      final double dy = coilCy - coilH / 2 + (i * 6);
      canvas.drawArc(
        Rect.fromLTWH(coilCx - coilW / 2, dy, coilW, 6),
        -math.pi / 2,
        math.pi,
        false,
        coilWirePaint,
      );
    }

    // Coil activation status glow / magnetic ripples
    if (lampOn) {
      final Paint magFieldPaint = Paint()
        ..color = Colors.greenAccent.withValues(alpha: (0.4 * (1.0 - (tick % 1.0))))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      final double fieldRadius = 15.0 + (tick % 1.0) * 18.0;
      canvas.drawCircle(Offset(coilCx, coilCy), fieldRadius, magFieldPaint);
      canvas.drawCircle(Offset(coilCx, coilCy), fieldRadius - 6, magFieldPaint);
    }

    // Switch terminals (Right side of relay)
    final double termX = relayX + 78;
    final double comY = relayY + 54; // Common
    final double noY = relayY + 36;  // Normally Open
    final double ncY = relayY + 22;  // Normally Closed

    final Paint termPaint = Paint()..color = const Color(0xFF94A3B8);
    canvas.drawCircle(Offset(termX, comY), 3.5, termPaint);
    canvas.drawCircle(Offset(termX, noY), 3.5, termPaint);
    canvas.drawCircle(Offset(termX, ncY), 3.5, Paint()..color = const Color(0xFF475569));

    _drawLabel(canvas, 'COM', Offset(termX - 22, comY - 4), 5.0, Colors.white30);
    _drawLabel(canvas, 'NO', Offset(termX - 16, noY - 4), 5.0, Colors.white30);
    _drawLabel(canvas, 'NC', Offset(termX - 16, ncY - 4), 5.0, Colors.white30);

    // Switch Arm (Armature)
    final Offset armStart = Offset(relayX + 48, coilCy - 6);
    final Offset armEnd = lampOn ? Offset(termX - 3.5, noY) : Offset(termX - 3.5, ncY);
    
    // Draw spring armature arm
    canvas.drawLine(
      armStart,
      armEnd,
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(armStart, 2, Paint()..color = Colors.white70);

    // 5. Draw Wires (AC and low-voltage)
    // Low voltage wires from bottom (simulated ESP32 board)
    final Path touchWire = Path()
      ..moveTo(tableLeft + tableWidth * 0.72, tableY - 1)
      ..quadraticBezierTo(tableLeft + tableWidth * 0.72 - 30, tableY + 50, w * 0.55, h);
    canvas.drawPath(
      touchWire,
      Paint()
        ..color = touchPressed ? Colors.orangeAccent.withValues(alpha: 0.8) : Colors.orangeAccent.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawLabel(canvas, 'GPIO 4 Touch Wire', Offset(w * 0.44, h - 35), 6.5, Colors.orangeAccent.withValues(alpha: 0.7));

    final Path relayCtrlWire = Path()
      ..moveTo(coilCx - 4, coilCy + coilH / 2)
      ..quadraticBezierTo(coilCx - 4, h * 0.65, w * 0.28, h);
    canvas.drawPath(
      relayCtrlWire,
      Paint()
        ..color = lampOn ? Colors.cyanAccent.withValues(alpha: 0.8) : Colors.cyanAccent.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawLabel(canvas, 'GPIO 5 Relay Coil IN', Offset(w * 0.15, h - 35), 6.5, Colors.cyanAccent.withValues(alpha: 0.7));

    // Thick AC Mains wires
    final Offset acSource = Offset(w * 0.05, h * 0.78);
    // Box for AC source
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: acSource, width: 34, height: 26), const Radius.circular(4)),
      Paint()..color = const Color(0xFF334155),
    );
    _drawLabel(canvas, 'AC MAINS', Offset(acSource.dx, acSource.dy - 20), 6.0, Colors.white54, align: TextAlign.center);
    _drawLabel(canvas, '230V', Offset(acSource.dx, acSource.dy - 3), 6.0, Colors.redAccent, align: TextAlign.center);

    // Wire 1: AC Source (+) to Relay COM
    final Path acPhaseWire = Path()
      ..moveTo(acSource.dx, acSource.dy + 3)
      ..cubicTo(acSource.dx + 40, acSource.dy + 20, relayX + relayW - 10, comY + 50, termX, comY);
    canvas.drawPath(
      acPhaseWire,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );

    // Wire 2: Relay NO to Lamp base
    final Offset lampBaseCenter = Offset(lampCx, tableY - 4);
    final Path acSwitchedWire = Path()
      ..moveTo(termX, noY)
      ..quadraticBezierTo(lampCx - 20, noY - 20, lampBaseCenter.dx - 12, lampBaseCenter.dy);
    canvas.drawPath(
      acSwitchedWire,
      Paint()
        ..color = lampOn ? const Color(0xFFEF4444) : const Color(0xFF64748B) // turns red when energized
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );

    // Wire 3: AC Source Neutral to Lamp base
    final Path acNeutralWire = Path()
      ..moveTo(acSource.dx, acSource.dy - 3)
      ..quadraticBezierTo(acSource.dx + 110, acSource.dy - 10, lampBaseCenter.dx + 12, lampBaseCenter.dy);
    canvas.drawPath(
      acNeutralWire,
      Paint()
        ..color = const Color(0xFF475569) // gray neutral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );

    // Pulsing charge dots along the AC Phase and Switched wire if lampOn is true
    if (lampOn) {
      final Paint flowDotPaint = Paint()
        ..color = Colors.yellowAccent
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      // Flow animation: position varies along path based on tick
      final pmPhase = acPhaseWire.computeMetrics().first;
      final pmSwitched = acSwitchedWire.computeMetrics().first;

      for (int i = 0; i < 3; i++) {
        final double ratioPhase = ((tick + (i / 3.0)) % 1.0);
        final double ratioSwitched = ((tick + (i / 3.0)) % 1.0);

        final tangentPhase = pmPhase.getTangentForOffset(pmPhase.length * ratioPhase);
        final tangentSwitched = pmSwitched.getTangentForOffset(pmSwitched.length * ratioSwitched);

        if (tangentPhase != null) {
          canvas.drawCircle(tangentPhase.position, 3.5, flowDotPaint);
        }
        if (tangentSwitched != null) {
          canvas.drawCircle(tangentSwitched.position, 3.5, flowDotPaint);
        }
      }
    }

    // 6. Draw Table Lamp
    // Base
    final Rect lampBase = Rect.fromLTWH(lampCx - 20, tableY - 6, 40, 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lampBase, const Radius.circular(2)),
      Paint()..color = const Color(0xFFD97706), // brass base
    );
    // Stem
    canvas.drawRect(
      Rect.fromLTWH(lampCx - 3, tableY - 70, 6, 64),
      Paint()..color = const Color(0xFFD97706),
    );
    // Socket
    canvas.drawRect(
      Rect.fromLTWH(lampCx - 6, tableY - 76, 12, 6),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Bulb and filament
    final Paint bulbGlassPaint = Paint()
      ..color = lampOn ? Colors.white : Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final Paint bulbOutlinePaint = Paint()
      ..color = lampOn ? Colors.amber : Colors.white30
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    
    // Filament
    final Paint filamentPaint = Paint()
      ..color = lampOn ? Colors.orangeAccent : Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(Offset(lampCx, bulbCy), 12, bulbGlassPaint);
    canvas.drawCircle(Offset(lampCx, bulbCy), 12, bulbOutlinePaint);
    // Filament arc
    final Path filPath = Path()
      ..moveTo(lampCx - 4, bulbCy + 6)
      ..lineTo(lampCx - 3, bulbCy - 2)
      ..quadraticBezierTo(lampCx, bulbCy - 6, lampCx + 3, bulbCy - 2)
      ..lineTo(lampCx + 4, bulbCy + 6);
    canvas.drawPath(filPath, filamentPaint);

    // 7. Light cone clipping and drawing
    if (lampOn) {
      final Path lightConePath = Path()
        ..moveTo(lampCx - 27, tableY - 110)
        ..lineTo(lampCx + 27, tableY - 110)
        ..lineTo(lampCx + 200, h)
        ..lineTo(lampCx - 200, h)
        ..close();

      canvas.save();
      // Clip to bedroom scene bounds
      canvas.clipRect(bgRect);
      
      final Paint lightConePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.amber.withValues(alpha: 0.38),
            Colors.amber.withValues(alpha: 0.12),
            Colors.transparent
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(Rect.fromLTWH(lampCx - 200, tableY - 110, 400, h - (tableY - 110)));
      
      canvas.drawPath(lightConePath, lightConePaint);
      canvas.restore();
    }

    // 8. Draw Lampshade (drawn on top of light cone and bulb for correct layer order)
    final double shadeTopY = tableY - 110;
    final double shadeBotY = tableY - 70;
    final Path shadePath = Path()
      ..moveTo(lampCx - 20, shadeTopY)
      ..lineTo(lampCx + 20, shadeTopY)
      ..lineTo(lampCx + 34, shadeBotY)
      ..lineTo(lampCx - 34, shadeBotY)
      ..close();

    final Paint shadePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: lampOn
            ? [const Color(0xFFF59E0B), const Color(0xFFD97706), const Color(0xFFB45309)]
            : [const Color(0xFF991B1B), const Color(0xFF7F1D1D), const Color(0xFF450A0A)],
      ).createShader(Rect.fromLTWH(lampCx - 34, shadeTopY, 68, 40));
    canvas.drawPath(shadePath, shadePaint);
    canvas.drawPath(
      shadePath,
      Paint()
        ..color = lampOn ? Colors.amber.withValues(alpha: 0.8) : Colors.white10
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 9. Touch Sensor Plate on table
    final double padX = tableLeft + tableWidth * 0.72; // tableX pad center
    final double padY = tableY - 5;
    final double padW = 56; // visually wider (from 44 to 56)
    final double padH = 8;  // visually thicker (from 6 to 8)
    final Rect padRect = Rect.fromLTWH(padX - padW / 2, padY, padW, padH);

    // Draw bottom/side plate base for premium depth
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(padX - padW / 2 - 2, padY, padW + 4, padH + 2), const Radius.circular(2)),
      Paint()..color = const Color(0xFF1E293B),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(padRect, const Radius.circular(2)),
      Paint()..color = touchPressed ? const Color(0xFFEA580C) : const Color(0xFF475569),
    );
    
    // Glowing neon orange border when pressed or subtle light grey when ready
    canvas.drawRRect(
      RRect.fromRectAndRadius(padRect, const Radius.circular(2)),
      Paint()
        ..color = touchPressed ? Colors.orangeAccent : Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = touchPressed ? 2.0 : 1.0,
    );

    // Draw metal plate grid lines
    final Paint metalGridPaint = Paint()
      ..color = touchPressed ? Colors.white : Colors.white24
      ..strokeWidth = 1.2;
    for (int i = -4; i <= 4; i++) {
      final double gridX = padX + (i * 5.5);
      canvas.drawLine(Offset(gridX, padY + 1.5), Offset(gridX, padY + padH - 1.5), metalGridPaint);
    }

    _drawLabel(
      canvas,
      'TOUCH PAD (GPIO 4)',
      Offset(padX, padY - 26),
      7.0,
      touchPressed ? Colors.orangeAccent : Colors.white38,
      align: TextAlign.center,
    );

    // Draw a prominent pulsing indicator beacon above the pad to invite tapping
    if (!touchPressed) {
      final double beaconY = padY - 14;
      final double pulseFactor = (math.sin(tick * 2 * math.pi) + 1.0) / 2.0; // 0.0 to 1.0
      
      // Outer pulsing ring
      canvas.drawCircle(
        Offset(padX, beaconY),
        8.0 + pulseFactor * 8.0,
        Paint()
          ..color = Colors.orangeAccent.withValues(alpha: 0.4 * (1.0 - pulseFactor))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      
      // Inner glowing dot
      canvas.drawCircle(
        Offset(padX, beaconY),
        4.0 + pulseFactor * 1.5,
        Paint()
          ..color = Colors.orangeAccent.withValues(alpha: 0.9)
          ..style = PaintingStyle.fill,
      );
      
      // Touch waves/ripples around Touch Pad
      final Paint pulsePaint = Paint()
        ..color = Colors.orangeAccent.withValues(alpha: (0.5 * (1.0 - (tick % 1.0))))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      final double pr = 12.0 + (tick % 1.0) * 24.0;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(padX, padY + 2), width: padW + pr, height: padH + pr * 0.4),
        pulsePaint,
      );
    } else {
      // Glow when touched
      final Paint touchedGlow = Paint()
        ..color = Colors.orangeAccent.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(padX, padY + 2), width: padW + 16, height: padH + 8),
        touchedGlow,
      );
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color,
      {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(_BedroomPainter old) =>
      old.touchPressed != touchPressed || old.lampOn != lampOn || old.tick != tick;
}




// ═══════════════════════════════════════════════════════════════════════════
//  Joystick Scene for Level 18 Simulation
// ═══════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════
//  _JoystickScene
// ═══════════════════════════════════════════════════════════════════════════
class _JoystickScene extends StatefulWidget {
  final int menu;
  final bool openPage;
  final bool ledOn;
  final double temp;
  final double pressure;
  final double joystickX;
  final double joystickY;
  final bool sw;
  final Function(double x, double y) onJoystickMove;
  final VoidCallback onSwitchPress;

  const _JoystickScene({
    required this.menu,
    required this.openPage,
    required this.ledOn,
    required this.temp,
    required this.pressure,
    required this.joystickX,
    required this.joystickY,
    required this.sw,
    required this.onJoystickMove,
    required this.onSwitchPress,
  });

  @override
  State<_JoystickScene> createState() => _JoystickSceneState();
}

class _JoystickSceneState extends State<_JoystickScene> {
  Offset _dragOffset = Offset.zero;
  final double _maxDrag = 40.0;

  @override
  void didUpdateWidget(covariant _JoystickScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.joystickX == 2048.0 && widget.joystickY == 2048.0) {
      _dragOffset = Offset.zero;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F0F25),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _JoystickSceneBgPainter(),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Outputs Panel (OLED + LED + Sensors)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1E1E3F), Color(0xFF111126)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF3F51B5).withValues(alpha: 0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF3F51B5).withValues(alpha: 0.15),
                            blurRadius: 20,
                            spreadRadius: -2,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildOledDisplay(),
                          const SizedBox(width: 28),
                          _buildLedModule(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 28),
                    // 2. Control Panel (Joystick + Quick Nav)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1E1E3F), Color(0xFF111126)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF3F51B5).withValues(alpha: 0.3), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF3F51B5).withValues(alpha: 0.15),
                            blurRadius: 20,
                            spreadRadius: -2,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildVirtualJoystick(),
                          const SizedBox(width: 28),
                          _buildHelperButtons(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOledDisplay() {
    return Container(
      width: 176,
      height: 124,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF37474F), width: 3.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                height: 20,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFB300), Color(0xFFFFA000)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  "I2C OLED DISPLAY",
                  style: TextStyle(color: Colors.black, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
              Expanded(
                child: Container(
                  color: Colors.blue.shade900.withValues(alpha: 0.18),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  alignment: Alignment.topLeft,
                  child: DefaultTextStyle(
                    style: TextStyle(
                      color: const Color(0xFF00E5FF),
                      fontFamily: 'monospace',
                      fontSize: 13,
                      height: 1.3,
                      shadows: [
                        Shadow(
                          color: const Color(0xFF00E5FF).withValues(alpha: 0.6),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: widget.openPage ? _buildOledPageContent() : _buildOledMenuContent(),
                  ),
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.02),
                      Colors.transparent,
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.25, 0.3, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOledMenuContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("MAIN MENU", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
        const SizedBox(height: 4),
        Text(widget.menu == 0 ? "> Temperature" : "  Temperature"),
        Text(widget.menu == 1 ? "> Pressure" : "  Pressure"),
        Text(widget.menu == 2 ? "> Torch ON" : "  Torch ON"),
      ],
    );
  }

  Widget _buildOledPageContent() {
    if (widget.menu == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("TEMPERATURE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 12),
          Text("${widget.temp.toStringAsFixed(1)} C", style: const TextStyle(fontSize: 18, color: Colors.yellowAccent)),
        ],
      );
    } else if (widget.menu == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("PRESSURE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 12),
          Text("${widget.pressure.toStringAsFixed(1)} hPa", style: const TextStyle(fontSize: 16, color: Colors.greenAccent)),
        ],
      );
    } else {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("TORCH LIGHT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          SizedBox(height: 12),
          Text("TORCH ON!", style: TextStyle(fontSize: 16, color: Colors.yellowAccent, fontWeight: FontWeight.bold)),
        ],
      );
    }
  }

  Widget _buildLedModule() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.35),
              radius: 0.8,
              colors: widget.ledOn
                  ? [const Color(0xFFFFF59D), const Color(0xFFFBC02D), const Color(0xFFF57F17)]
                  : [const Color(0xFF3E2723), const Color(0xFF2D1500), const Color(0xFF1E0E00)],
            ),
            border: Border.all(color: const Color(0xFF455A64), width: 2.5),
            boxShadow: widget.ledOn
                ? [
                    BoxShadow(
                      color: Colors.yellowAccent.withValues(alpha: 0.6),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ],
          ),
          child: Center(
            child: Icon(
              Icons.lightbulb,
              color: widget.ledOn ? Colors.white : Colors.white24,
              size: 16,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "TORCH LIGHT",
          style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ],
    );
  }

  Widget _buildVirtualJoystick() {
    return Column(
      children: [
        const Text(
          "JOYSTICK",
          style: TextStyle(color: Colors.white70, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 1.0),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onPanStart: (details) {
            _updateDrag(details.localPosition);
          },
          onPanUpdate: (details) {
            _updateDrag(details.localPosition);
          },
          onPanEnd: (_) {
            setState(() {
              _dragOffset = Offset.zero;
            });
            widget.onJoystickMove(2048, 2048);
          },
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: const RadialGradient(
                colors: [Color(0xFF2A2D3D), Color(0xFF151522)],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF3E415A), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: Stack(
              children: [
                // Directional faint arrows/crosshairs
                const Center(
                  child: Opacity(
                    opacity: 0.15,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.arrow_drop_up, color: Colors.white, size: 14)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.arrow_left, color: Colors.white, size: 14)),
                            Icon(Icons.arrow_right, color: Colors.white, size: 14),
                          ],
                        ),
                        Padding(padding: EdgeInsets.only(bottom: 4), child: Icon(Icons.arrow_drop_down, color: Colors.white, size: 14)),
                      ],
                    ),
                  ),
                ),
                // Gimbal center notch
                Center(
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                // Draggable knob (3D metal ball style with indicator dot)
                Positioned(
                  left: 50 - 22 + _dragOffset.dx,
                  top: 50 - 22 + _dragOffset.dy,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const RadialGradient(
                        center: Alignment(-0.25, -0.25),
                        radius: 0.75,
                        colors: [
                          Color(0xFF90A4AE),
                          Color(0xFF546E7A),
                          Color(0xFF263238),
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: !widget.sw ? Colors.orangeAccent : const Color(0xFF00E5FF),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: !widget.sw ? Colors.orangeAccent : const Color(0xFF00E5FF),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (!widget.sw ? Colors.orangeAccent : const Color(0xFF00E5FF)).withValues(alpha: 0.8),
                              blurRadius: 4,
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _updateDrag(Offset localPos) {
    const center = Offset(50.0, 50.0);
    final offset = localPos - center;
    final double dist = offset.distance;
    
    Offset finalOffset = offset;
    if (dist > _maxDrag) {
      finalOffset = (offset / dist) * _maxDrag;
    }

    setState(() {
      _dragOffset = finalOffset;
    });

    final double dxNorm = finalOffset.dx / _maxDrag;
    final double dyNorm = finalOffset.dy / _maxDrag;

    final double jx = 2048.0 + dxNorm * 2048.0;
    final double jy = 2048.0 - dyNorm * 2048.0;

    widget.onJoystickMove(jx, jy);
  }

  Widget _buildHelperButtons() {
    return Column(
      children: [
        const Text("QUICK NAV", style: TextStyle(color: Colors.white54, fontSize: 9.5, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _navBtn(Icons.arrow_upward, () {
              widget.onJoystickMove(2048, 4095);
              Future.delayed(const Duration(milliseconds: 150), () => widget.onJoystickMove(2048, 2048));
            }),
            const SizedBox(width: 6),
            _navBtn(Icons.arrow_downward, () {
              widget.onJoystickMove(2048, 0);
              Future.delayed(const Duration(milliseconds: 150), () => widget.onJoystickMove(2048, 2048));
            }),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _navBtn(Icons.arrow_back, () {
              widget.onJoystickMove(0, 2048);
              Future.delayed(const Duration(milliseconds: 150), () => widget.onJoystickMove(2048, 2048));
            }, tooltip: "Back"),
            const SizedBox(width: 6),
            _navBtn(Icons.check, () {
              widget.onSwitchPress();
            }, color: Colors.green.shade900, tooltip: "Select"),
          ],
        ),
      ],
    );
  }

  Widget _navBtn(IconData icon, VoidCallback onTap, {Color? color, String? tooltip}) {
    final bool isSelect = color != null;
    final Color buttonColor = color ?? const Color(0xFF2B2E42);
    final Color borderColor = isSelect ? const Color(0xFF00C853) : const Color(0xFF4A4E69);
    final Color glowColor = isSelect ? Colors.greenAccent : Colors.indigoAccent;

    return Material(
      color: Colors.transparent,
      child: Tooltip(
        message: tooltip ?? "",
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: glowColor.withValues(alpha: 0.12),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Material(
            color: buttonColor,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              splashColor: glowColor.withValues(alpha: 0.3),
              highlightColor: glowColor.withValues(alpha: 0.2),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: Colors.white, size: 18),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JoystickSceneBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 1.0;
    
    for (double x = 20; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 20; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class _ThermometerPainter extends CustomPainter {
  final double temperature;
  final double minTemp;
  final double maxTemp;
  final double threshold;

  const _ThermometerPainter({
    required this.temperature,
    required this.minTemp,
    required this.maxTemp,
    required this.threshold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final double centerX = w / 2;
    final double bulbRadius = 14.0;
    final double bulbY = h - bulbRadius - 10.0;
    final double tubeWidth = 10.0;
    final double tubeTop = 15.0;
    final double tubeBottom = bulbY - bulbRadius + 4.0;
    final double tubeHeight = tubeBottom - tubeTop;

    // 1. Draw outer glass tube & bulb background
    final Paint glassBgPaint = Paint()
      ..color = const Color(0xFF1E1E38)
      ..style = PaintingStyle.fill;
    
    final Paint glassBorderPaint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Tube path
    final RRect tubeRRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(centerX - tubeWidth / 2, tubeTop, centerX + tubeWidth / 2, tubeBottom + 2.0),
      const Radius.circular(5.0),
    );
    canvas.drawRRect(tubeRRect, glassBgPaint);
    canvas.drawRRect(tubeRRect, glassBorderPaint);

    // Bulb circle
    final Offset bulbCenter = Offset(centerX, bulbY);
    canvas.drawCircle(bulbCenter, bulbRadius, glassBgPaint);
    canvas.drawCircle(bulbCenter, bulbRadius, glassBorderPaint);

    // 2. Draw tick marks on the left side
    final Paint tickPaint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1.0;
    
    final int tickCount = 5;
    for (int i = 0; i <= tickCount; i++) {
      final double ratio = i / tickCount;
      final double y = tubeBottom - ratio * tubeHeight;
      canvas.drawLine(Offset(centerX - 12.0, y), Offset(centerX - 6.0, y), tickPaint);
      
      final double val = minTemp + ratio * (maxTemp - minTemp);
      final tp = TextPainter(
        text: TextSpan(
          text: '${val.toStringAsFixed(0)}°',
          style: const TextStyle(color: Colors.white38, fontSize: 8.0, fontFamily: 'monospace'),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(centerX - 32.0, y - tp.height / 2));
    }

    // 3. Draw liquid/fill (red/orange if above threshold, cyan/teal if below)
    final bool isHot = temperature > threshold;
    final Color liquidColor = isHot ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    
    final Paint liquidPaint = Paint()
      ..color = liquidColor
      ..style = PaintingStyle.fill;

    // Draw bulb fill
    canvas.drawCircle(bulbCenter, bulbRadius - 3.0, liquidPaint);

    // Calculate height of column based on temperature
    final double tempRatio = ((temperature - minTemp) / (maxTemp - minTemp)).clamp(0.0, 1.0);
    final double fillHeight = tempRatio * tubeHeight;
    final double fillTop = tubeBottom - fillHeight;

    if (fillHeight > 0.0) {
      final RRect fillRRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(centerX - (tubeWidth - 4.0) / 2, fillTop, centerX + (tubeWidth - 4.0) / 2, tubeBottom + 2.0),
        const Radius.circular(3.0),
      );
      canvas.drawRRect(fillRRect, liquidPaint);
    }

    // Draw hot threshold line on the right side
    final double threshRatio = ((threshold - minTemp) / (maxTemp - minTemp)).clamp(0.0, 1.0);
    final double threshY = tubeBottom - threshRatio * tubeHeight;
    canvas.drawLine(Offset(centerX + 6.0, threshY), Offset(centerX + 16.0, threshY), Paint()..color = Colors.redAccent.withValues(alpha: 0.8)..strokeWidth = 1.5);
    
    final tpThresh = TextPainter(
      text: const TextSpan(
        text: '30°C',
        style: TextStyle(color: Colors.redAccent, fontSize: 7.5, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpThresh.paint(canvas, Offset(centerX + 18.0, threshY - tpThresh.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ThermometerPainter oldDelegate) {
    return oldDelegate.temperature != temperature ||
        oldDelegate.minTemp != minTemp ||
        oldDelegate.maxTemp != maxTemp ||
        oldDelegate.threshold != threshold;
  }
}

class _SimulatedFanPainter extends CustomPainter {
  final double angle;
  final bool isActive;

  const _SimulatedFanPainter({
    required this.angle,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2 - 10.0);
    final double fanRadius = (w < h ? w : h) * 0.40;

    // 1. Draw Stand & Base
    final Paint standPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w / 2, center.dy), Offset(w / 2, h - 16.0), standPaint);
    
    final Paint basePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.fill;
    final Paint baseBorder = Paint()
      ..color = const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final Rect baseRect = Rect.fromLTWH(w / 2 - 25.0, h - 18.0, 50.0, 10.0);
    canvas.drawRRect(RRect.fromRectAndRadius(baseRect, const Radius.circular(4.0)), basePaint);
    canvas.drawRRect(RRect.fromRectAndRadius(baseRect, const Radius.circular(4.0)), baseBorder);

    // 2. Draw Outer Fan Cage
    final Paint cagePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, fanRadius, cagePaint);
    canvas.drawCircle(center, fanRadius * 0.95, cagePaint);

    final int spokeCount = 12;
    for (int i = 0; i < spokeCount; i++) {
      final double spokeAngle = i * (2 * math.pi / spokeCount);
      canvas.drawLine(
        center,
        Offset(center.dx + math.cos(spokeAngle) * fanRadius, center.dy + math.sin(spokeAngle) * fanRadius),
        cagePaint..color = Colors.white.withValues(alpha: 0.08),
      );
    }

    // 3. Draw Rotated Fan Blades
    final Paint bladePaint = Paint()
      ..style = PaintingStyle.fill;
    
    final Color bladeColor = isActive 
        ? Colors.tealAccent.withValues(alpha: 0.85) 
        : const Color(0xFF475569);

    final int bladeCount = 4;
    for (int i = 0; i < bladeCount; i++) {
      final double bladeAngle = angle + i * (2 * math.pi / bladeCount);
      final double nextAngle = bladeAngle + 0.35;
      
      final Path bladePath = Path();
      bladePath.moveTo(center.dx, center.dy);
      bladePath.cubicTo(
        center.dx + math.cos(bladeAngle) * (fanRadius * 0.4),
        center.dy + math.sin(bladeAngle) * (fanRadius * 0.4),
        center.dx + math.cos(bladeAngle + 0.1) * (fanRadius * 0.9),
        center.dy + math.sin(bladeAngle + 0.1) * (fanRadius * 0.9),
        center.dx + math.cos(bladeAngle + 0.15) * (fanRadius * 0.9),
        center.dy + math.sin(bladeAngle + 0.15) * (fanRadius * 0.9),
      );
      bladePath.lineTo(
        center.dx + math.cos(nextAngle) * (fanRadius * 0.85),
        center.dy + math.sin(nextAngle) * (fanRadius * 0.85),
      );
      bladePath.cubicTo(
        center.dx + math.cos(nextAngle) * (fanRadius * 0.5),
        center.dy + math.sin(nextAngle) * (fanRadius * 0.5),
        center.dx + math.cos(nextAngle - 0.05) * (fanRadius * 0.25),
        center.dy + math.sin(nextAngle - 0.05) * (fanRadius * 0.25),
        center.dx,
        center.dy,
      );
      bladePath.close();
      
      canvas.drawPath(bladePath, bladePaint..color = bladeColor);
      canvas.drawPath(bladePath, Paint()..color = Colors.white12..style = PaintingStyle.stroke..strokeWidth = 1.0);
    }

    // 4. Center Cap
    canvas.drawCircle(center, 8.0, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(center, 8.0, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawCircle(center, 3.0, Paint()..color = isActive ? Colors.tealAccent : Colors.grey);
  }

  @override
  bool shouldRepaint(covariant _SimulatedFanPainter oldDelegate) {
    return oldDelegate.angle != angle || oldDelegate.isActive != isActive;
  }
}


// ── IR Wave Painter (for parking alarm visualization) ──────────────────
class _IRWavePainter extends CustomPainter {
  final int waveCount;
  final Color color;
  final double intensity; // 0.0 to 1.0
  final double animationProgress;

  const _IRWavePainter({
    required this.waveCount,
    required this.color,
    required this.intensity,
    required this.animationProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final double centerY = size.height / 2;
    final double spacing = size.width / (waveCount + 1);

    for (int i = 0; i < waveCount; i++) {
      final double offset = spacing * (i + 1);
      final double arcRadius = offset * 0.8;
      final double alpha = intensity * (1.0 - (i / waveCount)) * 0.6;

      paint.color = color.withValues(alpha: alpha);

      final rect = Rect.fromCenter(
        center: Offset(size.width, centerY),
        width: arcRadius * 2,
        height: arcRadius * 2,
      );

      canvas.drawArc(
        rect,
        3.14159 * 0.5,
        3.14159,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_IRWavePainter oldDelegate) {
    return oldDelegate.intensity != intensity ||
        oldDelegate.animationProgress != animationProgress ||
        oldDelegate.color != color;
  }
}

// ── Workbench Grid Painter ─────────────────────────────────────────────
class _WorkbenchGridPainter extends CustomPainter {
  const _WorkbenchGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1.0;

    for (double x = 20; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 20; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── IR Parking Wave Painter (clean, responsive sensor beam & wave visualization) ────
class _IRParkingWavePainter extends CustomPainter {
  final double distance; // 0 to 100 cm
  final bool detected;
  final double carFrontX;
  final double sensorX;
  final double centerY;

  const _IRParkingWavePainter({
    required this.distance,
    required this.detected,
    required this.carFrontX,
    required this.sensorX,
    required this.centerY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double gap = sensorX - carFrontX;
    if (gap <= 0) return;

    // 1. Translucent optical beam cone between sensor and car bumper
    final Path conePath = Path();
    conePath.moveTo(sensorX, centerY - 8);
    conePath.lineTo(carFrontX, centerY - 24);
    conePath.lineTo(carFrontX, centerY + 24);
    conePath.lineTo(sensorX, centerY + 8);
    conePath.close();

    final Paint conePaint = Paint()
      ..shader = LinearGradient(
        colors: detected
            ? [
                Colors.redAccent.withValues(alpha: 0.35),
                Colors.red.withValues(alpha: 0.06),
              ]
            : [
                Colors.deepOrangeAccent.withValues(alpha: 0.18),
                Colors.deepOrange.withValues(alpha: 0.03),
              ],
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
      ).createShader(Rect.fromLTRB(carFrontX, centerY - 24, sensorX, centerY + 24));
    canvas.drawPath(conePath, conePaint);

    // 2. Optical beam center trajectory line
    final Paint beamLinePaint = Paint()
      ..color = (detected ? Colors.redAccent : Colors.deepOrangeAccent).withValues(alpha: 0.65)
      ..strokeWidth = detected ? 2.0 : 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(sensorX, centerY), Offset(carFrontX, centerY), beamLinePaint);

    // 3. Concentric wave arcs radiating from IR sensor (right) towards the car bumper (left)
    final int waveCount = (gap > 120) ? 5 : ((gap > 60) ? 3 : 2);
    final double waveSpacing = gap / (waveCount + 1);

    for (int i = 1; i <= waveCount; i++) {
      final double waveRadius = waveSpacing * i;
      final double alpha = (detected ? 0.90 : 0.55) * (1.0 - (i / (waveCount + 2)));
      final Paint wavePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = detected ? 2.5 : 1.6
        ..color = (detected ? Colors.redAccent : Colors.deepOrangeAccent).withValues(alpha: alpha.clamp(0.12, 1.0));

      final Rect arcRect = Rect.fromCircle(
        center: Offset(sensorX, centerY),
        radius: waveRadius,
      );

      // Arc facing left: from 90° (0.5 * pi) to 270° (1.5 * pi), sweep angle pi
      canvas.drawArc(
        arcRect,
        3.14159 * 0.5,
        3.14159,
        false,
        wavePaint,
      );
    }

    // 4. Alert reflection pulse on car bumper if detected
    if (detected) {
      final Paint reflectionPaint = Paint()
        ..color = Colors.redAccent
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(carFrontX, centerY), width: 8, height: 32),
        reflectionPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _IRParkingWavePainter old) =>
      old.distance != distance ||
      old.detected != detected ||
      old.carFrontX != carFrontX ||
      old.sensorX != sensorX ||
      old.centerY != centerY;
}

// ── Sleek Car Painter (for Level 36 Car Parking Alarm) ─────────────────
class _SleekCarPainter extends CustomPainter {
  final bool detected;
  final double distance;

  const _SleekCarPainter({
    required this.detected,
    required this.distance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Drop shadow under chassis
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.05, h * 0.82, w * 0.90, h * 0.12),
        const Radius.circular(6),
      ),
      shadowPaint,
    );

    // 2. Underglow if detected
    if (detected) {
      final Paint alertGlow = Paint()
        ..color = Colors.redAccent.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, h * 0.35, w, h * 0.55),
          const Radius.circular(10),
        ),
        alertGlow,
      );
    }

    // 3. Car Body Path (Sleek aerodynamic coupe/sedan profile facing right towards sensor)
    final Path bodyPath = Path();
    bodyPath.moveTo(0, h * 0.74);
    bodyPath.lineTo(w * 0.10, h * 0.74);
    // Rear wheel arch
    bodyPath.arcToPoint(
      Offset(w * 0.30, h * 0.74),
      radius: Radius.circular(w * 0.11),
      clockwise: false,
    );
    // Rocker panel
    bodyPath.lineTo(w * 0.68, h * 0.74);
    // Front wheel arch
    bodyPath.arcToPoint(
      Offset(w * 0.88, h * 0.74),
      radius: Radius.circular(w * 0.11),
      clockwise: false,
    );
    // Front lower bumper
    bodyPath.lineTo(w * 0.98, h * 0.74);
    // Front bumper nose curve
    bodyPath.quadraticBezierTo(w * 1.02, h * 0.65, w, h * 0.54);
    // Front grille / nose
    bodyPath.lineTo(w * 0.98, h * 0.46);
    // Hood slope back to windshield base
    bodyPath.quadraticBezierTo(w * 0.85, h * 0.42, w * 0.70, h * 0.38);
    // Windshield rake up to roof
    bodyPath.lineTo(w * 0.50, h * 0.08);
    // Roofline
    bodyPath.lineTo(w * 0.24, h * 0.08);
    // Rear hatchback slope down
    bodyPath.quadraticBezierTo(w * 0.10, h * 0.15, w * 0.03, h * 0.46);
    // Rear trunk curve
    bodyPath.quadraticBezierTo(0, h * 0.58, 0, h * 0.74);
    bodyPath.close();

    // Body Paint Gradient
    final Rect bodyBounds = Rect.fromLTWH(0, 0, w, h);
    final Paint bodyPaint = Paint()
      ..shader = LinearGradient(
        colors: detected
            ? [
                const Color(0xFFFF5252),
                const Color(0xFFD50000),
                const Color(0xFF8B0000),
              ]
            : [
                const Color(0xFF00E5FF),
                const Color(0xFF0288D1),
                const Color(0xFF01579B),
              ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(bodyBounds);

    canvas.drawPath(bodyPath, bodyPaint);

    // Body outline stroke
    final Paint bodyStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = detected ? Colors.white70 : Colors.cyanAccent.withValues(alpha: 0.8);
    canvas.drawPath(bodyPath, bodyStroke);

    // 4. Roof highlight reflection line
    final Path glossPath = Path();
    glossPath.moveTo(w * 0.25, h * 0.12);
    glossPath.lineTo(w * 0.48, h * 0.12);
    glossPath.lineTo(w * 0.68, h * 0.40);
    final Paint glossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: 0.35);
    canvas.drawPath(glossPath, glossPaint);

    // 5. Windows / Greenhouse (Tinted dark glass with specular blue gradient)
    final Path glassPath = Path();
    glassPath.moveTo(w * 0.25, h * 0.14);
    glassPath.lineTo(w * 0.48, h * 0.14);
    glassPath.lineTo(w * 0.67, h * 0.40);
    glassPath.lineTo(w * 0.12, h * 0.40);
    glassPath.quadraticBezierTo(w * 0.15, h * 0.24, w * 0.25, h * 0.14);
    glassPath.close();

    final Paint glassPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xEE101E2E),
          const Color(0xCC003B5C),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bodyBounds);
    canvas.drawPath(glassPath, glassPaint);

    // B-Pillar divider
    final Paint pillarPaint = Paint()
      ..color = const Color(0xFF111827)
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(w * 0.40, h * 0.14), Offset(w * 0.40, h * 0.40), pillarPaint);

    // Window rim
    canvas.drawPath(
      glassPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white24,
    );

    // 6. Headlight (Front - Right side at w * 0.94, h * 0.48)
    final Rect headlightRect = Rect.fromCenter(
      center: Offset(w * 0.94, h * 0.48),
      width: 10,
      height: 7,
    );
    final Paint headlightPaint = Paint()
      ..color = detected ? Colors.amberAccent : Colors.white;
    canvas.drawRRect(RRect.fromRectAndRadius(headlightRect, const Radius.circular(2)), headlightPaint);

    // Headlight forward light beam cone casting towards sensor wall
    final Path beamCone = Path();
    beamCone.moveTo(w * 0.98, h * 0.45);
    beamCone.lineTo(w + 35, h * 0.25);
    beamCone.lineTo(w + 35, h * 0.75);
    beamCone.lineTo(w * 0.98, h * 0.52);
    beamCone.close();

    final Paint beamPaint = Paint()
      ..shader = LinearGradient(
        colors: detected
            ? [
                Colors.amberAccent.withValues(alpha: 0.35),
                Colors.transparent,
              ]
            : [
                Colors.cyanAccent.withValues(alpha: 0.25),
                Colors.transparent,
              ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTWH(w * 0.98, h * 0.25, 40, h * 0.50));
    canvas.drawPath(beamCone, beamPaint);

    // 7. Taillight (Rear - Left side at w * 0.04, h * 0.48)
    final Rect taillightRect = Rect.fromCenter(
      center: Offset(w * 0.04, h * 0.48),
      width: 7,
      height: 7,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(taillightRect, const Radius.circular(2)),
      Paint()..color = const Color(0xFFFF1744),
    );
    if (detected) {
      // Brake warning glow
      canvas.drawCircle(
        Offset(w * 0.04, h * 0.48),
        8,
        Paint()
          ..color = Colors.redAccent.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // 8. Wheels (Rubber tire + Alloy 5-spoke rim + red brake caliper)
    _drawWheel(canvas, Offset(w * 0.20, h * 0.74), w * 0.10);
    _drawWheel(canvas, Offset(w * 0.78, h * 0.74), w * 0.10);
  }

  void _drawWheel(Canvas canvas, Offset center, double radius) {
    // Outer tire
    final Paint tirePaint = Paint()..color = const Color(0xFF1A1A1A);
    canvas.drawCircle(center, radius, tirePaint);

    // Tire tread edge
    final Paint tireEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFF2D3748);
    canvas.drawCircle(center, radius, tireEdge);

    // Alloy Rim
    final double rimRadius = radius * 0.65;
    final Paint rimPaint = Paint()..color = const Color(0xFFCBD5E1);
    canvas.drawCircle(center, rimRadius, rimPaint);

    // Brake Caliper
    final Paint caliperPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawCircle(Offset(center.dx + rimRadius * 0.35, center.dy - rimRadius * 0.2), rimRadius * 0.35, caliperPaint);

    // Inner Hub / spokes
    final Paint hubPaint = Paint()..color = const Color(0xFF334155);
    canvas.drawCircle(center, rimRadius * 0.45, hubPaint);

    final Paint centerNut = Paint()..color = Colors.white;
    canvas.drawCircle(center, rimRadius * 0.18, centerNut);
  }

  @override
  bool shouldRepaint(covariant _SleekCarPainter old) =>
      old.detected != detected || old.distance != distance;
}

class _ParkingFloorPainter extends CustomPainter {
  final bool tooClose;
  final double carProgress;
  final double distanceCm;

  const _ParkingFloorPainter({
    required this.tooClose,
    required this.carProgress,
    required this.distanceCm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    // Asphalt grid lines
    for (double y = 15; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Yellow Parking bay guideline
    final Paint yellowLinePaint = Paint()
      ..color = (tooClose ? Colors.redAccent : Colors.amberAccent).withValues(alpha: 0.4)
      ..strokeWidth = 2.0;

    canvas.drawLine(Offset(10, size.height - 18), Offset(size.width - 40, size.height - 18), yellowLinePaint);
  }

  @override
  bool shouldRepaint(covariant _ParkingFloorPainter oldDelegate) =>
      oldDelegate.tooClose != tooClose ||
      oldDelegate.carProgress != carProgress ||
      oldDelegate.distanceCm != distanceCm;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _UltrasonicConveyorScene & _UltrasonicConveyorPainter (Level 44 Simulation)
// ═══════════════════════════════════════════════════════════════════════════

class _UltrasonicConveyorScene extends StatelessWidget {
  final int objectCount;
  final double distance;
  final bool objectDetected;
  final List<double> parcels;
  final double beltOffset;
  final double tick;

  const _UltrasonicConveyorScene({
    required this.objectCount,
    required this.distance,
    required this.objectDetected,
    required this.parcels,
    required this.beltOffset,
    required this.tick,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, box) {
      final double w = box.maxWidth;
      final double h = box.maxHeight;

      return ClipRect(
        child: CustomPaint(
          painter: _UltrasonicConveyorPainter(
            objectCount: objectCount,
            distance: distance,
            objectDetected: objectDetected,
            parcels: parcels,
            beltOffset: beltOffset,
            tick: tick,
          ),
          size: Size(w, h),
        ),
      );
    });
  }
}

class _UltrasonicConveyorPainter extends CustomPainter {
  final int objectCount;
  final double distance;
  final bool objectDetected;
  final List<double> parcels;
  final double beltOffset;
  final double tick;

  const _UltrasonicConveyorPainter({
    required this.objectCount,
    required this.distance,
    required this.objectDetected,
    required this.parcels,
    required this.beltOffset,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Industrial warehouse wall background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // Subtle steel vertical beams
    final Paint beamPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 2.0;
    for (double bx = 60; bx < w; bx += 100) {
      canvas.drawLine(Offset(bx, 0), Offset(bx, h), beamPaint);
    }

    // Concrete floor at the bottom
    final double floorY = h * 0.88;
    final Rect floorRect = Rect.fromLTWH(0, floorY, w, h - floorY);
    canvas.drawRect(
      floorRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF334155), Color(0xFF1E293B)],
        ).createShader(floorRect),
    );
    canvas.drawLine(
      Offset(0, floorY),
      Offset(w, floorY),
      Paint()..color = const Color(0xFF475569)..strokeWidth = 2.5,
    );

    // 2. Conveyor Belt Setup
    final double beltY = h * 0.65;
    final double beltW = w * 0.72;
    final double beltH = 14.0;
    final Rect beltRect = Rect.fromLTWH(0, beltY, beltW, beltH);

    // Support legs for conveyor
    final Paint legPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    for (double lx = w * 0.12; lx < beltW; lx += w * 0.22) {
      canvas.drawLine(Offset(lx, beltY + beltH), Offset(lx - 4, floorY), legPaint);
      canvas.drawLine(Offset(lx + 10, beltY + beltH), Offset(lx + 14, floorY), legPaint);
      canvas.drawLine(Offset(lx - 8, floorY), Offset(lx + 18, floorY), Paint()..color = const Color(0xFF475569)..strokeWidth = 3);
    }

    // Conveyor belt body (dark rubber texture)
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        beltRect,
        topRight: const Radius.circular(7),
        bottomRight: const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF111827),
    );

    // Moving belt chevron grooves
    final Paint groovePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.8;
    final double grooveSpacing = 18.0;
    final double offset = (tick * grooveSpacing) % grooveSpacing;
    for (double gx = offset; gx < beltW; gx += grooveSpacing) {
      canvas.drawLine(Offset(gx, beltY), Offset(gx + 6, beltY + beltH), groovePaint);
    }

    // Belt metal safety rails
    canvas.drawLine(Offset(0, beltY), Offset(beltW, beltY), Paint()..color = const Color(0xFF64748B)..strokeWidth = 2.0);
    canvas.drawLine(Offset(0, beltY + beltH), Offset(beltW, beltY + beltH), Paint()..color = const Color(0xFF475569)..strokeWidth = 2.0);

    // Rollers under the belt
    final double rollerRadius = 7.0;
    final Paint rollerPaint = Paint()..color = const Color(0xFF475569);
    for (double rx = w * 0.08; rx < beltW; rx += w * 0.15) {
      final Offset rCenter = Offset(rx, beltY + beltH + rollerRadius + 1);
      canvas.drawCircle(rCenter, rollerRadius, rollerPaint);
      canvas.drawCircle(rCenter, rollerRadius, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 1.0);

      // Rotating spokes
      final double rotAngle = tick * 2 * math.pi;
      final Paint spokePaint = Paint()..color = const Color(0xFF1E293B)..strokeWidth = 1.2;
      for (int k = 0; k < 3; k++) {
        final double a = rotAngle + (k * 2 * math.pi / 3);
        canvas.drawLine(rCenter, Offset(rCenter.dx + math.cos(a) * rollerRadius, rCenter.dy + math.sin(a) * rollerRadius), spokePaint);
      }
      canvas.drawCircle(rCenter, 2.0, Paint()..color = Colors.black);
    }

    // 3. Collection Cargo Bin / Pallet on the right
    final double binX = w * 0.74;
    final double binW = w - binX - 10.0;
    final double binH = 48.0;
    final double binY = floorY - binH;
    final Rect binRect = Rect.fromLTWH(binX, binY, binW, binH);

    // Bin container body
    canvas.drawRRect(
      RRect.fromRectAndRadius(binRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(binRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 2.0,
    );
    // Yellow hazard stripes on bin rim
    final Paint hazardPaint = Paint()..color = Colors.amber.withValues(alpha: 0.8)..strokeWidth = 3;
    for (double hx = binX + 4; hx < binX + binW - 4; hx += 12) {
      canvas.drawLine(Offset(hx, binY), Offset(hx + 6, binY + 6), hazardPaint);
    }
    _drawLabel(canvas, 'COLLECTION BIN', Offset(binX + binW / 2, binY + binH - 12), 7.0, Colors.white54, align: TextAlign.center);

    // Stacked parcels inside bin
    final int inBinCount = (objectCount % 6);
    final double bBoxW = 22.0;
    final double bBoxH = 16.0;
    for (int k = 0; k < inBinCount; k++) {
      final double bx = binX + 12 + (k % 2) * (bBoxW + 6);
      final double by = binY + binH - 14 - ((k ~/ 2) + 1) * bBoxH;
      _drawParcelBox(canvas, Offset(bx, by), bBoxW, bBoxH, 0.0);
    }

    // 4. Overhead HC-SR04 Ultrasonic Sensor Assembly
    final double sensorX = w * 0.58;
    final double sensorY = beltY - 95.0;

    // Overhead metallic bracket down from ceiling
    final Paint mountPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(sensorX, 0), Offset(sensorX, sensorY - 14), mountPaint);
    // Crossbar bracket
    canvas.drawRect(Rect.fromCenter(center: Offset(sensorX, sensorY - 14), width: 36, height: 6), Paint()..color = const Color(0xFF475569));

    // Blue PCB Board (Iconic HC-SR04 design)
    final Rect pcbRect = Rect.fromCenter(center: Offset(sensorX, sensorY), width: 56, height: 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pcbRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF1D4ED8), // Deep blue solder mask
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pcbRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF3B82F6)..style = PaintingStyle.stroke..strokeWidth = 1.0,
    );

    // Silver crystal oscillator and chip on PCB
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(sensorX, sensorY - 2), width: 10, height: 6), const Radius.circular(1.5)),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    _drawLabel(canvas, 'HC-SR04', Offset(sensorX, sensorY - 8), 5.5, Colors.white70, align: TextAlign.center);

    // Two Silver Transducer Cylinders (T and R) pointing down
    final double barrelW = 18.0;
    final double barrelH = 14.0;
    final double leftBarrelX = sensorX - 15.0;
    final double rightBarrelX = sensorX + 15.0;
    final double barrelY = sensorY + 13.0;

    void drawTransducer(double cx, String label, bool isTrigger) {
      final Rect barrelRect = Rect.fromCenter(center: Offset(cx, barrelY + barrelH / 2), width: barrelW, height: barrelH);
      // Silver barrel body
      canvas.drawRRect(
        RRect.fromRectAndRadius(barrelRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFF94A3B8),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(barrelRect, const Radius.circular(3)),
        Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0,
      );
      // Inner acoustic chamber rim
      final Rect innerRim = Rect.fromCenter(center: Offset(cx, barrelY + barrelH - 2), width: barrelW - 4, height: 4);
      canvas.drawOval(innerRim, Paint()..color = const Color(0xFF1E293B));

      // Mesh grille pattern
      for (double mx = cx - 5; mx <= cx + 5; mx += 2.5) {
        canvas.drawLine(Offset(mx, barrelY + 2), Offset(mx, barrelY + barrelH - 3), Paint()..color = const Color(0xFF475569)..strokeWidth = 0.8);
      }
      // Label T / R
      _drawLabel(canvas, label, Offset(cx, barrelY + 2), 6.5, Colors.white, align: TextAlign.center);
    }

    drawTransducer(leftBarrelX, 'T', true);
    drawTransducer(rightBarrelX, 'R', false);

    // Indicator LEDs on PCB
    canvas.drawCircle(Offset(sensorX - 22, sensorY), 2.0, Paint()..color = Colors.redAccent);
    canvas.drawCircle(
      Offset(sensorX + 22, sensorY),
      2.0,
      Paint()..color = objectDetected ? Colors.greenAccent : Colors.greenAccent.withValues(alpha: 0.3),
    );
    if (objectDetected) {
      canvas.drawCircle(
        Offset(sensorX + 22, sensorY),
        4.5,
        Paint()..color = Colors.greenAccent.withValues(alpha: 0.5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    // 5. Sound Wave and Detection Ray Animation
    final double beamEndY = objectDetected ? (beltY - 28.0) : beltY;
    final double waveSpan = beamEndY - (barrelY + barrelH);

    // Downward ultrasonic waves emanating from Transmitter (T)
    for (int i = 0; i < 3; i++) {
      final double wavePhase = ((tick + (i * 0.33)) % 1.0);
      final double waveY = (barrelY + barrelH) + wavePhase * waveSpan;
      final double arcRadius = 10.0 + wavePhase * 28.0;
      final double alpha = (1.0 - wavePhase).clamp(0.1, 0.85);

      final Paint wavePaint = Paint()
        ..color = (objectDetected ? Colors.cyanAccent : const Color(0xFF38BDF8)).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = objectDetected ? 2.2 : 1.5;

      canvas.drawArc(
        Rect.fromCenter(center: Offset(leftBarrelX, waveY), width: arcRadius * 2, height: arcRadius * 0.7),
        0.1,
        math.pi - 0.2,
        false,
        wavePaint,
      );
    }

    // Upward reflected echo waves bouncing back to Receiver (R) when parcel is present
    if (objectDetected) {
      for (int j = 0; j < 3; j++) {
        final double echoPhase = ((1.0 - ((tick + (j * 0.33)) % 1.0)));
        final double echoY = beamEndY - (1.0 - echoPhase) * waveSpan;
        final double arcRadius = 8.0 + (1.0 - echoPhase) * 22.0;

        final Paint echoPaint = Paint()
          ..color = Colors.amberAccent.withValues(alpha: (echoPhase * 0.75).clamp(0.1, 0.8))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;

        canvas.drawArc(
          Rect.fromCenter(center: Offset(rightBarrelX, echoY), width: arcRadius * 2, height: arcRadius * 0.7),
          math.pi + 0.1,
          math.pi - 0.2,
          false,
          echoPaint,
        );
      }

      // Detection impact spark on top of parcel
      canvas.drawCircle(
        Offset(sensorX, beamEndY),
        6.0,
        Paint()..color = Colors.cyanAccent.withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        Offset(sensorX, beamEndY),
        14.0,
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );

      // Distance Dimension Tag
      final double tagX = sensorX + 38.0;
      final double tagY = (barrelY + barrelH + beamEndY) / 2;
      canvas.drawLine(Offset(sensorX + 26, barrelY + barrelH), Offset(sensorX + 26, beamEndY), Paint()..color = Colors.amberAccent..strokeWidth = 1.2);
      canvas.drawLine(Offset(sensorX + 22, barrelY + barrelH), Offset(sensorX + 30, barrelY + barrelH), Paint()..color = Colors.amberAccent..strokeWidth = 1.2);
      canvas.drawLine(Offset(sensorX + 22, beamEndY), Offset(sensorX + 30, beamEndY), Paint()..color = Colors.amberAccent..strokeWidth = 1.2);
      _drawLabel(canvas, '${distance.toStringAsFixed(0)} cm', Offset(tagX, tagY - 4), 8.0, Colors.amberAccent);
      _drawLabel(canvas, '(< 20)', Offset(tagX, tagY + 6), 6.5, Colors.amberAccent.withValues(alpha: 0.8));
    }

    // 6. Draw Moving Parcels on Conveyor
    final double pSize = 28.0;
    for (final double pProg in parcels) {
      double px = 0.0;
      double py = 0.0;
      double rot = 0.0;

      if (pProg < 0.72) {
        final double t = pProg / 0.72;
        px = beltW * t;
        py = beltY - pSize;
      } else {
        // Tumble into collection bin
        final double t = ((pProg - 0.72) / 0.28).clamp(0.0, 1.0);
        final double startX = beltW;
        final double startY = beltY - pSize;
        final double endX = binX + binW * 0.4;
        final double endY = binY + binH - pSize;

        px = startX + t * (endX - startX);
        py = startY + t * t * (endY - startY);
        rot = t * (math.pi / 2.5);
      }

      _drawParcelBox(canvas, Offset(px, py), pSize, pSize, rot);
    }

    // 7. Wall-Mounted 128×64 OLED Display (Top Left)
    final double oledX = 14.0;
    final double oledY = 12.0;
    final double oledW = 128.0;
    final double oledH = 68.0;
    final Rect oledRect = Rect.fromLTWH(oledX, oledY, oledW, oledH);

    // Bezel
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(oledRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 4 Corner Mounting Screws
    void drawScrew(double sx, double sy) {
      canvas.drawCircle(Offset(sx, sy), 2.0, Paint()..color = const Color(0xFF64748B));
      canvas.drawCircle(Offset(sx, sy), 2.0, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 0.5);
    }
    drawScrew(oledX + 5, oledY + 5);
    drawScrew(oledX + oledW - 5, oledY + 5);
    drawScrew(oledX + 5, oledY + oledH - 5);
    drawScrew(oledX + oledW - 5, oledY + oledH - 5);

    // Screen Glass
    final Rect screenRect = Rect.fromLTWH(oledX + 7, oledY + 7, oledW - 14, oledH - 14);
    canvas.drawRRect(RRect.fromRectAndRadius(screenRect, const Radius.circular(4)), Paint()..color = const Color(0xFF030712));

    // Pixel scanline effect
    final Paint scanline = Paint()..color = const Color(0xFF00E5FF).withValues(alpha: 0.03)..strokeWidth = 0.8;
    for (double sy = oledY + 8; sy < oledY + oledH - 8; sy += 3.0) {
      canvas.drawLine(Offset(oledX + 7, sy), Offset(oledX + oledW - 7, sy), scanline);
    }

    // OLED Content
    final String countPadded = objectCount.toString().padLeft(3, '0');
    _drawLabel(canvas, 'SSD1306 128x64 OLED', Offset(oledX + 11, oledY + 11), 6.5, const Color(0xFF00E5FF));
    _drawLabel(canvas, 'PARCEL COUNT', Offset(oledX + 11, oledY + 23), 7.0, Colors.white70);
    _drawLabel(canvas, countPadded, Offset(oledX + 11, oledY + 34), 16.0, const Color(0xFF00E5FF), isBold: true);
    _drawLabel(canvas, 'DIST: ${distance.toStringAsFixed(0)} cm', Offset(oledX + 66, oledY + 35), 7.5, Colors.white);
    _drawLabel(
      canvas,
      objectDetected ? '● DETECTED' : '○ SCANNING',
      Offset(oledX + 66, oledY + 47),
      7.0,
      objectDetected ? Colors.greenAccent : const Color(0xFF00E5FF).withValues(alpha: 0.6),
    );
  }

  void _drawParcelBox(Canvas canvas, Offset pos, double w, double h, double rot) {
    canvas.save();
    canvas.translate(pos.dx + w / 2, pos.dy + h / 2);
    canvas.rotate(rot);

    final Rect rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);

    // Drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(1, 2)), const Radius.circular(2)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    // Kraft paper box body
    final Paint boxPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD97706), Color(0xFFB45309)],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), boxPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(2)),
      Paint()..color = const Color(0xFF78350F)..style = PaintingStyle.stroke..strokeWidth = 1.0,
    );

    // Brown packing tape down middle
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: w * 0.35, height: h),
      Paint()..color = const Color(0xFF92400E).withValues(alpha: 0.6),
    );

    // White shipping label with mini barcode
    final Rect labelRect = Rect.fromCenter(center: Offset(w * 0.2, -h * 0.15), width: 9, height: 7);
    canvas.drawRect(labelRect, Paint()..color = Colors.white.withValues(alpha: 0.85));
    canvas.drawLine(Offset(labelRect.left + 2, labelRect.top + 2), Offset(labelRect.left + 2, labelRect.bottom - 2), Paint()..color = Colors.black..strokeWidth = 0.8);
    canvas.drawLine(Offset(labelRect.left + 4, labelRect.top + 2), Offset(labelRect.left + 4, labelRect.bottom - 2), Paint()..color = Colors.black..strokeWidth = 0.8);
    canvas.drawLine(Offset(labelRect.left + 6, labelRect.top + 2), Offset(labelRect.left + 6, labelRect.bottom - 2), Paint()..color = Colors.black..strokeWidth = 0.8);

    canvas.restore();
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _UltrasonicConveyorPainter old) =>
      old.objectCount != objectCount ||
      old.distance != distance ||
      old.objectDetected != objectDetected ||
      old.tick != tick ||
      old.beltOffset != beltOffset;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _RelayMotorPainter (Actuators · Stage 1 · Level 2)
// ═══════════════════════════════════════════════════════════════════════════
class _RelayMotorPainter extends CustomPainter {
  final bool relayActive;
  final double motorAngle;
  final double motorRpm;
  final double tick;

  const _RelayMotorPainter({
    required this.relayActive,
    required this.motorAngle,
    required this.motorRpm,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Dark Blueprint Grid Background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0A0F1D), Color(0xFF0F172A)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final Paint gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1.0;
    for (double x = 20; x < w; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 20; y < h; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // 2. Optical Isolation Barrier (Dashed Line)
    final double barrierX = w * 0.42;
    final Paint barrierPaint = Paint()
      ..color = const Color(0xFF8B5CF6).withValues(alpha: 0.4)
      ..strokeWidth = 1.5;
    for (double by = 15; by < h - 15; by += 10) {
      canvas.drawLine(Offset(barrierX, by), Offset(barrierX, by + 5), barrierPaint);
    }
    _drawLabel(canvas, 'ISOLATION BARRIER', Offset(barrierX - 4, 12), 7.0, const Color(0xFFA78BFA), align: TextAlign.right, isBold: true);
    _drawLabel(canvas, '3.3V LOGIC', Offset(20, 14), 7.5, const Color(0xFF38BDF8), isBold: true);
    _drawLabel(canvas, '9.0V LOAD', Offset(w - 20, 14), 7.5, const Color(0xFFF59E0B), align: TextAlign.right, isBold: true);

    // 3. Draw ESP32 Module Representation (Left side)
    final double espX = 14.0;
    final double espY = h * 0.28;
    final double espW = 68.0;
    final double espH = 95.0;
    final Rect espRect = Rect.fromLTWH(espX, espY, espW, espH);
    canvas.drawRRect(RRect.fromRectAndRadius(espRect, const Radius.circular(6)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(espRect, const Radius.circular(6)), Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.2);

    // Metal RF Shield
    final Rect shieldRect = Rect.fromLTWH(espX + 8, espY + 18, espW - 16, 42);
    canvas.drawRRect(RRect.fromRectAndRadius(shieldRect, const Radius.circular(3)), Paint()..color = const Color(0xFF94A3B8));
    _drawLabel(canvas, 'ESP-WROOM-32', Offset(espX + espW / 2, espY + 34), 6.0, const Color(0xFF1E293B), align: TextAlign.center, isBold: true);

    // Antenna trace at top
    final Paint antPaint = Paint()..color = const Color(0xFFD97706)..strokeWidth = 1.5;
    canvas.drawLine(Offset(espX + 12, espY + 8), Offset(espX + espW - 12, espY + 8), antPaint);
    _drawLabel(canvas, 'ESP32', Offset(espX + espW / 2, espY + espH - 14), 8.0, Colors.white70, align: TextAlign.center, isBold: true);

    // GPIO 23 Pin on ESP32
    final Offset gpio23Pos = Offset(espX + espW, espY + espH * 0.65);
    canvas.drawCircle(gpio23Pos, 3.5, Paint()..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF64748B));
    _drawLabel(canvas, 'D23', Offset(gpio23Pos.dx - 8, gpio23Pos.dy - 4), 6.5, Colors.white, align: TextAlign.right);

    // 4. Draw Relay Module (Center)
    final double relayX = barrierX - 25.0;
    final double relayY = h * 0.22;
    final double relayW = 100.0;
    final double relayH = 118.0;
    final Rect relayModuleRect = Rect.fromLTWH(relayX, relayY, relayW, relayH);

    // Blue PCB Board
    canvas.drawRRect(RRect.fromRectAndRadius(relayModuleRect, const Radius.circular(8)), Paint()..color = const Color(0xFF1E3A8A));
    canvas.drawRRect(RRect.fromRectAndRadius(relayModuleRect, const Radius.circular(8)), Paint()..color = const Color(0xFF3B82F6)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    _drawLabel(canvas, '5V RELAY MODULE', Offset(relayX + relayW / 2, relayY + 8), 7.0, Colors.white70, align: TextAlign.center, isBold: true);

    // Songle Relay Cube (Iconic bright cyan-blue cube)
    final Rect cubeRect = Rect.fromLTWH(relayX + 12, relayY + 22, relayW - 24, 60);
    final Paint cubePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: relayActive
            ? [const Color(0xFF0284C7), const Color(0xFF0369A1)]
            : [const Color(0xFF075985), const Color(0xFF0C4A6E)],
      ).createShader(cubeRect);
    canvas.drawRRect(RRect.fromRectAndRadius(cubeRect, const Radius.circular(5)), cubePaint);
    canvas.drawRRect(RRect.fromRectAndRadius(cubeRect, const Radius.circular(5)), Paint()..color = const Color(0xFF38BDF8)..style = PaintingStyle.stroke..strokeWidth = 1.0);

    // Relay markings
    _drawLabel(canvas, 'SONGLE', Offset(relayX + relayW / 2, relayY + 27), 7.0, Colors.white, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, 'SRD-05VDC-SL-C', Offset(relayX + relayW / 2, relayY + 37), 6.0, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, '10A 250VAC', Offset(relayX + relayW / 2, relayY + 47), 5.5, Colors.white54, align: TextAlign.center);

    // Internal Schematic Window in the cube (Animated Switch Blade!)
    final Rect windowRect = Rect.fromLTWH(relayX + 20, relayY + 56, relayW - 40, 22);
    canvas.drawRRect(RRect.fromRectAndRadius(windowRect, const Radius.circular(3)), Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.85));

    // Coil & Electromagnet inside
    final Paint coilPaint = Paint()
      ..color = relayActive ? const Color(0xFFF59E0B) : const Color(0xFF64748B)
      ..strokeWidth = 1.5;
    for (int c = 0; c < 4; c++) {
      canvas.drawCircle(Offset(windowRect.left + 8 + c * 5.0, windowRect.center.dy), 3.0, coilPaint..style = PaintingStyle.stroke);
    }

    // Switch contacts: COM, NC, NO
    final Offset comContact = Offset(windowRect.left + 30, windowRect.center.dy);
    final Offset ncContact = Offset(windowRect.right - 6, windowRect.top + 4);
    final Offset noContact = Offset(windowRect.right - 6, windowRect.bottom - 4);

    canvas.drawCircle(comContact, 2.0, Paint()..color = Colors.white);
    canvas.drawCircle(ncContact, 2.0, Paint()..color = Colors.white60);
    canvas.drawCircle(noContact, 2.0, Paint()..color = relayActive ? const Color(0xFF10B981) : Colors.white60);

    // Switch Blade
    final Offset targetContact = relayActive ? noContact : ncContact;
    final Paint bladePaint = Paint()
      ..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF94A3B8)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(comContact, targetContact, bladePaint);

    if (relayActive) {
      canvas.drawCircle(noContact, 5.0, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.5));
    }

    // Indicator LEDs: PWR (Red) and D1 (Green)
    final Offset pwrLedPos = Offset(relayX + 18, relayY + relayH - 18);
    final Offset d1LedPos = Offset(relayX + 34, relayY + relayH - 18);
    canvas.drawCircle(pwrLedPos, 3.0, Paint()..color = const Color(0xFFEF4444));
    canvas.drawCircle(pwrLedPos, 5.5, Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.4));
    _drawLabel(canvas, 'PWR', Offset(pwrLedPos.dx, pwrLedPos.dy + 5), 5.5, Colors.white54, align: TextAlign.center);

    final Color d1Col = relayActive ? const Color(0xFF10B981) : const Color(0xFF334155);
    canvas.drawCircle(d1LedPos, 3.0, Paint()..color = d1Col);
    if (relayActive) {
      canvas.drawCircle(d1LedPos, 6.0, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.5));
    }
    _drawLabel(canvas, 'ACT', Offset(d1LedPos.dx, d1LedPos.dy + 5), 5.5, Colors.white54, align: TextAlign.center);

    // Terminals on right (High voltage: NO, COM, NC)
    final double termX = relayX + relayW;
    final Offset termNo = Offset(termX, relayY + 30);
    final Offset termCom = Offset(termX, relayY + 52);
    final Offset termNc = Offset(termX, relayY + 74);
    void drawTerminal(Offset pos, String label) {
      canvas.drawRect(Rect.fromCenter(center: pos, width: 10, height: 12), Paint()..color = const Color(0xFF0F766E));
      canvas.drawCircle(pos, 2.5, Paint()..color = const Color(0xFFCBD5E1));
      _drawLabel(canvas, label, Offset(pos.dx - 8, pos.dy - 3.5), 6.5, Colors.white, align: TextAlign.right, isBold: true);
    }
    drawTerminal(termNo, 'NO');
    drawTerminal(termCom, 'COM');
    drawTerminal(termNc, 'NC');

    // Terminals on left (Logic: IN)
    final Offset termIn = Offset(relayX, relayY + relayH - 24);
    canvas.drawCircle(termIn, 3.0, Paint()..color = const Color(0xFFE2E8F0));
    _drawLabel(canvas, 'IN', Offset(termIn.dx + 6, termIn.dy - 3.5), 6.5, Colors.white70);

    // Control wire: GPIO 23 to Relay IN
    final Paint ctrlWirePaint = Paint()
      ..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF475569)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final Path ctrlPath = Path()
      ..moveTo(gpio23Pos.dx, gpio23Pos.dy)
      ..cubicTo(gpio23Pos.dx + 20, gpio23Pos.dy, termIn.dx - 20, termIn.dy, termIn.dx, termIn.dy);
    canvas.drawPath(ctrlPath, ctrlWirePaint);

    // 5. Draw 9V Battery (Top Right)
    final double batX = w * 0.76;
    final double batY = h * 0.16;
    final double batW = 42.0;
    final double batH = 60.0;
    final Rect batRect = Rect.fromLTWH(batX, batY, batW, batH);
    canvas.drawRRect(RRect.fromRectAndRadius(batRect, const Radius.circular(4)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(RRect.fromRectAndRadius(batRect, const Radius.circular(4)), Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.drawRect(Rect.fromLTWH(batX, batY, batW, 14), Paint()..color = const Color(0xFFD97706));
    final Offset batPosTerm = Offset(batX + 12, batY);
    final Offset batNegTerm = Offset(batX + batW - 12, batY);
    canvas.drawCircle(batPosTerm - const Offset(0, 3), 3.5, Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawCircle(batNegTerm - const Offset(0, 3), 4.5, Paint()..color = const Color(0xFF94A3B8));
    _drawLabel(canvas, '+', batPosTerm + const Offset(0, 2), 7.0, Colors.black, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, '-', batNegTerm + const Offset(0, 2), 7.0, Colors.black, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, '9V BAT', Offset(batX + batW / 2, batY + 28), 6.5, Colors.white, align: TextAlign.center, isBold: true);

    // 6. Draw DC Motor with Rotating Fan/Propeller (Bottom Right)
    final double motorCenterX = w * 0.82;
    final double motorCenterY = h * 0.70;
    final double motorRadius = 26.0;

    canvas.drawCircle(Offset(motorCenterX, motorCenterY), motorRadius, Paint()..color = const Color(0xFF334155));
    canvas.drawCircle(Offset(motorCenterX, motorCenterY), motorRadius, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 2.0);
    final Offset motorPos = Offset(motorCenterX - 18, motorCenterY + motorRadius - 4);
    final Offset motorNeg = Offset(motorCenterX + 18, motorCenterY + motorRadius - 4);
    canvas.drawCircle(motorPos, 3.0, Paint()..color = const Color(0xFFDC2626));
    canvas.drawCircle(motorNeg, 3.0, Paint()..color = const Color(0xFF1E293B));
    _drawLabel(canvas, '+', motorPos + const Offset(0, 4), 6.5, Colors.redAccent, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, '-', motorNeg + const Offset(0, 4), 6.5, Colors.white60, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, 'DC MOTOR', Offset(motorCenterX, motorCenterY - motorRadius - 10), 7.5, Colors.white, align: TextAlign.center, isBold: true);

    // Rotating 3-Blade Fan
    final double bladeLen = 38.0;
    final Paint fanBladePaint = Paint()
      ..color = relayActive ? const Color(0xFF06B6D4) : const Color(0xFF475569)
      ..style = PaintingStyle.fill;
    final Paint fanBladeBorder = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int b = 0; b < 3; b++) {
      final double angle = motorAngle + (b * 2 * math.pi / 3);
      final Path bladePath = Path();
      bladePath.moveTo(motorCenterX, motorCenterY);
      bladePath.quadraticBezierTo(
        motorCenterX + math.cos(angle + 0.3) * (bladeLen * 0.6),
        motorCenterY + math.sin(angle + 0.3) * (bladeLen * 0.6),
        motorCenterX + math.cos(angle) * bladeLen,
        motorCenterY + math.sin(angle) * bladeLen,
      );
      bladePath.quadraticBezierTo(
        motorCenterX + math.cos(angle - 0.25) * (bladeLen * 0.7),
        motorCenterY + math.sin(angle - 0.25) * (bladeLen * 0.7),
        motorCenterX,
        motorCenterY,
      );
      bladePath.close();
      canvas.drawPath(bladePath, fanBladePaint);
      canvas.drawPath(bladePath, fanBladeBorder);
    }
    canvas.drawCircle(Offset(motorCenterX, motorCenterY), 6.0, Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawCircle(Offset(motorCenterX, motorCenterY), 2.0, Paint()..color = const Color(0xFF0F172A));

    if (motorRpm > 100) {
      final Paint motionPaint = Paint()
        ..color = const Color(0xFF06B6D4).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(motorCenterX, motorCenterY), bladeLen + 4, motionPaint);
    }

    // 7. Power Circuit Wiring
    // Wire 1: Battery (+) to Relay COM
    final Path wireBatToCom = Path()
      ..moveTo(batPosTerm.dx, batPosTerm.dy - 4)
      ..lineTo(batPosTerm.dx, batY - 10)
      ..lineTo(termCom.dx + 25, batY - 10)
      ..lineTo(termCom.dx + 25, termCom.dy)
      ..lineTo(termCom.dx, termCom.dy);
    canvas.drawPath(wireBatToCom, Paint()..color = const Color(0xFFDC2626)..strokeWidth = 2.0..style = PaintingStyle.stroke);

    // Wire 2: Relay NO to Motor (+)
    final Path wireNoToMotor = Path()
      ..moveTo(termNo.dx, termNo.dy)
      ..lineTo(w * 0.72, termNo.dy)
      ..cubicTo(w * 0.74, termNo.dy + 30, motorPos.dx - 20, motorPos.dy, motorPos.dx, motorPos.dy);
    final Color noWireCol = relayActive ? const Color(0xFF10B981) : const Color(0xFF475569);
    canvas.drawPath(wireNoToMotor, Paint()..color = noWireCol..strokeWidth = 2.0..style = PaintingStyle.stroke);

    // Wire 3: Motor (-) back to Battery (-)
    final Path wireMotorToBat = Path()
      ..moveTo(motorNeg.dx, motorNeg.dy)
      ..lineTo(motorNeg.dx + 15, motorNeg.dy)
      ..lineTo(motorNeg.dx + 15, batNegTerm.dy - 16)
      ..lineTo(batNegTerm.dx, batNegTerm.dy - 16)
      ..lineTo(batNegTerm.dx, batNegTerm.dy - 4);
    canvas.drawPath(wireMotorToBat, Paint()..color = const Color(0xFF1E293B)..strokeWidth = 2.0..style = PaintingStyle.stroke);
    canvas.drawPath(wireMotorToBat, Paint()..color = const Color(0xFF64748B)..strokeWidth = 1.0..style = PaintingStyle.stroke);

    // 8. Animated current dots
    if (relayActive) {
      final double pulseProgress = (tick * 4.0) % 1.0;
      final Paint dotPaint = Paint()..color = const Color(0xFFFDE047);
      for (double p = 0.0; p < 1.0; p += 0.25) {
        final double pos = (p + pulseProgress) % 1.0;
        final Offset? pt = _getPointOnPath(wireNoToMotor, pos);
        if (pt != null) canvas.drawCircle(pt, 2.5, dotPaint);
      }
    }
  }

  Offset? _getPointOnPath(Path path, double fraction) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return null;
    final metric = metrics.first;
    final tangent = metric.getTangentForOffset(metric.length * fraction);
    return tangent?.position;
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _RelayMotorPainter old) =>
      old.relayActive != relayActive ||
      old.motorAngle != motorAngle ||
      old.motorRpm != motorRpm ||
      old.tick != tick;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _ServoMotorPainter (Actuators · Stage 2 · Level 2)
// ═══════════════════════════════════════════════════════════════════════════
class _ServoMotorPainter extends CustomPainter {
  final double servoAngle;
  final double pwmPulseWidth;

  const _ServoMotorPainter({
    required this.servoAngle,
    required this.pwmPulseWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Dark Blueprint Background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final Offset center = Offset(w * 0.52, h * 0.54);
    final double arcRadius = math.min(w, h) * 0.42;

    // 2. Protractor Arc (0° to 180°)
    final Paint arcBasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawArc(Rect.fromCircle(center: center, radius: arcRadius), math.pi, math.pi, false, arcBasePaint);

    // Active Sector (0° to 90°) Highlight
    final Paint activeSectorPaint = Paint()
      ..color = const Color(0xFF06B6D4).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final Path sectorPath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: arcRadius), -math.pi * 0.5, math.pi * 0.5, false)
      ..close();
    canvas.drawPath(sectorPath, activeSectorPaint);

    final Paint activeArcPaint = Paint()
      ..color = const Color(0xFF06B6D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawArc(Rect.fromCircle(center: center, radius: arcRadius), -math.pi * 0.5, math.pi * 0.5, false, activeArcPaint);

    // Angle Graduation Ticks
    for (int deg = 0; deg <= 180; deg += 15) {
      final double rad = -math.pi + (deg * math.pi / 180.0);
      final bool isKey = (deg == 0 || deg == 45 || deg == 90 || deg == 180);
      final double tickLen = isKey ? 12.0 : 6.0;
      final Offset p1 = Offset(center.dx + math.cos(rad) * (arcRadius - tickLen), center.dy + math.sin(rad) * (arcRadius - tickLen));
      final Offset p2 = Offset(center.dx + math.cos(rad) * arcRadius, center.dy + math.sin(rad) * arcRadius);

      final Paint tickPaint = Paint()
        ..color = isKey ? const Color(0xFF38BDF8) : Colors.white24
        ..strokeWidth = isKey ? 2.0 : 1.0;
      canvas.drawLine(p1, p2, tickPaint);

      if (isKey) {
        final Offset labelPos = Offset(center.dx + math.cos(rad) * (arcRadius + 14), center.dy + math.sin(rad) * (arcRadius + 14));
        _drawLabel(canvas, '$deg°', labelPos - const Offset(0, 4), 7.5, const Color(0xFF38BDF8), align: TextAlign.center, isBold: true);
      }
    }

    // 3. Servo Body
    final double servoW = 80.0;
    final double servoH = 65.0;
    final Rect servoBox = Rect.fromCenter(center: center + const Offset(0, 25), width: servoW, height: servoH);

    canvas.drawRRect(RRect.fromRectAndRadius(servoBox, const Radius.circular(6)), Paint()..color = const Color(0xFF1D4ED8).withValues(alpha: 0.85));
    canvas.drawRRect(RRect.fromRectAndRadius(servoBox, const Radius.circular(6)), Paint()..color = const Color(0xFF60A5FA)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Mounting tabs
    final Rect leftTab = Rect.fromLTWH(servoBox.left - 12, servoBox.top + 10, 12, 14);
    final Rect rightTab = Rect.fromLTWH(servoBox.right, servoBox.top + 10, 12, 14);
    canvas.drawRRect(RRect.fromRectAndRadius(leftTab, const Radius.circular(2)), Paint()..color = const Color(0xFF1E40AF));
    canvas.drawRRect(RRect.fromRectAndRadius(rightTab, const Radius.circular(2)), Paint()..color = const Color(0xFF1E40AF));
    canvas.drawCircle(Offset(leftTab.left + 5, leftTab.center.dy), 2.2, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(Offset(rightTab.right - 5, rightTab.center.dy), 2.2, Paint()..color = const Color(0xFF0F172A));

    // Internal Gear Train
    canvas.drawCircle(Offset(center.dx - 14, center.dy + 16), 11.0, Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: 0.6));
    canvas.drawCircle(Offset(center.dx + 4, center.dy + 22), 8.0, Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.6));
    _drawLabel(canvas, 'SG90 Micro Servo', Offset(center.dx, servoBox.bottom - 12), 7.0, Colors.white70, align: TextAlign.center, isBold: true);

    // 4. Rotating Servo Horn
    final double radAngle = 0.0 - (servoAngle * math.pi / 180.0);

    canvas.drawCircle(center, 9.0, Paint()..color = const Color(0xFFF1F5F9));
    canvas.drawCircle(center, 9.0, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    final double armLen = arcRadius - 10.0;
    final Path hornPath = Path();
    hornPath.moveTo(center.dx - math.sin(radAngle) * 7.0, center.dy + math.cos(radAngle) * 7.0);
    hornPath.lineTo(center.dx + math.cos(radAngle) * armLen - math.sin(radAngle) * 3.5, center.dy + math.sin(radAngle) * armLen + math.cos(radAngle) * 3.5);
    hornPath.arcToPoint(
      Offset(center.dx + math.cos(radAngle) * armLen + math.sin(radAngle) * 3.5, center.dy + math.sin(radAngle) * armLen - math.cos(radAngle) * 3.5),
      radius: const Radius.circular(3.5),
    );
    hornPath.lineTo(center.dx + math.sin(radAngle) * 7.0, center.dy - math.cos(radAngle) * 7.0);
    hornPath.close();

    canvas.drawPath(hornPath, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawPath(hornPath, Paint()..color = const Color(0xFF64748B)..style = PaintingStyle.stroke..strokeWidth = 1.2);

    for (int h = 1; h <= 4; h++) {
      final double dist = (armLen / 5.0) * h;
      final Offset holePos = Offset(center.dx + math.cos(radAngle) * dist, center.dy + math.sin(radAngle) * dist);
      canvas.drawCircle(holePos, 1.8, Paint()..color = const Color(0xFF0F172A));
    }
    canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFFD97706));
    canvas.drawCircle(center, 1.0, Paint()..color = Colors.black);

    // 5. Ribbon Cable
    final double wireY = servoBox.bottom;
    void drawLead(double wx, Color col, String pin) {
      canvas.drawLine(Offset(wx, wireY), Offset(wx, h - 8), Paint()..color = col..strokeWidth = 3.5..strokeCap = StrokeCap.round);
      _drawLabel(canvas, pin, Offset(wx, h - 16), 5.5, Colors.white, align: TextAlign.center);
    }
    drawLead(center.dx - 8, const Color(0xFF78350F), 'GND');
    drawLead(center.dx, const Color(0xFFDC2626), '5V');
    drawLead(center.dx + 8, const Color(0xFFF97316), 'SIG');

    // 6. Mini PWM Oscilloscope
    final double scopeX = 14.0;
    final double scopeY = 14.0;
    final double scopeW = 110.0;
    final double scopeH = 58.0;
    final Rect scopeRect = Rect.fromLTWH(scopeX, scopeY, scopeW, scopeH);

    canvas.drawRRect(RRect.fromRectAndRadius(scopeRect, const Radius.circular(6)), Paint()..color = const Color(0xFF020617));
    canvas.drawRRect(RRect.fromRectAndRadius(scopeRect, const Radius.circular(6)), Paint()..color = const Color(0xFF06B6D4)..style = PaintingStyle.stroke..strokeWidth = 1.2);

    _drawLabel(canvas, 'PWM SCOPE (50Hz)', Offset(scopeX + 6, scopeY + 6), 6.5, const Color(0xFF38BDF8), isBold: true);

    final Paint gridP = Paint()..color = const Color(0xFF06B6D4).withValues(alpha: 0.15)..strokeWidth = 0.8;
    canvas.drawLine(Offset(scopeX + 6, scopeY + scopeH / 2), Offset(scopeX + scopeW - 6, scopeY + scopeH / 2), gridP);

    final double highW = (pwmPulseWidth / 20000.0) * (scopeW - 20) * 4.0;
    final double waveBaseY = scopeY + scopeH - 14;
    final double waveHighY = scopeY + 22;

    final Path wavePath = Path()
      ..moveTo(scopeX + 10, waveBaseY)
      ..lineTo(scopeX + 14, waveBaseY)
      ..lineTo(scopeX + 14, waveHighY)
      ..lineTo(scopeX + 14 + highW, waveHighY)
      ..lineTo(scopeX + 14 + highW, waveBaseY)
      ..lineTo(scopeX + scopeW - 10, waveBaseY);

    canvas.drawPath(
      wavePath,
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawLabel(canvas, '${pwmPulseWidth.toStringAsFixed(0)} µs', Offset(scopeX + 16 + highW / 2, waveHighY - 7), 6.0, const Color(0xFFFBBF24), align: TextAlign.center);
    _drawLabel(canvas, '20ms Frame', Offset(scopeX + scopeW - 8, waveBaseY + 3), 5.5, Colors.white54, align: TextAlign.right);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _ServoMotorPainter old) =>
      old.servoAngle != servoAngle || old.pwmPulseWidth != pwmPulseWidth;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _L298nMotorPainter (Actuators · Stage 3 · Level 2)
// ═══════════════════════════════════════════════════════════════════════════
class _L298nMotorPainter extends CustomPainter {
  final int direction;
  final double speedPwm;
  final double motorAngle;
  final double motorSpeed;
  final int phase;
  final double countdown;

  const _L298nMotorPainter({
    required this.direction,
    required this.speedPwm,
    required this.motorAngle,
    required this.motorSpeed,
    required this.phase,
    required this.countdown,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Blueprint Grid Background
    final Rect bgRect = Rect.fromLTWH(0, 0, w, h);
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final Paint gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1.0;
    for (double x = 20; x < w; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 20; y < h; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // 2. Draw L298N Module (Left Side)
    final double modX = 14.0;
    final double modY = 16.0;
    final double modW = 90.0;
    final double modH = 115.0;
    final Rect modRect = Rect.fromLTWH(modX, modY, modW, modH);

    canvas.drawRRect(RRect.fromRectAndRadius(modRect, const Radius.circular(8)), Paint()..color = const Color(0xFF991B1B));
    canvas.drawRRect(RRect.fromRectAndRadius(modRect, const Radius.circular(8)), Paint()..color = const Color(0xFFEF4444)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    _drawLabel(canvas, 'L298N DUAL H-BRIDGE', Offset(modX + modW / 2, modY + 6), 6.0, Colors.white, align: TextAlign.center, isBold: true);

    // Heatsink
    final Rect sinkRect = Rect.fromCenter(center: Offset(modX + modW / 2, modY + 44), width: 55, height: 36);
    canvas.drawRRect(RRect.fromRectAndRadius(sinkRect, const Radius.circular(3)), Paint()..color = const Color(0xFF0F172A));
    for (double fx = sinkRect.left + 5; fx < sinkRect.right - 4; fx += 7) {
      canvas.drawLine(Offset(fx, sinkRect.top), Offset(fx, sinkRect.bottom), Paint()..color = const Color(0xFF334155)..strokeWidth = 2.0);
    }
    canvas.drawRect(Rect.fromCenter(center: sinkRect.center, width: 22, height: 16), Paint()..color = const Color(0xFF1E293B));
    _drawLabel(canvas, 'L298', sinkRect.center - const Offset(0, 3.5), 6.5, Colors.white70, align: TextAlign.center, isBold: true);

    // Screw Terminals: OUT1 & OUT2
    final Offset out1Term = Offset(modX + 18, modY + modH - 14);
    final Offset out2Term = Offset(modX + 36, modY + modH - 14);
    void drawScrewTerm(Offset pos, String label) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: pos, width: 14, height: 14), const Radius.circular(2)), Paint()..color = const Color(0xFF1D4ED8));
      canvas.drawCircle(pos, 3.0, Paint()..color = const Color(0xFFCBD5E1));
      _drawLabel(canvas, label, Offset(pos.dx, pos.dy + 8), 5.5, Colors.white70, align: TextAlign.center);
    }
    drawScrewTerm(out1Term, 'OUT1');
    drawScrewTerm(out2Term, 'OUT2');

    // Direction LEDs
    final Offset ledIn1 = Offset(modX + modW - 22, modY + modH - 24);
    final Offset ledIn2 = Offset(modX + modW - 10, modY + modH - 24);
    final bool in1High = (direction == 1);
    final bool in2High = (direction == -1);
    canvas.drawCircle(ledIn1, 3.0, Paint()..color = in1High ? const Color(0xFF10B981) : const Color(0xFF334155));
    if (in1High) canvas.drawCircle(ledIn1, 6.0, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.5));
    canvas.drawCircle(ledIn2, 3.0, Paint()..color = in2High ? const Color(0xFFF97316) : const Color(0xFF334155));
    if (in2High) canvas.drawCircle(ledIn2, 6.0, Paint()..color = const Color(0xFFF97316).withValues(alpha: 0.5));
    _drawLabel(canvas, 'IN1', ledIn1 + const Offset(0, 5), 5.0, Colors.white54, align: TextAlign.center);
    _drawLabel(canvas, 'IN2', ledIn2 + const Offset(0, 5), 5.0, Colors.white54, align: TextAlign.center);

    // 3. Center H-Bridge Transistor Schematic
    final double schX = w * 0.38;
    final double schY = h * 0.16;
    final double schW = w * 0.30;
    final double schH = h * 0.68;
    final Rect schRect = Rect.fromLTWH(schX, schY, schW, schH);

    canvas.drawRRect(RRect.fromRectAndRadius(schRect, const Radius.circular(8)), Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.8));
    canvas.drawRRect(RRect.fromRectAndRadius(schRect, const Radius.circular(8)), Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 1.0);
    _drawLabel(canvas, 'H-BRIDGE SCHEMATIC', Offset(schX + schW / 2, schY + 8), 6.5, const Color(0xFF38BDF8), align: TextAlign.center, isBold: true);

    final double qLeftX = schX + schW * 0.22;
    final double qRightX = schX + schW * 0.78;
    final double qTopY = schY + schH * 0.28;
    final double qBottomY = schY + schH * 0.76;

    final Offset vccRail = Offset(schX + schW / 2, schY + 22);
    final Offset gndRail = Offset(schX + schW / 2, schY + schH - 10);
    canvas.drawLine(Offset(qLeftX, vccRail.dy), Offset(qRightX, vccRail.dy), Paint()..color = const Color(0xFFEF4444)..strokeWidth = 2.0);
    _drawLabel(canvas, '+12V VCC', Offset(vccRail.dx, vccRail.dy - 8), 6.0, const Color(0xFFF87171), align: TextAlign.center, isBold: true);
    canvas.drawLine(Offset(qLeftX, gndRail.dy), Offset(qRightX, gndRail.dy), Paint()..color = const Color(0xFF64748B)..strokeWidth = 2.0);
    _drawLabel(canvas, 'GND', Offset(gndRail.dx, gndRail.dy + 3), 6.0, Colors.white60, align: TextAlign.center);

    final bool q1On = (direction == 1);
    final bool q4On = (direction == 1);
    final bool q3On = (direction == -1);
    final bool q2On = (direction == -1);

    void drawSwitch(Offset pos, String label, bool isOn, Color onColor) {
      final Rect swBox = Rect.fromCenter(center: pos, width: 22, height: 16);
      canvas.drawRRect(RRect.fromRectAndRadius(swBox, const Radius.circular(3)), Paint()..color = isOn ? onColor.withValues(alpha: 0.2) : const Color(0xFF1E293B));
      canvas.drawRRect(RRect.fromRectAndRadius(swBox, const Radius.circular(3)), Paint()..color = isOn ? onColor : const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1.0);
      _drawLabel(canvas, label, pos - const Offset(0, 3.5), 6.0, isOn ? onColor : Colors.white60, align: TextAlign.center, isBold: true);
    }
    drawSwitch(Offset(qLeftX, qTopY), 'Q1', q1On, const Color(0xFF10B981));
    drawSwitch(Offset(qLeftX, qBottomY), 'Q2', q2On, const Color(0xFFF97316));
    drawSwitch(Offset(qRightX, qTopY), 'Q3', q3On, const Color(0xFFF97316));
    drawSwitch(Offset(qRightX, qBottomY), 'Q4', q4On, const Color(0xFF10B981));

    final Offset motorSchCenter = Offset(schX + schW / 2, schY + schH * 0.52);
    canvas.drawCircle(motorSchCenter, 13.0, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(motorSchCenter, 13.0, Paint()..color = const Color(0xFF06B6D4)..style = PaintingStyle.stroke..strokeWidth = 2.0);
    _drawLabel(canvas, 'M', motorSchCenter - const Offset(0, 4.5), 8.5, const Color(0xFF06B6D4), align: TextAlign.center, isBold: true);

    canvas.drawLine(Offset(qLeftX, qTopY + 8), Offset(qLeftX, qBottomY - 8), Paint()..color = const Color(0xFF475569)..strokeWidth = 1.5);
    canvas.drawLine(Offset(qRightX, qTopY + 8), Offset(qRightX, qBottomY - 8), Paint()..color = const Color(0xFF475569)..strokeWidth = 1.5);
    canvas.drawLine(Offset(qLeftX, motorSchCenter.dy), Offset(motorSchCenter.dx - 13, motorSchCenter.dy), Paint()..color = const Color(0xFF475569)..strokeWidth = 1.5);
    canvas.drawLine(Offset(motorSchCenter.dx + 13, motorSchCenter.dy), Offset(qRightX, motorSchCenter.dy), Paint()..color = const Color(0xFF475569)..strokeWidth = 1.5);

    if (direction == 1) {
      final Paint arrowP = Paint()..color = const Color(0xFF10B981)..strokeWidth = 2.5;
      canvas.drawLine(Offset(motorSchCenter.dx - 8, motorSchCenter.dy + 18), Offset(motorSchCenter.dx + 8, motorSchCenter.dy + 18), arrowP);
      canvas.drawLine(Offset(motorSchCenter.dx + 4, motorSchCenter.dy + 15), Offset(motorSchCenter.dx + 8, motorSchCenter.dy + 18), arrowP);
      canvas.drawLine(Offset(motorSchCenter.dx + 4, motorSchCenter.dy + 21), Offset(motorSchCenter.dx + 8, motorSchCenter.dy + 18), arrowP);
      _drawLabel(canvas, 'CURRENT ➔ (CW)', Offset(motorSchCenter.dx, motorSchCenter.dy + 22), 5.5, const Color(0xFF10B981), align: TextAlign.center, isBold: true);
    } else if (direction == -1) {
      final Paint arrowP = Paint()..color = const Color(0xFFF97316)..strokeWidth = 2.5;
      canvas.drawLine(Offset(motorSchCenter.dx + 8, motorSchCenter.dy + 18), Offset(motorSchCenter.dx - 8, motorSchCenter.dy + 18), arrowP);
      canvas.drawLine(Offset(motorSchCenter.dx - 4, motorSchCenter.dy + 15), Offset(motorSchCenter.dx - 8, motorSchCenter.dy + 18), arrowP);
      canvas.drawLine(Offset(motorSchCenter.dx - 4, motorSchCenter.dy + 21), Offset(motorSchCenter.dx - 8, motorSchCenter.dy + 18), arrowP);
      _drawLabel(canvas, 'CURRENT ⬅ (CCW)', Offset(motorSchCenter.dx, motorSchCenter.dy + 22), 5.5, const Color(0xFFF97316), align: TextAlign.center, isBold: true);
    } else {
      _drawLabel(canvas, '⏹ BRAKE / OPEN', Offset(motorSchCenter.dx, motorSchCenter.dy + 18), 5.5, const Color(0xFFEF4444), align: TextAlign.center, isBold: true);
    }

    // 4. Robotics DC Gear Motor & Wheel
    final double wheelCenterX = w * 0.85;
    final double wheelCenterY = h * 0.50;
    final double wheelRadius = 38.0;

    final Paint tirePaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), wheelRadius, tirePaint);
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), wheelRadius, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 3.0);

    final int notchCount = 16;
    for (int n = 0; n < notchCount; n++) {
      final double na = motorAngle + (n * 2 * math.pi / notchCount);
      final Offset n1 = Offset(wheelCenterX + math.cos(na) * (wheelRadius - 4), wheelCenterY + math.sin(na) * (wheelRadius - 4));
      final Offset n2 = Offset(wheelCenterX + math.cos(na) * wheelRadius, wheelCenterY + math.sin(na) * wheelRadius);
      canvas.drawLine(n1, n2, Paint()..color = const Color(0xFF64748B)..strokeWidth = 2.0);
    }

    final Color rimColor = direction == 1
        ? const Color(0xFF06B6D4)
        : direction == -1
            ? const Color(0xFFF97316)
            : const Color(0xFF334155);
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), wheelRadius * 0.65, Paint()..color = rimColor.withValues(alpha: 0.3));
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), wheelRadius * 0.65, Paint()..color = rimColor..style = PaintingStyle.stroke..strokeWidth = 2.5);

    for (int s = 0; s < 5; s++) {
      final double sa = motorAngle + (s * 2 * math.pi / 5);
      final Offset spEnd = Offset(wheelCenterX + math.cos(sa) * (wheelRadius * 0.62), wheelCenterY + math.sin(sa) * (wheelRadius * 0.62));
      canvas.drawLine(Offset(wheelCenterX, wheelCenterY), spEnd, Paint()..color = Colors.white70..strokeWidth = 2.0);
    }
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), 6.0, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawCircle(Offset(wheelCenterX, wheelCenterY), 2.5, Paint()..color = const Color(0xFF0F172A));

    if (direction != 0) {
      final double glowRadius = wheelRadius + 8.0;
      final Paint dirArcPaint = Paint()
        ..color = rimColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      final double startAngle = (direction == 1) ? motorAngle : -motorAngle;
      canvas.drawArc(Rect.fromCircle(center: Offset(wheelCenterX, wheelCenterY), radius: glowRadius), startAngle, math.pi * 1.2, false, dirArcPaint);
    }

    _drawLabel(canvas, direction == 1 ? '↻ CLOCKWISE' : direction == -1 ? '↺ COUNTER-CW' : 'STOPPED', Offset(wheelCenterX, wheelCenterY + wheelRadius + 14), 7.0, rimColor, align: TextAlign.center, isBold: true);

    // 5. 5-Second Timer Gauge
    final double gaugeX = w * 0.20;
    final double gaugeY = h * 0.84;
    final double gaugeR = 14.0;
    canvas.drawCircle(Offset(gaugeX, gaugeY), gaugeR, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(Offset(gaugeX, gaugeY), gaugeR, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 2.0);
    final double sweepFraction = (countdown / 5.0).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(gaugeX, gaugeY), radius: gaugeR),
      -math.pi / 2,
      sweepFraction * 2 * math.pi,
      false,
      Paint()..color = rimColor..style = PaintingStyle.stroke..strokeWidth = 2.5,
    );
    _drawLabel(canvas, '${countdown.toStringAsFixed(1)}s', Offset(gaugeX, gaugeY - 3.5), 6.5, Colors.white, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, 'PHASE TIMER', Offset(gaugeX, gaugeY + gaugeR + 3), 5.5, Colors.white54, align: TextAlign.center);
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _L298nMotorPainter old) =>
      old.direction != direction ||
      old.speedPwm != speedPwm ||
      old.motorAngle != motorAngle ||
      old.motorSpeed != motorSpeed ||
      old.phase != phase ||
      old.countdown != countdown;
}

// ════════════════════════════════════════════════════════════════════════════
//  _TemperatureReadingPainter (Temperature Sensor · Stage 1 · Level 2)
// ════════════════════════════════════════════════════════════════════════════
class _TemperatureReadingPainter extends CustomPainter {
  final double temperature;
  final double humidity;
  final double waveTick;

  _TemperatureReadingPainter({
    required this.temperature,
    required this.humidity,
    required this.waveTick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Blueprint Grid Background
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.4)
      ..strokeWidth = 1.0;
    for (double x = 0; x < w; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // 2. ESP32 Microcontroller (Left Side)
    final espRect = Rect.fromLTWH(w * 0.05, h * 0.18, w * 0.22, h * 0.62);
    final espRRect = RRect.fromRectAndRadius(espRect, const Radius.circular(8));
    canvas.drawRRect(espRRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      espRRect,
      Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // ESP32 Metal RF Shield
    final shieldRect = Rect.fromLTWH(espRect.left + 8, espRect.top + 14, espRect.width - 16, espRect.height * 0.42);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shieldRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFF475569),
    );
    _drawLabel(canvas, 'ESP32-WROOM', Offset(shieldRect.center.dx, shieldRect.center.dy - 6), 6.5, Colors.white70, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, 'Wi-Fi / BLE', Offset(shieldRect.center.dx, shieldRect.center.dy + 4), 5.5, Colors.cyanAccent, align: TextAlign.center);

    // Pin Headers
    final Offset p3v3 = Offset(espRect.right, espRect.top + espRect.height * 0.20);
    final Offset pGnd = Offset(espRect.right, espRect.top + espRect.height * 0.45);
    final Offset pGpio4 = Offset(espRect.right, espRect.top + espRect.height * 0.72);

    _drawPinDot(canvas, p3v3, '3V3', const Color(0xFFEF4444));
    _drawPinDot(canvas, pGnd, 'GND', const Color(0xFF94A3B8));
    _drawPinDot(canvas, pGpio4, 'GPIO 4', const Color(0xFF38BDF8));

    // 3. DHT11 Module (Right Side)
    final dhtRect = Rect.fromLTWH(w * 0.72, h * 0.18, w * 0.23, h * 0.62);
    final dhtRRect = RRect.fromRectAndRadius(dhtRect, const Radius.circular(8));

    // Classic Blue DHT11 Casing
    canvas.drawRRect(dhtRRect, Paint()..color = const Color(0xFF0284C7));
    canvas.drawRRect(
      dhtRRect,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Air Vent Slats
    final ventPaint = Paint()..color = const Color(0xFF0369A1)..strokeWidth = 2.5;
    for (int i = 0; i < 5; i++) {
      final double vy = dhtRect.top + 28 + (i * 12);
      canvas.drawLine(Offset(dhtRect.left + 10, vy), Offset(dhtRect.right - 10, vy), ventPaint);
    }

    _drawLabel(canvas, 'DHT11', Offset(dhtRect.center.dx, dhtRect.top + 10), 8.5, Colors.white, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, 'TEMP & HUMIDITY', Offset(dhtRect.center.dx, dhtRect.bottom - 22), 5.5, Colors.white70, align: TextAlign.center);

    // DHT11 Breakout Pins
    final Offset dhtVcc = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.22);
    final Offset dhtGnd = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.50);
    final Offset dhtData = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.78);

    _drawPinDot(canvas, dhtVcc, 'VCC', const Color(0xFFEF4444), isLeft: false);
    _drawPinDot(canvas, dhtGnd, 'GND', const Color(0xFF94A3B8), isLeft: false);
    _drawPinDot(canvas, dhtData, 'DATA', const Color(0xFF38BDF8), isLeft: false);

    // 4. Connecting Jumper Wires
    _drawWire(canvas, p3v3, dhtVcc, const Color(0xFFEF4444), -20);
    _drawWire(canvas, pGnd, dhtGnd, const Color(0xFF64748B), 0);
    _drawWire(canvas, pGpio4, dhtData, const Color(0xFF06B6D4), 20, isAnimated: true, tick: waveTick);

    // 5. Center Glass Thermometer
    final double thermoCenterX = w * 0.485;
    final double thermoTop = h * 0.16;
    final double thermoBottom = h * 0.72;
    final double bulbRadius = 14.0;
    final double tubeWidth = 10.0;

    // Tube background
    final tubeRect = Rect.fromLTRB(thermoCenterX - tubeWidth / 2, thermoTop, thermoCenterX + tubeWidth / 2, thermoBottom);
    canvas.drawRRect(RRect.fromRectAndRadius(tubeRect, Radius.circular(tubeWidth / 2)), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      RRect.fromRectAndRadius(tubeRect, Radius.circular(tubeWidth / 2)),
      Paint()
        ..color = const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Bottom Bulb
    final Offset bulbCenter = Offset(thermoCenterX, thermoBottom);
    canvas.drawCircle(bulbCenter, bulbRadius, Paint()..color = const Color(0xFF1E293B));

    // Temperature mercury fill
    // Range: 15°C to 50°C
    final double tFraction = ((temperature - 15.0) / 35.0).clamp(0.05, 1.0);
    final double mercuryHeight = (thermoBottom - thermoTop - bulbRadius) * tFraction;

    Color mercuryColor;
    if (temperature < 22) {
      mercuryColor = const Color(0xFF38BDF8); // Cool Cyan
    } else if (temperature < 30) {
      mercuryColor = const Color(0xFF10B981); // Emerald Normal
    } else if (temperature < 38) {
      mercuryColor = const Color(0xFFF97316); // Amber Warning
    } else {
      mercuryColor = const Color(0xFFEF4444); // Red Hot
    }

    // Draw mercury column
    final mercuryRect = Rect.fromLTRB(
      thermoCenterX - (tubeWidth - 4) / 2,
      thermoBottom - mercuryHeight,
      thermoCenterX + (tubeWidth - 4) / 2,
      thermoBottom,
    );
    canvas.drawRect(mercuryRect, Paint()..color = mercuryColor);
    canvas.drawCircle(bulbCenter, bulbRadius - 2.5, Paint()..color = mercuryColor);

    // Glow effect
    canvas.drawCircle(
      bulbCenter,
      bulbRadius + 3,
      Paint()
        ..color = mercuryColor.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Scale tick marks (left side of thermometer)
    final tickPaint = Paint()..color = Colors.white54..strokeWidth = 1.2;
    for (int t = 15; t <= 50; t += 5) {
      final double frac = (t - 15.0) / 35.0;
      final double ty = thermoBottom - (thermoBottom - thermoTop - bulbRadius) * frac;
      final double tickLen = (t % 10 == 0) ? 7.0 : 4.0;
      canvas.drawLine(Offset(thermoCenterX - tubeWidth / 2 - tickLen, ty), Offset(thermoCenterX - tubeWidth / 2, ty), tickPaint);
      if (t % 10 == 0) {
        _drawLabel(canvas, '$t°', Offset(thermoCenterX - tubeWidth / 2 - tickLen - 2, ty - 4), 6.0, Colors.white70, align: TextAlign.right);
      }
    }

    // Readout Pill at Top Center
    final readoutRect = Rect.fromCenter(center: Offset(thermoCenterX, h * 0.10), width: 105, height: 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(readoutRect, const Radius.circular(12)),
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(readoutRect, const Radius.circular(12)),
      Paint()
        ..color = mercuryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawLabel(canvas, '${temperature.toStringAsFixed(1)} °C', Offset(thermoCenterX, readoutRect.center.dy - 5.5), 9.0, mercuryColor, align: TextAlign.center, isBold: true);

    // 6. 1-Wire Digital Signal Waveform trace at the bottom
    final waveBox = Rect.fromLTWH(w * 0.08, h * 0.84, w * 0.84, h * 0.13);
    canvas.drawRRect(RRect.fromRectAndRadius(waveBox, const Radius.circular(6)), Paint()..color = const Color(0xFF020617));
    canvas.drawRRect(
      RRect.fromRectAndRadius(waveBox, const Radius.circular(6)),
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Draw square wave pulses
    final path = Path();
    final double pulseYHigh = waveBox.top + 4;
    final double pulseYLow = waveBox.bottom - 4;
    double px = waveBox.left + 6;
    path.moveTo(px, pulseYHigh);

    // Start signal (18ms LOW)
    path.lineTo(px += 14, pulseYHigh);
    path.lineTo(px, pulseYLow);
    path.lineTo(px += 30, pulseYLow);
    path.lineTo(px, pulseYHigh);
    path.lineTo(px += 10, pulseYHigh);

    // DHT11 80us ACK pulses
    path.lineTo(px, pulseYLow);
    path.lineTo(px += 10, pulseYLow);
    path.lineTo(px, pulseYHigh);
    path.lineTo(px += 10, pulseYHigh);

    // Data bits
    for (int b = 0; b < 16; b++) {
      if (px + 16 > waveBox.right - 8) break;
      final bool isOne = (b % 3 == 0) || (b % 5 == 1);
      path.lineTo(px, pulseYLow);
      path.lineTo(px += 6, pulseYLow); // 50us LOW
      path.lineTo(px, pulseYHigh);
      path.lineTo(px += (isOne ? 14 : 7), pulseYHigh); // 70us vs 28us HIGH
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    _drawLabel(canvas, '1-WIRE BUS: START (18ms) ➔ ACK (80µs) ➔ 40-BIT DATA STREAM', Offset(waveBox.left + 8, waveBox.top - 7), 5.5, const Color(0xFF38BDF8), isBold: true);
  }

  void _drawPinDot(Canvas canvas, Offset pos, String label, Color color, {bool isLeft = true}) {
    canvas.drawCircle(pos, 4.0, Paint()..color = color);
    canvas.drawCircle(pos, 4.0, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0);
    _drawLabel(
      canvas,
      label,
      isLeft ? Offset(pos.dx - 6, pos.dy - 4) : Offset(pos.dx + 6, pos.dy - 4),
      6.0,
      Colors.white,
      align: isLeft ? TextAlign.right : TextAlign.left,
      isBold: true,
    );
  }

  void _drawWire(Canvas canvas, Offset p1, Offset p2, Color color, double curveOffset, {bool isAnimated = false, double tick = 0.0}) {
    final path = Path();
    path.moveTo(p1.dx, p1.dy);
    final midX = (p1.dx + p2.dx) / 2;
    path.cubicTo(midX, p1.dy + curveOffset, midX, p2.dy + curveOffset, p2.dx, p2.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    if (isAnimated) {
      final double progress = (tick * 0.4) % 1.0;
      final tX = (1 - progress) * p1.dx + progress * p2.dx;
      final tY = (1 - progress) * (p1.dy + curveOffset * 0.5) + progress * (p2.dy + curveOffset * 0.5);
      canvas.drawCircle(Offset(tX, tY), 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset(tX, tY),
        6.0,
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _TemperatureReadingPainter old) =>
      old.temperature != temperature || old.humidity != humidity || old.waveTick != waveTick;
}

// ════════════════════════════════════════════════════════════════════════════
//  _OverheatingAlarmPainter (Temperature Sensor · Stage 2 · Level 1)
// ════════════════════════════════════════════════════════════════════════════
class _OverheatingAlarmPainter extends CustomPainter {
  final double temperature;
  final double threshold;
  final bool buzzerOn;
  final double alarmPulse;

  _OverheatingAlarmPainter({
    required this.temperature,
    required this.threshold,
    required this.buzzerOn,
    required this.alarmPulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Blueprint Grid Background
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.4)
      ..strokeWidth = 1.0;
    for (double x = 0; x < w; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // 2. Overheating Flash Glow when Alarm is Active
    if (buzzerOn) {
      final double flashAlpha = 0.08 + 0.08 * math.sin(alarmPulse);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = const Color(0xFFEF4444).withValues(alpha: flashAlpha),
      );
    }

    // 3. ESP32 (Left Side)
    final espRect = Rect.fromLTWH(w * 0.04, h * 0.18, w * 0.20, h * 0.64);
    final espRRect = RRect.fromRectAndRadius(espRect, const Radius.circular(8));
    canvas.drawRRect(espRRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      espRRect,
      Paint()
        ..color = (buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF38BDF8)).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    _drawLabel(canvas, 'ESP32', Offset(espRect.center.dx, espRect.top + 8), 7.5, Colors.white, align: TextAlign.center, isBold: true);

    // ESP32 Pins
    final Offset p3v3 = Offset(espRect.right, espRect.top + espRect.height * 0.20);
    final Offset pGnd = Offset(espRect.right, espRect.top + espRect.height * 0.42);
    final Offset pGpio4 = Offset(espRect.right, espRect.top + espRect.height * 0.65);
    final Offset pGpio26 = Offset(espRect.right, espRect.top + espRect.height * 0.85);

    _drawPinDot(canvas, p3v3, '3V3', const Color(0xFFEF4444));
    _drawPinDot(canvas, pGnd, 'GND', const Color(0xFF94A3B8));
    _drawPinDot(canvas, pGpio4, 'GPIO 4', const Color(0xFF38BDF8));
    _drawPinDot(canvas, pGpio26, 'GPIO 26', buzzerOn ? const Color(0xFFEF4444) : const Color(0xFFF97316));

    // 4. DHT11 Sensor (Center-Left)
    final dhtRect = Rect.fromLTWH(w * 0.32, h * 0.22, w * 0.18, h * 0.56);
    final dhtRRect = RRect.fromRectAndRadius(dhtRect, const Radius.circular(6));
    canvas.drawRRect(dhtRRect, Paint()..color = const Color(0xFF0284C7));
    canvas.drawRRect(
      dhtRRect,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // DHT11 Air Slats
    final ventPaint = Paint()..color = const Color(0xFF0369A1)..strokeWidth = 2.0;
    for (int i = 0; i < 4; i++) {
      final double vy = dhtRect.top + 22 + (i * 10);
      canvas.drawLine(Offset(dhtRect.left + 6, vy), Offset(dhtRect.right - 6, vy), ventPaint);
    }
    _drawLabel(canvas, 'DHT11', Offset(dhtRect.center.dx, dhtRect.top + 6), 7.0, Colors.white, align: TextAlign.center, isBold: true);

    final Offset dhtVcc = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.25);
    final Offset dhtGnd = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.50);
    final Offset dhtData = Offset(dhtRect.left, dhtRect.top + dhtRect.height * 0.75);

    _drawPinDot(canvas, dhtVcc, 'VCC', const Color(0xFFEF4444), isLeft: false);
    _drawPinDot(canvas, dhtGnd, 'GND', const Color(0xFF94A3B8), isLeft: false);
    _drawPinDot(canvas, dhtData, 'DATA', const Color(0xFF38BDF8), isLeft: false);

    // Connect ESP32 to DHT11 Wires
    _drawWire(canvas, p3v3, dhtVcc, const Color(0xFFEF4444), -10);
    _drawWire(canvas, pGnd, dhtGnd, const Color(0xFF64748B), 0);
    _drawWire(canvas, pGpio4, dhtData, const Color(0xFF06B6D4), 10);

    // 5. Vertical Thermal Threshold Gauge (Center-Right)
    final double gaugeX = w * 0.59;
    final double gaugeTop = h * 0.18;
    final double gaugeHeight = h * 0.62;
    final double gaugeW = 14.0;
    final gaugeRect = Rect.fromLTWH(gaugeX - gaugeW / 2, gaugeTop, gaugeW, gaugeHeight);

    // Gauge background
    canvas.drawRRect(
      RRect.fromRectAndRadius(gaugeRect, const Radius.circular(7)),
      Paint()..color = const Color(0xFF1E293B),
    );

    // Fill amount based on temp (20°C to 50°C)
    final double tempFraction = ((temperature - 20.0) / 30.0).clamp(0.0, 1.0);
    final double fillH = gaugeHeight * tempFraction;
    final fillRect = Rect.fromLTWH(gaugeX - (gaugeW - 4) / 2, gaugeTop + gaugeHeight - fillH, gaugeW - 4, fillH);

    final fillColor = buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    canvas.drawRRect(RRect.fromRectAndRadius(fillRect, const Radius.circular(5)), Paint()..color = fillColor);

    // Threshold Line at 35.0 °C
    final double threshY = gaugeTop + gaugeHeight * (1.0 - (threshold - 20.0) / 30.0);
    final threshPaint = Paint()
      ..color = const Color(0xFFFBBF24)
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(gaugeX - 16, threshY), Offset(gaugeX + 16, threshY), threshPaint);
    _drawLabel(canvas, 'THRESHOLD: 35°C', Offset(gaugeX, threshY - 10), 6.5, const Color(0xFFFBBF24), align: TextAlign.center, isBold: true);

    // Current Temp Pointer
    final double curY = gaugeTop + gaugeHeight - fillH;
    final pointerPath = Path();
    pointerPath.moveTo(gaugeX - gaugeW / 2 - 2, curY);
    pointerPath.lineTo(gaugeX - gaugeW / 2 - 9, curY - 5);
    pointerPath.lineTo(gaugeX - gaugeW / 2 - 9, curY + 5);
    pointerPath.close();
    canvas.drawPath(pointerPath, Paint()..color = fillColor);
    _drawLabel(canvas, '${temperature.toStringAsFixed(1)}°C', Offset(gaugeX - gaugeW / 2 - 12, curY - 4), 7.0, fillColor, align: TextAlign.right, isBold: true);

    // 6. Piezo Buzzer (Far Right)
    final double buzzerX = w * 0.85;
    final double buzzerY = h * 0.50;
    final double buzzerRadius = 26.0;

    // Buzzer Body
    canvas.drawCircle(Offset(buzzerX, buzzerY), buzzerRadius, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(
      Offset(buzzerX, buzzerY),
      buzzerRadius,
      Paint()
        ..color = buzzerOn ? const Color(0xFFEF4444) : const Color(0xFF475569)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Center Acoustic Hole
    canvas.drawCircle(Offset(buzzerX, buzzerY), 7.0, Paint()..color = const Color(0xFF0F172A));
    _drawLabel(canvas, 'BUZZER', Offset(buzzerX, buzzerY - 18), 6.5, Colors.white70, align: TextAlign.center, isBold: true);

    // Buzzer Terminals
    final Offset bPlus = Offset(buzzerX - buzzerRadius, buzzerY - 10);
    final Offset bMinus = Offset(buzzerX - buzzerRadius, buzzerY + 10);

    _drawPinDot(canvas, bPlus, '(+)', const Color(0xFFEF4444), isLeft: true);
    _drawPinDot(canvas, bMinus, '(−)', const Color(0xFF94A3B8), isLeft: true);

    // Wire from GPIO 26 to Buzzer (+)
    _drawWire(canvas, pGpio26, bPlus, buzzerOn ? const Color(0xFFEF4444) : const Color(0xFFF97316), 35, isAnimated: buzzerOn, tick: alarmPulse);
    // Wire from Buzzer (-) to Ground
    _drawWire(canvas, pGnd, bMinus, const Color(0xFF64748B), -25);

    // 7. Concentric Radiating Sound Waves (when buzzerOn is true)
    if (buzzerOn) {
      final double wave1 = ((alarmPulse * 15.0) % 40.0) + buzzerRadius;
      final double wave2 = (((alarmPulse + 1.2) * 15.0) % 40.0) + buzzerRadius;

      final wavePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      final double a1 = (1.0 - (wave1 - buzzerRadius) / 40.0).clamp(0.0, 1.0);
      final double a2 = (1.0 - (wave2 - buzzerRadius) / 40.0).clamp(0.0, 1.0);

      canvas.drawArc(
        Rect.fromCircle(center: Offset(buzzerX, buzzerY), radius: wave1),
        -math.pi * 0.4,
        math.pi * 0.8,
        false,
        wavePaint..color = const Color(0xFFEF4444).withValues(alpha: a1),
      );

      canvas.drawArc(
        Rect.fromCircle(center: Offset(buzzerX, buzzerY), radius: wave2),
        -math.pi * 0.4,
        math.pi * 0.8,
        false,
        wavePaint..color = const Color(0xFFF97316).withValues(alpha: a2),
      );

      _drawLabel(canvas, 'BEEP! BEEP!', Offset(buzzerX + 28, buzzerY - 6), 7.5, const Color(0xFFEF4444), isBold: true);
    } else {
      _drawLabel(canvas, 'SILENT (NORMAL)', Offset(buzzerX, buzzerY + buzzerRadius + 8), 6.0, const Color(0xFF10B981), align: TextAlign.center, isBold: true);
    }
  }

  void _drawPinDot(Canvas canvas, Offset pos, String label, Color color, {bool isLeft = true}) {
    canvas.drawCircle(pos, 3.5, Paint()..color = color);
    canvas.drawCircle(pos, 3.5, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0);
    _drawLabel(
      canvas,
      label,
      isLeft ? Offset(pos.dx - 5, pos.dy - 4) : Offset(pos.dx + 5, pos.dy - 4),
      5.5,
      Colors.white,
      align: isLeft ? TextAlign.right : TextAlign.left,
      isBold: true,
    );
  }

  void _drawWire(Canvas canvas, Offset p1, Offset p2, Color color, double curveOffset, {bool isAnimated = false, double tick = 0.0}) {
    final path = Path();
    path.moveTo(p1.dx, p1.dy);
    final midX = (p1.dx + p2.dx) / 2;
    path.cubicTo(midX, p1.dy + curveOffset, midX, p2.dy + curveOffset, p2.dx, p2.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (isAnimated) {
      final double progress = (tick * 0.5) % 1.0;
      final tX = (1 - progress) * p1.dx + progress * p2.dx;
      final tY = (1 - progress) * (p1.dy + curveOffset * 0.5) + progress * (p2.dy + curveOffset * 0.5);
      canvas.drawCircle(Offset(tX, tY), 3.0, Paint()..color = Colors.white);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _OverheatingAlarmPainter old) =>
      old.temperature != temperature ||
      old.threshold != threshold ||
      old.buzzerOn != buzzerOn ||
      old.alarmPulse != alarmPulse;
}

// ════════════════════════════════════════════════════════════════════════════
//  _CoolingFanCircuitPainter (Temperature Sensor · Stage 2 · Level 2)
// ════════════════════════════════════════════════════════════════════════════
class _CoolingFanCircuitPainter extends CustomPainter {
  final double temperature;
  final double threshold;
  final bool relayActive;
  final double fanAngle;
  final double fanRpm;
  final bool heatSourceActive;

  _CoolingFanCircuitPainter({
    required this.temperature,
    required this.threshold,
    required this.relayActive,
    required this.fanAngle,
    required this.fanRpm,
    required this.heatSourceActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Grid Background
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.4)
      ..strokeWidth = 1.0;
    for (double x = 0; x < w; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // Dynamic Thermal Haze (warm red/amber if hot, cool cyan/green if fan is spinning)
    final double hazeAlpha = relayActive ? 0.08 : 0.04;
    final hazeColor = temperature > threshold ? const Color(0xFFF97316) : const Color(0xFF10B981);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = hazeColor.withValues(alpha: hazeAlpha));

    // 2. ESP32 (Left Side)
    final espRect = Rect.fromLTWH(w * 0.03, h * 0.18, w * 0.18, h * 0.64);
    final espRRect = RRect.fromRectAndRadius(espRect, const Radius.circular(8));
    canvas.drawRRect(espRRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      espRRect,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _drawLabel(canvas, 'ESP32', Offset(espRect.center.dx, espRect.top + 8), 7.0, Colors.white, align: TextAlign.center, isBold: true);

    final Offset p3v3 = Offset(espRect.right, espRect.top + espRect.height * 0.18);
    final Offset pGnd = Offset(espRect.right, espRect.top + espRect.height * 0.40);
    final Offset pGpio4 = Offset(espRect.right, espRect.top + espRect.height * 0.62);
    final Offset pGpio23 = Offset(espRect.right, espRect.top + espRect.height * 0.84);

    _drawPinDot(canvas, p3v3, '3V3', const Color(0xFFEF4444));
    _drawPinDot(canvas, pGnd, 'GND', const Color(0xFF94A3B8));
    _drawPinDot(canvas, pGpio4, 'GPIO 4', const Color(0xFF38BDF8));
    _drawPinDot(canvas, pGpio23, 'GPIO 23', relayActive ? const Color(0xFF10B981) : Colors.white38);

    // 3. DHT11 Sensor (Bottom Left Center)
    final dhtRect = Rect.fromLTWH(w * 0.25, h * 0.52, w * 0.14, h * 0.38);
    canvas.drawRRect(RRect.fromRectAndRadius(dhtRect, const Radius.circular(6)), Paint()..color = const Color(0xFF0284C7));
    _drawLabel(canvas, 'DHT11', Offset(dhtRect.center.dx, dhtRect.top + 6), 6.5, Colors.white, align: TextAlign.center, isBold: true);
    _drawLabel(canvas, '${temperature.toStringAsFixed(1)}°C', Offset(dhtRect.center.dx, dhtRect.center.dy), 7.0, Colors.white, align: TextAlign.center, isBold: true);

    final Offset dhtData = Offset(dhtRect.left, dhtRect.bottom - 10);
    _drawPinDot(canvas, dhtData, 'DATA', const Color(0xFF38BDF8), isLeft: false);
    _drawWire(canvas, pGpio4, dhtData, const Color(0xFF38BDF8), 10);

    // 4. Relay Module (Center)
    final relayRect = Rect.fromLTWH(w * 0.43, h * 0.18, w * 0.20, h * 0.64);
    final relayRRect = RRect.fromRectAndRadius(relayRect, const Radius.circular(8));
    canvas.drawRRect(relayRRect, Paint()..color = const Color(0xFF1E3A8A)); // Relay Blue
    canvas.drawRRect(
      relayRRect,
      Paint()
        ..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF3B82F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawLabel(canvas, 'RELAY MODULE', Offset(relayRect.center.dx, relayRect.top + 8), 6.5, Colors.white, align: TextAlign.center, isBold: true);

    // Control Terminals (Left side of Relay)
    final Offset rIn = Offset(relayRect.left, relayRect.top + relayRect.height * 0.35);
    final Offset rVcc = Offset(relayRect.left, relayRect.top + relayRect.height * 0.60);
    final Offset rGnd = Offset(relayRect.left, relayRect.top + relayRect.height * 0.85);

    _drawPinDot(canvas, rIn, 'IN', relayActive ? const Color(0xFF10B981) : Colors.white38, isLeft: false);
    _drawPinDot(canvas, rVcc, 'VCC', const Color(0xFFEF4444), isLeft: false);
    _drawPinDot(canvas, rGnd, 'GND', const Color(0xFF94A3B8), isLeft: false);

    _drawWire(canvas, pGpio23, rIn, relayActive ? const Color(0xFF10B981) : const Color(0xFF64748B), 0);
    _drawWire(canvas, p3v3, rVcc, const Color(0xFFEF4444), -20);
    _drawWire(canvas, pGnd, rGnd, const Color(0xFF94A3B8), 15);

    // Switch Contacts (Right side of Relay)
    final Offset rCom = Offset(relayRect.right, relayRect.top + relayRect.height * 0.30);
    final Offset rNo = Offset(relayRect.right, relayRect.top + relayRect.height * 0.65);

    _drawPinDot(canvas, rCom, 'COM', const Color(0xFFFBBF24));
    _drawPinDot(canvas, rNo, 'NO', relayActive ? const Color(0xFF10B981) : const Color(0xFF64748B));

    // Internal Armature Switch Graphic
    final Offset armPivot = Offset(relayRect.center.dx - 8, relayRect.center.dy);
    final Offset armTarget = relayActive
        ? Offset(relayRect.center.dx + 12, relayRect.center.dy + 12) // Connected to NO
        : Offset(relayRect.center.dx + 12, relayRect.center.dy - 12); // Rest on NC

    canvas.drawLine(
      armPivot,
      armTarget,
      Paint()
        ..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF94A3B8)
        ..strokeWidth = 3.0,
    );
    canvas.drawCircle(armPivot, 3.5, Paint()..color = const Color(0xFFFBBF24));
    _drawLabel(canvas, relayActive ? 'NO CLOSED' : 'NO OPEN', Offset(relayRect.center.dx, relayRect.bottom - 16), 5.5, relayActive ? const Color(0xFF10B981) : Colors.white54, align: TextAlign.center, isBold: true);

    // 5. Battery Pack (Bottom Center)
    final batRect = Rect.fromLTWH(w * 0.45, h * 0.85, w * 0.16, h * 0.12);
    canvas.drawRRect(RRect.fromRectAndRadius(batRect, const Radius.circular(4)), Paint()..color = const Color(0xFF334155));
    _drawLabel(canvas, '12V BATTERY', Offset(batRect.center.dx, batRect.center.dy - 3), 5.5, Colors.amberAccent, align: TextAlign.center, isBold: true);

    final Offset batPlus = Offset(batRect.left + 8, batRect.top);
    final Offset batMinus = Offset(batRect.right - 8, batRect.top);

    // Battery (+) -> Relay (COM)
    _drawWire(canvas, batPlus, rCom, const Color(0xFFF59E0B), -15);

    // 6. DC Motor & Cooling Fan Assembly (Right Side)
    final double fanCenterX = w * 0.82;
    final double fanCenterY = h * 0.50;
    final double fanRadius = 38.0;

    // Motor Hub / Housing
    canvas.drawCircle(Offset(fanCenterX, fanCenterY), fanRadius + 4, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(
      Offset(fanCenterX, fanCenterY),
      fanRadius + 4,
      Paint()
        ..color = relayActive ? const Color(0xFF10B981) : const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Draw Fan Blades rotated by fanAngle
    final bladePaint = Paint()
      ..color = relayActive ? const Color(0xFF0284C7) : const Color(0xFF475569)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 4; i++) {
      final double bAngle = fanAngle + (i * math.pi / 2);
      final path = Path();
      path.moveTo(fanCenterX, fanCenterY);
      final double x1 = fanCenterX + (fanRadius * 0.9) * math.cos(bAngle);
      final double y1 = fanCenterY + (fanRadius * 0.9) * math.sin(bAngle);
      final double x2 = fanCenterX + (fanRadius * 0.8) * math.cos(bAngle + 0.35);
      final double y2 = fanCenterY + (fanRadius * 0.8) * math.sin(bAngle + 0.35);
      path.lineTo(x1, y1);
      path.lineTo(x2, y2);
      path.close();
      canvas.drawPath(path, bladePaint);
    }

    // Center Hub Cap
    canvas.drawCircle(Offset(fanCenterX, fanCenterY), 8.0, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(fanCenterX, fanCenterY), 8.0, Paint()..color = Colors.cyanAccent..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Airflow Streamers (wind curves when fan is active)
    if (fanRpm > 200.0) {
      final windPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      final double wOff = (fanAngle * 8.0) % 20.0;
      canvas.drawLine(Offset(fanCenterX - fanRadius - 8 - wOff, fanCenterY - 14), Offset(fanCenterX - fanRadius - 22 - wOff, fanCenterY - 14), windPaint);
      canvas.drawLine(Offset(fanCenterX - fanRadius - 4 - wOff, fanCenterY), Offset(fanCenterX - fanRadius - 26 - wOff, fanCenterY), windPaint);
      canvas.drawLine(Offset(fanCenterX - fanRadius - 10 - wOff, fanCenterY + 14), Offset(fanCenterX - fanRadius - 24 - wOff, fanCenterY + 14), windPaint);

      _drawLabel(canvas, 'AIRFLOW ➔ COOLING', Offset(fanCenterX, fanCenterY + fanRadius + 10), 6.5, const Color(0xFF10B981), align: TextAlign.center, isBold: true);
    } else {
      _drawLabel(canvas, 'FAN OFF (0 RPM)', Offset(fanCenterX, fanCenterY + fanRadius + 10), 6.0, Colors.white38, align: TextAlign.center, isBold: true);
    }

    // Motor Terminals
    final Offset mPlus = Offset(fanCenterX - fanRadius - 2, fanCenterY - 20);
    final Offset mMinus = Offset(fanCenterX - fanRadius - 2, fanCenterY + 20);

    _drawPinDot(canvas, mPlus, 'M(+)', relayActive ? const Color(0xFF10B981) : const Color(0xFF94A3B8), isLeft: true);
    _drawPinDot(canvas, mMinus, 'M(−)', const Color(0xFF94A3B8), isLeft: true);

    // Relay (NO) -> Motor (+)
    _drawWire(canvas, rNo, mPlus, relayActive ? const Color(0xFF10B981) : const Color(0xFF64748B), 10, isAnimated: relayActive, tick: fanAngle);
    // Motor (-) -> Battery (-)
    _drawWire(canvas, batMinus, mMinus, const Color(0xFF64748B), 20);
    // Ground Common Wire
    _drawWire(canvas, pGnd, batMinus, const Color(0xFF64748B), 25);
  }

  void _drawPinDot(Canvas canvas, Offset pos, String label, Color color, {bool isLeft = true}) {
    canvas.drawCircle(pos, 3.5, Paint()..color = color);
    canvas.drawCircle(pos, 3.5, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0);
    _drawLabel(
      canvas,
      label,
      isLeft ? Offset(pos.dx - 5, pos.dy - 4) : Offset(pos.dx + 5, pos.dy - 4),
      5.5,
      Colors.white,
      align: isLeft ? TextAlign.right : TextAlign.left,
      isBold: true,
    );
  }

  void _drawWire(Canvas canvas, Offset p1, Offset p2, Color color, double curveOffset, {bool isAnimated = false, double tick = 0.0}) {
    final path = Path();
    path.moveTo(p1.dx, p1.dy);
    final midX = (p1.dx + p2.dx) / 2;
    path.cubicTo(midX, p1.dy + curveOffset, midX, p2.dy + curveOffset, p2.dx, p2.dy);

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (isAnimated) {
      final double progress = (tick * 0.4) % 1.0;
      final tX = (1 - progress) * p1.dx + progress * p2.dx;
      final tY = (1 - progress) * (p1.dy + curveOffset * 0.5) + progress * (p2.dy + curveOffset * 0.5);
      canvas.drawCircle(Offset(tX, tY), 3.0, Paint()..color = Colors.white);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset pos,
    double fontSize,
    Color color, {
    TextAlign align = TextAlign.left,
    bool isBold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted =
        align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : align == TextAlign.right ? Offset(pos.dx - tp.width, pos.dy) : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _CoolingFanCircuitPainter old) =>
      old.temperature != temperature ||
      old.threshold != threshold ||
      old.relayActive != relayActive ||
      old.fanAngle != fanAngle ||
      old.fanRpm != fanRpm ||
      old.heatSourceActive != heatSourceActive;
}

// ════════════════════════════════════════════════════════════════════════════
//  _HallSensorReadingPainter
// ════════════════════════════════════════════════════════════════════════════
class _HallSensorReadingPainter extends CustomPainter {
  final double magnetDistance; // mm (6 to 55)
  final bool isSouthPole;
  final double magneticFlux;   // mT
  final bool magnetDetected;  // active LOW
  final double tick;

  _HallSensorReadingPainter({
    required this.magnetDistance,
    required this.isSouthPole,
    required this.magneticFlux,
    required this.magnetDetected,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background gradient & blueprint grid
    final bgRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0A0F1D), Color(0xFF0F172A), Color(0xFF070B14)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.5)
      ..strokeWidth = 1.0;
    const double gridSize = 20.0;
    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Proportional positioning across canvas
    final double espX = 14.0;
    final double espY = 16.0;
    final double espW = 86.0;
    final double espH = 138.0;

    final double modX = size.width * 0.38;
    final double modY = 24.0;
    final double modW = 110.0;
    final double modH = 118.0;

    // Magnet X position mapped from distance (6mm -> close to sensor, 55mm -> far right)
    final double normDist = ((magnetDistance - 6.0) / 49.0).clamp(0.0, 1.0);
    final double sensorFaceX = modX + modW - 12.0;
    final double magnetMinX = sensorFaceX + 24.0;
    final double magnetMaxX = size.width - 68.0;
    final double magnetX = magnetMinX + (magnetMaxX - magnetMinX) * normDist;
    final double magnetY = modY + 18.0;
    final double magnetW = 46.0;
    final double magnetH = 80.0;

    // ── 1. Draw ESP32 Module ──────────────────────────────────────────
    _drawEsp32(canvas, espX, espY, espW, espH);

    // ── 2. Draw A3144 Hall Effect Sensor Module ──────────────────────
    _drawHallModule(canvas, modX, modY, modW, modH);

    // ── 3. Draw Connecting Wires ─────────────────────────────────────
    _drawWiring(canvas, espX + espW, espY, modX, modY);

    // ── 4. Draw Magnetic Flux Lines ──────────────────────────────────
    _drawMagneticFluxLines(
      canvas,
      magnetX,
      magnetY,
      magnetW,
      magnetH,
      sensorFaceX,
      modY + modH / 2,
    );

    // ── 5. Draw Bar Magnet ───────────────────────────────────────────
    _drawBarMagnet(canvas, magnetX, magnetY, magnetW, magnetH);

    // ── 6. Draw Logic Waveform Oscilloscope at Bottom ────────────────
    _drawLogicWaveform(canvas, size);
  }

  void _drawEsp32(Canvas canvas, double x, double y, double w, double h) {
    // Board outline & PCB body
    final pcbRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      const Radius.circular(8),
    );
    final pcbPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRRect(pcbRect, pcbPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(pcbRect, borderPaint);

    // Metal RF Shield
    final shieldRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + 12, y + 16, w - 24, h * 0.44),
      const Radius.circular(4),
    );
    final shieldPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF64748B), Color(0xFF94A3B8), Color(0xFF475569)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(shieldRect.outerRect);
    canvas.drawRRect(shieldRect, shieldPaint);

    _drawText(canvas, 'ESP32', Offset(x + w / 2, y + 26),
        color: const Color(0xFF0F172A), fontSize: 9, isBold: true, align: TextAlign.center);
    _drawText(canvas, 'WROOM', Offset(x + w / 2, y + 38),
        color: const Color(0xFF334155), fontSize: 7, isBold: true, align: TextAlign.center);

    // Power LED (red, on)
    final ledPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);
    canvas.drawCircle(Offset(x + 16, y + h - 14), 3, ledPaint);

    // Pin header dots on right edge
    final pinOffsets = [
      Offset(x + w - 4, y + 84),  // 3V3
      Offset(x + w - 4, y + 102), // GND
      Offset(x + w - 4, y + 120), // GPIO 26
    ];
    final pinNames = ['3V3', 'GND', 'D26'];
    final pinColors = [const Color(0xFFEF4444), const Color(0xFF94A3B8), const Color(0xFFA855F7)];

    for (int i = 0; i < 3; i++) {
      final p = pinOffsets[i];
      canvas.drawCircle(p, 3.5, Paint()..color = const Color(0xFFE2E8F0));
      canvas.drawCircle(p, 2.0, Paint()..color = pinColors[i]);
      _drawText(canvas, pinNames[i], Offset(p.dx - 8, p.dy - 4.5),
          color: pinColors[i], fontSize: 7, isBold: true, align: TextAlign.right);
    }
  }

  void _drawHallModule(Canvas canvas, double x, double y, double w, double h) {
    // Breakout PCB
    final modRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      const Radius.circular(10),
    );
    final modPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF3B0764), Color(0xFF581C87), Color(0xFF2E1065)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(modRect.outerRect);
    canvas.drawRRect(modRect, modPaint);

    final modBorder = Paint()
      ..color = const Color(0xFFA855F7).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(modRect, modBorder);

    // Module Title: Digital Hall Switch
    _drawText(canvas, 'A3144 DIGITAL SWITCH', Offset(x + w / 2, y + 7),
        color: Colors.white, fontSize: 8, isBold: true, align: TextAlign.center);

    // Input Pins on Left: VCC, GND, DO (Digital Output)
    final pinY = [y + 36, y + 58, y + 80];
    final pinNames = ['VCC', 'GND', 'DO'];
    final pinColors = [const Color(0xFFEF4444), const Color(0xFF94A3B8), const Color(0xFFA855F7)];
    for (int i = 0; i < 3; i++) {
      final p = Offset(x + 4, pinY[i]);
      canvas.drawCircle(p, 3.5, Paint()..color = const Color(0xFFF1F5F9));
      canvas.drawCircle(p, 2.0, Paint()..color = pinColors[i]);
      _drawText(canvas, pinNames[i], Offset(p.dx + 6, p.dy - 4.5),
          color: pinColors[i], fontSize: 7.5, isBold: true);
    }

    // Pull-up Resistor graphic (10k to 3.3V)
    final rPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;
    final rRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + 36, y + 34, 15, 24),
      const Radius.circular(3),
    );
    canvas.drawRRect(rRect, rPaint);
    canvas.drawRRect(
        rRect,
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8);
    _drawText(canvas, '10k', Offset(x + 43.5, y + 41),
        color: const Color(0xFFFACC15), fontSize: 6.5, isBold: true, align: TextAlign.center);

    // Schmitt Trigger comparator & Switch indicator box
    final schmittRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + 58, y + 34, 28, 24),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      schmittRect,
      Paint()..color = magnetDetected ? const Color(0xFF065F46) : const Color(0xFF1E293B),
    );
    canvas.drawRRect(
      schmittRect,
      Paint()
        ..color = magnetDetected ? const Color(0xFF34D399) : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    _drawText(canvas, 'SCHMITT', Offset(x + 72, y + 38),
        color: magnetDetected ? const Color(0xFF6EE7B7) : const Color(0xFF94A3B8),
        fontSize: 5.5,
        isBold: true,
        align: TextAlign.center);
    _drawText(canvas, magnetDetected ? 'CLOSED' : 'OPEN', Offset(x + 72, y + 47),
        color: magnetDetected ? const Color(0xFF34D399) : const Color(0xFFF59E0B),
        fontSize: 6,
        isBold: true,
        align: TextAlign.center);

    // Power Indicator LED (PWR - Red)
    final pwrPos = Offset(x + 40, y + 88);
    canvas.drawCircle(
        pwrPos, 4, Paint()..color = const Color(0xFFEF4444)..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4));
    _drawText(canvas, 'PWR', Offset(pwrPos.dx, pwrPos.dy + 6),
        color: Colors.white70, fontSize: 6, isBold: true, align: TextAlign.center);

    // Digital Out LED (DO - Green)
    final doPos = Offset(x + 70, y + 88);
    if (magnetDetected) {
      canvas.drawCircle(
        doPos,
        7,
        Paint()
          ..color = const Color(0xFF10B981).withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        doPos,
        4.5,
        Paint()..color = const Color(0xFF34D399),
      );
      canvas.drawCircle(
        doPos,
        2.5,
        Paint()..color = Colors.white,
      );
    } else {
      canvas.drawCircle(
        doPos,
        3.5,
        Paint()..color = const Color(0xFF064E3B),
      );
    }
    _drawText(canvas, magnetDetected ? 'DO: 0 (LOW)' : 'DO: 1 (HIGH)', Offset(doPos.dx, doPos.dy + 6),
        color: magnetDetected ? const Color(0xFF34D399) : Colors.white54,
        fontSize: 6,
        isBold: true,
        align: TextAlign.center);

    // A3144 Hall Effect Sensor Chip (3-pin TO-92UA flat bevel package)
    final icX = x + w - 16;
    final icY = y + 40;
    final icPath = Path();
    icPath.moveTo(icX, icY);
    icPath.lineTo(icX + 10, icY + 4);
    icPath.lineTo(icX + 10, icY + 36);
    icPath.lineTo(icX, icY + 40);
    icPath.close();

    final icPaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawPath(icPath, icPaint);
    canvas.drawPath(
      icPath,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 3 Silver Leads to PCB
    final leadPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(icX - 10, icY + 8), Offset(icX, icY + 8), leadPaint);
    canvas.drawLine(Offset(icX - 10, icY + 20), Offset(icX, icY + 20), leadPaint);
    canvas.drawLine(Offset(icX - 10, icY + 32), Offset(icX, icY + 32), leadPaint);

    // Hall Plate Active Sensing Face indicator
    if (magnetDetected) {
      final glowPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(Offset(icX + 10, icY + 20), 8, glowPaint);
    }
    _drawText(canvas, 'HALL', Offset(icX + 4, icY + 44),
        color: const Color(0xFF38BDF8), fontSize: 6.5, isBold: true, align: TextAlign.center);
  }

  void _drawWiring(Canvas canvas, double espRightX, double espY, double modX, double modY) {
    // 3V3 -> VCC (Red)
    final wire3v3 = Path();
    wire3v3.moveTo(espRightX - 4, espY + 84);
    wire3v3.cubicTo(espRightX + 24, espY + 84, modX - 24, modY + 36, modX + 4, modY + 36);
    canvas.drawPath(
      wire3v3,
      Paint()
        ..color = const Color(0xFFEF4444).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // GND -> GND (Dark Slate / Black)
    final wireGnd = Path();
    wireGnd.moveTo(espRightX - 4, espY + 102);
    wireGnd.cubicTo(espRightX + 20, espY + 102, modX - 20, modY + 58, modX + 4, modY + 58);
    canvas.drawPath(
      wireGnd,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // GPIO 26 -> OUT (Purple / Neon Magenta with signal pulse)
    final wireSignal = Path();
    wireSignal.moveTo(espRightX - 4, espY + 120);
    wireSignal.cubicTo(espRightX + 28, espY + 120, modX - 16, modY + 80, modX + 4, modY + 80);
    
    // Wire base
    canvas.drawPath(
      wireSignal,
      Paint()
        ..color = const Color(0xFFA855F7).withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Animated signal pulses traveling along wire
    final double pulseT = (tick * 1.5) % 1.0;
    final p1 = _getBezierPoint(
      Offset(espRightX - 4, espY + 120),
      Offset(espRightX + 28, espY + 120),
      Offset(modX - 16, modY + 80),
      Offset(modX + 4, modY + 80),
      magnetDetected ? (1.0 - pulseT) : pulseT,
    );
    canvas.drawCircle(
      p1,
      magnetDetected ? 4.0 : 2.5,
      Paint()
        ..color = magnetDetected ? const Color(0xFF34D399) : const Color(0xFFC084FC)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
  }

  Offset _getBezierPoint(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    final double u = 1 - t;
    final double tt = t * t;
    final double uu = u * u;
    final double uuu = uu * u;
    final double ttt = tt * t;

    double x = uuu * p0.dx;
    x += 3 * uu * t * p1.dx;
    x += 3 * u * tt * p2.dx;
    x += ttt * p3.dx;

    double y = uuu * p0.dy;
    y += 3 * uu * t * p1.dy;
    y += 3 * u * tt * p2.dy;
    y += ttt * p3.dy;

    return Offset(x, y);
  }

  void _drawMagneticFluxLines(
    Canvas canvas,
    double magX,
    double magY,
    double magW,
    double magH,
    double sensorX,
    double sensorY,
  ) {
    final double frontX = magX;
    final double frontY = magY + magH / 2;

    // Field intensity factor based on distance
    final double intensity = (1.0 - ((magnetDistance - 6.0) / 49.0)).clamp(0.1, 1.0);
    final Color fluxColor = isSouthPole
        ? const Color(0xFFEF4444).withValues(alpha: 0.15 + 0.65 * intensity)
        : const Color(0xFF3B82F6).withValues(alpha: 0.15 + 0.65 * intensity);

    final fluxPaint = Paint()
      ..color = fluxColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 + 1.6 * intensity;

    // 5 Curved flux lines arching from magnet toward sensor
    for (int i = -2; i <= 2; i++) {
      final double offsetAngle = i * 16.0;
      final path = Path();
      path.moveTo(frontX, frontY + i * 8.0);
      path.cubicTo(
        frontX - 25.0,
        frontY + offsetAngle * 1.8,
        sensorX + 25.0,
        sensorY + offsetAngle,
        sensorX,
        sensorY + i * 5.0,
      );
      canvas.drawPath(path, fluxPaint);

      // Particle dots traveling on flux lines
      final double t = ((tick * 1.8) + (i * 0.2)) % 1.0;
      final pt = _getBezierPoint(
        Offset(frontX, frontY + i * 8.0),
        Offset(frontX - 25.0, frontY + offsetAngle * 1.8),
        Offset(sensorX + 25.0, sensorY + offsetAngle),
        Offset(sensorX, sensorY + i * 5.0),
        isSouthPole ? (1.0 - t) : t,
      );
      canvas.drawCircle(
        pt,
        2.0 + intensity,
        Paint()
          ..color = isSouthPole ? const Color(0xFFFCA5A5) : const Color(0xFF93C5FD)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2),
      );
    }
  }

  void _drawBarMagnet(Canvas canvas, double x, double y, double w, double h) {
    final double halfH = h / 2;

    // South Pole Half (Red) & North Pole Half (Blue)
    final topColor = isSouthPole ? const Color(0xFFDC2626) : const Color(0xFF2563EB);
    final bottomColor = isSouthPole ? const Color(0xFF2563EB) : const Color(0xFFDC2626);
    final topLabel = isSouthPole ? 'S' : 'N';
    final bottomLabel = isSouthPole ? 'N' : 'S';

    // Top Pole Rect
    final topRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(x, y, w, halfH),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );
    canvas.drawRRect(topRect, Paint()..color = topColor);

    // Bottom Pole Rect
    final bottomRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(x, y + halfH, w, halfH),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(bottomRect, Paint()..color = bottomColor);

    // Metallic Center Divider line
    canvas.drawLine(
      Offset(x, y + halfH),
      Offset(x + w, y + halfH),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1.5,
    );

    // Subtle 3D Highlight sheen
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white.withValues(alpha: 0.35), Colors.transparent],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(x, y, w, h));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(8)),
      sheenPaint,
    );

    // Pole Labels
    _drawText(canvas, topLabel, Offset(x + w / 2, y + 10),
        color: Colors.white, fontSize: 18, isBold: true, align: TextAlign.center);
    _drawText(canvas, bottomLabel, Offset(x + w / 2, y + halfH + 10),
        color: Colors.white, fontSize: 18, isBold: true, align: TextAlign.center);

    // Magnet Frame Outline
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(8)),
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    _drawText(canvas, 'NEODYMIUM', Offset(x + w / 2, y + h + 6),
        color: Colors.white70, fontSize: 7, isBold: true, align: TextAlign.center);
  }

  void _drawLogicWaveform(Canvas canvas, Size size) {
    final double scopeY = size.height - 62.0;
    final double scopeH = 50.0;
    final double scopeW = size.width - 28.0;
    final double scopeX = 14.0;

    // Scope background container
    final scopeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(scopeX, scopeY, scopeW, scopeH),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      scopeRect,
      Paint()..color = const Color(0xFF030712).withValues(alpha: 0.8),
    );
    canvas.drawRRect(
      scopeRect,
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Scope grid lines
    final sGrid = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.6)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(scopeX, scopeY + scopeH / 2), Offset(scopeX + scopeW, scopeY + scopeH / 2), sGrid);

    // Scope Labels: Digital Binary Levels
    _drawText(canvas, 'LOGIC 1 (3.3V)', Offset(scopeX + 6, scopeY + 6),
        color: const Color(0xFF94A3B8), fontSize: 7, isBold: true);
    _drawText(canvas, 'LOGIC 0 (0V)', Offset(scopeX + 6, scopeY + scopeH - 16),
        color: const Color(0xFF94A3B8), fontSize: 7, isBold: true);

    // Digital waveform trace
    final double highY = scopeY + 12.0;
    final double lowY = scopeY + scopeH - 12.0;
    final double waveStartX = scopeX + 86.0;
    final double waveEndX = scopeX + scopeW - 12.0;

    final wavePath = Path();
    final double midTransitionX = waveStartX + (waveEndX - waveStartX) * 0.45;

    if (magnetDetected) {
      // Transition from HIGH to active LOW
      wavePath.moveTo(waveStartX, highY);
      wavePath.lineTo(midTransitionX, highY);
      wavePath.lineTo(midTransitionX, lowY); // digital falling edge (trigger!)
      wavePath.lineTo(waveEndX, lowY);
    } else {
      // Clean HIGH level line
      wavePath.moveTo(waveStartX, highY);
      wavePath.lineTo(waveEndX, highY);
    }

    final wavePaint = Paint()
      ..color = magnetDetected ? const Color(0xFF10B981) : const Color(0xFFA855F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(wavePath, wavePaint);

    // Trigger state pill badge inside scope: digitalRead(26) status
    final String triggerText = magnetDetected
        ? '⚡ digitalRead(26) = 0 (LOW) · DETECTED'
        : 'digitalRead(26) = 1 (HIGH) · IDLE';
    _drawText(
      canvas,
      triggerText,
      Offset(waveEndX, scopeY + 6),
      color: magnetDetected ? const Color(0xFF34D399) : const Color(0xFFC084FC),
      fontSize: 8,
      isBold: true,
      align: TextAlign.right,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos, {
    Color color = Colors.white,
    double fontSize = 10,
    bool isBold = false,
    TextAlign align = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final Offset adjusted = align == TextAlign.center
        ? Offset(pos.dx - tp.width / 2, pos.dy)
        : align == TextAlign.right
            ? Offset(pos.dx - tp.width, pos.dy)
            : pos;
    tp.paint(canvas, adjusted);
  }

  @override
  bool shouldRepaint(covariant _HallSensorReadingPainter old) =>
      old.magnetDistance != magnetDistance ||
      old.isSouthPole != isSouthPole ||
      old.magneticFlux != magneticFlux ||
      old.magnetDetected != magnetDetected ||
      old.tick != tick;
}




