import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/block_widget.dart';
import '../widgets/gpio_block_widget.dart';
import '../models/block_model.dart';
import '../data/levels.dart';
import 'simulation_screen.dart';
import '../widgets/sparky_guide_overlay.dart';
import '../services/game_state.dart';
import '../data/educational_flows.dart';
import '../widgets/level_hud.dart';
import '../services/audio_service.dart';
import '../models/wire_model.dart';
import '../models/component_model.dart';
import '../services/circuit_validator.dart';
// ── Block snap constants ──────────────────────────────────────────────────
const double _blockH   = 70.0;
const double _snapDist = 50.0;

// ── Palette entry ─────────────────────────────────────────────────────────
class _PaletteEntry {
  final String name;
  final Color color;
  final String category;
  final String hint;
  const _PaletteEntry(this.name, this.color, this.category, this.hint);
}

// ── Build palette from a list of required block titles ────────────────────
List<_PaletteEntry> _buildPaletteFor(List<String> requiredBlocks) {
  final seen   = <String>{};
  final unique = <String>[];
  for (final b in requiredBlocks) {
    if (seen.add(b)) unique.add(b);
  }

  return unique.map((name) {
    if (name == 'SETUP' || name == 'LOOP') {
      return _PaletteEntry(name, Colors.orange, 'STRUCTURE', _blockHint(name));
    }
    if (name.startsWith('GPIO') || name.startsWith('TOGGLE')) {
      return _PaletteEntry(name, Colors.cyan, 'GPIO', _blockHint(name));
    }
    if (name.startsWith('PIN')) {
      return _PaletteEntry(name, Colors.teal, 'SETUP PINS', _blockHint(name));
    }
    if (name.startsWith('DELAY')) {
      return _PaletteEntry(name, Colors.green, 'TIMING', _blockHint(name));
    }
    if (name.startsWith('IF') || name == 'ELSE' || name == 'END IF') {
      return _PaletteEntry(name, Colors.deepOrange, 'CONTROL', _blockHint(name));
    }
    if (name.startsWith('OLED')) {
      return _PaletteEntry(name, Colors.blue, 'DISPLAY', _blockHint(name));
    }
    if (name.startsWith('MPU') || name.contains('ACCELERATION') || name.contains('BMP') || name == 'READ PRESSURE' || name.contains('INTERRUPT') || name.contains('COUNT') || name.contains('RPM') || name == 'IF HUMAN DETECTED' || name == 'IF GAS DETECTED' || name.contains('JOYSTICK') || name.contains('OPEN PAGE') || name.contains('MENU')) {
      return _PaletteEntry(name, Colors.indigoAccent, 'SENSORS', _blockHint(name));
    }
    if (name.startsWith('SERVO')) {
      return _PaletteEntry(name, Colors.pinkAccent, 'SERVO', _blockHint(name));
    }
    if (name.contains('SPEED') || name.contains('ANALOG') || name.contains('CONSTRAIN')) {
      return _PaletteEntry(name, Colors.purpleAccent, 'MOTOR CONTROL', _blockHint(name));
    }
    return _PaletteEntry(name, Colors.blueGrey, 'OTHER', _blockHint(name));
  }).toList();
}

String _blockHint(String name) {
  if (name.startsWith('GPIO') && name.endsWith('HIGH')) {
    final pin = name.split(' ')[1];
    return 'digitalWrite($pin, HIGH) — ON';
  }
  if (name.startsWith('GPIO') && name.endsWith('LOW')) {
    final pin = name.split(' ')[1];
    return 'digitalWrite($pin, LOW) — OFF';
  }
  if (name.startsWith('PIN') && name.contains('INPUT_PULLUP')) {
    final pin = name.split(' ')[1];
    return 'pinMode($pin, INPUT_PULLUP) — enable pullup';
  }
  if (name.startsWith('PIN') && name.contains('INPUT')) {
    final pin = name.split(' ')[1];
    return 'pinMode($pin, INPUT)';
  }
  if (name.startsWith('PIN') && name.contains('OUTPUT')) {
    final pin = name.split(' ')[1];
    return 'pinMode($pin, OUTPUT)';
  }
  if (name.startsWith('TOGGLE GPIO')) {
    final pin = name.split(' ').last;
    return 'digitalWrite($pin, !digitalRead($pin))';
  }
  if (name.startsWith('SERVO ATTACH')) {
    final pin = name.split(' ').last;
    return 'servo.attach($pin) — attach servo to pin $pin';
  }
  if (name.startsWith('ATTACH INTERRUPT')) {
    final pin = name.split(' ').last;
    return 'attachInterrupt($pin, pulse, FALLING)';
  }
  if (name.startsWith('IF DIGITAL READ')) {
    final pin = name.split(' ').last;
    return 'if (digitalRead($pin) == HIGH)';
  }

  if (name == 'SETUP')               return 'Runs once at startup';
  if (name == 'LOOP')                return 'Repeats forever';
  if (name == 'DELAY')               return 'Wait 1000 ms';
  if (name == 'DELAY 3000')          return 'Wait 3000 ms (3 sec)';
  if (name == 'DELAY 500')           return 'Wait 500 ms';
  if (name == 'DELAY 100')           return 'Wait 100 ms';
  if (name == 'DELAY 200')           return 'Wait 200 ms';
  if (name == 'IF SOIL DRY')         return 'if (digitalRead(2) == HIGH) — dry soil';
  if (name == 'IF RAINING')          return 'if (digitalRead(15) == HIGH) — rain detected';
  if (name == 'READ JOYSTICK')        return 'reads analog VRX/VRY & digital SW';
  if (name == 'IF NOT OPEN PAGE')     return 'if (!openPage) — in menu';
  if (name == 'NAVIGATE MENU')        return 'update menu selection using Y-axis';
  if (name == 'IF SW CLICKED')        return 'if (press == LOW) — SW pressed';
  if (name == 'OPEN MENU PAGE')       return 'openPage = true — show menu detail';
  if (name == 'IF OPEN PAGE')         return 'if (openPage) — inside menu detail';
  if (name == 'IF JOYSTICK BACK')     return 'if (x < 1000) — pushed left';
  if (name == 'RETURN TO MENU')       return 'openPage = false — back to menu';
  if (name == 'SHOW SELECTED OPTION') return 'displays selected option & flashes LED';
  if (name == 'IF GAS DETECTED')      return 'if (digitalRead(34) == LOW) — gas leakage detected';
  if (name == 'IF DISTANCE < 20')    return 'if (readDistance() < 20) — object detected near';
  if (name == 'IF OBJECT DETECTED')  return 'if (digitalRead(25) == LOW) — object passes IR';
  if (name == 'INCREMENT COUNT')     return 'objectCount++ — increment object count';
  if (name == 'OLED PRINT COUNT')    return 'oled.print("Count: " + String(objectCount))';
  if (name == 'OLED BEGIN')          return 'oled.begin() — initialises OLED';
  if (name == 'OLED CLEAR')          return 'oled.clearDisplay() — clear screen';
  if (name == 'OLED PRINT TEMP')     return 'oled.print(temperature) — show temp';
  if (name == 'OLED PRINT PRESSURE') return 'oled.print("Pres: " + String(readPressure()) + " hPa")';
  if (name == 'WIRE BEGIN 21 22')    return 'Wire.begin(21, 22) — init I2C pins';
  if (name == 'BMP BEGIN')           return 'bmp.begin() — init BMP sensor';
  if (name == 'READ PRESSURE')       return 'float p = bmp.readPressure() / 100.0';
  if (name == 'DELAY 1500')          return 'Wait 1500 ms (1.5 sec)';
  if (name == 'IF TEMP > 30')        return 'if (temperature > 30 °C)';
  if (name == 'GPIO 33 HIGH')        return 'digitalWrite(33, HIGH) — lamp ON';
  if (name == 'GPIO 33 LOW')         return 'digitalWrite(33, LOW) — lamp OFF';
  if (name == 'GPIO 35 HIGH')        return 'digitalWrite(35, HIGH) — pump ON';
  if (name == 'GPIO 35 LOW')         return 'digitalWrite(35, LOW) — pump OFF';
  if (name == 'ELSE')                return 'else branch';
  if (name == 'END IF')              return 'closes the if block';
  if (name == 'MPU INITIALIZE')      return 'mpu.initialize() — init MPU6050';
  if (name == 'READ ACCELERATION')   return 'mpu.getAcceleration(&ax, &ay, &az) — read sensor';
  if (name == 'CALCULATE ACCELERATION') return 'float a = sqrt(ax*ax + ay*ay + az*az) — magnitude';
  if (name == 'IF FALL DETECTED')    return 'if (a < 10000 || a > 30000) — check fall range';
  if (name == 'RESET COUNT')          return 'count = 0 — reset volatile interrupt counter';
  if (name == 'CALCULATE RPM')        return 'int rpm = count * 60 — compute bicycle RPM';
  if (name == 'OLED PRINT RPM')       return 'oled.print(rpm) — show RPM on OLED screen';
  if (name == 'SERVO WRITE 90')       return 'servo.write(90) — rotate horn to 90° (open)';
  if (name == 'SERVO WRITE 0')        return 'servo.write(0) — rotate horn to 0° (close)';
  if (name == 'IF HUMAN DETECTED')    return 'if (digitalRead(25) == LOW) — human detected';
  if (name == 'DELAY 5000')           return 'Wait 5000 ms (5 sec)';
  if (name == 'IF CLK PIN HIGH')      return 'if (digitalRead(CLK) == HIGH) — check CLK';
  if (name == 'IF DT PIN LOW')        return 'if (digitalRead(DT) == LOW) — check DT';
  if (name == 'SPEED VALUE INCREASE') return 'speedValue += 10 — increase speed';
  if (name == 'SPEED VALUE DECREASE') return 'speedValue -= 10 — decrease speed';
  if (name == 'CONSTRAIN SPEED')      return 'speedValue = constrain(speedValue, 0, 255) — limit speed';
  if (name == 'ANALOG WRITE ENA')     return 'analogWrite(ENA, speedValue) — set ENA PWM';
  return name;
}

