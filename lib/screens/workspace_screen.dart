import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'block_code_screen.dart';
import 'simulation_screen.dart';
import '../widgets/workspace_grid.dart';
import '../widgets/component_panel.dart';
import '../widgets/component_widget.dart';
import '../widgets/esp32_board_widget.dart';
import '../widgets/wire_painter.dart';
import '../models/component_model.dart';
import '../services/audio_service.dart';
import '../models/connection_model.dart';
import '../models/wire_model.dart';
import '../data/levels.dart';
import '../services/circuit_validator.dart';
import '../widgets/sparky_guide_overlay.dart';
import '../services/game_state.dart';
import '../widgets/level_hud.dart';
import '../models/esp32_pin_model.dart';
import '../data/esp32_pins_data.dart';

class WorkspaceScreen extends StatefulWidget {
  final int levelIndex;
  const WorkspaceScreen({super.key, this.levelIndex = 0});
  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> with TickerProviderStateMixin {
  Offset esp32Pos = const Offset(80, 80);

  List<CircuitComponent> components = [];
  List<ConnectionModel> connections = [];
  List<WireModel> wires = [];

  List<Offset> bendPoints = [];
  Offset? selectedStartPoint;
  WireAnchor? pendingStartAnchor;
  String? selectedStartPin;

  int selectedComponentIndex = -1;
  int selectedWireId = -1;

  Offset? currentMousePosition;
  bool isDrawingWire = false;
  bool isComponentDrawerOpen = false;
  bool isDraggingComponent = false;
  int draggingComponentIndex = -1; // tracks which component is being dragged

  late final AnimationController _wireFlowCtrl;

  // Guard flag: set to true when a terminal/pin Listener handles a pointer
  // event, so the workspace GestureDetector's onTapDown doesn't cancel
  // or interfere with the wire that was just started/completed.
  bool _terminalHandledPointer = false;

  final TransformationController _transformationController =
      TransformationController();
  final GlobalKey workspaceKey = GlobalKey();

  double get _currentScale =>
      _transformationController.value.getMaxScaleOnAxis();

  final GlobalKey _backBtnKey = GlobalKey();
  final GlobalKey _pauseBtnKey = GlobalKey();
  final GlobalKey _addComponentKey = GlobalKey();
  final GlobalKey _blockCodeKey = GlobalKey();
  final GlobalKey _descKey = GlobalKey();
  final GlobalKey _saveKey = GlobalKey();
  final GlobalKey _undoKey = GlobalKey();
  final GlobalKey _ledItemKey = GlobalKey();
  final GlobalKey _resistorItemKey = GlobalKey();
  final GlobalKey _closeDrawerKey = GlobalKey();

  final GlobalKey _pin2Key = GlobalKey();
  final GlobalKey _gndKey = GlobalKey();
  final GlobalKey _ledAnodeKey = GlobalKey();
  final GlobalKey _ledCathodeKey = GlobalKey();
  final GlobalKey _resistorAKey = GlobalKey();
  final GlobalKey _resistorBKey = GlobalKey();

  final GlobalKey _esp32BoardKey = GlobalKey();
  final Map<int, GlobalKey> _componentKeys = {};

  bool _showTutorial = false;
  int _sparkyStep = 0;
  String? tutorialSelectedGpio;

  bool _shouldShowOnboarding = false;

  Future<void> _checkTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('completed_workspace_tutorial') ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _shouldShowOnboarding = (widget.levelIndex == 0 && !completed);
          _showTutorial = true;
          _sparkyStep = 0;
        });
      }
    });
  }

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('completed_workspace_tutorial', true);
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
    await prefs.setBool('completed_workspace_tutorial', true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _showTutorial = false;
        });
      }
    });
  }

  List<SparkyStep> get _workspaceSteps {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return const [];
    final level = levels[widget.levelIndex];
    final String goalText = widget.levelIndex == 1
        ? 'Build a traffic light using three LEDs and resistors. Each light stays ON for 3 seconds before cycling.'
        : (widget.levelIndex == 2
            ? 'Control an LED with a push button: when pressed, a digital I/O GPIO turns the LED ON, and when released, it turns the LED OFF.'
            : CircuitValidator.getDisplayDescription(
                level: level,
                components: components,
                wires: wires,
              ));

    final goalStep = SparkyStep(
      title: 'LEVEL ${level.level} GOAL: ${level.title}',
      text: goalText,
      requireAction: false,
    );

    if (_shouldShowOnboarding) {
      return [
        SparkyStep(
          title: 'Welcome to ESP32 Puzzle Lab!',
          text: 'Hi! I\'m Sparky, your lab assistant. I\'m going to guide you through building your first circuit!\n\nGoal: ' + 
                CircuitValidator.getDisplayDescription(
                  level: level,
                  components: components,
                  wires: wires,
                ),
          requireAction: false,
        ),
        SparkyStep(
          title: 'Exit Level',
          text: 'Tap this back arrow button to exit the current level and return to the Level Selection menu.',
          targetKey: _backBtnKey,
          requireAction: false,
        ),
        SparkyStep(
          title: 'Pause Level',
          text: 'Tap this pause button to open the level pause menu to resume, exit, or restart.',
          targetKey: _pauseBtnKey,
          requireAction: false,
        ),
        SparkyStep(
          title: 'Open Component Panel',
          text: 'First, tap this "+" button at the top-left to open the components panel drawer.',
          targetKey: _addComponentKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Spawn LED',
          text: 'Tap on the "LED" item in the drawer to spawn it on the workspace.',
          targetKey: _ledItemKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Spawn Resistor',
          text: 'Now tap on the "RESISTOR" item to spawn a resistor. This limits current flow so we don\'t damage the LED!',
          targetKey: _resistorItemKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Close Drawer',
          text: 'Great! Tap the "−" button at the top-right of the components panel to close it.',
          targetKey: _closeDrawerKey,
          requireAction: true,
        ),
        const SparkyStep(
          title: 'Drag Components',
          text: 'Now drag both components on the canvas so they sit to the right of the ESP32 board, then click NEXT to start wiring.',
          requireAction: false,
          allowFullCanvasInteraction: true,
        ),
        SparkyStep(
          title: 'Level Description',
          text: 'Tap the bulb icon button to read the level goals and detailed background information at any time.',
          targetKey: _descKey,
          requireAction: false,
        ),
        SparkyStep(
          title: 'Save Progress',
          text: 'Use the save icon button to save your wiring layout. It will automatically load the next time you open this level!',
          targetKey: _saveKey,
          requireAction: false,
        ),
        SparkyStep(
          title: 'Undo Action',
          text: 'Tap the undo arrow button to revert your last layout action, such as removing the last wire or component.',
          targetKey: _undoKey,
          requireAction: false,
        ),
        SparkyStep(
          title: 'Select a GPIO Pin',
          text: 'Let\'s start wiring! Tap any safe general-purpose GPIO pin on the right side of the ESP32 board (like 4, 13, 14, etc.).',
          targetKey: _esp32BoardKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Connect to Resistor A',
          text: 'Now tap on Terminal A of the Resistor to connect them with a wire.',
          targetKey: _resistorAKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Tap Resistor B',
          text: 'Awesome! Now tap Terminal B of the Resistor to start the next connection.',
          targetKey: _resistorBKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Connect to LED A',
          text: 'Tap Terminal A (+) of the LED. Remember, polarized components like LEDs must be wired in the correct direction!',
          targetKey: _ledAnodeKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Tap ESP32 GND',
          text: 'Now tap the GND pin on the left side of the ESP32 to start our ground return path.',
          targetKey: _gndKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Complete Ground Wire',
          text: 'Tap Terminal B (−) of the LED to complete the circuit loop!',
          targetKey: _ledCathodeKey,
          requireAction: true,
        ),
        SparkyStep(
          title: 'Open Block Code Panel',
          text: 'Excellent! The hardware circuit is complete. Tap the "<>" code button in the bottom bar to write your program.',
          targetKey: _blockCodeKey,
          requireAction: true,
        ),
      ];
    } else {
      return [goalStep];
    }
  }

  void _updateSparkyTutorialState() {
    if (!_showTutorial || widget.levelIndex != 0) return;

    int? nextStep;
    if (_sparkyStep == 3 && isComponentDrawerOpen) {
      nextStep = 4;
    } else if (_sparkyStep == 4 && components.any((c) => c.name == 'LED')) {
      nextStep = 5;
    } else if (_sparkyStep == 5 && components.any((c) => c.name == 'RESISTOR')) {
      nextStep = 6;
    } else if (_sparkyStep == 6 && !isComponentDrawerOpen) {
      nextStep = 7;
    } else if (_sparkyStep == 11 && isDrawingWire && pendingStartAnchor?.type == AnchorType.esp32Pin &&
        tutorialSelectedGpio != null) {
      nextStep = 12;
    } else if (_sparkyStep == 12 && tutorialSelectedGpio != null && _hasPinToTerminalWire(tutorialSelectedGpio!, 'RESISTOR', 'A')) {
      nextStep = 13;
    } else if (_sparkyStep == 13 && isDrawingWire && pendingStartAnchor?.type == AnchorType.componentTerminal &&
        components.any((c) => c.id == pendingStartAnchor?.componentId && c.name == 'RESISTOR') &&
        pendingStartAnchor?.terminalName == 'B') {
      nextStep = 14;
    } else if (_sparkyStep == 14 && _hasCompToCompWire('RESISTOR', 'B', 'LED', 'A')) {
      nextStep = 15;
    } else if (_sparkyStep == 15 && isDrawingWire && pendingStartAnchor?.type == AnchorType.esp32Pin && pendingStartAnchor?.pinName == 'GND') {
      nextStep = 16;
    } else if (_sparkyStep == 16 && _hasPinToTerminalWire('GND', 'LED', 'B')) {
      nextStep = 17;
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

  bool _hasPinToTerminalWire(String pin, String compName, String terminal) {
    return wires.any((w) {
      final startIsPin = w.startAnchor.type == AnchorType.esp32Pin && w.startAnchor.pinName == pin;
      final startIsComp = w.startAnchor.type == AnchorType.componentTerminal &&
          components.any((c) => c.id == w.startAnchor.componentId && c.name == compName) &&
          w.startAnchor.terminalName == terminal;

      final endIsPin = w.endAnchor.type == AnchorType.esp32Pin && w.endAnchor.pinName == pin;
      final endIsComp = w.endAnchor.type == AnchorType.componentTerminal &&
          components.any((c) => c.id == w.endAnchor.componentId && c.name == compName) &&
          w.endAnchor.terminalName == terminal;

      return (startIsPin && endIsComp) || (startIsComp && endIsPin);
    });
  }

  bool _hasCompToCompWire(String c1, String t1, String c2, String t2) {
    return wires.any((w) {
      if (w.startAnchor.type != AnchorType.componentTerminal ||
          w.endAnchor.type != AnchorType.componentTerminal) {
        return false;
      }

      final c1IsStart = components.any((c) => c.id == w.startAnchor.componentId && c.name == c1) &&
          w.startAnchor.terminalName == t1;
      final c2IsEnd = components.any((c) => c.id == w.endAnchor.componentId && c.name == c2) &&
          w.endAnchor.terminalName == t2;

      final c2IsStart = components.any((c) => c.id == w.startAnchor.componentId && c.name == c2) &&
          w.startAnchor.terminalName == t2;
      final c1IsEnd = components.any((c) => c.id == w.endAnchor.componentId && c.name == c1) &&
          w.endAnchor.terminalName == t1;

      return (c1IsStart && c2IsEnd) || (c2IsStart && c1IsEnd);
    });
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
    _wireFlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _loadWorkspaceState();
    _checkTutorial();
    final gs = GameState.instance;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        gs.startLevelSession(widget.levelIndex);
        gs.addListener(_onGameStateChanged);
        _centreViewOnEsp32();
      }
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  void _centreViewOnEsp32() {
    // Double post-frame: first frame lays out, second frame has RenderObjects ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Translate so esp32Pos appears at (60, 60) in the viewport
        final double tx = -esp32Pos.dx + 60;
        final double ty = -esp32Pos.dy + 60;
        _transformationController.value = Matrix4.translationValues(tx, ty, 0);
        setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    final gs = GameState.instance;
    gs.removeListener(_onGameStateChanged);
    if (gs.activeLevelIndex == widget.levelIndex) {
      gs.stopLevelSessionSilently();
    }
    _transformationController.dispose();
    _wireFlowCtrl.dispose();
    super.dispose();
  }

  String get _storageKey => 'ws_${widget.levelIndex}';

  Future<void> _saveWorkspaceState() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'esp32Pos': {'dx': esp32Pos.dx, 'dy': esp32Pos.dy},
      'components': components.map((c) => c.toJson()).toList(),
      'wires': wires.map((w) => w.toJson()).toList(),
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  /// Seeds a pre-built circuit for levels that need one (debug or locked).
  /// Called once when there is no saved state for that level index.
  Future<void> _seedDebugCircuitIfNeeded(SharedPreferences prefs) async {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return;
    final level = levels[widget.levelIndex];
    // Seed for skip-block-code debug levels OR lock-circuit levels.
    if (!level.skipBlockCode && !level.lockCircuit) return;

    // ── Dispatch to the right seeder ──────────────────────────────────────
    if (widget.levelIndex == 26) {
      await _seedLedDebuggingCircuit(prefs);   // LED module Stage 3 L1
    } else if (widget.levelIndex == 31) {
      await _seedLdrBuggyCircuit(prefs);       // LDR module Stage 3 L1
    } else if (widget.levelIndex == 32) {
      await _seedDualLdrCircuit(prefs);        // LDR module Stage 3 L2
    } else if (widget.levelIndex == 44) {
      await _seedUltrasonicObjectCounterBuggyCircuit(prefs); // Ultrasonic Stage 3 L1
    } else if (widget.levelIndex == 51) {
      await _seedTemperatureSensorBuggyCircuit(prefs); // Temperature Sensor Stage 3 L1
    }
  }

  /// Original LED debugging circuit (3 LEDs with 3 bugs).
  Future<void> _seedLedDebuggingCircuit(SharedPreferences prefs) async {
    // ── Component IDs ──────────────────────────────────────────────────────
    const int idR1 = 1000001;
    const int idR2 = 1000002;
    const int idR3 = 1000003;
    const int idLedRed    = 1000004;
    const int idLedYellow = 1000005;
    const int idLedGreen  = 1000006;

    // ── Component positions (scene-space, 40-px-grid-aligned) ──
    // ESP32 board is placed at (80, 80) by default.
    // We lay out the 6 components in two rows to the right of the board.
    final comps = [
      CircuitComponent(id: idR1, name: 'RESISTOR 1', position: const Offset(320, 80)),
      CircuitComponent(id: idR2, name: 'RESISTOR 2', position: const Offset(520, 80)),
      CircuitComponent(id: idR3, name: 'RESISTOR 3', position: const Offset(720, 80)),
      // RED LED — flipped so anode is on the RIGHT (reversed polarity bug)
      CircuitComponent(id: idLedRed,    name: 'RED LED',    position: const Offset(320, 200), flipped: true),
      CircuitComponent(id: idLedYellow, name: 'YELLOW LED', position: const Offset(520, 200)),
      CircuitComponent(id: idLedGreen,  name: 'GREEN LED',  position: const Offset(720, 200)),
    ];

    // ── Wire IDs ──
    const int wIdR1toGpio2   = 2000001;
    const int wIdR1toRedA    = 2000002;
    const int wIdRedBtoGnd   = 2000003;
    const int wIdGpio34toR2  = 2000004;
    const int wIdR2toYellowA = 2000005;
    const int wIdYellowBtoGnd= 2000006;
    const int wIdGreenBtoGnd = 2000007; // GREEN: only GND on cathode, no GPIO

    // The ESP32 pin local offsets come from esp32_board_widget.dart.
    // We use approximate offsets; the validator uses pin names not pixel positions.
    // Wire colour: GPIO = lightGreen, GND = grey.
    const Color gpioColor = Color(0xFF90EE90); // lightGreen
    const Color gndColor  = Color(0xFF888888); // grey
    const Color adcColor  = Color(0xFFFFAA00); // amber — marks the ADC bug visually

    final ws = [
      // ── RED LED chain (polarity reversed: resistor goes to terminal B/cathode) ──
      // R1 terminal A ← GPIO 2
      WireModel(
        id: wIdR1toGpio2,
        startAnchor: const WireAnchor.esp32Pin(pin: '2', localOffset: Offset(24.7, 107.5)),
        endAnchor: const WireAnchor.componentTerminal(id: idR1, terminal: 'A'),
        color: gpioColor,
      ),
      // R1 terminal B → RED LED terminal B (cathode — BUG: should go to anode A)
      WireModel(
        id: wIdR1toRedA,
        startAnchor: const WireAnchor.componentTerminal(id: idR1, terminal: 'B'),
        endAnchor: const WireAnchor.componentTerminal(id: idLedRed, terminal: 'B'),
        color: gpioColor,
      ),
      // RED LED terminal A (anode) → GND (BUG: anode should NOT go to GND)
      WireModel(
        id: wIdRedBtoGnd,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLedRed, terminal: 'A'),
        color: gndColor,
      ),

      // ── YELLOW LED chain (GPIO 34 — input-only ADC pin, BUG) ──
      WireModel(
        id: wIdGpio34toR2,
        startAnchor: const WireAnchor.esp32Pin(pin: '34', localOffset: Offset(235.3, 322.5)),
        endAnchor: const WireAnchor.componentTerminal(id: idR2, terminal: 'A'),
        color: adcColor,
      ),
      WireModel(
        id: wIdR2toYellowA,
        startAnchor: const WireAnchor.componentTerminal(id: idR2, terminal: 'B'),
        endAnchor: const WireAnchor.componentTerminal(id: idLedYellow, terminal: 'A'),
        color: adcColor,
      ),
      WireModel(
        id: wIdYellowBtoGnd,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLedYellow, terminal: 'B'),
        color: gndColor,
      ),

      // ── GREEN LED chain (no GPIO connection — only cathode GND, BUG) ──
      WireModel(
        id: wIdGreenBtoGnd,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLedGreen, terminal: 'B'),
        color: gndColor,
      ),
    ];

    final payload = jsonEncode({
      'esp32Pos': {'dx': 80.0, 'dy': 200.0},
      'components': comps.map((c) => c.toJson()).toList(),
      'wires': ws.map((w) => w.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  /// LDR Stage 3 Level 1 — buggy Light Sensitive LED circuit.
  /// Bug 1: VCC wired to GPIO 5 instead of 3V3.
  /// Bug 2: AO wired to GPIO 22 (no ADC capability).
  Future<void> _seedLdrBuggyCircuit(SharedPreferences prefs) async {
    const int idLdr  = 2000001;
    const int idLed  = 2000002;
    const int idRes  = 2000003;

    final comps = [
      CircuitComponent(id: idLdr, name: 'LDR SENSOR', position: const Offset(340, 120)),
      CircuitComponent(id: idRes, name: 'RESISTOR',   position: const Offset(340, 280)),
      CircuitComponent(id: idLed, name: 'LED',        position: const Offset(560, 280)),
    ];

    const Color gpioColor = Color(0xFF90EE90);
    const Color gndColor  = Color(0xFF888888);
    const Color bugColor  = Color(0xFFFF6666); // red — marks buggy wires

    final ws = [
      // BUG 1: VCC → GPIO 5 (should be 3V3)
      WireModel(
        id: 3000001,
        startAnchor: const WireAnchor.esp32Pin(pin: '5', localOffset: Offset(24.7, 215.0)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr, terminal: 'VCC'),
        color: bugColor,
      ),
      // GND → LDR GND  (correct)
      WireModel(
        id: 3000002,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr, terminal: 'GND'),
        color: gndColor,
      ),
      // BUG 2: AO → GPIO 22 (not ADC-capable)
      WireModel(
        id: 3000003,
        startAnchor: const WireAnchor.esp32Pin(pin: '22', localOffset: Offset(24.7, 376.2)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr, terminal: 'AO'),
        color: bugColor,
      ),
      // GPIO 2 → RESISTOR A  (correct)
      WireModel(
        id: 3000004,
        startAnchor: const WireAnchor.esp32Pin(pin: '2', localOffset: Offset(24.7, 107.5)),
        endAnchor: const WireAnchor.componentTerminal(id: idRes, terminal: 'A'),
        color: gpioColor,
      ),
      // RESISTOR B → LED A  (correct)
      WireModel(
        id: 3000005,
        startAnchor: const WireAnchor.componentTerminal(id: idRes, terminal: 'B'),
        endAnchor: const WireAnchor.componentTerminal(id: idLed, terminal: 'A'),
        color: gpioColor,
      ),
      // GND → LED B  (correct)
      WireModel(
        id: 3000006,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLed, terminal: 'B'),
        color: gndColor,
      ),
    ];

    final payload = jsonEncode({
      'esp32Pos': {'dx': 80.0, 'dy': 180.0},
      'components': comps.map((c) => c.toJson()).toList(),
      'wires': ws.map((w) => w.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  /// LDR Stage 3 Level 2 — two LDR sensors correctly wired (circuit locked).
  /// LDR SENSOR 1: VCC→3V3, GND→GND, AO→GPIO 34
  /// LDR SENSOR 2: VCC→3V3, GND→GND, DO→GPIO 18
  Future<void> _seedDualLdrCircuit(SharedPreferences prefs) async {
    const int idLdr1 = 4000001;
    const int idLdr2 = 4000002;

    final comps = [
      CircuitComponent(id: idLdr1, name: 'LDR SENSOR 1', position: const Offset(340, 100)),
      CircuitComponent(id: idLdr2, name: 'LDR SENSOR 2', position: const Offset(340, 280)),
    ];

    const Color pwrColor  = Color(0xFFFF6B35); // orange — power
    const Color gndColor  = Color(0xFF888888); // grey — ground
    const Color adcColor  = Color(0xFFFFD700); // gold — ADC
    const Color digColor  = Color(0xFF90EE90); // green — digital

    final ws = [
      // ── LDR SENSOR 1 ─────────────────────────────────────────────
      WireModel(
        id: 5000001,
        startAnchor: const WireAnchor.esp32Pin(pin: '3V3', localOffset: Offset(24.7, 26.9)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr1, terminal: 'VCC'),
        color: pwrColor,
      ),
      WireModel(
        id: 5000002,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr1, terminal: 'GND'),
        color: gndColor,
      ),
      WireModel(
        id: 5000003,
        startAnchor: const WireAnchor.esp32Pin(pin: '34', localOffset: Offset(235.3, 322.5)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr1, terminal: 'AO'),
        color: adcColor,
      ),
      // ── LDR SENSOR 2 ─────────────────────────────────────────────
      WireModel(
        id: 5000004,
        startAnchor: const WireAnchor.esp32Pin(pin: '3V3', localOffset: Offset(24.7, 26.9)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr2, terminal: 'VCC'),
        color: pwrColor,
      ),
      WireModel(
        id: 5000005,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr2, terminal: 'GND'),
        color: gndColor,
      ),
      WireModel(
        id: 5000006,
        startAnchor: const WireAnchor.esp32Pin(pin: '18', localOffset: Offset(24.7, 241.9)),
        endAnchor: const WireAnchor.componentTerminal(id: idLdr2, terminal: 'DO'),
        color: digColor,
      ),
    ];

    final payload = jsonEncode({
      'esp32Pos': {'dx': 80.0, 'dy': 160.0},
      'components': comps.map((c) => c.toJson()).toList(),
      'wires': ws.map((w) => w.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  /// Ultrasonic Stage 3 Level 1 — buggy Conveyor Object Counter circuit.
  /// Bug 1: TRIG and ECHO swapped (TRIG on GPIO 18, ECHO on GPIO 5).
  /// Bug 2: OLED SDA and SCL swapped (SDA on GPIO 22, SCL on GPIO 21).
  /// Bug 3: HC-SR04 VCC connected to GPIO 34 (input-only ADC pin, cannot supply power).
  Future<void> _seedUltrasonicObjectCounterBuggyCircuit(SharedPreferences prefs) async {
    const int idSonic = 7000001;
    const int idOled  = 7000002;

    final comps = [
      CircuitComponent(id: idSonic, name: 'HC-SR04 SENSOR', position: const Offset(340, 100)),
      CircuitComponent(id: idOled,  name: 'OLED DISPLAY',   position: const Offset(580, 100)),
    ];

    const Color pwrColor = Color(0xFFFF6B35); // orange — power
    const Color gndColor = Color(0xFF888888); // grey — ground
    const Color bugColor = Color(0xFFFF4D4D); // red — wrong / buggy wires

    final ws = [
      // ── BUG 1a: TRIG connected to GPIO 18 instead of GPIO 5 (SWAPPED) ──
      WireModel(
        id: 7100001,
        startAnchor: const WireAnchor.esp32Pin(pin: '18', localOffset: Offset(24.7, 241.9)),
        endAnchor: const WireAnchor.componentTerminal(id: idSonic, terminal: 'TRIG'),
        color: bugColor,
      ),
      // ── BUG 1b: ECHO connected to GPIO 5 instead of GPIO 18 (SWAPPED) ──
      WireModel(
        id: 7100002,
        startAnchor: const WireAnchor.esp32Pin(pin: '5', localOffset: Offset(24.7, 215.0)),
        endAnchor: const WireAnchor.componentTerminal(id: idSonic, terminal: 'ECHO'),
        color: bugColor,
      ),
      // ── BUG 2a: OLED SDA connected to GPIO 22 instead of GPIO 21 (SWAPPED) ──
      WireModel(
        id: 7100003,
        startAnchor: const WireAnchor.esp32Pin(pin: '22', localOffset: Offset(24.7, 376.2)),
        endAnchor: const WireAnchor.componentTerminal(id: idOled, terminal: 'SDA'),
        color: bugColor,
      ),
      // ── BUG 2b: OLED SCL connected to GPIO 21 instead of GPIO 22 (SWAPPED) ──
      WireModel(
        id: 7100004,
        startAnchor: const WireAnchor.esp32Pin(pin: '21', localOffset: Offset(24.7, 295.7)),
        endAnchor: const WireAnchor.componentTerminal(id: idOled, terminal: 'SCL'),
        color: bugColor,
      ),
      // ── BUG 3: HC-SR04 VCC connected to GPIO 34 (input-only ADC pin!) ──
      WireModel(
        id: 7100005,
        startAnchor: const WireAnchor.esp32Pin(pin: '34', localOffset: Offset(235.3, 322.5)),
        endAnchor: const WireAnchor.componentTerminal(id: idSonic, terminal: 'VCC'),
        color: bugColor,
      ),
      // ── Correct pre-wired connections ───────────────────────────
      // HC-SR04 GND → ESP32 GND
      WireModel(
        id: 7100006,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idSonic, terminal: 'GND'),
        color: gndColor,
      ),
      // OLED VCC → ESP32 3V3
      WireModel(
        id: 7100007,
        startAnchor: const WireAnchor.esp32Pin(pin: '3V3', localOffset: Offset(24.7, 26.9)),
        endAnchor: const WireAnchor.componentTerminal(id: idOled, terminal: 'VCC'),
        color: pwrColor,
      ),
      // OLED GND → ESP32 GND
      WireModel(
        id: 7100008,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idOled, terminal: 'GND'),
        color: gndColor,
      ),
    ];

    final payload = jsonEncode({
      'esp32Pos': {'dx': 80.0, 'dy': 160.0},
      'components': comps.map((c) => c.toJson()).toList(),
      'wires': ws.map((w) => w.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  /// Temperature Sensor module Stage 3 Level 1: Debug Overheating Alarm Circuit.
  /// Pre-seeds DHT11 MODULE and BUZZER with 2 bugs:
  /// Bug 1: DHT11 VCC is wired to GPIO 15 (should be 3V3).
  /// Bug 2: Buzzer polarity is reversed: (+) is to GND, (−) is to GPIO 26.
  Future<void> _seedTemperatureSensorBuggyCircuit(SharedPreferences prefs) async {
    const int idDht = 8000001;
    const int idBuzzer = 8000002;

    final comps = [
      CircuitComponent(id: idDht, name: 'DHT11 MODULE', position: const Offset(340, 100)),
      CircuitComponent(id: idBuzzer, name: 'BUZZER', position: const Offset(580, 100)),
    ];

    const Color gndColor = Color(0xFF888888); // grey — ground
    const Color dataColor = Color(0xFF38BDF8); // cyan — data/gpio
    const Color bugColor = Color(0xFFFF4D4D); // red — wrong / buggy wires

    final ws = [
      // ── BUG 1: DHT11 VCC connected to GPIO 15 instead of 3V3 ─────────────
      WireModel(
        id: 8100001,
        startAnchor: const WireAnchor.esp32Pin(pin: '15', localOffset: Offset(24.7, 80.6)),
        endAnchor: const WireAnchor.componentTerminal(id: idDht, terminal: 'VCC'),
        color: bugColor,
      ),
      // ── Correct: DHT11 GND to ESP32 GND ─────────────────────────────────
      WireModel(
        id: 8100002,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idDht, terminal: 'GND'),
        color: gndColor,
      ),
      // ── Correct: DHT11 DATA to ESP32 GPIO 4 ─────────────────────────────
      WireModel(
        id: 8100003,
        startAnchor: const WireAnchor.esp32Pin(pin: '4', localOffset: Offset(24.7, 134.4)),
        endAnchor: const WireAnchor.componentTerminal(id: idDht, terminal: 'DATA'),
        color: dataColor,
      ),
      // ── BUG 2a: Buzzer (+) connected to GND (REVERSED POLARITY) ──────────
      WireModel(
        id: 8100004,
        startAnchor: const WireAnchor.esp32Pin(pin: 'GND', localOffset: Offset(24.7, 53.8)),
        endAnchor: const WireAnchor.componentTerminal(id: idBuzzer, terminal: '+'),
        color: bugColor,
      ),
      // ── BUG 2b: Buzzer (-) connected to GPIO 26 (REVERSED POLARITY) ──────
      WireModel(
        id: 8100005,
        startAnchor: const WireAnchor.esp32Pin(pin: '26', localOffset: Offset(235.3, 188.1)),
        endAnchor: const WireAnchor.componentTerminal(id: idBuzzer, terminal: '-'),
        color: bugColor,
      ),
    ];

    final payload = jsonEncode({
      'esp32Pos': {'dx': 80.0, 'dy': 160.0},
      'components': comps.map((c) => c.toJson()).toList(),
      'wires': ws.map((w) => w.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  // Seed version — bump this whenever wire offsets in seed methods change,
  // so stale cached seeds are replaced automatically.
  static const int _seedVersion = 4;

  Future<void> _loadWorkspaceState() async {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return;
    final prefs = await SharedPreferences.getInstance();
    final level = levels[widget.levelIndex];
    final bool needsSeed = level.skipBlockCode || level.lockCircuit;

    if (needsSeed) {
      // Re-seed when the saved version is older than current, or when there
      // is no saved state at all.
      final savedVersion = prefs.getInt('${_storageKey}_seedVer') ?? 0;
      if (savedVersion < _seedVersion) {
        await _seedDebugCircuitIfNeeded(prefs);
        await prefs.setInt('${_storageKey}_seedVer', _seedVersion);
      }
    }

    final saved = prefs.getString(_storageKey);
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      final pos = data['esp32Pos'] as Map<String, dynamic>?;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          try {
            setState(() {
              if (pos != null && pos['dx'] != null && pos['dy'] != null) {
                esp32Pos = Offset((pos['dx'] as num).toDouble(),
                    (pos['dy'] as num).toDouble());
              }
              components = (data['components'] as List<dynamic>? ?? [])
                  .map((e) => CircuitComponent.fromJson(e as Map<String, dynamic>))
                  .toList();
              wires = (data['wires'] as List<dynamic>? ?? [])
                  .map((e) => WireModel.fromJson(e as Map<String, dynamic>))
                  .toList();
            });
          } catch (e) {
            debugPrint("Failed to parse workspace state: $e");
          }
        }
      });
    } catch (_) {}
  }

  Offset _toLocal(Offset globalPos) {
    final ctx = workspaceKey.currentContext;
    if (ctx == null) return Offset.zero;
    final box = ctx.findRenderObject() as RenderBox;
    // box.globalToLocal() traverses through the InteractiveViewer's RenderTransform
    // and already applies the inverse pan/zoom matrix, giving true scene coordinates.
    // Do NOT call toScene() again — that would double-apply the inverse transform.
    return box.globalToLocal(globalPos);
  }

  // onPanUpdate.delta inside InteractiveViewer is already in scene coordinates.
  // No scale correction needed — use delta directly.
  Offset _toSceneDelta(Offset delta) => delta;

  Offset _snapToGrid(Offset p) {
    const g = 40.0;
    return Offset((p.dx / g).round() * g, (p.dy / g).round() * g);
  }

  List<String> get _panelComponents {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return const [];
    final reqs = levels[widget.levelIndex].requiredComponents;
    final List<String> result = [];
    final Set<String> seen = {};

    for (final c in reqs) {
      final trimmed = c.trim();
      final match = RegExp(r'^(.*?)\s+\d+$').firstMatch(trimmed);
      final base = match != null ? match.group(1)!.trim() : trimmed;
      if (!seen.contains(base.toUpperCase())) {
        seen.add(base.toUpperCase());
        result.add(base);
      }
    }
    return result;
  }

  String _resolvePlacementName(String panelName) {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return panelName;
    final reqs = levels[widget.levelIndex].requiredComponents;
    final baseUpper = panelName.trim().toUpperCase();

    // Check if the current level specifies numbered variants for this component base (e.g. LED 1, LED 2)
    final numberedReqs = reqs.where((r) {
      final m = RegExp(r'^(.*?)\s+(\d+)$').firstMatch(r.trim());
      return m != null && m.group(1)!.trim().toUpperCase() == baseUpper;
    }).toList();

    if (numberedReqs.isNotEmpty) {
      final placedNames = components.map((c) => c.name.trim().toUpperCase()).toSet();

      // 1. Assign the first required numbered variant not currently on the workspace
      for (final req in numberedReqs) {
        if (!placedNames.contains(req.trim().toUpperCase())) {
          return req;
        }
      }

      // 2. If all required ones are placed, find the next available sequential number
      int nextNum = 1;
      while (placedNames.contains('$baseUpper $nextNum')) {
        nextNum++;
      }
      return '$panelName $nextNum';
    }

    return panelName;
  }

  void _addComponentAt(String name, Offset globalDrop) {
    final ctx = workspaceKey.currentContext;
    if (ctx == null) return;
    AudioService.play('click.mp3');
    final actualName = _resolvePlacementName(name);
    setState(() {
      components.add(CircuitComponent(
        id: DateTime.now().millisecondsSinceEpoch,
        name: actualName,
        position: _snapToGrid(_toLocal(globalDrop)),
      ));
      isComponentDrawerOpen = false;
    });
  }
  int _nextWireId() => DateTime.now().microsecondsSinceEpoch;

  void addComponent(String name) {
    // Place new components to the right of the ESP32 board, staggered
    const double boardW = 260; // ESP32BoardWidget default width
    const double gap = 80;
    final int idx = components.length;
    final Offset pos = Offset(
      esp32Pos.dx + boardW + gap + (idx % 3) * 160.0,
      esp32Pos.dy + 40 + (idx % 5) * 100.0,
    );
    AudioService.play('click.mp3');
    final actualName = _resolvePlacementName(name);
    setState(() {
      components.add(CircuitComponent(
          id: DateTime.now().millisecondsSinceEpoch,
          name: actualName,
          position: _snapToGrid(pos)));
    });
  }

  void _rotateComponent(int i, int d) {
    AudioService.play('click.mp3');
    setState(() {
      components[i].rotation = (components[i].rotation + d + 360) % 360;
    });
  }

  void _flipComponent(int i) {
    AudioService.play('click.mp3');
    setState(() => components[i].flipped = !components[i].flipped);
  }

  void _deleteComponent(int i) {
    if (i < 0 || i >= components.length) return;
    setState(() {
      final r = components.removeAt(i);
      wires.removeWhere((w) =>
          (w.endAnchor.type == AnchorType.componentTerminal &&
              w.endAnchor.componentId == r.id) ||
          (w.startAnchor.type == AnchorType.componentTerminal &&
              w.startAnchor.componentId == r.id));
      selectedComponentIndex = -1;
    });
  }

  void undoLastComponentAction() {
    if (components.isEmpty) return;
    setState(() {
      final r = components.removeLast();
      wires.removeWhere((w) =>
          (w.endAnchor.type == AnchorType.componentTerminal &&
              w.endAnchor.componentId == r.id) ||
          (w.startAnchor.type == AnchorType.componentTerminal &&
              w.startAnchor.componentId == r.id));
      if (selectedComponentIndex >= components.length) selectedComponentIndex = -1;
    });
  }

  void startWireFromPin(String pin, Offset globalPos, Offset pinLocal) {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length || levels[widget.levelIndex].lockCircuit) return; // locked circuit — no new wires
    _terminalHandledPointer = true;
    AudioService.play('click.mp3');
    // If a wire is already being drawn from a component terminal,
    // treat this pin tap as the wire's destination.
    if (isDrawingWire && pendingStartAnchor?.type == AnchorType.componentTerminal) {
      completeWireAtPin(pin, globalPos, pinLocal);
      return;
    }
    final Offset scenePin   = _toLocal(globalPos);
    final Offset boardLocal = scenePin - esp32Pos;
    setState(() {
      selectedWireId = -1;
      selectedComponentIndex = -1;
      selectedStartPin = pin;
      selectedStartPoint = scenePin;
      pendingStartAnchor = WireAnchor.esp32Pin(pin: pin, localOffset: boardLocal);
      bendPoints = [];
      isDrawingWire = true;
      if (_showTutorial && _sparkyStep == 11 && !{'3V3', 'GND', 'VIN', 'EN'}.contains(pin)) {
        tutorialSelectedGpio = pin;
      }
    });
  }

  void startWireFromTerminal(CircuitComponent comp, String terminal,
      Offset globalPos, Offset localOff) {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length || levels[widget.levelIndex].lockCircuit) return; // locked circuit — no new wires
    AudioService.play('click.mp3');
    setState(() {
      selectedWireId = -1;
      selectedComponentIndex = -1;
      selectedStartPin = terminal;
      // Compute the exact scene position of the terminal using the same
      // formula as WirePainter.resolveAnchor, so the preview wire starts
      // precisely at the terminal dot regardless of zoom, pan, or rotation.
      selectedStartPoint = _terminalScenePos(comp, terminal);
      pendingStartAnchor =
          WireAnchor.componentTerminal(id: comp.id, terminal: terminal);
      bendPoints = [];
      isDrawingWire = true;
    });
  }

  /// Returns the scene-space position of [terminal] on [comp],
  /// accounting for the component's rotation and flip.
  /// Mirrors WirePainter.resolveAnchor for componentTerminal anchors.
  Offset _terminalScenePos(CircuitComponent comp, String terminal) {
    const Offset fallbackA = Offset(7,   40);
    const Offset fallbackB = Offset(133, 40);
    final Offset? named = terminalLocalOffset(comp.name, terminal, flipped: false);
    final Offset raw = named ?? (terminal == 'A' ? fallbackA : fallbackB);
    final Size sz = componentSize(comp.name);

    final double cx = sz.width / 2;
    final double cy = sz.height / 2;
    final double localX = raw.dx - cx;
    final double localY = raw.dy - cy;

    final double rad = comp.rotation * math.pi / 180;
    final double cos = math.cos(rad);
    final double sin = math.sin(rad);
    final double rotX = localX * cos - localY * sin;
    final double rotY = localX * sin + localY * cos;

    final double finalX = comp.flipped ? -rotX : rotX;
    final double finalY = rotY;

    return Offset(
      comp.position.dx + cx + finalX,
      comp.position.dy + cy + finalY,
    );
  }

  // ── Wire colour helper ────────────────────────────────────────────────────
  Color _wireColorFor(String? startPin) {
    if (startPin == 'GND')                            return const Color(0xFF888888);
    if (startPin == '3V3')                            return const Color(0xFFFF6B35);
    if (startPin == 'VIN')                            return Colors.deepOrange;
    if (startPin == 'VCC')                            return Colors.redAccent;
    if (startPin == 'SIG' || startPin == 'IN')        return Colors.orangeAccent;
    if (startPin == 'NO')                             return Colors.greenAccent;
    if (startPin == 'COM')                            return Colors.amber;
    if (startPin == 'NC')                             return Colors.red;
    if (startPin == 'PLUS')                           return Colors.redAccent;
    if (startPin == 'MINUS')                          return Colors.blueAccent;
    if (startPin == 'DO')                             return Colors.yellowAccent;
    return Colors.lightGreen;
  }

  void completeWireAtTerminal(CircuitComponent comp, String terminal,
      Offset globalPos, Offset localOff) {
    if (!isDrawingWire || pendingStartAnchor == null) {
      return;
    }
    // Don't connect a terminal to itself
    if (pendingStartAnchor!.type == AnchorType.componentTerminal &&
        pendingStartAnchor!.componentId == comp.id &&
        pendingStartAnchor!.terminalName == terminal) {
      return;
    }

    AudioService.play('click.mp3');
    setState(() {
      wires.add(WireModel(
          id: _nextWireId(),
          startAnchor: pendingStartAnchor!,
          endAnchor:
              WireAnchor.componentTerminal(id: comp.id, terminal: terminal),
          color: _wireColorFor(selectedStartPin),
          bendPoints: List.from(bendPoints)));
      bendPoints.clear();
      selectedStartPoint = null;
      pendingStartAnchor = null;
      selectedStartPin = null;
      isDrawingWire = false;
    });
  }

  /// Called when the user taps an ESP32 pin while drawing a wire that
  /// started from a component terminal — completes the wire.
  void completeWireAtPin(String pin, Offset globalPos, Offset localOff) {
    if (!isDrawingWire) return;
    if (pendingStartAnchor?.type == AnchorType.esp32Pin &&
        pendingStartAnchor?.pinName == pin) {
      return;
    }
    AudioService.play('click.mp3');

    final Offset boardLocal = _toLocal(globalPos) - esp32Pos;
    final Offset scenePin = esp32Pos + boardLocal;

    setState(() {
      wires.add(WireModel(
          id: _nextWireId(),
          startAnchor: pendingStartAnchor!,
          endAnchor: WireAnchor.esp32Pin(pin: pin, localOffset: boardLocal),
          color: _wireColorFor(selectedStartPin ?? pin),
          bendPoints: List.from(bendPoints)));
      bendPoints.clear();
      selectedStartPoint = null;
      pendingStartAnchor = null;
      selectedStartPin = null;
      isDrawingWire = false;
    });
  }

  void handleTerminalTap(CircuitComponent comp, String terminal,
      Offset globalPos, Offset localOff) {
    _terminalHandledPointer = true;
    if (isDrawingWire) {
      completeWireAtTerminal(comp, terminal, globalPos, localOff);
    } else {
      startWireFromTerminal(comp, terminal, globalPos, localOff);
    }
  }

  void addBendPoint(Offset p) {
    if (!isDrawingWire) return;
    AudioService.play('click.mp3');
    setState(() => bendPoints.add(p));
  }

  void cancelWireDrawing() {
    AudioService.play('click.mp3');
    setState(() {
        bendPoints.clear();
        selectedStartPoint = null;
        pendingStartAnchor = null;
        selectedStartPin = null;
        isDrawingWire = false;
        if (_sparkyStep == 12) _sparkyStep = 11;
        if (_sparkyStep == 14) _sparkyStep = 13;
        if (_sparkyStep == 16) _sparkyStep = 15;
      });
  }

  void deleteSelectedWire() {
    if (selectedWireId == -1) return;
    setState(() {
      wires.removeWhere((w) => w.id == selectedWireId);
      selectedWireId = -1;
    });
  }

  void undoLastWire() {
    if (wires.isEmpty) return;
    setState(() {
      wires.removeLast();
      selectedWireId = -1;
    });
  }

  void _handleWorkspaceTap(Offset scenePos) {
    final hitId = WirePainter.findWireAt(scenePos, wires, esp32Pos, components);
    setState(() {
      selectedWireId = hitId != -1 ? hitId : -1;
      selectedComponentIndex = -1;
    });
  }



  void _showComponentContextMenu(BuildContext context, Offset globalPos, int idx) {
    if (idx < 0 || idx >= components.length) return;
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
        _menuItem(Icons.rotate_right, 'Rotate CW',  Colors.cyanAccent),
        _menuItem(Icons.rotate_left,  'Rotate CCW', Colors.cyanAccent),
        _menuItem(Icons.flip,         'Flip',        Colors.purpleAccent),
        _menuItem(Icons.delete,       'Delete',      Colors.redAccent),
      ],
    ).then((v) {
      if (v == 'Rotate CW')  _rotateComponent(idx, 90);
      if (v == 'Rotate CCW') _rotateComponent(idx, -90);
      if (v == 'Flip')       _flipComponent(idx);
      if (v == 'Delete')     _deleteComponent(idx);
    });
  }

  void _showWireMenu(BuildContext ctx, Offset globalPos) {
    if (selectedWireId == -1) return;
    final overlay = Overlay.of(ctx).context.findRenderObject() as RenderBox;
    showMenu<String>(
      context: ctx,
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      position: RelativeRect.fromRect(
          Rect.fromLTWH(globalPos.dx, globalPos.dy, 0, 0),
          Offset.zero & overlay.size),
      items: [
        _menuItem(Icons.delete, 'Delete Wire', Colors.redAccent),
        _menuItem(Icons.undo, 'Undo Last Wire', Colors.cyanAccent),
        _menuItem(Icons.close, 'Deselect', Colors.white54),
      ],
    ).then((v) {
      if (v == 'Delete Wire') {
        AudioService.play('click.mp3');
        deleteSelectedWire();
      }
      if (v == 'Undo Last Wire') {
        AudioService.play('click.mp3');
        undoLastWire();
      }
      if (v == 'Deselect') setState(() => selectedWireId = -1);
    });
  }

  PopupMenuItem<String> _menuItem(IconData icon, String label, Color color) =>
      PopupMenuItem(
        value: label,
        child: Row(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color, fontSize: 14)),
        ]),
      );


  void _onBlockCodePressed() {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return;
    final level = levels[widget.levelIndex];
    final result = CircuitValidator.validate(
        level: level, components: components, wires: wires);
    if (result.isValid) {
      AudioService.play('click.mp3');
      if (level.skipBlockCode) {
        // Debug / circuit-only levels go straight to simulation.
        Navigator.push(context, MaterialPageRoute(
            builder: (_) => SimulationScreen(levelIndex: widget.levelIndex)));
      } else {
        Navigator.push(context, MaterialPageRoute(
            builder: (_) => BlockCodeScreen(
                  levelIndex: widget.levelIndex,
                  wires: wires,
                  components: components,
                  esp32Pos: esp32Pos,
                )));
      }
    } else {
      GameState.instance.deductLife();
      if (GameState.instance.currentLives <= 0) return;
      _showCircuitErrorDialog(result.errors, result.hints);
    }
  }

  void _showCircuitErrorDialog(List<String> errors, List<String> hints) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.error_outline, color: Colors.redAccent, size: 24),
              SizedBox(width: 10),
              Text('Circuit Incomplete',
                  style: TextStyle(color: Colors.redAccent,
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            ...errors.asMap().entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(errors[e.key],
                    style: const TextStyle(color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w600)),
                Text(hints[e.key],
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
              ]),
            )),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                onPressed: () => Navigator.pop(context),
                child: const Text('Fix Circuit'),
              )),
          ]),
        ),
      ),
    );
  }

  void _showPauseMenu(BuildContext ctx) {
    AudioService.play('click.mp3');
    GameState.instance.pauseLevelSession();
    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => PauseDialog(
        onResume: () {
          GameState.instance.resumeLevelSession();
          Navigator.pop(ctx);
        },
        onMainMenu: () {
          GameState.instance.resumeLevelSession();
          Navigator.of(ctx).popUntil((r) => r.isFirst);
        },
        onExit: () {
          GameState.instance.resumeLevelSession();
          Navigator.pop(ctx);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _onDescriptionPressed() {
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
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('LEVEL ${level.level} — ${level.title}',
                style: const TextStyle(color: Colors.white,
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              'Chances remaining: ${GameState.instance.getDescriptionChances(widget.levelIndex)} / 5',
              style: TextStyle(
                color: Colors.amber.withValues(alpha: 0.8),
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(color: Colors.white12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: SingleChildScrollView(
                child: Text(
                    _sanitizeDescription(level.description),
                    style: const TextStyle(color: Colors.white70,
                        fontSize: 13, height: 1.6)),
              ),
            ),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent.withValues(alpha: 0.15),
                    foregroundColor: Colors.cyanAccent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it'),
              )),
          ]),
        ),
      ),
    );
  }

  String _sanitizeDescription(String text) {
    return text
        .replaceAll(RegExp(r'\b(?:GPIO|PIN|Pin)\s+22\b'), 'SCL of ESP32')
        .replaceAll(RegExp(r'\b(?:GPIO|PIN|Pin)\s+21\b'), 'SDA of ESP32')
        .replaceAll(RegExp(r'\b(?:GPIO|PIN|Pin)\s+\d+\b'), 'digital I/O');
  }

  Future<void> _onSavePressed() async {
    await _saveWorkspaceState();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF1E2A1E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
      content: Row(children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 18),
        const SizedBox(width: 8),
        Text('Saved — ${components.length} components, ${wires.length} wires',
            style: const TextStyle(color: Colors.white, fontSize: 13)),
      ]),
    ));
  }

  // ── Build ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) {
      return Scaffold(
        backgroundColor: const Color(0xFF121212),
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
    final bool isDebugLevel   = levels[widget.levelIndex].skipBlockCode;
    final bool isLockedCircuit = levels[widget.levelIndex].lockCircuit;
    final bool isAddComponentEnabled = !isDebugLevel && !isLockedCircuit && (!_showTutorial ||
        (_sparkyStep < _workspaceSteps.length &&
            _workspaceSteps[_sparkyStep].targetKey == _addComponentKey));

    final bool isCloseDrawerEnabled = !_showTutorial ||
        (_sparkyStep < _workspaceSteps.length &&
            _workspaceSteps[_sparkyStep].targetKey == _closeDrawerKey);

    Widget scaffold = Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12122A).withValues(alpha: 0.85),
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.35), width: 1.5)),
              ),
            ),
          ),
        ),
        leading: _wrapTutorialBlocker(
          key: _backBtnKey,
          child: IconButton(
            key: _backBtnKey,
            icon: const Icon(Icons.arrow_back, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text(
          'Level ${levels[widget.levelIndex].level} — ${levels[widget.levelIndex].title}',
          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        actions: [
          const Center(child: LevelHUD()),
          const SizedBox(width: 8),
          _wrapTutorialBlocker(
            key: _pauseBtnKey,
            child: IconButton(
              key: _pauseBtnKey,
              icon: const Icon(Icons.pause_circle_outline, color: Colors.white70),
              onPressed: () => _showPauseMenu(context),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth >= 900;
        final double panelW = isDesktop
            ? math.min(math.max(220, constraints.maxWidth * 0.22), 280)
            : math.min(constraints.maxWidth * 0.78, 320);

        // Outer MouseRegion for wire-drawing hover tracking across the FULL
        // viewport (including areas outside the canvas that appear as black).
        // Using Listener + MouseRegion here (NOT GestureDetector) to avoid
        // conflicting with InteractiveViewer's pan/zoom gesture arena.
        Widget workspaceCanvas = MouseRegion(
          onHover: (e) {
            if (isDrawingWire) {
              setState(() => currentMousePosition = _toLocal(e.position));
            }
          },
          child: InteractiveViewer(
            transformationController: _transformationController,
            // constrained: false lets the child SizedBox be truly 4000×4000.
            // Without this, the IV constrains the child to viewport size,
            // making the canvas tiny and creating dead black zones when zoomed out.
            constrained: false,
            panEnabled: true,
            scaleEnabled: true,
            minScale: 0.1,
            maxScale: 4.0,
            boundaryMargin: const EdgeInsets.all(double.infinity),
            clipBehavior: Clip.none,
            onInteractionUpdate: (_) => setState(() {}),
            child: SizedBox(
              key: workspaceKey,
              width: 4000,
              height: 4000,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {},
                onTapDown: (d) {
                  // A terminal/pin Listener fires before this GestureDetector.
                  // If a terminal already handled this pointer, skip so we
                  // don't cancel a wire that was just started or interfere
                  // with one that was just completed.
                  if (_terminalHandledPointer) {
                    _terminalHandledPointer = false;
                    return;
                  }
                  if (isDrawingWire) {
                    cancelWireDrawing();
                  } else {
                    _handleWorkspaceTap(d.localPosition);
                  }
                },
                onDoubleTapDown: (d) => addBendPoint(d.localPosition),
                onSecondaryTapDown: (d) {
                  if (isLockedCircuit) return;
                  final sp = _toLocal(d.globalPosition);
                  final id = WirePainter.findWireAt(sp, wires, esp32Pos, components);
                  if (id != -1) {
                    setState(() => selectedWireId = id);
                    _showWireMenu(context, d.globalPosition);
                  }
                },
                child: MouseRegion(
                  onHover: (e) {
                    if (isDrawingWire) {
                      setState(() => currentMousePosition = _toLocal(e.position));
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Grid fills the full scene canvas
                      const Positioned.fill(
                        child: WorkspaceGrid(scale: 1.0),
                      ),
                      // Wires — painted over the full scene canvas
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: WirePainter(
                              wires: wires,
                              esp32Pos: esp32Pos,
                              components: components,
                              selectedWireId: selectedWireId,
                              tempStart: isDrawingWire ? selectedStartPoint : null,
                              tempEnd: isDrawingWire ? currentMousePosition : null,
                              scale: _currentScale,
                              animationProgress: _wireFlowCtrl.value,
                              repaint: (selectedWireId != -1 || isDrawingWire) ? _wireFlowCtrl : null,
                            ),
                          ),
                        ),
                      ),
                      // ESP32 board
                      Positioned(
                        left: esp32Pos.dx,
                        top: esp32Pos.dy,
                        child: GestureDetector(
                          key: _esp32BoardKey,
                          onPanUpdate: (d) => setState(() {
                            esp32Pos += _toSceneDelta(d.delta);
                          }),
                           child: ESP32BoardWidget(
                               onPinSelected: startWireFromPin,
                               pinKeys: {
                                 '2': _pin2Key,
                                 'GND': _gndKey,
                               },
                               activePin: isDrawingWire &&
                                       pendingStartAnchor?.type == AnchorType.esp32Pin
                                   ? pendingStartAnchor!.pinName
                                   : null),
                        ),
                      ),
                      // Components
                      ...components.asMap().entries.map((e) {
                        final int idx = e.key;
                        final CircuitComponent comp = e.value;
                        final compKey = _componentKeys.putIfAbsent(comp.id, () => GlobalKey());
                        final Size sz = componentSize(comp.name);
                        final double containerW = (comp.rotation % 180 == 90) ? sz.height : sz.width;
                        final double containerH = (comp.rotation % 180 == 90) ? sz.width : sz.height;
                        final bool isThisDragging = draggingComponentIndex == idx;
                        return AnimatedPositioned(
                          duration: isThisDragging ? Duration.zero : const Duration(milliseconds: 250),
                          curve: Curves.easeOutBack,
                          left: comp.position.dx - (containerW - sz.width) / 2,
                          top: comp.position.dy - (containerH - sz.height) / 2,
                          child: GestureDetector(
                            key: compKey,
                            onTap: () {
                              if (isDrawingWire) return;
                              setState(() {
                                selectedComponentIndex = idx;
                                selectedWireId = -1;
                              });
                            },
                            onLongPressStart: (details) {
                              if (isDrawingWire) return;
                              setState(() {
                                selectedComponentIndex = idx;
                                selectedWireId = -1;
                              });
                              _showComponentContextMenu(context, details.globalPosition, idx);
                            },
                            onPanStart: (_) => setState(() => draggingComponentIndex = idx),
                            onPanUpdate: (d) => setState(() {
                              comp.position += _toSceneDelta(d.delta);
                            }),
                            onPanEnd: (_) => setState(() {
                              draggingComponentIndex = -1;
                              comp.position = _snapToGrid(comp.position);
                            }),
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.elasticOut,
                              tween: Tween<double>(begin: 0.0, end: 1.0),
                              builder: (context, scale, child) {
                                return Transform.scale(
                                  scale: scale,
                                  child: child,
                                );
                              },
                              child: ComponentWidget(
                                name: comp.name,
                                selected: selectedComponentIndex == idx,
                                rotation: comp.rotation,
                                flipped: comp.flipped,
                                activeTerminal: isDrawingWire &&
                                        pendingStartAnchor?.type == AnchorType.componentTerminal &&
                                        pendingStartAnchor?.componentId == comp.id
                                    ? pendingStartAnchor!.terminalName
                                    : null,
                                onPinTap: (t, gp, lo) =>
                                    handleTerminalTap(comp, t, gp, lo),
                                onRotateCW: () => _rotateComponent(idx, 90),
                                onRotateCCW: () => _rotateComponent(idx, -90),
                                onFlip: () => _flipComponent(idx),
                                onDelete: () {
                                  AudioService.play('click.mp3');
                                  _deleteComponent(idx);
                                },
                                terminalKeys: (_showTutorial && widget.levelIndex == 0)
                                    ? (comp.name == 'LED' &&
                                            idx == components.indexWhere((c) => c.name == 'LED')
                                        ? {
                                            'A': _ledAnodeKey,
                                            'B': _ledCathodeKey,
                                          }
                                        : comp.name == 'RESISTOR' &&
                                                idx == components.indexWhere((c) => c.name == 'RESISTOR')
                                            ? {
                                                'A': _resistorAKey,
                                                'B': _resistorBKey,
                                              }
                                            : null)
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        // Overlays on top of the workspace (wire hints, toolbar)
        Widget wsStack = Stack(children: [
          Positioned.fill(child: DragTarget<String>(
            onWillAcceptWithDetails: (_) => true,
            onAcceptWithDetails: (d) => _addComponentAt(d.data, d.offset),
            builder: (_, cand, rejectedData) => Stack(children: [
              Positioned.fill(child: workspaceCanvas),
              if (cand.isNotEmpty)
                Positioned.fill(child: IgnorePointer(child: Container(
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.08),
                    border: Border.all(color: Colors.cyanAccent, width: 2),
                  ),
                ))),
            ]),
          )),
          // Wire-selected bar
          if (selectedWireId != -1)
            Positioned(top: 8, left: 0, right: 0,
              child: Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF1E1E2E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.yellowAccent, width: 1.5)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cable, color: Colors.yellowAccent, size: 16),
                  const SizedBox(width: 8),
                  const Text('Wire selected',
                      style: TextStyle(color: Colors.yellowAccent, fontSize: 13)),
                  const SizedBox(width: 16),
                  if (!isLockedCircuit) ...[
                    _wireBtn(Icons.delete, 'Delete', Colors.redAccent, () {
                      AudioService.play('click.mp3');
                      deleteSelectedWire();
                    }),
                    const SizedBox(width: 8),
                    _wireBtn(Icons.undo, 'Undo', Colors.cyanAccent, () {
                      AudioService.play('click.mp3');
                      undoLastWire();
                    }),
                    const SizedBox(width: 8),
                  ],
                  _wireBtn(Icons.close, 'Deselect', Colors.white54, () {
                    AudioService.play('click.mp3');
                    setState(() => selectedWireId = -1);
                  }),
                ]),
              ))),

          // Drawing-wire hint
          if (isDrawingWire)
            Positioned(top: 8, left: 0, right: 0,
              child: IgnorePointer(child: Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF1E1E2E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.cyanAccent, width: 1)),
                child: const Text(
                  'Tap terminal to connect  •  double-tap to add bend  •  tap empty to cancel',
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
              )))),

          if (!isComponentDrawerOpen || isDesktop)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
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
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF1E1E3F).withValues(alpha: 0.88),
                              const Color(0xFF111126).withValues(alpha: 0.88),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFF7C4DFF).withValues(alpha: 0.38),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C4DFF).withValues(alpha: 0.12),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _toolBtn('', Colors.deepPurple, Icons.code,
                                  _onBlockCodePressed, key: _blockCodeKey),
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
                                  return _toolBtn(btnLabel, const Color(0xFF1A1A3A),
                                      Icons.lightbulb_outline, _onDescriptionPressed, key: _descKey, isEnabled: isEnabled);
                                }
                              ),
                              const SizedBox(width: 8),
                              _toolBtn('', Colors.greenAccent.shade700,
                                  Icons.save_outlined, _onSavePressed, fgColor: Colors.black, key: _saveKey),
                              const SizedBox(width: 8),
                              _toolBtn('', Colors.cyanAccent, Icons.undo, () {
                                if (wires.isNotEmpty) {
                                  undoLastWire();
                                } else {
                                  undoLastComponentAction();
                                }
                              }, key: _undoKey),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // '+' button to open component panel (shown when closed)
          if (!isComponentDrawerOpen)
            Positioned(
              left: 12,
              top: 8,
              child: GestureDetector(
                key: _addComponentKey,
                behavior: HitTestBehavior.opaque,
                onTap: isAddComponentEnabled
                    ? () {
                        AudioService.play('click.mp3');
                        setState(() => isComponentDrawerOpen = true);
                      }
                    : null,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isAddComponentEnabled
                        ? Colors.cyanAccent.withValues(alpha: 0.15)
                        : Colors.cyanAccent.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isAddComponentEnabled
                          ? Colors.cyanAccent.withValues(alpha: 0.5)
                          : Colors.cyanAccent.withValues(alpha: 0.15),
                      width: 1.5,
                    ),
                    boxShadow: isAddComponentEnabled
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
                    color: isAddComponentEnabled
                        ? Colors.cyanAccent
                        : Colors.cyanAccent.withValues(alpha: 0.3),
                    size: 26,
                  ),
                ),
              ),
            ),

          // Sliding component panel overlay
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            left: isComponentDrawerOpen ? 0 : -panelW,
            top: 0, bottom: 0, width: panelW,
            child: Material(
              color: Colors.transparent, elevation: 16,
              child: _buildComponentDrawer(panelW, isCloseDrawerEnabled),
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
        ]);

        _updateSparkyTutorialState();

        return wsStack;
      }),
    );

    if (_showTutorial) {
      scaffold = Stack(
        children: [
          scaffold,
          Positioned.fill(
            child: SparkyGuideOverlay(
              steps: _workspaceSteps,
              currentStepIndex: _sparkyStep,
              dragTargetKeys: [
                _esp32BoardKey,
                ..._componentKeys.values,
              ],
              onNext: () {
                if (_sparkyStep < _workspaceSteps.length - 1) {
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

    return scaffold;
  }

  /// Sliding component drawer with a '−' close button in the header.
  Widget _buildComponentDrawer(double drawerW, bool isCloseDrawerEnabled) {
    return Container(
      width: drawerW,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0F25).withValues(alpha: 0.85),
        border: Border(right: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.30), width: 1.5)),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              children: [
              // Header with close button
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                  border: Border(bottom: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.memory, color: Colors.cyanAccent, size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'COMPONENTS',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      key: _closeDrawerKey,
                      onTap: isCloseDrawerEnabled
                          ? () {
                              AudioService.play('click.mp3');
                              setState(() => isComponentDrawerOpen = false);
                            }
                          : null,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isCloseDrawerEnabled
                              ? Colors.redAccent.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isCloseDrawerEnabled
                                ? Colors.redAccent.withValues(alpha: 0.5)
                                : Colors.white.withValues(alpha: 0.15),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          color: isCloseDrawerEnabled
                              ? Colors.redAccent
                              : Colors.white.withValues(alpha: 0.3),
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Component list (reuse existing ComponentPanel body)
              Expanded(
                child: ComponentPanel(
                  width: drawerW,
                  onAdd: addComponent,
                  showHeader: false,
                  components: _panelComponents,
                  itemKeys: {
                    'LED': _ledItemKey,
                    'RESISTOR': _resistorItemKey,
                  },
                  activeTargetKey: _showTutorial && _sparkyStep < _workspaceSteps.length
                      ? _workspaceSteps[_sparkyStep].targetKey
                      : null,
                  onDragStarted: (_) => setState(() {
                    isDraggingComponent = true;
                  }),
                  onDragEnd: () => setState(() => isDraggingComponent = false),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }


  Widget _wrapTutorialBlocker({required Widget child, required Key key}) {
    if (!_showTutorial) return child;
    final targetKey = _sparkyStep < _workspaceSteps.length
        ? _workspaceSteps[_sparkyStep].targetKey
        : null;
    final bool isTarget = targetKey == key;
    return IgnorePointer(
      ignoring: !isTarget,
      child: child,
    );
  }

  Widget _toolBtn(String label, Color bg, IconData icon, VoidCallback? onPressed,
      {Color fgColor = Colors.white, Key? key, bool isEnabled = true}) {
    bool enabled = isEnabled;
    if (_showTutorial && key != null) {
      final targetKey = _sparkyStep < _workspaceSteps.length
          ? _workspaceSteps[_sparkyStep].targetKey
          : null;
      enabled = enabled && (targetKey == key);
    }
    enabled = enabled && (onPressed != null);

    return _WorkspaceToolButton(
      key: key,
      label: label,
      bg: bg,
      icon: icon,
      onPressed: onPressed,
      fgColor: fgColor,
      enabled: enabled,
    );
  }

  Widget _wireBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
      Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                border: Border.all(color: color.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: color, size: 13),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(color: color, fontSize: 11)),
            ]),
          ),
        ),
      );
}

class _WorkspaceToolButton extends StatefulWidget {
  final String label;
  final Color bg;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color fgColor;
  final bool enabled;

  const _WorkspaceToolButton({
    required this.label,
    required this.bg,
    required this.icon,
    required this.onPressed,
    required this.fgColor,
    required this.enabled,
    super.key,
  });

  @override
  State<_WorkspaceToolButton> createState() => _WorkspaceToolButtonState();
}

class _WorkspaceToolButtonState extends State<_WorkspaceToolButton> {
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