class BlockCodeScreen extends StatefulWidget {
  final int levelIndex;
  final List<WireModel> wires;
  final List<CircuitComponent> components;

  const BlockCodeScreen({
    super.key,
    this.levelIndex = 0,
    required this.wires,
    required this.components,
  });

  @override
  State<BlockCodeScreen> createState() => _BlockCodeScreenState();
}

class _BlockCodeScreenState extends State<BlockCodeScreen> {
  List<BlockModel> blocks = [];
  int selectedBlock = -1;
  bool _showCode = false;
  String _generatedCode = '';
  bool _paletteOpen = false;
  bool _showTutorial = false;
  int _sparkyStep = 0;
  Map<String, String> pinMap = const {};
  bool _isDraggingBlock = false;

  // Think-Build-Predict state variables
  int _thinkStep = 1;
  int? _selectedThinkAnswer;
  bool _thinkAnswerIsCorrect = false;
  bool _predictionCompleted = false;
  int _currentHintIndex = 0;

  EducationalFlow? get _eduFlow {
    try {
      return educationalFlows.firstWhere((flow) => flow.levelIndex == widget.levelIndex);
    } catch (_) {
      return null;
    }
  }

  int get _totalThinkSteps {
    final flow = _eduFlow;
    if (flow == null) return 8;
    return flow.thinkQuestions.length + 3;
  }

  late final ScrollController _verticalScrollController;
  late final ScrollController _horizontalScrollController;

  String translateBlockName(String name) {
    String translated = name;
    pinMap.forEach((reqPin, actPin) {
      translated = translated
          .replaceAllMapped(RegExp(r'\bGPIO\s+' + reqPin + r'\b'), (m) => 'GPIO $actPin')
          .replaceAllMapped(RegExp(r'\bPIN\s+' + reqPin + r'\b'), (m) => 'PIN $actPin')
          .replaceAllMapped(RegExp(r'\bREAD\s+' + reqPin + r'\b'), (m) => 'READ $actPin')
          .replaceAllMapped(RegExp(r'\bREAD\(\s*' + reqPin + r'\s*\)'), (m) => 'READ($actPin)')
          .replaceAllMapped(RegExp(r'\bINTERRUPT\s+' + reqPin + r'\b'), (m) => 'INTERRUPT $actPin')
          .replaceAllMapped(RegExp(r'\bATTACH INTERRUPT\s+' + reqPin + r'\b'), (m) => 'ATTACH INTERRUPT $actPin')
          .replaceAllMapped(RegExp(r'\bATTACH\s+' + reqPin + r'\b'), (m) => 'ATTACH $actPin')
          .replaceAllMapped(RegExp(r'\bSERVO ATTACH\s+' + reqPin + r'\b'), (m) => 'SERVO ATTACH $actPin')
          .replaceAllMapped(RegExp(r'\bTOGGLE GPIO\s+' + reqPin + r'\b'), (m) => 'TOGGLE GPIO $actPin')
          .replaceAllMapped(RegExp(r'\bIF DIGITAL READ\s+' + reqPin + r'\b'), (m) => 'IF DIGITAL READ $actPin')
          .replaceAllMapped(RegExp(r'\bdigitalWrite\(\s*' + reqPin + r'\s*,'), (m) => 'digitalWrite($actPin,')
          .replaceAllMapped(RegExp(r'\bdigitalRead\(\s*' + reqPin + r'\s*\)'), (m) => 'digitalRead($actPin)')
          .replaceAllMapped(RegExp(r'\bpinMode\(\s*' + reqPin + r'\s*,'), (m) => 'pinMode($actPin,')
          .replaceAllMapped(RegExp(r'\bpin\s+' + reqPin + r'\b'), (m) => 'pin $actPin')
          .replaceAllMapped(RegExp(r'\bPin\s+' + reqPin + r'\b'), (m) => 'Pin $actPin')
          .replaceAllMapped(RegExp(r'\bRelay\s+\(\s*GPIO\s+' + reqPin + r'\s*\)'), (m) => 'Relay (GPIO $actPin)');
    });
    return translated;
  }

  final GlobalKey _paletteOpenKey = GlobalKey();
  final GlobalKey _paletteCloseKey = GlobalKey();
  final GlobalKey _runLevelKey = GlobalKey();
  final GlobalKey _guideKey = GlobalKey();
  final GlobalKey _codeKey = GlobalKey();
  final GlobalKey _clearKey = GlobalKey();

  final GlobalKey _setupBlockKey = GlobalKey();
  final GlobalKey _loopBlockKey = GlobalKey();
  final GlobalKey _gpio2HighBlockKey = GlobalKey();
  final GlobalKey _delayBlockKey = GlobalKey();
  final GlobalKey _gpio2LowBlockKey = GlobalKey();

  Future<void> _checkTutorial() async {
    if (widget.levelIndex != 0) return;
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('completed_block_code_tutorial') ?? false;
    if (!completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _showTutorial = true;
            _sparkyStep = 0;
          });
        }
      });
    }
  }

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_block_code_tutorial', true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _showTutorial = false;
        });
      }
    });
  }

  void _skipTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_block_code_tutorial', true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _showTutorial = false;
        });
      }
    });
  }

  List<SparkyStep> get _blockCodeSteps {
    final originalSteps = [
      const SparkyStep(
        title: 'Block Coding Workspace',
        text: 'Welcome to the logic programming environment! Let\'s write the code instructions to blink the LED.',
        requireAction: false,
      ),
      SparkyStep(
        title: 'Open Palette',
        text: 'Tap this "+" button at the bottom-left to open the Block Palette drawer.',
        targetKey: _paletteOpenKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add SETUP Block',
        text: 'Tap the "SETUP" block to add it to the workspace. This is the entry block for startup initialization.',
        targetKey: _setupBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add LOOP Block',
        text: 'Tap the "LOOP" block to add it. This block repeats code snapped inside it forever.',
        targetKey: _loopBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add GPIO 2 HIGH',
        text: 'Tap the "GPIO 2 HIGH" block. This sends electricity to GPIO Pin 2 to turn the LED ON.',
        targetKey: _gpio2HighBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add DELAY',
        text: 'Tap the "DELAY" block. This pauses execution for 1 second (1000 milliseconds).',
        targetKey: _delayBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add GPIO 2 LOW',
        text: 'Tap the "GPIO 2 LOW" block to turn the LED OFF.',
        targetKey: _gpio2LowBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Add DELAY again',
        text: 'Tap the "DELAY" block again so the LED remains OFF for 1 second.',
        targetKey: _delayBlockKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Close Palette',
        text: 'Great! Close the block drawer by tapping the "−" button at the top-right of the palette.',
        targetKey: _paletteCloseKey,
        requireAction: true,
      ),
      SparkyStep(
        title: 'Block Guide Reference',
        text: 'Tap the bulb icon button to read the description of all the available block coding elements.',
        targetKey: _guideKey,
        requireAction: false,
      ),
      SparkyStep(
        title: 'Generated C++ Code',
        text: 'Tap the code icon button (showing <>) to generate and preview the actual C++ code corresponding to your blocks layout!',
        targetKey: _codeKey,
        requireAction: false,
      ),
      SparkyStep(
        title: 'Clear Workspace',
        text: 'Tap the clear icon button to wipe all blocks from the workspace and start fresh.',
        targetKey: _clearKey,
        requireAction: false,
      ),
      const SparkyStep(
        title: 'Arrange and Snap Blocks',
        text: 'Now drag and snap your blocks. Order them exactly: SETUP, then LOOP, and snap inside LOOP: GPIO 2 HIGH → DELAY → GPIO 2 LOW → DELAY.',
        requireAction: true,
        allowFullCanvasInteraction: true,
      ),
      SparkyStep(
        title: 'Verify and Run!',
        text: 'Excellent! Your program logic matches the challenge. Tap the play button (RUN LEVEL) to verify your code and enter simulation!',
        targetKey: _runLevelKey,
        requireAction: true,
      ),
    ];

    return originalSteps.map((step) {
      String title = step.title;
      String text = step.text;
      pinMap.forEach((reqPin, actPin) {
        title = title.replaceAll('GPIO $reqPin', 'GPIO $actPin');
        text = text.replaceAll('GPIO $reqPin', 'GPIO $actPin')
                   .replaceAll('Pin $reqPin', 'Pin $actPin');
      });
      return SparkyStep(
        title: title,
        text: text,
        targetKey: step.targetKey,
        requireAction: step.requireAction,
        allowFullCanvasInteraction: step.allowFullCanvasInteraction,
        cardAlignment: step.cardAlignment,
      );
    }).toList();
  }

  void _updateSparkyTutorialState() {
    if (!_showTutorial || widget.levelIndex != 0 || _thinkStep <= _totalThinkSteps) return;

    int? nextStep;
    if (_sparkyStep == 1 && _paletteOpen) {
      nextStep = 2;
    } else if (_sparkyStep == 2 && blocks.any((b) => b.title == 'SETUP')) {
      nextStep = 3;
    } else if (_sparkyStep == 3 && blocks.any((b) => b.title == 'LOOP')) {
      nextStep = 4;
    } else if (_sparkyStep == 4 && blocks.any((b) => b.title.startsWith('GPIO') && b.title.endsWith('HIGH'))) {
      nextStep = 5;
    } else if (_sparkyStep == 5 && blocks.where((b) => b.title == 'DELAY').isNotEmpty) {
      nextStep = 6;
    } else if (_sparkyStep == 6 && blocks.any((b) => b.title.startsWith('GPIO') && b.title.endsWith('LOW'))) {
      nextStep = 7;
    } else if (_sparkyStep == 7 && blocks.where((b) => b.title == 'DELAY').length >= 2) {
      nextStep = 8;
    } else if (_sparkyStep == 8 && !_paletteOpen) {
      nextStep = 9;
    } else if (_sparkyStep == 12 && _isBlockOrderCorrect()) {
      nextStep = 13;
    }

    if (nextStep != null && nextStep != _sparkyStep) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _sparkyStep = nextStep!;
          });
        }
      });
    }
  }

  bool _isBlockOrderCorrect() {
    final sorted = [...blocks]..sort((a, b) => a.y.compareTo(b.y));
    final titles = sorted.map((b) => b.title).toList();
    final required = ['SETUP', 'LOOP', 'GPIO 2 HIGH', 'DELAY', 'GPIO 2 LOW', 'DELAY']
        .map(translateBlockName)
        .toList();
    if (titles.length != required.length) return false;
    for (int i = 0; i < required.length; i++) {
      if (titles[i] != required[i]) return false;
    }
    return true;
  }

  Timer? _cooldownTimer;
  int _lastLives = 3;
  bool _showFlash = false;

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

  @override
  void initState() {
    super.initState();
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
    _checkTutorial();
    pinMap = CircuitValidator.getConnectedPinMap(
      level: levels[widget.levelIndex],
      components: widget.components,
      wires: widget.wires,
    );
    GameState.instance.addListener(_onGameStateChanged);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    GameState.instance.removeListener(_onGameStateChanged);
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  void _showBlockDescription() {
    final flow = _eduFlow;
    if (flow != null) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: Colors.amber, size: 22),
                        SizedBox(width: 10),
                        Text(
                          'Conceptual Hint',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12),
                    const SizedBox(height: 16),
                    Text(
                      flow.hints[_currentHintIndex],
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white12,
                            foregroundColor: Colors.white70,
                          ),
                          onPressed: _currentHintIndex > 0 ? () {
                            setDialogState(() {
                              _currentHintIndex--;
                            });
                            setState(() {});
                          } : null,
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Back'),
                        ),
                        Row(
                          children: List.generate(flow.hints.length, (index) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _currentHintIndex == index ? Colors.amber : Colors.white12,
                            ),
                          )),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.withValues(alpha: 0.15),
                            foregroundColor: Colors.amber,
                          ),
                          onPressed: _currentHintIndex < flow.hints.length - 1 ? () {
                            setDialogState(() {
                              _currentHintIndex++;
                            });
                            setState(() {});
                          } : null,
                          icon: const Icon(Icons.arrow_forward, size: 16),
                          label: const Text('Next'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close', style: TextStyle(color: Colors.white54)),
                      ),
                    ),
                  ],
                ),
              );
            }
          ),
        ),
      );
      return;
    }

    final bool success = GameState.instance.useDescription(widget.levelIndex);
    if (!success) return;

    final level = levels[widget.levelIndex];
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.menu_book, color: Colors.amber, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'LEVEL ${level.level} — ${level.title}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Chances remaining: ${GameState.instance.getDescriptionChances(widget.levelIndex)} / 5',
                style: TextStyle(
                  color: Colors.amber.withValues(alpha: 0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Block Code Instructions',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const Divider(color: Colors.white12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: SingleChildScrollView(
                  child: Text(
                    CircuitValidator.getDisplayBlockDescription(
                      level: level,
                      components: widget.components,
                      wires: widget.wires,
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.withValues(alpha: 0.15),
                    foregroundColor: Colors.amber,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Block management ─────────────────────────────────────────────

  void _addBlock(String name) {
    AudioService.play('click.mp3');
    setState(() {
      // Place new block below the last one in the workspace
      double startY = 160;
      if (blocks.isNotEmpty) {
        startY = blocks
                .map((b) => b.y)
                .reduce((a, b) => a > b ? a : b) +
            _blockH + 10;
      }
      blocks.add(BlockModel(title: name, x: 260, y: startY));
      selectedBlock = blocks.length - 1;
    });
  }

  void _deleteSelected() {
    if (selectedBlock < 0 || selectedBlock >= blocks.length) return;
    setState(() {
      blocks.removeAt(selectedBlock);
      selectedBlock = -1;
    });
  }

  void _clearAll() {
    setState(() {
      blocks.clear();
      selectedBlock = -1;
    });
  }

  /// After dragging, snap the block to attach below the nearest block above it.
  void _snapBlocks() {
    // Sort by Y so we snap top-to-bottom
    final sorted = [...blocks]..sort((a, b) => a.y.compareTo(b.y));

    for (int i = 1; i < sorted.length; i++) {
      final BlockModel above = sorted[i - 1];
      final BlockModel cur   = sorted[i];

      final double idealY = above.y + _blockH;
      final double idealX = above.x;

      if ((cur.y - idealY).abs() < _snapDist &&
          (cur.x - idealX).abs() < _snapDist) {
        cur.x = idealX;
        cur.y = idealY;
      }
    }

    setState(() {});
  }

  // ── Code generation ──────────────────────────────────────────────

  String _generateCode() {
    final sorted = [...blocks]..sort((a, b) => a.y.compareTo(b.y));
    final buf = StringBuffer();
    
    if (widget.levelIndex == 7) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <Adafruit_GFX.h>');
      buf.writeln('#include <Adafruit_SSD1306.h>');
      buf.writeln('');
      buf.writeln('Adafruit_SSD1306 oled(128, 64, &Wire, -1);');
      buf.writeln('');
    }
    if (widget.levelIndex == 9) {
      buf.writeln('int objectCount = 0;');
      buf.writeln('');
    }
    if (widget.levelIndex == 12) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <Adafruit_BMP085.h>');
      buf.writeln('#include <Adafruit_SSD1306.h>');
      buf.writeln('');
      buf.writeln('Adafruit_BMP085 bmp;');
      buf.writeln('Adafruit_SSD1306 display(128, 64, &Wire, -1);');
      buf.writeln('');
    }
    if (widget.levelIndex == 13) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <MPU6050.h>');
      buf.writeln('');
      buf.writeln('MPU6050 mpu;');
      buf.writeln('');
    }
    if (widget.levelIndex == 14) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <Adafruit_SSD1306.h>');
      buf.writeln('');
      buf.writeln('Adafruit_SSD1306 display(128, 64, &Wire, -1);');
      buf.writeln('');
    }
    if (widget.levelIndex == 15) {
      buf.writeln('#include <ESP32Servo.h>');
      buf.writeln('');
      buf.writeln('Servo servo;');
      buf.writeln('');
    }
    if (widget.levelIndex == 16) {
      buf.writeln('const int IN1 = 26;');
      buf.writeln('const int IN2 = 27;');
      buf.writeln('const int ENA = 14;');
      buf.writeln('int speedValue = 0;');
      buf.writeln('');
    }
    if (widget.levelIndex == 18) {
      buf.writeln('const int VRX = 25;');
      buf.writeln('const int VRY = 26;');
      buf.writeln('const int SW = 32;');
      buf.writeln('');
    }
    if (widget.levelIndex == 19) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <Adafruit_SSD1306.h>');
      buf.writeln('');
      buf.writeln('Adafruit_SSD1306 display(128, 64, &Wire, -1);');
      buf.writeln('const int VRX = 25;');
      buf.writeln('const int VRY = 26;');
      buf.writeln('const int SW = 32;');
      buf.writeln('int menu = 0;');
      buf.writeln('bool openPage = false;');
      buf.writeln('');
    }
    if (widget.levelIndex == 21) {
      buf.writeln('#include <Wire.h>');
      buf.writeln('#include <Adafruit_GFX.h>');
      buf.writeln('#include <Adafruit_SSD1306.h>');
      buf.writeln('');
      buf.writeln('#define S0 25');
      buf.writeln('#define S1 26');
      buf.writeln('#define S2 27');
      buf.writeln('#define MUX 34');
      buf.writeln('');
      buf.writeln('Adafruit_SSD1306 oled(128, 64, &Wire, -1);');
      buf.writeln('');
    }

    bool inSetup = false;
    bool inLoop = false;

    for (final block in sorted) {
      if (block.title == 'SETUP') {
        if (inSetup || inLoop) buf.writeln('}');
        buf.writeln('void setup() {');
        buf.writeln('  Serial.begin(115200);');
        inSetup = true;
        inLoop = false;
        continue;
      }
      if (block.title == 'LOOP') {
        if (inSetup || inLoop) buf.writeln('}');
        buf.writeln('void loop() {');
        inSetup = false;
        inLoop = true;
        continue;
      }

      switch (block.title) {
        case 'DELAY':
          buf.writeln('  delay(1000);');
          break;
        case 'DELAY 3000':
          buf.writeln('  delay(3000);');
          break;
        case 'DELAY 500':
          buf.writeln('  delay(500);');
          break;
        case 'DELAY 100':
          buf.writeln('  delay(100);');
          break;
        case 'IF SOIL DRY':
          buf.writeln('  if (digitalRead(2) == HIGH) {');
          break;
        case 'IF RAINING':
          buf.writeln('  if (digitalRead(15) == HIGH) {');
          break;
        case 'OLED BEGIN':
          if (widget.levelIndex == 7 || widget.levelIndex == 21) {
            buf.writeln('  oled.begin(SSD1306_SWITCHCAPVCC, 0x3C);');
          } else {
            buf.writeln('  display.begin(SSD1306_SWITCHCAPVCC, 0x3C);');
          }
          break;
        case 'OLED CLEAR':
          if (widget.levelIndex == 7 || widget.levelIndex == 21) {
            buf.writeln('  oled.clearDisplay();');
          } else {
            buf.writeln('  display.clearDisplay();');
          }
          break;
        case 'READ BATTERY VALUE':
          buf.writeln('  int value = analogRead(34);');
          break;
        case 'CALCULATE VOLTAGE':
          buf.writeln('  float voltage = value * 3.3 / 4095 * 2;');
          break;
        case 'SERIAL PRINT VOLTAGE':
          buf.writeln('  Serial.println(voltage);');
          break;
        case 'OLED PRINT VOLTAGE':
          buf.writeln('  oled.clearDisplay();');
          buf.writeln('  oled.setTextColor(WHITE);');
          buf.writeln('  oled.setTextSize(2);');
          buf.writeln('  oled.setCursor(0, 10);');
          buf.writeln('  oled.print("Battery");');
          buf.writeln('  oled.setCursor(0, 40);');
          buf.writeln('  oled.print(voltage);');
          buf.writeln('  oled.print("V");');
          buf.writeln('  oled.display();');
          break;
        case 'OLED PRINT TEMP':
          buf.writeln('  display.setCursor(0, 0);');
          buf.writeln('  display.print("Temp: " + String(readTemp()) + " C");');
          buf.writeln('  display.display();');
          break;
        case 'OLED PRINT PRESSURE':
          buf.writeln('  display.setCursor(0, 20);');
          buf.writeln('  display.print("Pres: " + String(readPressure()) + " hPa");');
          buf.writeln('  display.display();');
          break;
        case 'BMP BEGIN':
          buf.writeln('  bmp.begin();');
          break;
        case 'READ PRESSURE':
          buf.writeln('  float pressure = bmp.readPressure();');
          break;
        case 'DELAY 1500':
          buf.writeln('  delay(1500);');
          break;
        case 'IF TEMP > 30':
          buf.writeln('  if (readTemp() > 30) {');
          break;
        case 'INCREMENT COUNT':
          buf.writeln('  objectCount++;');
          break;
        case 'OLED PRINT COUNT':
          buf.writeln('  display.setCursor(0, 0);');
          buf.writeln('  display.print("Count: ");');
          buf.writeln('  display.print(objectCount);');
          buf.writeln('  display.display();');
          break;
        case 'RESET COUNT':
          buf.writeln('  objectCount = 0;');
          break;
        case 'CALCULATE RPM':
          buf.writeln('  int rpm = objectCount * 60;');
          break;
        case 'OLED PRINT RPM':
          buf.writeln('  display.setCursor(0, 20);');
          buf.writeln('  display.print(rpm);');
          buf.writeln('  display.print(" RPM");');
          break;
        case 'IF HUMAN DETECTED':
          buf.writeln('  if (digitalRead(25) == LOW) {');
          break;
        case 'IF CLK PIN HIGH':
          buf.writeln('  if (digitalRead(32) == HIGH) {');
          break;
        case 'IF DT PIN LOW':
          buf.writeln('    if (digitalRead(33) == LOW) {');
          break;
        case 'SPEED VALUE INCREASE':
          buf.writeln('      speedValue += 10;');
          break;
        case 'SPEED VALUE DECREASE':
          buf.writeln('      speedValue -= 10;');
          break;
        case 'SHOW SELECTED OPTION':
          buf.writeln('      if (menu == 0) showTemp();');
          buf.writeln('      if (menu == 1) showPressure();');
          buf.writeln('      if (menu == 2) {');
          break;
        case 'IF GAS DETECTED':
          buf.writeln('  if (digitalRead(34) == LOW) {');
          break;
        case 'IF DISTANCE < 20':
          buf.writeln('  if (readDistance() < 20) {');
          break;
        case 'ELSE':
          buf.writeln('  } else {');
          break;
        case 'END IF':
          buf.writeln('  }');
          break;
        case 'WHILE':
          buf.writeln('  while (condition) {');
          buf.writeln('    // TODO');
          buf.writeln('  }');
          break;
        case 'SERVO WRITE 90':
          buf.writeln('  servo.write(90);');
          break;
        case 'SERVO WRITE 0':
          buf.writeln('  servo.write(0);');
          break;
        case 'DELAY 5000':
          buf.writeln('  delay(5000);');
          break;
        case 'FOR ROOM 1 TO 4':
          buf.writeln('  for (int i = 0; i < 4; i++) {');
          break;
        case 'SET MUX CHANNEL':
          buf.writeln('    digitalWrite(25, i & 1);');
          buf.writeln('    digitalWrite(26, i & 2);');
          buf.writeln('    digitalWrite(27, LOW);');
          break;
        case 'READ MUX VALUE':
          buf.writeln('    int value = analogRead(34);');
          break;
        case 'OLED PRINT MUX READOUT':
          buf.writeln('    oled.setTextColor(WHITE);');
          buf.writeln('    oled.setTextSize(2);');
          buf.writeln('    oled.setCursor(0, 0);');
          buf.writeln('    oled.print("LDR ");');
          buf.writeln('    oled.println(i + 1);');
          buf.writeln('    oled.setTextSize(1);');
          buf.writeln('    oled.setCursor(0, 30);');
          buf.writeln('    oled.print("Status: ");');
          buf.writeln('    if (value > 500) {');
          buf.writeln('      oled.println("ON");');
          buf.writeln('    } else {');
          buf.writeln('      oled.println("OFF");');
          buf.writeln('    }');
          buf.writeln('    oled.display();');
          break;
        case 'END FOR':
          buf.writeln('  }');
          break;

        default:
          if (block.title.startsWith('GPIO')) {
            final parts = block.title.split(' ');
            if (parts.length == 3) {
              final pin    = parts[1];
              final action = parts[2];
              if (action == 'HIGH' || action == 'LOW') {
                buf.writeln('  digitalWrite($pin, $action);');
              }
            }
          } else if (block.title.startsWith('PIN')) {
            final parts = block.title.split(' ');
            if (parts.length == 3) {
              final pin  = parts[1];
              final mode = parts[2];
              if (mode == 'INPUT' || mode == 'OUTPUT' || mode == 'INPUT_PULLUP') {
                buf.writeln('  pinMode($pin, $mode);');
              }
            }
          }
      }
    }

    if (inSetup || inLoop) buf.writeln('}');
    return translateBlockName(buf.toString());
  }

  void _onRunPressed() {
    if (_eduFlow != null && !_predictionCompleted) {
      _showPredictionDialog();
    } else {
      _runLevel();
    }
  }

  // ── Level solution check (runs the level verification and optionally starts simulation)
  void _runLevel() {
    final level = levels[widget.levelIndex];

    // 1. Circuit Validation
    final circuitResult = CircuitValidator.validate(
      level: level,
      components: widget.components,
      wires: widget.wires,
    );

    if (!circuitResult.isValid) {
      AudioService.play('fail.mp3');
      GameState.instance.deductLife();
      if (GameState.instance.currentLives <= 0) return;

      showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: const Color(0xFF1A1A2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.redAccent, size: 28),
                    SizedBox(width: 8),
                    Text(
                      'CIRCUIT ERROR',
                      style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your circuit connections do not satisfy the electrical requirements:',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                ...circuitResult.errors.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('• $e', style: const TextStyle(color: Colors.white, fontSize: 13)),
                )),
                const SizedBox(height: 12),
                const Text(
                  'Hints:',
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                ...circuitResult.hints.map((h) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $h', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                )),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    // 2. Block Code Logic Validation
    final sorted = [...blocks]..sort((a, b) => a.y.compareTo(b.y));
    final order = sorted.map((b) => b.title).toList();

    final requiredBlocksTranslated = level.requiredBlocks.map(translateBlockName).toList();
    bool success = order.length == requiredBlocksTranslated.length;
    if (success) {
      for (int i = 0; i < requiredBlocksTranslated.length; i++) {
        if (order[i] != requiredBlocksTranslated[i]) {
          success = false;
          break;
        }
      }
    }

    if (success) {
      AudioService.play('success.mp3');
    } else {
      GameState.instance.deductLife();
      if (GameState.instance.currentLives <= 0) return;
    }

    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                success ? Icons.check_circle : Icons.cancel,
                color: success ? Colors.green : Colors.redAccent,
                size: 56,
              ),
              const SizedBox(height: 12),
              Text(
                success ? 'LEVEL COMPLETED!' : 'INCORRECT LOGIC',
                style: TextStyle(
                  color: success ? Colors.green : Colors.redAccent,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                success
                    ? 'Block order is correct!'
                    : 'Your block order doesn\'t match.\n'
                        'Expected:\n${requiredBlocksTranslated.join(" → ")}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!success)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white54),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Try Again'),
                    ),
                  if (!success) const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: success ? Colors.green : Colors.deepPurple,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      if (success) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SimulationScreen(
                              levelIndex: widget.levelIndex,
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(success ? Icons.play_arrow : Icons.close),
                    label: Text(success ? 'Run Simulation' : 'Close'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double paletteW = (constraints.maxWidth * 0.5).clamp(240.0, 420.0);
          Widget content = Stack(
            children: [
              // ── Main content (workspace + optional code panel) ─────
              Row(
                children: [
                  Expanded(
                    child: _eduFlow != null && _thinkStep <= _totalThinkSteps
                        ? _buildThinkUI()
                        : _buildWorkspace(),
                  ),
                  if (_showCode) _buildCodePanel(),
                ],
              ),

              // ── Sliding palette overlay ────────────────────────────
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                left: _paletteOpen ? 0 : -paletteW,
                top: 0,
                bottom: 0,
                width: paletteW,
                child: Material(
                  elevation: 16,
                  color: Colors.transparent,
                  child: _buildPalette(paletteW),
                ),
              ),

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
          );

          _updateSparkyTutorialState();

          if (_showTutorial && (widget.levelIndex != 0 || _thinkStep > _totalThinkSteps)) {
            content = Stack(
              children: [
                content,
                Positioned.fill(
                  child: SparkyGuideOverlay(
                    steps: _blockCodeSteps,
                    currentStepIndex: _sparkyStep,
                    onNext: () {
                      if (_sparkyStep < _blockCodeSteps.length - 1) {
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

          return content;
        },
      ),
    );
  }



  Widget _buildPalette(double paletteW) {
    final level   = levels[widget.levelIndex];
    final palette = _buildPaletteFor(level.requiredBlocks.map(translateBlockName).toList());

    // Group by category
    final Map<String, List<_PaletteEntry>> grouped = {};
    for (final entry in palette) {
      grouped.putIfAbsent(entry.category, () => []).add(entry);
    }

    bool isPaletteCloseEnabled = true;
    if (_showTutorial) {
      final targetKey = _sparkyStep < _blockCodeSteps.length
          ? _blockCodeSteps[_sparkyStep].targetKey
          : null;
      isPaletteCloseEnabled = targetKey == _paletteCloseKey;
    }

    return Container(
      width: paletteW,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F25).withValues(alpha: 0.8),
        border: const Border(right: BorderSide(color: Colors.cyanAccent, width: 1.5)),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header with close button ─────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                  border: Border(bottom: BorderSide(color: Colors.white12)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.extension, color: Colors.cyanAccent, size: 16),
                        const SizedBox(width: 8),
                        const Text(
                          'BLOCKS',
                          style: TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const Spacer(),
                        // '−' close button
                        GestureDetector(
                          key: _paletteCloseKey,
                           onTap: isPaletteCloseEnabled ? () {
                             AudioService.play('click.mp3');
                             setState(() => _paletteOpen = false);
                           } : null,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: isPaletteCloseEnabled
                                  ? Colors.redAccent.withValues(alpha: 0.15)
                                  : Colors.redAccent.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isPaletteCloseEnabled
                                    ? Colors.redAccent.withValues(alpha: 0.5)
                                    : Colors.redAccent.withValues(alpha: 0.15),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(Icons.remove,
                                color: isPaletteCloseEnabled ? Colors.redAccent : Colors.redAccent.withValues(alpha: 0.3),
                                size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Level badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        'Level ${level.level} — ${level.title}',
                        style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 10,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Collapsible scrollable hint panel ───────────────────
              _HintPanel(
                requiredBlocks: level.requiredBlocks,
                levelIndex: widget.levelIndex,
                translateBlockName: translateBlockName,
                currentHintIndex: _currentHintIndex,
                onHintIndexChanged: (idx) {
                  setState(() {
                    _currentHintIndex = idx;
                  });
                },
              ),

              const SizedBox(height: 4),

              // ── Block list grouped by category ───────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                  children: grouped.entries.map((e) {
                    final catColor = e.value.first.color;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 12, 2, 6),
                          child: Row(
                            children: [
                              Container(
                                width: 3,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: catColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                e.key,
                                style: TextStyle(
                                  color: catColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...e.value.map((entry) => _paletteBlock(entry)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paletteBlock(_PaletteEntry entry) {
    final level = levels[widget.levelIndex];
    final originalName = level.requiredBlocks.firstWhere(
      (b) => translateBlockName(b) == entry.name,
      orElse: () => entry.name,
    );
    final int requiredCount =
        level.requiredBlocks.where((b) => b == originalName).length;

    Key? blockKey;
    if (originalName == 'SETUP') {
      blockKey = _setupBlockKey;
    } else if (originalName == 'LOOP') {
      blockKey = _loopBlockKey;
    } else if (originalName == 'GPIO 2 HIGH') {
      blockKey = _gpio2HighBlockKey;
    } else if (originalName == 'DELAY') {
      blockKey = _delayBlockKey;
    } else if (originalName == 'GPIO 2 LOW') {
      blockKey = _gpio2LowBlockKey;
    }

    final targetKey = _showTutorial && _sparkyStep < _blockCodeSteps.length
        ? _blockCodeSteps[_sparkyStep].targetKey
        : null;
    final bool isTarget = !_showTutorial || targetKey == null || blockKey == targetKey;

    final Widget blockWidget = Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        key: blockKey,
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: isTarget ? () => _addBlock(entry.name) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: isTarget ? entry.color.withValues(alpha: 0.08) : entry.color.withValues(alpha: 0.02),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: isTarget ? entry.color.withValues(alpha: 0.35) : entry.color.withValues(alpha: 0.1), width: 1),
            ),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isTarget ? entry.color.withValues(alpha: 0.15) : entry.color.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(_blockIcon(entry.name),
                      color: isTarget ? entry.color : entry.color.withValues(alpha: 0.3), size: 16),
                ),
                const SizedBox(width: 10),

                // Label + hint
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.name,
                        style: TextStyle(
                            color: isTarget ? Colors.white : Colors.white30,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      Text(
                        entry.hint,
                        style: TextStyle(
                            color: isTarget ? Colors.white.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.15),
                            fontSize: 10),
                      ),
                    ],
                  ),
                ),

                // Required count badge (e.g. ×2 for DELAY)
                if (requiredCount > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: isTarget ? entry.color.withValues(alpha: 0.2) : entry.color.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '×$requiredCount',
                      style: TextStyle(
                          color: isTarget ? entry.color : entry.color.withValues(alpha: 0.3),
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  Icon(Icons.add,
                      color: isTarget ? entry.color.withValues(alpha: 0.5) : entry.color.withValues(alpha: 0.15), size: 14),
              ],
            ),
          ),
        ),
      ),
    );

    return blockWidget;
  }

  void _showBlockContextMenu(BuildContext context, Offset globalPos, int idx) {
    if (idx < 0 || idx >= blocks.length) return;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    showMenu<String>(
      context: context,
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPos.dx, globalPos.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: 'Delete',
          child: Row(
            children: const [
              Icon(Icons.delete, color: Colors.redAccent, size: 18),
              SizedBox(width: 10),
              Text('Delete Block', style: TextStyle(color: Colors.redAccent, fontSize: 14)),
            ],
          ),
        ),
      ],
    ).then((v) {
      if (v == 'Delete') {
        AudioService.play('click.mp3');
        setState(() {
          blocks.removeAt(idx);
          selectedBlock = -1;
        });
      }
    });
  }

  // ── Workspace ────────────────────────────────────────────────────

  Widget _buildWorkspace() {
    // Compute canvas size from block positions so the scroll area expands
    // as blocks are dragged further right or down.
    double canvasW = 1200;
    double canvasH = 800;
    for (final b in blocks) {
      final right  = b.x + 280; // max block width (GPIOBlockWidget is 260)
      final bottom = b.y + _blockH + 20;
      if (right  > canvasW) canvasW = right;
      if (bottom > canvasH) canvasH = bottom;
    }

    return Column(
      children: [
        // Top bar (back, pause, title only)
        _buildTopBar(),

        // Scrollable canvas
        Expanded(
          child: Scrollbar(
            controller: _verticalScrollController,
            thumbVisibility: true,
            // vertical scrollbar
            child: SingleChildScrollView(
              controller: _verticalScrollController,
              scrollDirection: Axis.vertical,
              physics: _isDraggingBlock ? const NeverScrollableScrollPhysics() : null,
              child: Scrollbar(
                controller: _horizontalScrollController,
                thumbVisibility: true,
                notificationPredicate: (n) => n.depth == 1,
                // horizontal scrollbar
                child: SingleChildScrollView(
                  controller: _horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: _isDraggingBlock ? const NeverScrollableScrollPhysics() : null,
                  child: SizedBox(
                    width: canvasW,
                    height: canvasH,
                    child: Stack(
                      children: [
                        // Grid background
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _WorkspaceGridPainter(),
                          ),
                        ),

                        // Blocks
                        ...blocks.asMap().entries.map((entry) {
                          final int idx         = entry.key;
                          final BlockModel block = entry.value;

                          return Positioned(
                            left: block.x,
                            top:  block.y,
                            child: Listener(
                              onPointerDown: (_) {
                                setState(() {
                                  _isDraggingBlock = true;
                                });
                              },
                              onPointerUp: (_) {
                                setState(() {
                                  _isDraggingBlock = false;
                                });
                              },
                              onPointerCancel: (_) {
                                setState(() {
                                  _isDraggingBlock = false;
                                });
                              },
                              child: GestureDetector(
                                onTapUp: (details) {
                                  setState(() => selectedBlock = idx);
                                  _showBlockContextMenu(context, details.globalPosition, idx);
                                },
                                onPanUpdate: (d) {
                                  setState(() {
                                    block.x += d.delta.dx;
                                    block.y += d.delta.dy;
                                  });
                                },
                                onPanEnd: (_) => _snapBlocks(),
                                child: AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 120),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: selectedBlock == idx
                                        ? [
                                            BoxShadow(
                                              color: Colors.yellowAccent
                                                  .withValues(alpha: 0.5),
                                              blurRadius: 14,
                                              spreadRadius: 2,
                                            )
                                          ]
                                        : [],
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      _buildBlockVisual(block),
                                      if (selectedBlock == idx)
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: Colors.yellowAccent,
                                                  width: 2.5,
                                                ),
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
                        }),

                        // Empty state hint
                        if (blocks.isEmpty)
                          const Positioned.fill(
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.extension,
                                      color: Colors.white12, size: 64),
                                  SizedBox(height: 12),
                                  Text(
                                    'Click a block in the palette to add it here',
                                    style: TextStyle(
                                        color: Colors.white24,
                                        fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Bottom action bar
        _buildBottomBar(),
      ],
    );
  }

  void _showPredictionDialog() {
    int? selectedPredictionAnswer;
    bool predictionCorrect = false;
    final flow = _eduFlow;
    if (flow == null) {
      _runLevel();
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          final List<String> choices = flow.prediction.choices;
          final int correctIdx = flow.prediction.correctIndex;
          final String question = flow.prediction.question;
          final String correctExplanation = flow.prediction.explanation;
          
          return Dialog(
            backgroundColor: const Color(0xFF12122A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Colors.purpleAccent, width: 1.5),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purpleAccent.withValues(alpha: 0.1),
                    blurRadius: 20,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.query_stats, color: Colors.purpleAccent, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'PREDICT THE RESULT',
                        style: TextStyle(
                          color: Colors.purpleAccent,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12, height: 20),
                  Text(
                    'Before running the code on the ESP32, let\'s make a prediction:\n\n'
                    '$question',
                    style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 20),
                  ...List.generate(choices.length, (idx) {
                    final bool isSelected = selectedPredictionAnswer == idx;
                    final bool isCorrectChoice = idx == correctIdx;
                    Color borderColor = Colors.white24;
                    Color bgColor = Colors.white.withValues(alpha: 0.02);
                    Widget? trailing;

                    if (isSelected) {
                      if (predictionCorrect) {
                        borderColor = Colors.green;
                        bgColor = Colors.green.withValues(alpha: 0.1);
                        trailing = const Icon(Icons.check_circle, color: Colors.green, size: 18);
                      } else {
                        borderColor = Colors.redAccent;
                        bgColor = Colors.redAccent.withValues(alpha: 0.1);
                        trailing = const Icon(Icons.cancel, color: Colors.redAccent, size: 18);
                      }
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: predictionCorrect ? null : () {
                          setDialogState(() {
                            selectedPredictionAnswer = idx;
                            predictionCorrect = isCorrectChoice;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  choices[idx],
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.white70,
                                    fontSize: 13,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (trailing != null) trailing,
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  if (selectedPredictionAnswer != null)
                    Text(
                      predictionCorrect
                          ? correctExplanation
                          : 'Not quite. Try again!',
                      style: TextStyle(
                        color: predictionCorrect ? Colors.green : Colors.redAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: predictionCorrect ? Colors.green : Colors.grey.shade800,
                    ),
                    onPressed: predictionCorrect ? () {
                      Navigator.pop(context);
                      setState(() {
                        _predictionCompleted = true;
                      });
                      _runLevel();
                    } : null,
                    child: const Text('Proceed to Run Level'),
                  ),
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  Widget _buildThinkUI() {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Container(
            color: const Color(0xFF0F0F25),
            child: _buildThinkStepBody(),
          ),
        ),
      ],
    );
  }

  Widget _buildThinkStepBody() {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    final int maxSteps = _totalThinkSteps;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 550),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E38).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.35), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.1),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _thinkStep == 1 ? "LEARNING SEQUENCE: THE GOAL" :
                    _thinkStep <= flow.thinkQuestions.length + 1 ? "THINK QUESTIONS: PART ${_thinkStep - 1}" :
                    _thinkStep == flow.thinkQuestions.length + 2 ? "THINK QUESTIONS: THE REPEAT" :
                    "TRANSITION TO WORKSPACE",
                    style: const TextStyle(
                      color: Colors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    'Step $_thinkStep of $maxSteps',
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: _thinkStep / maxSteps.toDouble(),
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 24),

              if (_thinkStep == 1) ...[
                _buildThinkStep1(),
              ] else if (_thinkStep <= flow.thinkQuestions.length + 1) ...[
                _buildThinkQuestionStep(),
              ] else if (_thinkStep == flow.thinkQuestions.length + 2) ...[
                _buildThinkStepLoop(),
              ] else if (_thinkStep == flow.thinkQuestions.length + 3) ...[
                _buildThinkStepTransition(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThinkQuestionStep() {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    final int qIndex = _thinkStep - 2;
    if (qIndex < 0 || qIndex >= flow.thinkQuestions.length) return const SizedBox.shrink();
    final q = flow.thinkQuestions[qIndex];

    return _buildQuestionCard(
      question: q.question,
      choices: q.choices,
      correctIndex: q.correctIndex,
      explanation: q.explanation,
      onCorrect: () {
        setState(() {
          _thinkStep++;
          _selectedThinkAnswer = null;
          _thinkAnswerIsCorrect = false;
        });
      },
    );
  }

  // --- Step 1 UI ---
  Widget _buildThinkStep1() {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    final bool isL1 = widget.levelIndex == 0;
    final bool isL2 = widget.levelIndex == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isL1 ? 'Make the LED blink continuously.' : 
          isL2 ? 'Make the Traffic Light cycle continuously.' :
          'Understand the logical sequence of the system.',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _buildGoalVisual(showRepeat: true),
        const SizedBox(height: 24),
        Text(
          isL1
              ? 'To make an LED blink, we need to create a sequence of actions that repeats forever.'
              : isL2 ? 'To build a traffic light, we need to cycle through Red, Yellow, and Green lights in a repeating loop.' :
              'To build this system, we need to create a logical sequence of actions that run inside the controller loop.',
          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyan.shade700,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            setState(() {
              _thinkStep = 2;
              _selectedThinkAnswer = null;
              _thinkAnswerIsCorrect = false;
            });
          },
          child: const Text('Start Thinking', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildThinkStepLoop() {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    final bool isL1 = widget.levelIndex == 0;
    final bool isL2 = widget.levelIndex == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Here is the sequence you created:',
          style: TextStyle(color: Colors.white70, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        _buildGoalVisual(showRepeat: false),
        const SizedBox(height: 24),
        _buildQuestionCard(
          question: isL1 
              ? 'Should this happen only once or again and again?' 
              : isL2 ? 'After the Red, Yellow, and Green phases complete, what should happen next?' :
              'Should this monitoring and action sequence run only once or repeat forever?',
          choices: isL1 
              ? ['A. Only once', 'B. Again and again']
              : isL2 ? ['A. Stop the program', 'B. Repeat from the Red phase', 'C. Stay on Green forever'] :
              ['A. Run once and stop', 'B. Repeat in a loop forever'],
          correctIndex: 1,
          explanation: isL1 
              ? 'A blinking LED repeats the same sequence continuously.'
              : isL2 ? 'Correct! Traffic lights run on a continuous loop, repeating the sequence forever.' :
              'Correct! Embedded control systems continuously monitor inputs in a loop.',
          onCorrect: () {
            setState(() {
              _thinkStep++;
              _selectedThinkAnswer = null;
              _thinkAnswerIsCorrect = false;
            });
          },
          showTitleAndProgress: false,
        ),
      ],
    );
  }

  Widget _buildThinkStepTransition() {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    final bool isL1 = widget.levelIndex == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Now build what you just discovered.',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _buildGoalVisual(showRepeat: true),
        const SizedBox(height: 24),
        Text(
          isL1
              ? 'Use the Setup and Loop blocks, and snap the actions inside Loop in this order:\n\n'
                '1. Turn LED ON\n'
                '2. Wait\n'
                '3. Turn LED OFF\n'
                '4. Wait\n\n'
                'The Loop will handle repeating the sequence automatically!'
              : 'Arrange the logic blocks sequentially inside the LOOP block to build the target sequence. The program will execute them repeatedly in order!',
          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyan.shade700,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            setState(() {
              _thinkStep = _totalThinkSteps + 1; // opens workspace!
            });
          },
          child: const Text('Start Coding', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildGoalVisual({required bool showRepeat}) {
    final flow = _eduFlow;
    if (flow == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          ...List.generate(flow.targetSequenceItems.length, (index) {
            final item = flow.targetSequenceItems[index];
            final Color color = index == flow.targetSequenceItems.length - 1
                ? Colors.cyanAccent
                : index.isEven ? Colors.greenAccent : Colors.amberAccent;
            if (index == flow.targetSequenceItems.length - 1) {
              if (showRepeat) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _visualArrow(),
                    _visualNode(item, color),
                  ],
                );
              } else {
                return const SizedBox.shrink();
              }
            } else {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _visualNode(item, color),
                  _visualArrow(),
                ],
              );
            }
          }),
        ],
      ),
    );
  }

  Widget _visualNode(String text, Color color) {
    return Container(
      width: 130,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _visualArrow() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Icon(Icons.arrow_downward_rounded, color: Colors.white30, size: 18),
    );
  }

  Widget _buildQuestionCard({
    required String question,
    required List<String> choices,
    required int correctIndex,
    required String explanation,
    required VoidCallback onCorrect,
    bool showTitleAndProgress = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitleAndProgress) ...[
          Text(
            question,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
        ],
        ...List.generate(choices.length, (index) {
          final isSelected = _selectedThinkAnswer == index;
          final isCorrectChoice = index == correctIndex;
          Color borderColor = Colors.white24;
          Color bgColor = Colors.white.withValues(alpha: 0.02);
          Widget? trailing;

          if (isSelected) {
            if (_thinkAnswerIsCorrect) {
              borderColor = Colors.green;
              bgColor = Colors.green.withValues(alpha: 0.1);
              trailing = const Icon(Icons.check_circle, color: Colors.green, size: 18);
            } else {
              borderColor = Colors.redAccent;
              bgColor = Colors.redAccent.withValues(alpha: 0.1);
              trailing = const Icon(Icons.cancel, color: Colors.redAccent, size: 18);
            }
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: _thinkAnswerIsCorrect ? null : () {
                setState(() {
                  _selectedThinkAnswer = index;
                  _thinkAnswerIsCorrect = isCorrectChoice;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        choices[index],
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (trailing != null) trailing,
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        if (_selectedThinkAnswer != null)
          Text(
            _thinkAnswerIsCorrect ? explanation : 'Try again. Think about the correct logic!',
            style: TextStyle(
              color: _thinkAnswerIsCorrect ? Colors.greenAccent : Colors.redAccent,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        if (_thinkAnswerIsCorrect) ...[
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.cyan.shade700,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onCorrect,
            child: const Text('Next Step', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ],
    );
  }



  Widget _buildBlockVisual(BlockModel block) {
    if (block.title.startsWith('GPIO')) {
      final parts = block.title.split(' ');
      if (parts.length == 3) {
        final gpio   = int.tryParse(parts[1]) ?? 0;
        final action = parts[2];
        return GPIOBlockWidget(gpio: gpio, action: action);
      }
    }
    return BlockWidget(title: block.title);
  }

  Widget _buildTopBar() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E).withValues(alpha: 0.8),
        border: const Border(bottom: BorderSide(color: Colors.cyanAccent, width: 1.5)),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                // Back
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white70),
                  tooltip: 'Back to circuit',
                  onPressed: () => Navigator.pop(context),
                ),

                // Pause
                IconButton(
                  icon: const Icon(Icons.pause_circle_outline, color: Colors.white54),
                  tooltip: 'Pause',
                  onPressed: () {
                    GameState.instance.pauseLevelSession();
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => PauseDialog(
                        onResume: () {
                          GameState.instance.resumeLevelSession();
                          Navigator.pop(context);
                        },
                        onMainMenu: () {
                          GameState.instance.resumeLevelSession();
                          Navigator.of(context).popUntil((r) => r.isFirst);
                        },
                        onExit: () {
                          GameState.instance.resumeLevelSession();
                          Navigator.pop(context);
                          Navigator.of(context).pop();
                          Navigator.of(context).pop();
                        },
                      ),
                    );
                  },
                ),

                const Text(
                  'BLOCK CODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),

                const Spacer(),
                const LevelHUD(),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final targetKey = _showTutorial && _sparkyStep < _blockCodeSteps.length
        ? _blockCodeSteps[_sparkyStep].targetKey
        : null;

    final bool isPaletteOpenEnabled = !_showTutorial || targetKey == _paletteOpenKey;
    final bool isRunLevelEnabled = !_showTutorial || targetKey == _runLevelKey;
    final bool runLevelActive = blocks.isNotEmpty && isRunLevelEnabled;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.purpleAccent.withValues(alpha: 0.15),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F0F25).withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.purpleAccent.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      // '+' Add block button (first option)
                      if (!_paletteOpen)
                        GestureDetector(
                          key: _paletteOpenKey,
                          behavior: HitTestBehavior.opaque,
                           onTap: isPaletteOpenEnabled ? () {
                             AudioService.play('click.mp3');
                             setState(() => _paletteOpen = true);
                           } : null,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: isPaletteOpenEnabled
                                  ? Colors.cyanAccent.withValues(alpha: 0.15)
                                  : Colors.cyanAccent.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isPaletteOpenEnabled
                                    ? Colors.cyanAccent.withValues(alpha: 0.5)
                                    : Colors.cyanAccent.withValues(alpha: 0.15),
                                width: 1.5,
                              ),
                              boxShadow: isPaletteOpenEnabled
                                  ? [
                                      BoxShadow(
                                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Icon(
                              Icons.add,
                              color: isPaletteOpenEnabled
                                  ? Colors.cyanAccent
                                  : Colors.cyanAccent.withValues(alpha: 0.3),
                              size: 22,
                            ),
                          ),
                        ),
                      if (!_paletteOpen) const SizedBox(width: 10),

                      // Run level (first action)
                      _BlockCodeToolButton(
                        key: _runLevelKey,
                        label: '',
                        bg: Colors.green.shade700,
                        icon: Icons.play_arrow,
                        onPressed: runLevelActive ? _onRunPressed : null,
                        fgColor: Colors.white,
                        enabled: runLevelActive,
                      ),
                      const SizedBox(width: 8),

                      Builder(
                        builder: (context) {
                          final int chances = GameState.instance.getDescriptionChances(widget.levelIndex);
                          final bool isEnabled = chances > 0;
                          String btnLabel = '$chances';
                          if (!isEnabled) {
                            final duration = GameState.instance.getDescriptionTimeLeft(widget.levelIndex);
                            final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
                            final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
                            btnLabel = '${minutes}m:${seconds}s';
                          }
                          return _bottomBtn(
                            Icons.lightbulb_outline,
                            btnLabel,
                            Colors.amber,
                            isEnabled ? _showBlockDescription : null,
                            key: _guideKey,
                            isEnabled: isEnabled,
                          );
                        }
                      ),
                      const SizedBox(width: 8),

                      // Generate code
                      _bottomBtn(
                        Icons.code,
                        '',
                        Colors.blueAccent,
                        blocks.isNotEmpty
                            ? () {
                                setState(() {
                                  _generatedCode = _generateCode();
                                  _showCode = true;
                                });
                              }
                            : null,
                        key: _codeKey,
                      ),
                      const SizedBox(width: 8),

                      // Clear all
                      _bottomBtn(
                        Icons.clear_all,
                        '',
                        Colors.orange,
                        blocks.isNotEmpty ? _clearAll : null,
                        key: _clearKey,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomBtn(IconData icon, String label, Color color, VoidCallback? onTap, {Key? key, bool isEnabled = true}) {
    final targetKey = _showTutorial && _sparkyStep < _blockCodeSteps.length
        ? _blockCodeSteps[_sparkyStep].targetKey
        : null;
    final bool isTarget = key == null || !_showTutorial || targetKey == key;
    final bool enabled = onTap != null && isTarget && isEnabled;

    return _BlockCodeToolButton(
      key: key,
      label: label,
      bg: color,
      icon: icon,
      onPressed: onTap,
      fgColor: Colors.white,
      enabled: enabled,
    );
  }


  // ── Code panel ───────────────────────────────────────────────────

  Widget _buildCodePanel() {
    return Container(
      width: 340,
      decoration: const BoxDecoration(
        color: Color(0xFF0F1117),
        border: Border(left: BorderSide(color: Color(0xFF2A2A4A))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A2E),
              border:
                  Border(bottom: BorderSide(color: Color(0xFF2A2A4A))),
            ),
            child: Row(
              children: [
                const Icon(Icons.code, color: Colors.blueAccent, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'Arduino Code',
                  style: TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close,
                      color: Colors.white54, size: 18),
                  onPressed: () => setState(() => _showCode = false),
                ),
              ],
            ),
          ),

          // Code content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                _generatedCode,
                style: const TextStyle(
                  color: Color(0xFFABD8FF),
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────

  IconData _blockIcon(String name) {
    if (name == 'SETUP')                           return Icons.play_circle_outline;
    if (name == 'LOOP')                            return Icons.loop;
    if (name == 'IF TEMP > 30')                    return Icons.thermostat;
    if (name.startsWith('GPIO') && name.endsWith('HIGH')) return Icons.flash_on;
    if (name.startsWith('GPIO') && name.endsWith('LOW'))  return Icons.flash_off;
    if (name.startsWith('TOGGLE'))                 return Icons.published_with_changes;
    if (name.startsWith('DELAY'))                  return Icons.timer_outlined;
    if (name.startsWith('PIN'))                    return Icons.settings_input_component;
    if (name.startsWith('IF'))                     return Icons.account_tree_outlined;
    if (name == 'ELSE')                            return Icons.alt_route;
    if (name == 'END IF')                          return Icons.close;
    if (name.startsWith('SERIAL'))                 return Icons.terminal;
    if (name == 'FOR LOOP' || name == 'WHILE')     return Icons.repeat;
    if (name.startsWith('VAR'))                    return Icons.data_object;
    if (name == 'INCREMENT COUNT')                 return Icons.exposure_plus_1;
    if (name == 'OLED PRINT COUNT')                return Icons.screenshot_monitor;
    if (name == 'IF OBJECT DETECTED')              return Icons.radar;
    if (name == 'IF SOIL DRY')                     return Icons.water_drop_outlined;
    if (name == 'IF RAINING')                      return Icons.umbrella_outlined;
    if (name == 'IF GAS DETECTED')                  return Icons.co2;
    return Icons.extension_outlined;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  _HintPanel — collapsible, scrollable "Hint" box
// ═══════════════════════════════════════════════════════════════════════════
class _HintPanel extends StatefulWidget {
  final List<String> requiredBlocks;
  final int levelIndex;
  final String Function(String) translateBlockName;
  final int currentHintIndex;
  final ValueChanged<int> onHintIndexChanged;

  const _HintPanel({
    required this.requiredBlocks,
    required this.levelIndex,
    required this.translateBlockName,
    required this.currentHintIndex,
    required this.onHintIndexChanged,
  });

  @override
  State<_HintPanel> createState() => _HintPanelState();
}

class _HintPanelState extends State<_HintPanel>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _ctrl;
  late final Animation<double> _heightFactor;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _heightFactor = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _ctrl.forward() : _ctrl.reverse();
  }

  // Map block name → hint text
  static String _hint(String block, int levelIndex) {
    switch (block) {
      case 'SETUP':               return 'Initialise pins / Serial here';
      case 'LOOP':                return 'Runs forever — put your logic here';
      case 'GPIO 2 HIGH':         return 'digitalWrite(2, HIGH) — LED ON';
      case 'GPIO 2 LOW':          return 'digitalWrite(2, LOW) — LED OFF';
      case 'GPIO 18 HIGH':        return 'digitalWrite(18, HIGH) — YELLOW ON';
      case 'GPIO 18 LOW':         return 'digitalWrite(18, LOW) — YELLOW OFF';
      case 'GPIO 22 HIGH':        return 'digitalWrite(22, HIGH) — GREEN ON';
      case 'GPIO 22 LOW':         return 'digitalWrite(22, LOW) — GREEN OFF';
      case 'GPIO 27 HIGH':        return 'digitalWrite(27, HIGH) — LED ON';
      case 'GPIO 27 LOW':         return 'digitalWrite(27, LOW) — LED OFF';
      case 'DELAY':               return 'delay(1000) — wait 1 second';
      case 'DELAY 3000':          return 'delay(3000) — wait 3 seconds';
      case 'DELAY 500':           return 'delay(500) — wait 0.5 seconds';
      case 'PIN 4 INPUT':         return 'pinMode(4, INPUT) — touch sensor';
      case 'PIN 5 OUTPUT':        return 'pinMode(5, OUTPUT) — relay';
      case 'PIN 21 INPUT':        return 'pinMode(21, INPUT)';
      case 'PIN 27 OUTPUT':       return levelIndex == 16 ? 'pinMode(IN2, OUTPUT) — IN2 direction pin' : 'pinMode(27, OUTPUT)';
      case 'PIN 18 INPUT':        return 'pinMode(18, INPUT) — LDR DO pin';
      case 'READ BATTERY VALUE':  return 'value = analogRead(34) — read analog battery voltage divider value';
      case 'CALCULATE VOLTAGE':   return 'voltage = value * 3.3 / 4095 * 2 — compute battery voltage';
      case 'SERIAL PRINT VOLTAGE': return 'Serial.println(voltage) — print voltage to serial monitor';
      case 'OLED PRINT VOLTAGE':   return 'Display battery voltage on the OLED screen';
      case 'PIN 33 OUTPUT':       return 'pinMode(33, OUTPUT) — relay IN pin';
      case 'PIN 25 INPUT':        return 'pinMode(25, INPUT) — configure pin 25 as input';
      case 'PIN 19 OUTPUT':       return 'pinMode(19, OUTPUT) — relay IN pin';
      case 'PIN 2 INPUT':         return 'pinMode(2, INPUT) — reads soil sensor';
      case 'PIN 15 INPUT':        return 'pinMode(15, INPUT) — reads rain sensor';
      case 'PIN 35 OUTPUT':       return 'pinMode(35, OUTPUT) — drives relay';
      case 'IF SOIL DRY':         return 'if (digitalRead(2) == HIGH) — dry soil';
      case 'IF RAINING':          return 'if (digitalRead(15) == HIGH) — rain detected';
      case 'PIN 34 INPUT':       return 'pinMode(34, INPUT) — configure gas sensor pin';
      case 'IF GAS DETECTED':     return 'if (digitalRead(34) == LOW) — gas leakage detected';
      case 'GPIO 35 HIGH':        return 'digitalWrite(35, HIGH) — pump ON';
      case 'GPIO 35 LOW':         return 'digitalWrite(35, LOW) — pump OFF';
      case 'IF DIGITAL READ 4':   return 'if (digitalRead(4) == HIGH)';
      case 'IF DIGITAL READ 21':  return 'if (digitalRead(21) == HIGH)';
      case 'IF DIGITAL READ 18':  return 'if (digitalRead(18) == HIGH) — dark!';
      case 'IF TEMP > 30':        return 'if (readTemperature() > 30) — temp > 30 °C!';
      case 'IF OBJECT DETECTED':  return 'if (digitalRead(25) == LOW) — object passes IR';
      case 'INCREMENT COUNT':     return 'objectCount++ — increment object count';
      case 'OLED PRINT COUNT':    return 'oled.print("Count: " + String(objectCount))';
      case 'TOGGLE GPIO 5':       return 'Toggles state of Relay (GPIO 5)';
      case 'ELSE':                return 'runs when button NOT pressed';
      case 'END IF':              return 'closes the if/else block';
      case 'DELAY 1000':          return 'delay(1000) — wait 1 second';
      case 'DELAY 5000':          return 'delay(5000) — wait 5 seconds';
      case 'SERVO ATTACH 18':     return 'servo.attach(18) — attach servo to pin 18';
      case 'SERVO WRITE 90':      return 'servo.write(90) — rotate servo to 90° (open)';
      case 'SERVO WRITE 0':       return 'servo.write(0) — rotate servo to 0° (close)';
      case 'IF HUMAN DETECTED':   return 'if (digitalRead(25) == LOW) — human detected';
      case 'PIN 14 OUTPUT':       return 'pinMode(14, OUTPUT) — ENA motor speed pin';
      case 'PIN 26 OUTPUT':       return levelIndex == 16 ? 'pinMode(IN1, OUTPUT) — IN1 direction pin' : 'pinMode(26, OUTPUT)';
      case 'PIN 32 INPUT':        return 'pinMode(32, INPUT) — encoder CLK pin';
      case 'PIN 33 INPUT':        return 'pinMode(33, INPUT) — encoder DT pin';
      case 'IF CLK PIN HIGH':     return 'if (digitalRead(CLK) == HIGH) — check CLK signal';
      case 'IF DT PIN LOW':       return 'if (digitalRead(DT) == LOW) — check DT signal';
      case 'SPEED VALUE INCREASE': return 'speedValue += 10 — increase motor speed';
      case 'SPEED VALUE DECREASE': return 'speedValue -= 10 — decrease motor speed';
      case 'CONSTRAIN SPEED':      return 'speedValue = constrain(speedValue, 0, 255)';
      case 'ANALOG WRITE ENA':     return 'analogWrite(ENA, speedValue) — set motor PWM';
      case 'FOR ROOM 1 TO 4':     return 'for (int i = 0; i < 4; i++) — loop through 4 room light sensors';
      case 'SET MUX CHANNEL':     return 'Select active MUX input channel (Y0-Y3) based on loop variable i';
      case 'READ MUX VALUE':      return 'value = analogRead(MUX) — read analog sunlight value from MUX Z pin';
      case 'OLED PRINT MUX READOUT': return 'Display current LDR channel and light status (ON/OFF) on the OLED display';
      case 'END FOR':             return 'Closes the for loop';
      default:                    return block;
    }
  }

  @override
  Widget build(BuildContext context) {
    EducationalFlow? flow;
    try {
      flow = educationalFlows.firstWhere((f) => f.levelIndex == widget.levelIndex);
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2418),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header / toggle ─────────────────────────────────────
          InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb_outline,
                      color: Colors.amber, size: 14),
                  const SizedBox(width: 6),
                  const Text(
                    'Hint — correct order',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(Icons.keyboard_arrow_down,
                        color: Colors.amber, size: 16),
                  ),
                ],
              ),
            ),
          ),

          // ── Animated body ────────────────────────────────────────
          SizeTransition(
            sizeFactor: _heightFactor,
            child: flow != null
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          flow.hints[widget.currentHintIndex],
                          style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back, color: Colors.amber, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: widget.currentHintIndex > 0
                                  ? () => widget.onHintIndexChanged(widget.currentHintIndex - 1)
                                  : null,
                            ),
                            Row(
                              children: List.generate(flow.hints.length, (index) => Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.currentHintIndex == index ? Colors.amber : Colors.white12,
                                ),
                              )),
                            ),
                            IconButton(
                              icon: const Icon(Icons.arrow_forward, color: Colors.amber, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: widget.currentHintIndex < flow.hints.length - 1
                                  ? () => widget.onHintIndexChanged(widget.currentHintIndex + 1)
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: true,
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                        shrinkWrap: true,
                        itemCount: widget.requiredBlocks.length,
                        separatorBuilder: (context, index) =>
                            Divider(color: Colors.white.withValues(alpha: 0.06),
                                height: 1),
                        itemBuilder: (_, i) {
                          final String block = widget.requiredBlocks[i];
                          final String translatedBlock = widget.translateBlockName(block);
                          final String rawHint = _hint(block, widget.levelIndex);
                          final String translatedHint = widget.translateBlockName(rawHint);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Step number
                                Container(
                                  width: 18,
                                  height: 18,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.green.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.green
                                            .withValues(alpha: 0.5)),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                        color: Colors.green,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        translatedBlock,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        translatedHint,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.4),
                                          fontSize: 9.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Workspace grid painter (used inside the scrollable canvas) ─────────────
class _WorkspaceGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;

    const double gridSize = 25.0;

    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_WorkspaceGridPainter old) => false;
}

class _BlockCodeToolButton extends StatefulWidget {
  final String label;
  final Color bg;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color fgColor;
  final bool enabled;

  const _BlockCodeToolButton({
    required this.label,
    required this.bg,
    required this.icon,
    required this.onPressed,
    required this.fgColor,
    required this.enabled,
    super.key,
  });

  @override
  State<_BlockCodeToolButton> createState() => _BlockCodeToolButtonState();
}

class _BlockCodeToolButtonState extends State<_BlockCodeToolButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool active = widget.enabled && widget.onPressed != null;

    return GestureDetector(
      onTapDown: active ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: active ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: active ? () => setState(() => _isPressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        transform: Matrix4.diagonal3Values(_isPressed ? 0.94 : 1.0, _isPressed ? 0.94 : 1.0, 1.0),
        transformAlignment: Alignment.center,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: active
                ? LinearGradient(
                    colors: [widget.bg, widget.bg.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: active ? null : widget.bg.withValues(alpha: 0.15),
            border: Border.all(
              color: active ? widget.bg.withValues(alpha: 0.8) : widget.bg.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: active && !_isPressed
                ? [
                    BoxShadow(
                      color: widget.bg.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    )
                  ]
                : [],
          ),
          child: widget.label.isEmpty
              ? ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: active ? widget.fgColor : widget.fgColor.withValues(alpha: 0.4),
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.all(12),
                  ),
                  onPressed: active
                      ? () {
                          AudioService.play('click.mp3');
                          widget.onPressed?.call();
                        }
                      : null,
                  child: Icon(widget.icon, size: 18),
                )
              : ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: active ? widget.fgColor : widget.fgColor.withValues(alpha: 0.4),
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onPressed: active
                      ? () {
                          AudioService.play('click.mp3');
                          widget.onPressed?.call();
                        }
                      : null,
                  icon: Icon(widget.icon, size: 16),
                  label: Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
