import 'dart:async';
import 'dart:math' as math;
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
import '../widgets/esp32_board_widget.dart';
import '../widgets/component_widget.dart';
import '../widgets/wire_painter.dart';
import '../widgets/workspace_grid.dart';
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
    if (name.startsWith('SERIAL')) {
      return _PaletteEntry(name, Colors.tealAccent, 'COMMUNICATION', _blockHint(name));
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
  if (name == 'IF DISTANCE < 20')    return 'if (distance < 20) — object detected on conveyor';
  if (name == 'IF DISTANCE <= 30')   return 'if (distance <= 30) — obstacle within 30 cm (parking stop threshold)';
  if (name == 'TRIGGER ULTRASONIC')   return 'digitalWrite TRIG HIGH for 10 µs to fire sound burst';
  if (name == 'READ DISTANCE')        return 'duration = pulseIn(18, HIGH) — measure echo time';
  if (name == 'SERIAL PRINT DISTANCE') return 'Serial.println(distance) — output measured distance in cm';
  if (name == 'SERIAL PRINT IR')       return 'Serial.println(irVal) — print IR state to serial monitor';
  if (name == 'SERIAL PRINT DO')       return 'Serial.println(doVal) — print DO state to serial monitor';
  if (name == 'SERIAL PRINT AO')       return 'Serial.println(aoVal) — print analog value to serial monitor';
  if (name == 'SERIAL PRINT TEMP')     return 'Serial.println(temp) — print temperature to serial monitor';
  if (name.startsWith('SERIAL PRINT')) {
    final item = name.substring('SERIAL PRINT'.length).trim();
    return 'Serial.println(${item.toLowerCase()}) — print to serial monitor';
  }
  if (name == 'OLED PRINT DISTANCE') return 'display.print("Dist: "); display.print(distance); display.println(" cm");';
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
  final Offset? esp32Pos;

  const BlockCodeScreen({
    super.key,
    this.levelIndex = 0,
    required this.wires,
    required this.components,
    this.esp32Pos,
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
  List<_PaletteEntry>? _paletteEntries;
  int? _paletteLevelIndex;

  void _initPalette({bool forceReshuffle = false}) {
    if (!forceReshuffle &&
        _paletteEntries != null &&
        _paletteLevelIndex == widget.levelIndex) {
      return;
    }
    _paletteLevelIndex = widget.levelIndex;
    final level = levels[widget.levelIndex];
    final allRequired = level.requiredBlocks.map(translateBlockName).toList();
    final filteredBlocks = _isSplitStage1
        ? allRequired.where((b) => b != 'SETUP' && b != 'LOOP').toList()
        : allRequired;
    List<_PaletteEntry> palette = _buildPaletteFor(filteredBlocks);
    if (palette.length > 1) {
      final originalOrder = palette.map((e) => e.name).join('|');
      int attempts = 0;
      while (palette.map((e) => e.name).join('|') == originalOrder && attempts < 15) {
        palette.shuffle(math.Random());
        attempts++;
      }
      if (palette.map((e) => e.name).join('|') == originalOrder) {
        palette = palette.reversed.toList();
      }
    }
    _paletteEntries = palette;
  }

  void _openPalette() {
    _initPalette(forceReshuffle: true);
    setState(() => _paletteOpen = true);
  }
  bool _showTutorial = false;
  int _sparkyStep = 0;
  Map<String, String> pinMap = const {};
  bool _isDraggingBlock = false;

  // Split view & Live Interactive Circuit Simulation for all modules
  bool get _isSplitStage1 =>
      widget.levelIndex >= 0 &&
      widget.levelIndex < levels.length &&
      levels[widget.levelIndex].requiredBlocks.isNotEmpty;
  bool _liveLedOn = false;
  Set<String> _activeHighPins = {};
  bool _isLoopCycling = false;
  Timer? _loopCycleTimer;
  String _liveStatusMessage = 'Waiting for code blocks';

  /// Dynamically detects the active GPIO pin(s) connected in the user's circuit
  /// or referenced by the current block code.
  Set<String> get _activeCircuitPins {
    final result = <String>{};
    // 1. Inspect actual wires connected to the ESP32 board
    for (final wire in widget.wires) {
      for (final anchor in [wire.startAnchor, wire.endAnchor]) {
        if (anchor.type == AnchorType.esp32Pin && anchor.pinName != null) {
          final p = anchor.pinName!.trim();
          if (!{'GND', '3V3', '3.3V', 'VIN', 'EN', '5V'}.contains(p.toUpperCase())) {
            result.add(p);
          }
        }
      }
    }
    // 2. Inspect pinMap (e.g. if pin '2' was mapped to '4')
    if (result.isEmpty) {
      for (final actPin in pinMap.values) {
        final p = actPin.trim();
        if (!{'GND', '3V3', '3.3V', 'VIN', 'EN', '5V'}.contains(p.toUpperCase())) {
          result.add(p);
        }
      }
    }
    // 3. Inspect placed blocks (e.g. 'GPIO 4 HIGH', 'PIN 4 OUTPUT')
    if (result.isEmpty) {
      for (final b in blocks) {
        final m = RegExp(r'(?:GPIO|PIN)\s*(\w+)', caseSensitive: false).firstMatch(b.title);
        if (m != null) {
          final p = m.group(1)?.trim();
          if (p != null && !{'GND', '3V3', '3.3V', 'VIN', 'EN', '5V'}.contains(p.toUpperCase())) {
            result.add(p);
          }
        }
      }
    }
    // 4. Default fallback
    if (result.isEmpty) {
      result.add('2');
    }
    return result;
  }

  String get _activeCircuitPin => _activeCircuitPins.first;

  String get _pinForLed1 {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 1', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 1', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED', 'B')
        ?? pinMap['2'] ?? '2';
  }

  String get _pinForLed2 {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 2', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 2', 'B')
        ?? pinMap['4'] ?? '4';
  }

  String get _pinForLed3 {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 3', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 3', 'B')
        ?? pinMap['5'] ?? '5';
  }

  String get _pinForRedLed {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'RED LED', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'RED LED', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'RED', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'RED', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 1', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 1', 'B')
        ?? pinMap['2'] ?? '2';
  }

  String get _pinForYellowLed {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'YELLOW LED', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'YELLOW LED', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'YELLOW', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'YELLOW', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 2', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 2', 'B')
        ?? pinMap['18'] ?? '18';
  }

  String get _pinForGreenLed {
    return CircuitValidator.findConnectedPin(widget.wires, widget.components, 'GREEN LED', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'GREEN LED', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'GREEN', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'GREEN', 'B')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 3', 'A')
        ?? CircuitValidator.findConnectedPin(widget.wires, widget.components, 'LED 3', 'B')
        ?? pinMap['22'] ?? '22';
  }

  bool _matchesPin(String title, String pin) {
    final m = RegExp(r'(?:PIN|GPIO)\s*(\w+)', caseSensitive: false).firstMatch(title);
    if (m != null) {
      return m.group(1)?.toLowerCase() == pin.toLowerCase();
    }
    return RegExp(r'\b' + RegExp.escape(pin) + r'\b').hasMatch(title);
  }

  /// Structured logic instructions for all modules in split view
  bool get _isLedInstructionLevel => true;

  int get _setupBlockCount {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return 1;
    final req = levels[widget.levelIndex].requiredBlocks;
    final loopIdx = req.indexOf('LOOP');
    if (loopIdx == -1) return math.max(1, req.where((b) => b != 'SETUP').length);
    final count = req.sublist(0, loopIdx).where((b) => b != 'SETUP').length;
    return math.max(1, count);
  }

  int get _loopBlockCount {
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return 1;
    final req = levels[widget.levelIndex].requiredBlocks;
    final loopIdx = req.indexOf('LOOP');
    if (loopIdx == -1) return 0;
    return req.sublist(loopIdx + 1).length;
  }

  double get _dynamicLoopY => 110.0 + (_setupBlockCount * 78.0) + 6.0;

  Map<int, ({String title, String detail})> _parseLevelStepDescriptions(int levelIdx) {
    final Map<int, ({String title, String detail})> result = {};
    if (levelIdx < 0 || levelIdx >= levels.length) return result;
    final desc = levels[levelIdx].blockCodeDescription;
    if (desc == null || desc.isEmpty) return result;

    final lines = desc.split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trim();
      final match = RegExp(r'^(\d+)\.\s*(.*?)(?:\s+[—–-]\s+(.*))?$').firstMatch(line);
      if (match != null) {
        final stepNum = int.tryParse(match.group(1) ?? '');
        final stepTitle = match.group(2)?.trim() ?? '';
        final stepDetail = match.group(3)?.trim() ?? '';
        if (stepNum != null) {
          result[stepNum] = (
            title: translateBlockName(stepTitle),
            detail: translateBlockName(stepDetail),
          );
        }
      }
    }
    return result;
  }

  bool _blockMatches(String placedTitle, String requiredTitle) {
    if (placedTitle == requiredTitle) return true;
    if (placedTitle.trim() == requiredTitle.trim()) return true;
    if (placedTitle.startsWith('PIN') && requiredTitle.startsWith('PIN')) {
      final pPin = RegExp(r'\d+').firstMatch(placedTitle)?.group(0);
      final rPin = RegExp(r'\d+').firstMatch(requiredTitle)?.group(0);
      if (pPin != null && rPin != null && pPin == rPin) {
        if (placedTitle.contains('INPUT') && requiredTitle.contains('INPUT')) return true;
        if (placedTitle.contains('OUTPUT') && requiredTitle.contains('OUTPUT')) return true;
      }
    }
    if (placedTitle.startsWith('GPIO') && requiredTitle.startsWith('GPIO')) {
      final pPin = RegExp(r'\d+').firstMatch(placedTitle)?.group(0);
      final rPin = RegExp(r'\d+').firstMatch(requiredTitle)?.group(0);
      if (pPin != null && rPin != null && pPin == rPin) {
        if (placedTitle.contains('HIGH') && requiredTitle.contains('HIGH')) return true;
        if (placedTitle.contains('LOW') && requiredTitle.contains('LOW')) return true;
      }
    }
    if (placedTitle.contains('IF DIGITAL READ') && requiredTitle.contains('IF DIGITAL READ')) {
      final pPin = RegExp(r'\d+').firstMatch(placedTitle)?.group(0);
      final rPin = RegExp(r'\d+').firstMatch(requiredTitle)?.group(0);
      if (pPin != null && rPin != null && pPin == rPin) return true;
    }
    if (placedTitle.contains('SERVO ATTACH') && requiredTitle.contains('SERVO ATTACH')) {
      final pPin = RegExp(r'\d+').firstMatch(placedTitle)?.group(0);
      final rPin = RegExp(r'\d+').firstMatch(requiredTitle)?.group(0);
      if (pPin != null && rPin != null && pPin == rPin) return true;
    }
    if (placedTitle.contains('SERVO WRITE') && requiredTitle.contains('SERVO WRITE')) {
      final pDeg = RegExp(r'\d+').firstMatch(placedTitle)?.group(0);
      final rDeg = RegExp(r'\d+').firstMatch(requiredTitle)?.group(0);
      if (pDeg != null && rDeg != null && pDeg == rDeg) return true;
    }
    if (placedTitle.startsWith('DELAY') && requiredTitle.startsWith('DELAY')) return true;
    if (placedTitle.startsWith('SERIAL') && requiredTitle.startsWith('SERIAL')) return true;
    if (placedTitle.startsWith('OLED PRINT') && requiredTitle.startsWith('OLED PRINT')) return true;
    return false;
  }

  String _formatBlockTitle(String blockName) {
    if (blockName.startsWith('PIN') && blockName.contains('OUTPUT')) {
      return 'Configure Output Pin';
    }
    if (blockName.startsWith('PIN') && blockName.contains('INPUT')) {
      return 'Configure Input Pin';
    }
    if (blockName.contains('HIGH')) {
      return 'Turn Output ON';
    }
    if (blockName.contains('LOW')) {
      return 'Turn Output OFF';
    }
    if (blockName.startsWith('DELAY')) {
      return 'Wait Duration';
    }
    if (blockName.startsWith('IF')) {
      return 'Check Condition';
    }
    if (blockName == 'ELSE') {
      return 'Otherwise (Else)';
    }
    if (blockName == 'END IF') {
      return 'Close Condition';
    }
    if (blockName.startsWith('SERIAL')) {
      return 'Print to Serial Monitor';
    }
    if (blockName.startsWith('OLED')) {
      return 'Print to OLED';
    }
    return blockName;
  }

  String _formatInstructionTitle(String blockName, String? detailText) {
    final b = blockName.toUpperCase().trim();
    final detail = (detailText ?? '').toLowerCase();
    final reqComponents = (widget.levelIndex >= 0 && widget.levelIndex < levels.length)
        ? levels[widget.levelIndex].requiredComponents.map((c) => c.toUpperCase()).toList()
        : <String>[];

    // 1. SETUP Pins (PIN <pin> INPUT / OUTPUT)
    if (b.startsWith('PIN') && b.contains('INPUT')) {
      if (detail.contains('ldr') || detail.contains('light') || reqComponents.any((c) => c.contains('LDR'))) {
        return 'Configure LDR Pin';
      }
      if (detail.contains('button') || detail.contains('push') || reqComponents.any((c) => c.contains('BUTTON'))) {
        return 'Configure Button Pin';
      }
      if (detail.contains('touch') || reqComponents.any((c) => c.contains('TOUCH'))) {
        return 'Configure Touch Pin';
      }
      if (detail.contains('ir') || detail.contains('obstacle') || reqComponents.any((c) => c.contains('IR'))) {
        return 'Configure IR Sensor Pin';
      }
      if (detail.contains('echo') || reqComponents.any((c) => c.contains('ULTRASONIC'))) {
        return 'Configure Echo Pin';
      }
      if (detail.contains('soil') || detail.contains('moisture') || reqComponents.any((c) => c.contains('SOIL'))) {
        return 'Configure Soil Sensor Pin';
      }
      if (detail.contains('rain') || reqComponents.any((c) => c.contains('RAIN'))) {
        return 'Configure Rain Sensor Pin';
      }
      if (detail.contains('dht') || detail.contains('temp') || detail.contains('1-wire') || reqComponents.any((c) => c.contains('TEMP') || c.contains('DHT'))) {
        return 'Configure Temp Sensor Pin';
      }
      if (detail.contains('gas') || detail.contains('mq') || reqComponents.any((c) => c.contains('GAS'))) {
        return 'Configure Gas Sensor Pin';
      }
      if (detail.contains('pir') || detail.contains('motion') || reqComponents.any((c) => c.contains('PIR') || c.contains('MOTION'))) {
        return 'Configure Motion Sensor Pin';
      }
      if (detail.contains('pot') || reqComponents.any((c) => c.contains('POT'))) {
        return 'Configure Potentiometer Pin';
      }
      return 'Configure Input Pin';
    }

    if (b.startsWith('PIN') && b.contains('OUTPUT')) {
      if (detail.contains('red')) return 'Configure Red LED';
      if (detail.contains('yellow') || detail.contains('ylw')) return 'Configure Yellow LED';
      if (detail.contains('green') || detail.contains('grn')) return 'Configure Green LED';
      if (detail.contains('led 1') || detail.contains('led1')) return 'Configure LED 1 Pin';
      if (detail.contains('led 2') || detail.contains('led2')) return 'Configure LED 2 Pin';
      if (detail.contains('led 3') || detail.contains('led3')) return 'Configure LED 3 Pin';
      if (detail.contains('buzzer') || detail.contains('alarm') || reqComponents.any((c) => c.contains('BUZZER'))) {
        return 'Configure Buzzer Pin';
      }
      if (detail.contains('relay') || reqComponents.any((c) => c.contains('RELAY'))) {
        return 'Configure Relay Pin';
      }
      if (detail.contains('trig') || reqComponents.any((c) => c.contains('ULTRASONIC'))) {
        return 'Configure Trigger Pin';
      }
      if (detail.contains('fan')) return 'Configure Fan Pin';
      if (detail.contains('motor') || detail.contains('ena') || detail.contains('in1') || detail.contains('in2') || reqComponents.any((c) => c.contains('MOTOR'))) {
        return 'Configure Motor Pin';
      }
      if (detail.contains('led') || reqComponents.any((c) => c.contains('LED'))) {
        return 'Configure LED Pin';
      }
      return 'Configure Output Pin';
    }

    // 2. GPIO writes (HIGH / LOW)
    if (b.contains('HIGH')) {
      if (detail.contains('red')) return 'Red Light ON';
      if (detail.contains('yellow') || detail.contains('ylw')) return 'Yellow Light ON';
      if (detail.contains('green') || detail.contains('grn')) return 'Green Light ON';
      if (detail.contains('led 1') || detail.contains('led1')) return 'Turn LED 1 ON';
      if (detail.contains('led 2') || detail.contains('led2')) return 'Turn LED 2 ON';
      if (detail.contains('led 3') || detail.contains('led3')) return 'Turn LED 3 ON';
      if (detail.contains('buzzer') || detail.contains('alarm') || detail.contains('beep') || reqComponents.any((c) => c.contains('BUZZER'))) {
        return 'Turn Buzzer ON';
      }
      if (detail.contains('relay') || reqComponents.any((c) => c.contains('RELAY'))) {
        return 'Turn Relay ON';
      }
      if (detail.contains('motor') || detail.contains('fan') || reqComponents.any((c) => c.contains('MOTOR'))) {
        return 'Turn Motor ON';
      }
      if (detail.contains('led') || reqComponents.any((c) => c.contains('LED'))) {
        return 'Turn LED ON';
      }
      return 'Turn Output ON';
    }

    if (b.contains('LOW')) {
      if (detail.contains('red')) return 'Red Light OFF';
      if (detail.contains('yellow') || detail.contains('ylw')) return 'Yellow Light OFF';
      if (detail.contains('green') || detail.contains('grn')) return 'Green Light OFF';
      if (detail.contains('led 1') || detail.contains('led1')) return 'Turn LED 1 OFF';
      if (detail.contains('led 2') || detail.contains('led2')) return 'Turn LED 2 OFF';
      if (detail.contains('led 3') || detail.contains('led3')) return 'Turn LED 3 OFF';
      if (detail.contains('buzzer') || detail.contains('alarm') || detail.contains('beep') || reqComponents.any((c) => c.contains('BUZZER'))) {
        return 'Turn Buzzer OFF';
      }
      if (detail.contains('relay') || reqComponents.any((c) => c.contains('RELAY'))) {
        return 'Turn Relay OFF';
      }
      if (detail.contains('motor') || detail.contains('fan') || reqComponents.any((c) => c.contains('MOTOR'))) {
        return 'Turn Motor OFF';
      }
      if (detail.contains('led') || reqComponents.any((c) => c.contains('LED'))) {
        return 'Turn LED OFF';
      }
      return 'Turn Output OFF';
    }

    // 3. IF conditions
    if (b.startsWith('IF')) {
      if (detail.contains('dark') || detail.contains('ldr') || reqComponents.any((c) => c.contains('LDR'))) {
        return 'Check Darkness Detected';
      }
      if (detail.contains('light')) return 'Check Light Detected';
      if (detail.contains('touch') || reqComponents.any((c) => c.contains('TOUCH'))) return 'Check Touch Sensor';
      if (detail.contains('button') || detail.contains('press') || reqComponents.any((c) => c.contains('BUTTON'))) return 'Check Button Pressed';
      if (detail.contains('object') || detail.contains('obstacle') || detail.contains('ir') || reqComponents.any((c) => c.contains('IR'))) {
        return 'Check Object Detected';
      }
      if (detail.contains('rain') || reqComponents.any((c) => c.contains('RAIN'))) return 'Check Rain Detected';
      if (detail.contains('soil') || detail.contains('dry') || reqComponents.any((c) => c.contains('SOIL'))) return 'Check Soil Moisture';
      if (detail.contains('temp') || reqComponents.any((c) => c.contains('TEMP') || c.contains('DHT'))) return 'Check Temperature Limit';
      if (detail.contains('distance') || reqComponents.any((c) => c.contains('ULTRASONIC'))) return 'Check Distance Limit';
      return 'Check Condition';
    }

    // 4. ELSE & END IF
    if (b == 'ELSE') return 'Otherwise (ELSE)';
    if (b == 'END IF') return 'Close Condition';

    // 5. DELAY
    if (b.startsWith('DELAY')) {
      final ms = RegExp(r'\d+').firstMatch(b)?.group(0);
      if (ms != null) {
        if (ms == '1000') return 'Wait 1 Second';
        if (ms == '2000') return 'Wait 2 Seconds';
        if (ms == '3000') return 'Wait 3 Seconds';
        if (ms == '500') return 'Wait 500 ms';
        return 'Wait $ms ms';
      }
      return 'Wait Duration';
    }

    // 6. SERIAL MONITOR & OLED
    if (b.startsWith('SERIAL') || b.contains('SERIAL PRINT') || b.contains('SERIAL.PRINT')) {
      return 'Print to Serial Monitor';
    }
    if (b.contains('OLED BEGIN') || b.contains('BEGIN OLED')) return 'Initialize OLED Display';
    if (b.contains('OLED CLEAR') || b == 'CLEAR DISPLAY') return 'Clear OLED Screen';
    if (b.contains('SET CURSOR')) return 'Set OLED Cursor';
    if (b.contains('SET TEXT SIZE')) return 'Set Text Size';
    if (b.contains('OLED PRINT') || b.contains('OLED DISPLAY')) return 'Print to OLED';
    if (b.contains('PRINT') && reqComponents.any((c) => c.contains('OLED'))) return 'Print to OLED';
    if (b.contains('PRINT')) return 'Print to Serial Monitor';

    // 7. SERVO
    if (b.startsWith('SERVO ATTACH')) {
      return 'Attach Servo Pin';
    }
    if (b.startsWith('SERVO WRITE')) {
      final deg = RegExp(r'\d+').firstMatch(b)?.group(0);
      return deg != null ? 'Rotate Servo to $deg°' : 'Command Servo';
    }

    // 8. SENSORS & TRIGGERS
    if (b.contains('TRIGGER ULTRASONIC') || b.contains('TRIGGER')) return 'Trigger Ultrasonic Pulse';
    if (b.contains('READ ULTRASONIC')) return 'Read Distance Value';
    if (b.contains('READ TEMPERATURE') || b.contains('READ TEMP')) return 'Read Temperature Sensor';
    if (b.contains('READ LDR')) return 'Read LDR Sensor';
    if (b.contains('READ IR')) return 'Read IR Sensor';

    return _formatBlockTitle(blockName);
  }

  Color _colorForBlock(String name) {
    if (name.contains('HIGH')) return Colors.cyanAccent;
    if (name.contains('LOW')) return Colors.redAccent;
    if (name.startsWith('DELAY')) return Colors.greenAccent;
    if (name.startsWith('PIN') || name.startsWith('SETUP')) return Colors.tealAccent;
    if (name.startsWith('IF') || name == 'ELSE' || name == 'END IF') return Colors.amberAccent;
    if (name.contains('SERVO')) return Colors.pinkAccent;
    if (name.contains('SERIAL')) return Colors.tealAccent;
    if (name.contains('OLED') || name.contains('PRINT') || name.contains('DISPLAY')) return Colors.blueAccent;
    if (name.contains('READ') || name.contains('SENSOR')) return Colors.indigoAccent;
    return Colors.cyanAccent;
  }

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
    if (pinMap.isEmpty) return name;
    final keysPattern = pinMap.keys.map(RegExp.escape).join('|');
    if (keysPattern.isEmpty) return name;

    String translated = name.replaceAllMapped(
      RegExp(r'\b(GPIO|PIN|READ|INTERRUPT|ATTACH INTERRUPT|ATTACH|SERVO ATTACH|TOGGLE GPIO|IF DIGITAL READ|pin|Pin)\s+(' + keysPattern + r')\b'),
      (m) {
        final prefix = m.group(1)!;
        final reqPin = m.group(2)!;
        final actPin = pinMap[reqPin] ?? reqPin;
        return '$prefix $actPin';
      },
    );

    translated = translated.replaceAllMapped(
      RegExp(r'\b(digitalWrite|digitalRead|pinMode)\(\s*(' + keysPattern + r')\s*,'),
      (m) {
        final func = m.group(1)!;
        final reqPin = m.group(2)!;
        final actPin = pinMap[reqPin] ?? reqPin;
        return '$func($actPin,';
      },
    );

    translated = translated.replaceAllMapped(
      RegExp(r'\bREAD\(\s*(' + keysPattern + r')\s*\)'),
      (m) {
        final reqPin = m.group(1)!;
        final actPin = pinMap[reqPin] ?? reqPin;
        return 'READ($actPin)';
      },
    );

    translated = translated.replaceAllMapped(
      RegExp(r'\bRelay\s+\(\s*GPIO\s+(' + keysPattern + r')\s*\)'),
      (m) {
        final reqPin = m.group(1)!;
        final actPin = pinMap[reqPin] ?? reqPin;
        return 'Relay (GPIO $actPin)';
      },
    );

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
      if (blocks.any((b) => b.title == 'SETUP') && blocks.any((b) => b.title == 'LOOP')) {
        nextStep = 4;
      } else {
        nextStep = 2;
      }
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
    final safeIndex = (widget.levelIndex >= 0 && widget.levelIndex < levels.length)
        ? widget.levelIndex
        : 0;
    final rawPinMap = CircuitValidator.getConnectedPinMap(
      level: levels[safeIndex],
      components: widget.components,
      wires: widget.wires,
    );

    const nonGpioSet = {'3V3', '3.3V', 'GND', 'VIN', 'EN', '5V'};

    // 1. Collect all physical GPIO pins connected to ESP32 board
    final connectedPins = <String>[];
    for (final wire in widget.wires) {
      for (final anchor in [wire.startAnchor, wire.endAnchor]) {
        if (anchor.type == AnchorType.esp32Pin && anchor.pinName != null) {
          final p = anchor.pinName!.trim();
          if (!nonGpioSet.contains(p.toUpperCase()) && !connectedPins.contains(p)) {
            connectedPins.add(p);
          }
        }
      }
    }

    // 2. Collect all required GPIO pins for this level in order
    final requiredGpioPins = <String>[];
    for (final req in levels[safeIndex].requiredConnections) {
      final rp = req.esp32Pin;
      if (rp != null && !nonGpioSet.contains(rp.toUpperCase()) && !requiredGpioPins.contains(rp)) {
        requiredGpioPins.add(rp);
      }
    }

    // 3. Resolve a distinct, 1-to-1 pinMap matching each required pin to a unique connected pin
    final resolvedPinMap = <String, String>{};
    final usedActualPins = <String>{};

    // First preserve validated mappings from rawPinMap that are distinct
    for (final rp in requiredGpioPins) {
      final ap = rawPinMap[rp];
      if (ap != null && connectedPins.contains(ap) && !usedActualPins.contains(ap)) {
        resolvedPinMap[rp] = ap;
        usedActualPins.add(ap);
      }
    }

    // For any unmapped required GPIO, assign from remaining connectedPins
    final remainingConnected = connectedPins.where((p) => !usedActualPins.contains(p)).toList();
    for (final rp in requiredGpioPins) {
      if (!resolvedPinMap.containsKey(rp)) {
        if (remainingConnected.isNotEmpty) {
          final ap = remainingConnected.removeAt(0);
          resolvedPinMap[rp] = ap;
          usedActualPins.add(ap);
        } else {
          resolvedPinMap[rp] = rp; // identity fallback
        }
      }
    }

    pinMap = resolvedPinMap;
    _initPalette();

    // Initialize default blocks for LED module stage 1 (F-spine layout: only SETUP and LOOP)
    if (_isSplitStage1 && blocks.isEmpty) {
      blocks = [
        BlockModel(title: 'SETUP', x: 72, y: 30),
        BlockModel(title: 'LOOP', x: 72, y: _dynamicLoopY),
      ];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateLiveCircuitState();
      });
    }

    GameState.instance.addListener(_onGameStateChanged);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _loopCycleTimer?.cancel();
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

    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) return;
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

  // ── Block management & Live Simulation ─────────────────────────────

  void _updateLiveCircuitState() {
    if (!_isSplitStage1) return;

    final sorted = [...blocks]..sort((a, b) => a.y.compareTo(b.y));
    final titles = sorted.map((b) => b.title).toList();
    final required = levels[widget.levelIndex].requiredBlocks.map(translateBlockName).toList();

    // Check if user has completed the exact required sequence
    bool fullyCompleted = titles.length == required.length;
    if (fullyCompleted) {
      for (int i = 0; i < required.length; i++) {
        if (titles[i] != required[i]) {
          fullyCompleted = false;
          break;
        }
      }
    }

    if (fullyCompleted) {
      if (!_isLoopCycling) {
        _startFullLoopSimulation(required);
      }
      return;
    }

    // If not fully completed, stop loop timer and evaluate intermediate blocks
    _loopCycleTimer?.cancel();
    _loopCycleTimer = null;
    _isLoopCycling = false;

    final loopIdx = titles.indexOf('LOOP');
    if (loopIdx == -1) {
      setState(() {
        _liveLedOn = false;
        _activeHighPins.clear();
        _liveStatusMessage = 'Place LOOP block to begin logic';
      });
      return;
    }

    final setupBlocks = titles.sublist(0, loopIdx).where((t) => t != 'SETUP').toList();
    final loopBlocks = titles.sublist(loopIdx + 1);

    if (setupBlocks.isEmpty && loopBlocks.isEmpty) {
      setState(() {
        _liveLedOn = false;
        _activeHighPins.clear();
        _liveStatusMessage = 'Place your pin mode block into SETUP to begin.';
      });
      return;
    }

    if (loopBlocks.isEmpty) {
      setState(() {
        _liveLedOn = false;
        _activeHighPins.clear();
        _liveStatusMessage = 'Add digital output block into LOOP.';
      });
      return;
    }

    // Evaluate active pins from placed loop blocks
    final activePins = <String>{};
    for (final b in loopBlocks) {
      final highMatch = RegExp(r'(?:GPIO|PIN)\s*(\w+).*?HIGH', caseSensitive: false).firstMatch(b);
      final lowMatch = RegExp(r'(?:GPIO|PIN)\s*(\w+).*?LOW', caseSensitive: false).firstMatch(b);
      if (highMatch != null) {
        activePins.add(highMatch.group(1)!);
      } else if (lowMatch != null) {
        activePins.remove(lowMatch.group(1)!);
      } else if (b.contains('HIGH')) {
        activePins.addAll(_activeCircuitPins);
      } else if (b.contains('LOW')) {
        activePins.clear();
      }
    }

    final lastBlock = loopBlocks.last;
    setState(() {
      _activeHighPins = Set.from(activePins);
      _liveLedOn = activePins.isNotEmpty;

      if (lastBlock.contains('HIGH')) {
        _liveStatusMessage = '$lastBlock placed: Output HIGH (3.3V)';
      } else if (lastBlock.contains('LOW')) {
        _liveStatusMessage = '$lastBlock placed: Output LOW (0V)';
      } else if (lastBlock.contains('DELAY')) {
        _liveStatusMessage = '$lastBlock placed: Holding pin states for duration';
      } else {
        _liveStatusMessage = '$lastBlock placed in LOOP';
      }
    });
  }

  void _startFullLoopSimulation(List<String> sequence) {
    _loopCycleTimer?.cancel();
    _isLoopCycling = true;

    final loopIdx = sequence.indexOf('LOOP');
    final loopBlocks = (loopIdx != -1) ? sequence.sublist(loopIdx + 1) : sequence;

    // Steady ON level (no DELAY or no LOW in loop)
    if (!loopBlocks.any((s) => s.contains('DELAY')) || !loopBlocks.any((s) => s.contains('LOW'))) {
      setState(() {
        _liveLedOn = true;
        _activeHighPins = Set.from(_activeCircuitPins);
        _liveStatusMessage = '⚡ Program running! LED stays steadily ON!';
      });
      return;
    }

    // Parse loop sequence into sequential frames separated by DELAY
    final List<MapEntry<Set<String>, String>> frames = [];
    final currentPins = <String>{};

    for (final b in loopBlocks) {
      final highMatch = RegExp(r'(?:GPIO|PIN)\s*(\w+).*?HIGH', caseSensitive: false).firstMatch(b);
      final lowMatch = RegExp(r'(?:GPIO|PIN)\s*(\w+).*?LOW', caseSensitive: false).firstMatch(b);
      final toggleMatch = RegExp(r'TOGGLE\s*(?:GPIO|PIN)?\s*(\w+)', caseSensitive: false).firstMatch(b);

      if (highMatch != null) {
        currentPins.add(highMatch.group(1)!);
      } else if (lowMatch != null) {
        currentPins.remove(lowMatch.group(1)!);
      } else if (toggleMatch != null) {
        final pin = toggleMatch.group(1)!;
        if (currentPins.contains(pin)) {
          currentPins.remove(pin);
        } else {
          currentPins.add(pin);
        }
      } else if (b.contains('HIGH')) {
        currentPins.addAll(_activeCircuitPins);
      } else if (b.contains('LOW')) {
        currentPins.clear();
      }

      if (b.contains('DELAY')) {
        String desc = '';
        if (currentPins.isEmpty) {
          desc = '○ LEDs OFF (0V / LOW)';
        } else if (currentPins.length == 1) {
          desc = '● Pin ${currentPins.first} active (HIGH)';
        } else {
          desc = '⚡ Pins ${currentPins.join(", ")} active (HIGH)';
        }
        frames.add(MapEntry(Set.from(currentPins), desc));
      }
    }

    // Fallback if no frames were generated
    if (frames.isEmpty) {
      frames.add(MapEntry(Set.from(_activeCircuitPins), '⚡ LEDs ON'));
      frames.add(MapEntry(<String>{}, '○ LEDs OFF'));
    }

    int frameIdx = 0;
    void applyFrame(int idx) {
      if (!mounted) return;
      final f = frames[idx];
      setState(() {
        _activeHighPins = Set.from(f.key);
        _liveLedOn = f.key.isNotEmpty;
        _liveStatusMessage = '⚡ Running: ${f.value}';
      });
    }

    applyFrame(0);

    _loopCycleTimer = Timer.periodic(const Duration(milliseconds: 1000), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      frameIdx = (frameIdx + 1) % frames.length;
      applyFrame(frameIdx);
    });
  }

  void _resetToDefaultBlocks() {
    setState(() {
      if (_isSplitStage1) {
        blocks = [
          BlockModel(title: 'SETUP', x: 72, y: 30),
          BlockModel(title: 'LOOP', x: 72, y: _dynamicLoopY),
        ];
      } else {
        blocks.clear();
      }
      selectedBlock = -1;
      _initPalette(forceReshuffle: true);
    });
    _updateLiveCircuitState();
  }

  void _addBlock(String name) {
    AudioService.play('click.mp3');
    setState(() {
      if (_isSplitStage1) {
        final isPinSetupBlock =
            name.contains('OUTPUT') || name.contains('INPUT') || name.startsWith('PIN ');
        final loopIdx = blocks.indexWhere((b) => b.title == 'LOOP');

        if (isPinSetupBlock) {
          if (widget.levelIndex == 24) {
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            final targetY = _matchesPin(name, p2) ? 188.0 : 110.0;
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            final insertIdx = (loopIdx != -1) ? loopIdx : blocks.length;
            blocks.insert(insertIdx, BlockModel(title: name, x: 72, y: targetY));
          } else if (widget.levelIndex == 25 || widget.levelIndex == 1) {
            final pRed = _pinForRedLed;
            final pYellow = _pinForYellowLed;
            final pGreen = _pinForGreenLed;
            final m = RegExp(r'(?:PIN|GPIO)\s*(\w+)', caseSensitive: false).firstMatch(name);
            final pin = m?.group(1);
            double targetY = 110.0;
            if (pin != null) {
              if (pin == pGreen) {
                targetY = 266.0;
              } else if (pin == pYellow) {
                targetY = 188.0;
              } else if (pin == pRed) {
                targetY = 110.0;
              }
            } else if (_matchesPin(name, pGreen)) {
              targetY = 266.0;
            } else if (_matchesPin(name, pYellow)) {
              targetY = 188.0;
            } else {
              targetY = 110.0;
            }
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            final insertIdx = (loopIdx != -1) ? loopIdx : blocks.length;
            blocks.insert(insertIdx, BlockModel(title: name, x: 72, y: targetY));
          } else if (widget.levelIndex == 27) {
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            final p3 = _pinForLed3;
            final targetY = _matchesPin(name, p2) ? 188.0 : _matchesPin(name, p3) ? 266.0 : 110.0;
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            final insertIdx = (loopIdx != -1) ? loopIdx : blocks.length;
            blocks.insert(insertIdx, BlockModel(title: name, x: 72, y: targetY));
          } else {
            // General setup block placement using setupReqs
            final required = levels[widget.levelIndex].requiredBlocks.map(translateBlockName).toList();
            final reqLoopIdx = required.indexOf('LOOP');
            final setupReqs = (reqLoopIdx != -1)
                ? required.sublist(0, reqLoopIdx).where((b) => b != 'SETUP').toList()
                : <String>[];

            int targetSetupIndex = -1;
            for (int i = 0; i < setupReqs.length; i++) {
              if (setupReqs[i] == name) {
                final slotY = 110.0 + (i * 78.0);
                final isOccupied = blocks.any((b) => (b.y - slotY).abs() < 25);
                if (!isOccupied) {
                  targetSetupIndex = i;
                  break;
                }
              }
            }
            if (targetSetupIndex == -1) {
              for (int i = 0; i < setupReqs.length; i++) {
                if (_blockMatches(name, setupReqs[i])) {
                  final slotY = 110.0 + (i * 78.0);
                  final isOccupied = blocks.any((b) => (b.y - slotY).abs() < 25);
                  if (!isOccupied) {
                    targetSetupIndex = i;
                    break;
                  }
                }
              }
            }
            if (targetSetupIndex == -1 && setupReqs.contains(name)) {
              targetSetupIndex = setupReqs.indexOf(name);
            }
            if (targetSetupIndex == -1) {
              for (int i = 0; i < setupReqs.length; i++) {
                if (_blockMatches(name, setupReqs[i])) {
                  targetSetupIndex = i;
                  break;
                }
              }
            }
            if (targetSetupIndex == -1) targetSetupIndex = 0;

            final targetY = 110.0 + (targetSetupIndex * 78.0);
            blocks.removeWhere((b) => (b.y - targetY).abs() < 25);
            final currentLoopIdx = blocks.indexWhere((b) => b.title == 'LOOP');
            final insertIdx = (currentLoopIdx != -1) ? currentLoopIdx : blocks.length;
            blocks.insert(insertIdx, BlockModel(title: name, x: 72, y: targetY));
            selectedBlock = blocks.indexWhere((b) => (b.y - targetY).abs() < 10);
          }
          selectedBlock = blocks.indexWhere((b) => b.title == name);
        } else {
          // Loop blocks
          if (widget.levelIndex == 24) {
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            double targetY = 350.0;
            if (name.contains('HIGH')) {
              targetY = _matchesPin(name, p2) ? 428.0 : 350.0;
            } else if (name.startsWith('DELAY')) {
              final delays = blocks.where((b) => b.title.startsWith('DELAY')).toList();
              targetY = (delays.isEmpty) ? 506.0 : 740.0;
            } else if (name.contains('LOW')) {
              targetY = _matchesPin(name, p2) ? 662.0 : 584.0;
            }
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            blocks.add(BlockModel(title: name, x: 72, y: targetY));
            selectedBlock = blocks.length - 1;
          } else if (widget.levelIndex == 25 || widget.levelIndex == 1) {
            final pRed = _pinForRedLed;
            final pYellow = _pinForYellowLed;
            final pGreen = _pinForGreenLed;
            final m = RegExp(r'(?:PIN|GPIO)\s*(\w+)', caseSensitive: false).firstMatch(name);
            final pin = m?.group(1);
            final isHigh = name.contains('HIGH');

            double targetY = 430.0;
            if (pin != null) {
              if (pin == pRed) {
                targetY = isHigh ? 430.0 : 586.0;
              } else if (pin == pYellow) {
                targetY = isHigh ? 664.0 : 820.0;
              } else if (pin == pGreen) {
                targetY = isHigh ? 898.0 : 1054.0;
              }
            } else if (name.startsWith('DELAY')) {
              final delays = blocks.where((b) => b.title.startsWith('DELAY')).toList();
              if (delays.isEmpty) {
                targetY = 508.0;
              } else if (delays.length == 1) {
                targetY = 742.0;
              } else {
                targetY = 976.0;
              }
            } else {
              if (_matchesPin(name, pRed)) {
                targetY = isHigh ? 430.0 : 586.0;
              } else if (_matchesPin(name, pYellow)) {
                targetY = isHigh ? 664.0 : 820.0;
              } else if (_matchesPin(name, pGreen)) {
                targetY = isHigh ? 898.0 : 1054.0;
              }
            }
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            blocks.add(BlockModel(title: name, x: 72, y: targetY));
            selectedBlock = blocks.length - 1;
          } else if (widget.levelIndex == 27) {
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            final p3 = _pinForLed3;
            double targetY = 430.0;
            if (_matchesPin(name, p1) && name.contains('HIGH')) {
              targetY = 430.0;
            } else if (_matchesPin(name, p2) && name.contains('HIGH')) {
              targetY = 508.0;
            } else if (_matchesPin(name, p3) && name.contains('LOW')) {
              targetY = 586.0;
            } else if (_matchesPin(name, p1) && name.contains('LOW')) {
              targetY = 742.0;
            } else if (_matchesPin(name, p2) && name.contains('LOW')) {
              targetY = 820.0;
            } else if (_matchesPin(name, p3) && name.contains('HIGH')) {
              targetY = 898.0;
            } else if (name.startsWith('DELAY')) {
              final delays = blocks.where((b) => b.title.startsWith('DELAY')).toList();
              targetY = (delays.isEmpty) ? 664.0 : 976.0;
            }
            blocks.removeWhere((b) => (b.y - targetY).abs() < 15);
            blocks.add(BlockModel(title: name, x: 72, y: targetY));
            selectedBlock = blocks.length - 1;
          } else {
            // General loop block placement using loopReqs
            final required = levels[widget.levelIndex].requiredBlocks.map(translateBlockName).toList();
            final reqLoopIdx = required.indexOf('LOOP');
            final loopReqs = (reqLoopIdx != -1)
                ? required.sublist(reqLoopIdx + 1)
                : <String>[];

            int targetLoopIndex = -1;
            for (int j = 0; j < loopReqs.length; j++) {
              if (loopReqs[j] == name) {
                final slotY = _dynamicLoopY + 80.0 + (j * 78.0);
                final isOccupied = blocks.any((b) => (b.y - slotY).abs() < 25);
                if (!isOccupied) {
                  targetLoopIndex = j;
                  break;
                }
              }
            }
            if (targetLoopIndex == -1) {
              for (int j = 0; j < loopReqs.length; j++) {
                if (_blockMatches(name, loopReqs[j])) {
                  final slotY = _dynamicLoopY + 80.0 + (j * 78.0);
                  final isOccupied = blocks.any((b) => (b.y - slotY).abs() < 25);
                  if (!isOccupied) {
                    targetLoopIndex = j;
                    break;
                  }
                }
              }
            }
            if (targetLoopIndex == -1 && loopReqs.contains(name)) {
              targetLoopIndex = loopReqs.indexOf(name);
            }
            if (targetLoopIndex == -1) {
              for (int j = 0; j < loopReqs.length; j++) {
                if (_blockMatches(name, loopReqs[j])) {
                  targetLoopIndex = j;
                  break;
                }
              }
            }

            if (targetLoopIndex != -1) {
              final targetY = _dynamicLoopY + 80.0 + (targetLoopIndex * 78.0);
              blocks.removeWhere((b) => (b.y - targetY).abs() < 25);
              blocks.add(BlockModel(title: name, x: 72, y: targetY));
              selectedBlock = blocks.length - 1;
            } else {
              final double startY = _dynamicLoopY + 80.0 + (loopReqs.length * 78.0);
              blocks.add(BlockModel(title: name, x: 72, y: startY));
              selectedBlock = blocks.length - 1;
            }
          }
        }
      } else {
        double startY = 160;
        if (blocks.isNotEmpty) {
          startY = blocks
                  .map((b) => b.y)
                  .reduce((a, b) => a > b ? a : b) +
              _blockH + 10;
        }
        blocks.add(BlockModel(title: name, x: 260, y: startY));
        selectedBlock = blocks.length - 1;
      }
    });
    _updateLiveCircuitState();
  }

  void _deleteSelected() {
    if (selectedBlock < 0 || selectedBlock >= blocks.length) return;
    setState(() {
      blocks.removeAt(selectedBlock);
      selectedBlock = -1;
    });
    _updateLiveCircuitState();
  }

  void _clearAll() {
    setState(() {
      blocks.clear();
      selectedBlock = -1;
    });
    _updateLiveCircuitState();
  }

  /// After dragging, snap the block to attach to the nearest slot.
  void _snapBlocks() {
    if (_isSplitStage1) {
      final slotTargets = <double>[30.0, _dynamicLoopY];
      for (int i = 0; i < _setupBlockCount; i++) {
        slotTargets.add(110.0 + (i * 78.0));
      }
      for (int j = 0; j < _loopBlockCount; j++) {
        slotTargets.add(_dynamicLoopY + 80.0 + (j * 78.0));
      }

      for (final b in blocks) {
        if (b.title == 'SETUP') {
          b.x = 72;
          b.y = 30;
          continue;
        }
        if (b.title == 'LOOP') {
          b.x = 72;
          b.y = _dynamicLoopY;
          continue;
        }
        for (final targetY in slotTargets) {
          if ((b.y - targetY).abs() < 50 && (b.x - 72).abs() < 90) {
            b.x = 72;
            b.y = targetY;
            break;
          }
        }
      }
      setState(() {});
      _updateLiveCircuitState();
      return;
    }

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
    _updateLiveCircuitState();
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
        case 'READ DO VALUE':
          buf.writeln('  int doVal = digitalRead(18);');
          break;
        case 'READ AO VALUE':
          buf.writeln('  int aoVal = analogRead(34);');
          break;
        case 'SERIAL PRINT DO':
          buf.writeln('  Serial.print("DO: "); Serial.println(doVal);');
          break;
        case 'SERIAL PRINT AO':
          buf.writeln('  Serial.print("AO: "); Serial.println(aoVal);');
          break;
        case 'READ LDR AO':
          buf.writeln('  int ldrValue = analogRead(34);');
          break;
        case 'MAP LDR TO PWM':
          buf.writeln('  int pwmValue = ldrValue / 16;');
          break;
        case 'ANALOG WRITE LED':
          buf.writeln('  analogWrite(2, pwmValue);');
          break;
        case 'DELAY 10':
          buf.writeln('  delay(10);');
          break;
        case 'READ LDR1 AO':
          buf.writeln('  int aoVal = analogRead(34);');
          break;
        case 'READ LDR2 DO':
          buf.writeln('  int doVal = digitalRead(18);');
          break;
        case 'READ IR VALUE':
          buf.writeln('  int irVal = digitalRead(18);');
          break;
        case 'SERIAL PRINT IR':
          buf.writeln('  Serial.print("IR: "); Serial.println(irVal == LOW ? "DETECTED" : "CLEAR");');
          break;
        case 'READ HALL SENSOR':
          buf.writeln('  int hallState = digitalRead(26);');
          break;
        case 'SERIAL PRINT MAGNET':
          buf.writeln('  Serial.print("Magnet: "); Serial.println(hallState == LOW ? "DETECTED" : "CLEAR");');
          break;
        case 'DECLARE PREV STATE':
          buf.writeln('  int prevState = HIGH;');
          break;
        case 'DECLARE LED STATE':
          buf.writeln('  int ledState = LOW;');
          break;
        case 'READ IR CURRENT':
          buf.writeln('  int currentState = digitalRead(18);');
          break;
        case 'IF EDGE DETECTED':
          buf.writeln('  if (prevState == HIGH && currentState == LOW) {');
          break;
        case 'TOGGLE LED':
          buf.writeln('    ledState = !ledState;');
          break;
        case 'WRITE LED':
          buf.writeln('    digitalWrite(2, ledState);');
          break;
        case 'UPDATE PREV':
          buf.writeln('  prevState = currentState;');
          break;
        case 'DELAY 50':
          buf.writeln('    delay(50);');
          break;
        case 'DELAY 10':
          buf.writeln('  delay(10);');
          break;

        // ── OLED Display blocks ─────────────────────────────────────
        case 'BEGIN OLED':
          buf.writeln('  if(!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {');
          buf.writeln('    Serial.println(F("SSD1306 allocation failed"));');
          buf.writeln('    for(;;);');
          buf.writeln('  }');
          break;
        case 'CLEAR DISPLAY':
          buf.writeln('  display.clearDisplay();');
          break;
        case 'SET CURSOR 0 0':
          buf.writeln('  display.setCursor(0, 0);');
          break;
        case 'SET TEXT SIZE 2':
          buf.writeln('  display.setTextSize(2);');
          break;
        case 'PRINT HELLO':
          buf.writeln('  display.println("Hello World");');
          break;
        case 'DISPLAY':
          buf.writeln('  display.display();');
          break;
        case 'SET CURSOR 20 20':
          buf.writeln('  display.setCursor(20, 20);');
          break;
        case 'SET CURSOR 20 15':
          buf.writeln('  display.setCursor(20, 15);');
          break;
        case 'SET TEXT SIZE 3':
          buf.writeln('  display.setTextSize(3);');
          break;
        case 'READ LDR DO':
          buf.writeln('  int doVal = digitalRead(18);');
          break;
        case 'IF DO LOW':
          buf.writeln('  if (doVal == LOW) {');
          break;
        case 'PRINT DAY':
          buf.writeln('    display.println("DAY");');
          break;
        case 'PRINT NIGHT':
          buf.writeln('    display.println("NIGHT");');
          break;
        case 'READ IR OUT':
          buf.writeln('  int irVal = digitalRead(18);');
          break;
        case 'IF IR LOW':
          buf.writeln('  if (irVal == LOW) {');
          break;
        case 'PRINT STOP':
          buf.writeln('    display.println("STOP");');
          break;
        case 'PRINT SAFE':
          buf.writeln('    display.println("SAFE");');
          break;
        case 'BUZZER ON':
          buf.writeln('    digitalWrite(26, HIGH);');
          break;
        case 'BUZZER OFF':
          buf.writeln('    digitalWrite(26, LOW);');
          break;
        case 'DELAY 500':
          buf.writeln('  delay(500);');
          break;
        case 'DELAY 200':
          buf.writeln('  delay(200);');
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
          buf.writeln('  if (distance < 20) {');
          break;
        case 'TRIGGER ULTRASONIC':
          buf.writeln('  digitalWrite(5, LOW);');
          buf.writeln('  delayMicroseconds(2);');
          buf.writeln('  digitalWrite(5, HIGH);');
          buf.writeln('  delayMicroseconds(10);');
          buf.writeln('  digitalWrite(5, LOW);');
          break;
        case 'READ DISTANCE':
          buf.writeln('  long duration = pulseIn(18, HIGH);');
          buf.writeln('  long distance = duration / 58;');
          break;
        case 'SERIAL PRINT DISTANCE':
          buf.writeln('  Serial.print("Distance: ");');
          buf.writeln('  Serial.print(distance);');
          buf.writeln('  Serial.println(" cm");');
          break;
        case 'IF DISTANCE <= 30':
          buf.writeln('  if (distance <= 30) {');
          break;
        case 'OLED PRINT DISTANCE':
          buf.writeln('  display.setCursor(0, 0);');
          buf.writeln('  display.setTextSize(1);');
          buf.writeln('  display.print("Dist: ");');
          buf.writeln('  display.print(distance);');
          buf.writeln('  display.println(" cm");');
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
    if (widget.levelIndex < 0 || widget.levelIndex >= levels.length) {
      return Scaffold(
        backgroundColor: const Color(0xFF0D0D1A),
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

              // Backdrop to close palette when clicking outside
              if (_paletteOpen && !_showTutorial)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _paletteOpen = false),
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.35),
                    ),
                  ),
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
    _initPalette();
    final level = levels[widget.levelIndex];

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
                            child: Icon(Icons.close,
                                color: isPaletteCloseEnabled ? Colors.redAccent : Colors.redAccent.withValues(alpha: 0.3),
                                size: 18),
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
                requiredBlocks: _isSplitStage1
                    ? level.requiredBlocks.where((b) => b != 'SETUP' && b != 'LOOP').toList()
                    : level.requiredBlocks,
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

              // ── Block list (Randomized Order) ───────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  children: _paletteEntries!.map((entry) => _paletteBlock(entry)).toList(),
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

                // Label + hint + category tag
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.name,
                              style: TextStyle(
                                  color: isTarget ? Colors.white : Colors.white30,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: entry.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: entry.color.withValues(alpha: 0.4),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              entry.category,
                              style: TextStyle(
                                color: entry.color,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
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
    if (_isSplitStage1 && (blocks[idx].title == 'SETUP' || blocks[idx].title == 'LOOP')) {
      return;
    }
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
        _updateLiveCircuitState();
      }
    });
  }

  // ── Workspace ────────────────────────────────────────────────────

  Widget _buildWorkspace() {
    // ── LED Module Stage 1 Split View (Left: Blockcode, Right: Circuit) ──
    if (_isSplitStage1) {
      return Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: Row(
              children: [
                // Left half: Block Code Section with F-Spine and Quick Dock
                Expanded(
                  flex: 5,
                  child: _buildSplitBlockCodeSection(),
                ),

                // Center divider
                Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E38),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),

                // Right half: Connection diagram done by user with live simulation
                Expanded(
                  flex: 5,
                  child: _buildSplitCircuitSection(),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Default Full-width canvas for other levels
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
                                              color: const Color(0xFFF59E0B)
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 8,
                                              spreadRadius: 1,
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
                                                  color: const Color(0xFFF59E0B),
                                                  width: 2.0,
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

  // ── Left Side: Split Block Code Section with F-Spine & Dock ──────

    Widget _buildEmptyBlockSlot({
    required double x,
    required double y,
    Color? color,
    String? label,
    String? hint,
    VoidCallback? onTap,
  }) {
    return Positioned(
      left: x,
      top: y,
      child: IgnorePointer(
        child: Container(
          width: 220,
          height: 70,
          decoration: BoxDecoration(
            color: const Color(0xFF0E121E).withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const CustomPaint(
            size: Size(220, 70),
            painter: _DashedSlotPainter(
              color: Color(0xFF333B50),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScopeContainer({
    required double left,
    required double top,
    required double width,
    required double height,
    String? label,
    Color? color,
  }) {
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFF131722).withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF282E40),
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRowBridge({
    required double y,
    required bool isDone,
    Color? color,
  }) {
    return Positioned(
      left: 292,
      top: y + 28,
      child: IgnorePointer(
        child: CustomPaint(
          size: const Size(24, 14),
          painter: _RowBridgePainter(
            isDone: isDone,
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionPill({
    required double x,
    required double y,
    required String title,
    String? detail,
    required String stepBadge,
    Color? color,
    required bool isDone,
  }) {
    final cleanTitle = title.startsWith('• ') ? title.substring(2) : title;
    // Vertically center with 70px block slot (slot center is y + 35, pill height 52 placed at y + 9 has center y + 35)
    final double actualTop = y + 6.0;

    return Positioned(
      left: x,
      top: actualTop,
      child: IgnorePointer(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: 280,
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFF0F1E19) : const Color(0xFF141824),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDone
                  ? const Color(0xFF22C55E).withValues(alpha: 0.7)
                  : const Color(0xFF282E40),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              // Clean indicator strip
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 3.5,
                height: 28,
                decoration: BoxDecoration(
                  color: isDone
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF475569),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              // Main instruction title only - scaled to fit perfectly with NO ellipsis clipping!
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    cleanTitle,
                    style: TextStyle(
                      color: isDone ? const Color(0xFF4ADE80) : Colors.white,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Step Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                decoration: BoxDecoration(
                  color: isDone
                      ? const Color(0xFF152A20)
                      : const Color(0xFF1E2433),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: isDone
                        ? const Color(0xFF22C55E).withValues(alpha: 0.4)
                        : const Color(0xFF323B50),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  stepBadge,
                  style: TextStyle(
                    color: isDone
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFF94A3B8),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Status check / circle icon
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Icon(
                  isDone
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  key: ValueKey(isDone),
                  size: 15,
                  color: isDone
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFlowArrow({
    required double x,
    required double y,
    required bool isDone,
  }) {
    final activeColor =
        isDone ? const Color(0xFF22C55E) : const Color(0xFF475569);
    return Positioned(
      left: x + 125,
      top: y,
      child: IgnorePointer(
        child: SizedBox(
          height: 10,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              key: ValueKey(isDone),
              size: 16,
              color: activeColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRepeatBadge({
    required double x,
    required double y,
  }) {
    return Positioned(
      left: x,
      top: y,
      child: IgnorePointer(
        child: Container(
          width: 265,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
          decoration: BoxDecoration(
            color: const Color(0xFF141824),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF282E40),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.replay_rounded, size: 14, color: Color(0xFF94A3B8)),
              SizedBox(width: 8),
              Text(
                'REPEATS FOREVER ↻ (FROM STEP 1)',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 9.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSplitBlockCodeSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        double canvasW = _isLedInstructionLevel
            ? math.max(constraints.maxWidth, 615.0)
            : math.max(constraints.maxWidth, 340.0);
        double canvasH = 680;
        for (final b in blocks) {
          final right = b.x + 240;
          final bottom = b.y + _blockH + 20;
          if (right > canvasW) canvasW = right;
          if (bottom > canvasH) canvasH = bottom;
        }

        final loopDefaultY = _dynamicLoopY;

        final setupBlock = blocks.firstWhere(
          (b) => b.title == 'SETUP',
          orElse: () => BlockModel(title: 'SETUP', x: 72, y: 30),
        );
        final loopBlock = blocks.firstWhere(
          (b) => b.title == 'LOOP',
          orElse: () => BlockModel(title: 'LOOP', x: 72, y: loopDefaultY),
        );
        final double maxBlockY = blocks.map((b) => b.y).fold(250.0, math.max) + _blockH + 20;

        final List<Widget> structureElements = [];
        double calculatedSpineBottom = maxBlockY;

        if (_isLedInstructionLevel) {
          const double instructX = 316.0;

          if (widget.levelIndex == 22) {
            // ── Stage 1 Level 1: LED Connection ──
            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 530,
                height: 82,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            final inSetup = blocks.where((b) => b.y > setupBlock.y && b.y < loopBlock.y).toList();
            final hasPinSetup = inSetup.any((b) => b.title.startsWith('PIN') || b.title.contains('OUTPUT'));
            const double setupLineY = 110.0;

            if (!hasPinSetup) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: setupLineY,
                  label: 'gpio block',
                  hint: 'Define GPIO Pin Mode',
                  color: Colors.tealAccent,
                  onTap: _openPalette,
                ),
              );
            }

            structureElements.add(
              _buildRowBridge(
                y: setupLineY,
                isDone: hasPinSetup,
                color: Colors.tealAccent,
              ),
            );

            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 113,
                title: '• Configure Pin Mode',
                detail: 'Define GPIO $_activeCircuitPin (Set as OUTPUT)',
                stepBadge: 'SETUP · 1',
                color: Colors.tealAccent,
                isDone: hasPinSetup,
              ),
            );

            // ── LOOP Scope ──
            final inLoop = blocks.where((b) => b.y > loopBlock.y).toList();
            final hasHigh = inLoop.any((b) => b.title.contains('HIGH'));
            const double loopLine1Y = 274.0;

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 268,
                width: 530,
                height: 82,
                label: 'LOOP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            if (!hasHigh) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: loopLine1Y,
                  label: 'loop block-1',
                  hint: 'Make GPIO HIGH (Turn LED ON)',
                  color: Colors.cyanAccent,
                  onTap: _openPalette,
                ),
              );
            }

            structureElements.add(
              _buildRowBridge(
                y: loopLine1Y,
                isDone: hasHigh,
                color: Colors.cyanAccent,
              ),
            );

            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 277,
                title: 'Turn LED ON',
                detail: 'Make GPIO $_activeCircuitPin HIGH (Continuous Power)',
                stepBadge: 'LOOP · 1',
                color: Colors.cyanAccent,
                isDone: hasHigh,
              ),
            );

            structureElements.add(
              _buildRepeatBadge(x: instructX, y: 362),
            );

            calculatedSpineBottom = math.max(calculatedSpineBottom, 390);
          } else if (widget.levelIndex == 23 || widget.levelIndex == 0) {
            // ── Blink LED (Stage 1 Level 2 & Campaign Level 1) ──
            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 530,
                height: 82,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            final inSetup = blocks.where((b) => b.y > setupBlock.y && b.y < loopBlock.y).toList();
            final hasPinSetup = inSetup.any((b) => b.title.startsWith('PIN') || b.title.contains('OUTPUT'));
            const double setupLineY = 110.0;

            if (!hasPinSetup) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: setupLineY,
                  label: 'gpio block',
                  hint: 'Define GPIO Pin Mode',
                  color: Colors.tealAccent,
                  onTap: _openPalette,
                ),
              );
            }

            structureElements.add(
              _buildRowBridge(
                y: setupLineY,
                isDone: hasPinSetup,
                color: Colors.tealAccent,
              ),
            );

            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 113,
                title: '• Configure Pin Mode',
                detail: 'Define GPIO $_activeCircuitPin (Set as OUTPUT)',
                stepBadge: 'SETUP · 1',
                color: Colors.tealAccent,
                isDone: hasPinSetup,
              ),
            );

            // ── LOOP Scope ──
            final inLoop = blocks.where((b) => b.y > loopBlock.y).toList();
            final hasHigh = inLoop.any((b) => b.title.contains('HIGH'));
            final hasLow = inLoop.any((b) => b.title.contains('LOW'));
            final delayCount = inLoop.where((b) => b.title.startsWith('DELAY')).length;

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 268,
                width: 530,
                height: 320,
                label: 'LOOP SCOPE (INFINITE)',
                color: const Color(0xFF0284C7),
              ),
            );

            // Step 1: Make GPIO HIGH
            const double loopLine1Y = 274.0;
            if (!hasHigh) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: loopLine1Y,
                  label: 'loop block-1',
                  hint: 'Make GPIO HIGH (Turn LED ON)',
                  color: Colors.cyanAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(
              _buildRowBridge(
                y: loopLine1Y,
                isDone: hasHigh,
                color: Colors.cyanAccent,
              ),
            );
            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 277,
                title: 'Turn LED ON',
                detail: 'Make GPIO $_activeCircuitPin HIGH (Turn LED ON)',
                stepBadge: 'LOOP · 1',
                color: Colors.cyanAccent,
                isDone: hasHigh,
              ),
            );

            // Flow connector 1 -> 2
            structureElements.add(
              _buildFlowArrow(
                x: instructX,
                y: 343,
                isDone: hasHigh && delayCount >= 1,
              ),
            );

            // Step 2: Keep GPIO ON for a while
            const double loopLine2Y = 352.0;
            if (delayCount < 1) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: loopLine2Y,
                  label: 'loop block -2',
                  hint: 'Keep GPIO ON for while (Wait 1s)',
                  color: Colors.greenAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(
              _buildRowBridge(
                y: loopLine2Y,
                isDone: delayCount >= 1,
                color: Colors.greenAccent,
              ),
            );
            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 355,
                title: 'Wait 1 Second',
                detail: 'Keep GPIO ON for while (Wait 1s)',
                stepBadge: 'LOOP · 2',
                color: Colors.greenAccent,
                isDone: delayCount >= 1,
              ),
            );

            // Flow connector 2 -> 3
            structureElements.add(
              _buildFlowArrow(
                x: instructX,
                y: 421,
                isDone: delayCount >= 1 && hasLow,
              ),
            );

            // Step 3: Make GPIO LOW
            const double loopLine3Y = 430.0;
            if (!hasLow) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: loopLine3Y,
                  label: 'loop block-3',
                  hint: 'Make GPIO LOW (Turn LED OFF)',
                  color: Colors.redAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(
              _buildRowBridge(
                y: loopLine3Y,
                isDone: hasLow,
                color: Colors.redAccent,
              ),
            );
            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 433,
                title: 'Turn LED OFF',
                detail: 'Make GPIO $_activeCircuitPin LOW (Turn LED OFF)',
                stepBadge: 'LOOP · 3',
                color: Colors.redAccent,
                isDone: hasLow,
              ),
            );

            // Flow connector 3 -> 4
            structureElements.add(
              _buildFlowArrow(
                x: instructX,
                y: 499,
                isDone: hasLow && delayCount >= 2,
              ),
            );

            // Step 4: Keep GPIO LOW for a while
            const double loopLine4Y = 508.0;
            if (delayCount < 2) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: loopLine4Y,
                  label: 'loop block-n',
                  hint: 'Keep GPIO LOW for while (Wait 1s)',
                  color: Colors.greenAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(
              _buildRowBridge(
                y: loopLine4Y,
                isDone: delayCount >= 2,
                color: Colors.greenAccent,
              ),
            );
            structureElements.add(
              _buildInstructionPill(
                x: instructX,
                y: 511,
                title: 'Wait 1 Second',
                detail: 'Keep GPIO LOW for while (Wait 1s)',
                stepBadge: 'LOOP · N',
                color: Colors.greenAccent,
                isDone: delayCount >= 2,
              ),
            );

            // Loop repeat badge
            structureElements.add(
              _buildRepeatBadge(x: instructX, y: 598),
            );

            calculatedSpineBottom = math.max(calculatedSpineBottom, 620);
          } else if (widget.levelIndex == 24) {
            // ── Stage 2 Level 1: Blink 2 LEDs Simultaneously ──
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            final inSetup = blocks.where((b) => b.y > setupBlock.y && b.y < loopBlock.y).toList();
            final hasPin1 = inSetup.any((b) => _matchesPin(b.title, p1) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));
            final hasPin2 = inSetup.any((b) => _matchesPin(b.title, p2) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 530,
                height: 160,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            if (!hasPin1) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: 110,
                  label: 'setup pin $p1',
                  hint: 'Define PIN $p1 OUTPUT',
                  color: Colors.tealAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(_buildRowBridge(y: 110, isDone: hasPin1, color: Colors.tealAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX,
              y: 113,
              title: '• Configure LED 1 Pin',
              detail: 'Define PIN $p1 (Set as OUTPUT)',
              stepBadge: 'SETUP · 1',
              color: Colors.tealAccent,
              isDone: hasPin1,
            ));

            if (!hasPin2) {
              structureElements.add(
                _buildEmptyBlockSlot(
                  x: 72,
                  y: 188,
                  label: 'setup pin $p2',
                  hint: 'Define PIN $p2 OUTPUT',
                  color: Colors.tealAccent,
                  onTap: _openPalette,
                ),
              );
            }
            structureElements.add(_buildRowBridge(y: 188, isDone: hasPin2, color: Colors.tealAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX,
              y: 191,
              title: '• Configure LED 2 Pin',
              detail: 'Define PIN $p2 (Set as OUTPUT)',
              stepBadge: 'SETUP · 2',
              color: Colors.tealAccent,
              isDone: hasPin2,
            ));

            final inLoop = blocks.where((b) => b.y > loopBlock.y).toList();
            final hasHigh1 = inLoop.any((b) => _matchesPin(b.title, p1) && b.title.contains('HIGH'));
            final hasHigh2 = inLoop.any((b) => _matchesPin(b.title, p2) && b.title.contains('HIGH'));
            final hasLow1 = inLoop.any((b) => _matchesPin(b.title, p1) && b.title.contains('LOW'));
            final hasLow2 = inLoop.any((b) => _matchesPin(b.title, p2) && b.title.contains('LOW'));
            final delayCount = inLoop.where((b) => b.title.startsWith('DELAY')).length;

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 344,
                width: 530,
                height: 476,
                label: 'LOOP SCOPE (INFINITE)',
                color: const Color(0xFF0284C7),
              ),
            );

            if (!hasHigh1) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 350, label: 'loop block-1', hint: 'GPIO $p1 HIGH (LED 1 ON)', color: Colors.cyanAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 350, isDone: hasHigh1, color: Colors.cyanAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 353, title: 'Turn LED 1 ON', detail: 'Make GPIO $p1 HIGH (LED 1 ON)', stepBadge: 'LOOP · 1', color: Colors.cyanAccent, isDone: hasHigh1,
            ));
            structureElements.add(_buildFlowArrow(x: instructX, y: 419, isDone: hasHigh1 && hasHigh2));

            if (!hasHigh2) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 428, label: 'loop block-2', hint: 'GPIO $p2 HIGH (LED 2 ON)', color: Colors.cyanAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 428, isDone: hasHigh2, color: Colors.cyanAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 431, title: 'Turn LED 2 ON', detail: 'Make GPIO $p2 HIGH (LED 2 ON)', stepBadge: 'LOOP · 2', color: Colors.cyanAccent, isDone: hasHigh2,
            ));
            structureElements.add(_buildFlowArrow(x: instructX, y: 497, isDone: hasHigh2 && delayCount >= 1));

            if (delayCount < 1) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 506, label: 'loop block-3', hint: 'Keep both LEDs ON (Wait 1s)', color: Colors.greenAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 506, isDone: delayCount >= 1, color: Colors.greenAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 509, title: 'Wait 1 Second', detail: 'Keep both LEDs ON (Wait 1s)', stepBadge: 'LOOP · 3', color: Colors.greenAccent, isDone: delayCount >= 1,
            ));
            structureElements.add(_buildFlowArrow(x: instructX, y: 575, isDone: delayCount >= 1 && hasLow1));

            if (!hasLow1) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 584, label: 'loop block-4', hint: 'GPIO $p1 LOW (LED 1 OFF)', color: Colors.redAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 584, isDone: hasLow1, color: Colors.redAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 587, title: 'Turn LED 1 OFF', detail: 'Make GPIO $p1 LOW (LED 1 OFF)', stepBadge: 'LOOP · 4', color: Colors.redAccent, isDone: hasLow1,
            ));
            structureElements.add(_buildFlowArrow(x: instructX, y: 653, isDone: hasLow1 && hasLow2));

            if (!hasLow2) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 662, label: 'loop block-5', hint: 'GPIO $p2 LOW (LED 2 OFF)', color: Colors.redAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 662, isDone: hasLow2, color: Colors.redAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 665, title: 'Turn LED 2 OFF', detail: 'Make GPIO $p2 LOW (LED 2 OFF)', stepBadge: 'LOOP · 5', color: Colors.redAccent, isDone: hasLow2,
            ));
            structureElements.add(_buildFlowArrow(x: instructX, y: 731, isDone: hasLow2 && delayCount >= 2));

            if (delayCount < 2) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 740, label: 'loop block-n', hint: 'Keep both LEDs OFF (Wait 1s)', color: Colors.greenAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 740, isDone: delayCount >= 2, color: Colors.greenAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 743, title: 'Wait 1 Second', detail: 'Keep both LEDs OFF (Wait 1s)', stepBadge: 'LOOP · N', color: Colors.greenAccent, isDone: delayCount >= 2,
            ));

            structureElements.add(_buildRepeatBadge(x: instructX, y: 830));
            calculatedSpineBottom = math.max(calculatedSpineBottom, 860);
          } else if (widget.levelIndex == 25 || widget.levelIndex == 1) {
            // ── Stage 2 Level 2: Traffic Light ──
            // Strict sequence: Red is first LED, Yellow is second LED, Green is third LED.
            final pRed = _pinForRedLed;
            final pYellow = _pinForYellowLed;
            final pGreen = _pinForGreenLed;

            final inSetup = blocks.where((b) => b.y > setupBlock.y && b.y < loopBlock.y).toList();
            final hasPinRed = inSetup.any((b) => _matchesPin(b.title, pRed) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));
            final hasPinYellow = inSetup.any((b) => _matchesPin(b.title, pYellow) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));
            final hasPinGreen = inSetup.any((b) => _matchesPin(b.title, pGreen) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 530,
                height: 238,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            // 1. Red LED (First LED)
            if (!hasPinRed) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 110, label: 'red pin $pRed', hint: 'Define PIN $pRed OUTPUT', color: Colors.redAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 110, isDone: hasPinRed, color: Colors.redAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 113, title: '• Configure Red LED', detail: 'Define PIN $pRed (Set as OUTPUT)', stepBadge: 'SETUP · 1', color: Colors.redAccent, isDone: hasPinRed,
            ));

            // 2. Yellow LED (Second LED)
            if (!hasPinYellow) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 188, label: 'yellow pin $pYellow', hint: 'Define PIN $pYellow OUTPUT', color: Colors.amberAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 188, isDone: hasPinYellow, color: Colors.amberAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 191, title: '• Configure Yellow LED', detail: 'Define PIN $pYellow (Set as OUTPUT)', stepBadge: 'SETUP · 2', color: Colors.amberAccent, isDone: hasPinYellow,
            ));

            // 3. Green LED (Third LED)
            if (!hasPinGreen) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 266, label: 'green pin $pGreen', hint: 'Define PIN $pGreen OUTPUT', color: Colors.greenAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 266, isDone: hasPinGreen, color: Colors.greenAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 269, title: '• Configure Green LED', detail: 'Define PIN $pGreen (Set as OUTPUT)', stepBadge: 'SETUP · 3', color: Colors.greenAccent, isDone: hasPinGreen,
            ));

            final inLoop = blocks.where((b) => b.y > loopBlock.y).toList();
            final hasHighRed = inLoop.any((b) => _matchesPin(b.title, pRed) && b.title.contains('HIGH'));
            final hasLowRed = inLoop.any((b) => _matchesPin(b.title, pRed) && b.title.contains('LOW'));
            final hasHighYellow = inLoop.any((b) => _matchesPin(b.title, pYellow) && b.title.contains('HIGH'));
            final hasLowYellow = inLoop.any((b) => _matchesPin(b.title, pYellow) && b.title.contains('LOW'));
            final hasHighGreen = inLoop.any((b) => _matchesPin(b.title, pGreen) && b.title.contains('HIGH'));
            final hasLowGreen = inLoop.any((b) => _matchesPin(b.title, pGreen) && b.title.contains('LOW'));
            final delayCount = inLoop.where((b) => b.title.startsWith('DELAY')).length;

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 424,
                width: 530,
                height: 710,
                label: 'TRAFFIC LOOP (INFINITE)',
                color: const Color(0xFF0284C7),
              ),
            );

            // Phase 1: Red Light -> Phase 2: Yellow Light -> Phase 3: Green Light
            final trafficSteps = [
              ('Red Light ON', 'Set GPIO $pRed HIGH (Red ON)', 'GPIO $pRed HIGH', hasHighRed, Colors.redAccent, 430.0, 'LOOP · 1'),
              ('Hold Red Light', 'Wait 3000ms (3 seconds)', 'DELAY 3000', delayCount >= 1, Colors.redAccent, 508.0, 'LOOP · 2'),
              ('Red Light OFF', 'Set GPIO $pRed LOW (Red OFF)', 'GPIO $pRed LOW', hasLowRed, Colors.redAccent, 586.0, 'LOOP · 3'),
              ('Yellow Light ON', 'Set GPIO $pYellow HIGH (Yellow ON)', 'GPIO $pYellow HIGH', hasHighYellow, Colors.amberAccent, 664.0, 'LOOP · 4'),
              ('Hold Yellow Light', 'Wait 3000ms (3 seconds)', 'DELAY 3000', delayCount >= 2, Colors.amberAccent, 742.0, 'LOOP · 5'),
              ('Yellow Light OFF', 'Set GPIO $pYellow LOW (Yellow OFF)', 'GPIO $pYellow LOW', hasLowYellow, Colors.amberAccent, 820.0, 'LOOP · 6'),
              ('Green Light ON', 'Set GPIO $pGreen HIGH (Green ON)', 'GPIO $pGreen HIGH', hasHighGreen, Colors.greenAccent, 898.0, 'LOOP · 7'),
              ('Hold Green Light', 'Wait 3000ms (3 seconds)', 'DELAY 3000', delayCount >= 3, Colors.greenAccent, 976.0, 'LOOP · 8'),
              ('Green Light OFF', 'Set GPIO $pGreen LOW (Green OFF)', 'GPIO $pGreen LOW', hasLowGreen, Colors.greenAccent, 1054.0, 'LOOP · N'),
            ];

            for (int i = 0; i < trafficSteps.length; i++) {
              final s = trafficSteps[i];
              final stepY = s.$6;
              final done = s.$4;
              if (!done) {
                structureElements.add(_buildEmptyBlockSlot(
                  x: 72, y: stepY, label: s.$3.toLowerCase(), hint: s.$2, color: s.$5, onTap: _openPalette,
                ));
              }
              structureElements.add(_buildRowBridge(y: stepY, isDone: done, color: s.$5));
              structureElements.add(_buildInstructionPill(
                x: instructX, y: stepY + 3, title: s.$1, detail: s.$2, stepBadge: s.$7, color: s.$5, isDone: done,
              ));
              if (i < trafficSteps.length - 1) {
                final nextDone = trafficSteps[i + 1].$4;
                structureElements.add(_buildFlowArrow(x: instructX, y: stepY + 69, isDone: done && nextDone));
              }
            }

            structureElements.add(_buildRepeatBadge(x: instructX, y: 1144));
            calculatedSpineBottom = math.max(calculatedSpineBottom, 1170);
          } else if (widget.levelIndex == 27) {
            // ── Stage 3 Level 2: Opposite Blink ──
            final p1 = _pinForLed1;
            final p2 = _pinForLed2;
            final p3 = _pinForLed3;
            final inSetup = blocks.where((b) => b.y > setupBlock.y && b.y < loopBlock.y).toList();
            final hasPin1 = inSetup.any((b) => _matchesPin(b.title, p1) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));
            final hasPin2 = inSetup.any((b) => _matchesPin(b.title, p2) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));
            final hasPin3 = inSetup.any((b) => _matchesPin(b.title, p3) && (b.title.contains('OUTPUT') || b.title.startsWith('PIN')));

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 530,
                height: 238,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            if (!hasPin1) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 110, label: 'setup pin $p1', hint: 'Define PIN $p1 OUTPUT', color: Colors.tealAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 110, isDone: hasPin1, color: Colors.tealAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 113, title: '• Configure LED 1', detail: 'Define PIN $p1 (Set as OUTPUT)', stepBadge: 'SETUP · 1', color: Colors.tealAccent, isDone: hasPin1,
            ));

            if (!hasPin2) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 188, label: 'setup pin $p2', hint: 'Define PIN $p2 OUTPUT', color: Colors.tealAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 188, isDone: hasPin2, color: Colors.tealAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 191, title: '• Configure LED 2', detail: 'Define PIN $p2 (Set as OUTPUT)', stepBadge: 'SETUP · 2', color: Colors.tealAccent, isDone: hasPin2,
            ));

            if (!hasPin3) {
              structureElements.add(_buildEmptyBlockSlot(
                x: 72, y: 266, label: 'setup pin $p3', hint: 'Define PIN $p3 OUTPUT', color: Colors.tealAccent, onTap: _openPalette,
              ));
            }
            structureElements.add(_buildRowBridge(y: 266, isDone: hasPin3, color: Colors.tealAccent));
            structureElements.add(_buildInstructionPill(
              x: instructX, y: 269, title: '• Configure LED 3', detail: 'Define PIN $p3 (Set as OUTPUT)', stepBadge: 'SETUP · 3', color: Colors.tealAccent, isDone: hasPin3,
            ));

            final inLoop = blocks.where((b) => b.y > loopBlock.y).toList();
            final hasHigh1 = inLoop.any((b) => _matchesPin(b.title, p1) && b.title.contains('HIGH'));
            final hasHigh2 = inLoop.any((b) => _matchesPin(b.title, p2) && b.title.contains('HIGH'));
            final hasLow3 = inLoop.any((b) => _matchesPin(b.title, p3) && b.title.contains('LOW'));
            final hasLow1 = inLoop.any((b) => _matchesPin(b.title, p1) && b.title.contains('LOW'));
            final hasLow2 = inLoop.any((b) => _matchesPin(b.title, p2) && b.title.contains('LOW'));
            final hasHigh3 = inLoop.any((b) => _matchesPin(b.title, p3) && b.title.contains('HIGH'));
            final delayCount = inLoop.where((b) => b.title.startsWith('DELAY')).length;

            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 424,
                width: 530,
                height: 632,
                label: 'OPPOSITE BLINK LOOP',
                color: const Color(0xFF0284C7),
              ),
            );

            final oppositeSteps = [
              ('Turn LED 1 ON', 'Make GPIO $p1 HIGH', 'GPIO $p1 HIGH', hasHigh1, Colors.cyanAccent, 430.0, 'LOOP · 1'),
              ('Turn LED 2 ON', 'Make GPIO $p2 HIGH', 'GPIO $p2 HIGH', hasHigh2, Colors.cyanAccent, 508.0, 'LOOP · 2'),
              ('Turn LED 3 OFF', 'Make GPIO $p3 LOW', 'GPIO $p3 LOW', hasLow3, Colors.redAccent, 586.0, 'LOOP · 3'),
              ('Hold State 1', 'Wait 1000ms (1 second)', 'DELAY', delayCount >= 1, Colors.greenAccent, 664.0, 'LOOP · 4'),
              ('Turn LED 1 OFF', 'Make GPIO $p1 LOW', 'GPIO $p1 LOW', hasLow1, Colors.redAccent, 742.0, 'LOOP · 5'),
              ('Turn LED 2 OFF', 'Make GPIO $p2 LOW', 'GPIO $p2 LOW', hasLow2, Colors.redAccent, 820.0, 'LOOP · 6'),
              ('Turn LED 3 ON', 'Make GPIO $p3 HIGH', 'GPIO $p3 HIGH', hasHigh3, Colors.cyanAccent, 898.0, 'LOOP · 7'),
              ('Hold State 2', 'Wait 1000ms (1 second)', 'DELAY', delayCount >= 2, Colors.greenAccent, 976.0, 'LOOP · N'),
            ];

            for (int i = 0; i < oppositeSteps.length; i++) {
              final s = oppositeSteps[i];
              final stepY = s.$6;
              final done = s.$4;
              if (!done) {
                structureElements.add(_buildEmptyBlockSlot(
                  x: 72, y: stepY, label: s.$3.toLowerCase(), hint: s.$2, color: s.$5, onTap: _openPalette,
                ));
              }
              structureElements.add(_buildRowBridge(y: stepY, isDone: done, color: s.$5));
              structureElements.add(_buildInstructionPill(
                x: instructX, y: stepY + 3, title: s.$1, detail: s.$2, stepBadge: s.$7, color: s.$5, isDone: done,
              ));
              if (i < oppositeSteps.length - 1) {
                final nextDone = oppositeSteps[i + 1].$4;
                structureElements.add(_buildFlowArrow(x: instructX, y: stepY + 69, isDone: done && nextDone));
              }
            }

            structureElements.add(_buildRepeatBadge(x: instructX, y: 1066));
            calculatedSpineBottom = math.max(calculatedSpineBottom, 1090);
          } else {
            // ── Dynamic Structured Split-Screen Layout for All Modules ──
            final required = levels[widget.levelIndex].requiredBlocks.map(translateBlockName).toList();
            final reqLoopIdx = required.indexOf('LOOP');
            final setupReqs = (reqLoopIdx != -1)
                ? required.sublist(0, reqLoopIdx).where((b) => b != 'SETUP').toList()
                : <String>[];
            final loopReqs = (reqLoopIdx != -1)
                ? required.sublist(reqLoopIdx + 1)
                : <String>[];
            final stepDescriptions = _parseLevelStepDescriptions(widget.levelIndex);

            // 1. SETUP Scope Container
            final double setupScopeH = math.max(82.0, (setupReqs.length * 78.0) + 4.0);
            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: 104,
                width: 550,
                height: setupScopeH,
                label: 'SETUP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            // 2. SETUP Slots & Instruction Pills
            for (int i = 0; i < setupReqs.length; i++) {
              final stepNum = i + 2; // Step 1 is SETUP
              final blockName = setupReqs[i];
              final slotY = 110.0 + (i * 78.0);
              final isDone = blocks.any((b) => (b.y - slotY).abs() < 25 && _blockMatches(b.title, blockName));
              final stepInfo = stepDescriptions[stepNum];
              final rawDetail = stepInfo?.detail;
              final detail = (rawDetail != null && rawDetail.isNotEmpty)
                  ? translateBlockName(rawDetail)
                  : _blockHint(blockName);
              final title = _formatInstructionTitle(blockName, detail);
              final color = _colorForBlock(blockName);

              if (!isDone) {
                structureElements.add(
                  _buildEmptyBlockSlot(
                    x: 72,
                    y: slotY,
                    label: blockName.toLowerCase(),
                    hint: detail,
                    color: color,
                    onTap: _openPalette,
                  ),
                );
              }
              structureElements.add(_buildRowBridge(y: slotY, isDone: isDone, color: color));
              structureElements.add(
                _buildInstructionPill(
                  x: instructX,
                  y: slotY + 3,
                  title: title,
                  detail: detail,
                  stepBadge: 'SETUP · ${i + 1}',
                  color: color,
                  isDone: isDone,
                ),
              );
            }

            // 3. LOOP Scope Container
            final double loopScopeTop = loopBlock.y + 74.0;
            final double loopScopeH = math.max(82.0, (loopReqs.length * 78.0) + 8.0);
            structureElements.add(
              _buildScopeContainer(
                left: 60,
                top: loopScopeTop,
                width: 550,
                height: loopScopeH,
                label: 'LOOP SCOPE',
                color: const Color(0xFF0284C7),
              ),
            );

            // 4. LOOP Slots & Instruction Pills
            for (int j = 0; j < loopReqs.length; j++) {
              final stepNum = setupReqs.length + 2 + j + 1; // 1: SETUP, setupReqs, LOOP, then loopReqs
              final blockName = loopReqs[j];
              final slotY = loopBlock.y + 80.0 + (j * 78.0);
              final isDone = blocks.any((b) => (b.y - slotY).abs() < 25 && _blockMatches(b.title, blockName));
              final stepInfo = stepDescriptions[stepNum];
              final rawDetail = stepInfo?.detail;
              final detail = (rawDetail != null && rawDetail.isNotEmpty)
                  ? translateBlockName(rawDetail)
                  : _blockHint(blockName);
              final title = _formatInstructionTitle(blockName, detail);
              final color = _colorForBlock(blockName);
              final stepBadge = (j == loopReqs.length - 1) ? 'LOOP · N' : 'LOOP · ${j + 1}';

              if (!isDone) {
                structureElements.add(
                  _buildEmptyBlockSlot(
                    x: 72,
                    y: slotY,
                    label: blockName.toLowerCase(),
                    hint: detail,
                    color: color,
                    onTap: _openPalette,
                  ),
                );
              }
              structureElements.add(_buildRowBridge(y: slotY, isDone: isDone, color: color));
              structureElements.add(
                _buildInstructionPill(
                  x: instructX,
                  y: slotY + 3,
                  title: title,
                  detail: detail,
                  stepBadge: stepBadge,
                  color: color,
                  isDone: isDone,
                ),
              );

              // Flow arrow to next loop step
              if (j < loopReqs.length - 1) {
                final nextSlotY = loopBlock.y + 80.0 + ((j + 1) * 78.0);
                final nextDone = blocks.any((b) => (b.y - nextSlotY).abs() < 25 && _blockMatches(b.title, loopReqs[j + 1]));
                structureElements.add(
                  _buildFlowArrow(
                    x: instructX,
                    y: slotY + 69,
                    isDone: isDone && nextDone,
                  ),
                );
              }
            }

            // 5. Repeat badge at the bottom of LOOP
            final double lastLoopSlotY = loopBlock.y + 80.0 + (math.max(0, loopReqs.length - 1) * 78.0);
            structureElements.add(
              _buildRepeatBadge(
                x: instructX,
                y: lastLoopSlotY + 85,
              ),
            );
            calculatedSpineBottom = math.max(calculatedSpineBottom, lastLoopSlotY + 115);
          }
        }

        if (calculatedSpineBottom + 70 > canvasH) {
          canvasH = calculatedSpineBottom + 70;
        }

        return Column(
          children: [
            // Sub-header for left panel
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF131424),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF232438), width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.code_rounded, color: Color(0xFF94A3B8), size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'BLOCK CODE SECTION',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  // Add Block button to open drawer
                  ElevatedButton.icon(
                    key: _paletteOpenKey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E2536),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF38435C), width: 1.2),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: const Size(0, 30),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16, color: Colors.white70),
                    label: const Text(
                      'ADD BLOCK',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 0.8,
                      ),
                    ),
                    onPressed: _openPalette,
                  ),
                  const SizedBox(width: 8),
                  // Reset button
                  IconButton(
                    key: _clearKey,
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white60, size: 20),
                    tooltip: 'Reset to SETUP & LOOP',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: _resetToDefaultBlocks,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${blocks.length} Blocks Placed',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),

            // Scrollable canvas with F-Spine and blocks
            Expanded(
              child: Scrollbar(
                controller: _verticalScrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _verticalScrollController,
                  scrollDirection: Axis.vertical,
                  physics: _isDraggingBlock ? const NeverScrollableScrollPhysics() : null,
                  child: Scrollbar(
                    controller: _horizontalScrollController,
                    thumbVisibility: true,
                    notificationPredicate: (notif) => notif.depth == 1 || notif.metrics.axis == Axis.horizontal,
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

                            // The F-Spine connecting SETUP and LOOP
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _FSpinePainter(
                                  spineX: 42,
                                  setupY: setupBlock.y,
                                  loopY: loopBlock.y,
                                  spineBottom: math.max(calculatedSpineBottom, loopBlock.y + 120),
                                ),
                              ),
                            ),

                            // Scope containers, bridges, instructions and empty block slots
                            ...structureElements,

                            // Blocks
                            ...blocks.asMap().entries.map((entry) {
                              final int idx = entry.key;
                              final BlockModel block = entry.value;

                              return Positioned(
                                left: block.x,
                                top: block.y,
                                child: Listener(
                                  onPointerDown: (_) => setState(() => _isDraggingBlock = true),
                                  onPointerUp: (_) => setState(() => _isDraggingBlock = false),
                                  onPointerCancel: (_) => setState(() => _isDraggingBlock = false),
                                  child: GestureDetector(
                                    onTapUp: (details) {
                                      setState(() => selectedBlock = idx);
                                      _showBlockContextMenu(context, details.globalPosition, idx);
                                    },
                                    onPanUpdate: (d) {
                                      if (_isSplitStage1 && (block.title == 'SETUP' || block.title == 'LOOP')) {
                                        return;
                                      }
                                      setState(() {
                                        block.x += d.delta.dx;
                                        block.y += d.delta.dy;
                                      });
                                    },
                                    onPanEnd: (_) => _snapBlocks(),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 120),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: selectedBlock == idx
                                            ? [
                                                BoxShadow(
                                                  color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                                                  blurRadius: 8,
                                                  spreadRadius: 1,
                                                ),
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
                                                    borderRadius: BorderRadius.circular(12),
                                                    border: Border.all(
                                                      color: Colors.yellowAccent,
                                                      width: 2.0,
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
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
  
  Widget _buildSplitCircuitSection() {
    final baseEsp32 = widget.esp32Pos ?? const Offset(80, 80);

    return Container(
      color: const Color(0xFF090A14),
      child: Column(
        children: [
          // Header bar
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF131424),
              border: Border(
                bottom: BorderSide(color: Color(0xFF232438), width: 1.5),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.memory_rounded, color: Colors.cyanAccent, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'CONNECTION DIAGRAM',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                // Live status pill
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isLoopCycling
                        ? Colors.cyanAccent.withValues(alpha: 0.2)
                        : _liveLedOn
                            ? Colors.greenAccent.withValues(alpha: 0.2)
                            : Colors.white10,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isLoopCycling
                          ? Colors.cyanAccent
                          : _liveLedOn
                              ? Colors.greenAccent
                              : Colors.white24,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isLoopCycling
                              ? Colors.cyanAccent
                              : _liveLedOn
                                  ? Colors.greenAccent
                                  : Colors.white38,
                          boxShadow: (_liveLedOn || _isLoopCycling)
                              ? [
                                  BoxShadow(
                                    color: (_isLoopCycling ? Colors.cyanAccent : Colors.greenAccent)
                                        .withValues(alpha: 0.8),
                                    blurRadius: 6,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isLoopCycling
                            ? '⚡ BLINKING LOOP'
                            : _liveLedOn
                                ? '● LED: HIGH (ON)'
                                : '○ LED: LOW (OFF)',
                        style: TextStyle(
                          color: _isLoopCycling
                              ? Colors.cyanAccent
                              : _liveLedOn
                                  ? Colors.greenAccent
                                  : Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main canvas preview area with auto-fit bounds
          Expanded(
            child: LayoutBuilder(
              builder: (context, boxConstraints) {
                // Calculate bounding box of board and components
                double minX = baseEsp32.dx;
                double minY = baseEsp32.dy;
                double maxX = baseEsp32.dx + 260;
                double maxY = baseEsp32.dy + 430;

                for (final comp in widget.components) {
                  final sz = componentSize(comp.name);
                  if (comp.position.dx < minX) minX = comp.position.dx;
                  if (comp.position.dy < minY) minY = comp.position.dy;
                  if (comp.position.dx + sz.width > maxX) maxX = comp.position.dx + sz.width;
                  if (comp.position.dy + sz.height > maxY) maxY = comp.position.dy + sz.height;
                }

                final double contentW = (maxX - minX) + 80;
                final double contentH = (maxY - minY) + 80;
                final double fitScale = math.min(
                  (boxConstraints.maxWidth - 40) / contentW,
                  (boxConstraints.maxHeight - 60) / contentH,
                ).clamp(0.40, 1.0);

                final double offsetX = (boxConstraints.maxWidth - contentW * fitScale) / 2 - minX * fitScale + 40 * fitScale;
                final double offsetY = (boxConstraints.maxHeight - contentH * fitScale) / 2 - minY * fitScale + 25 * fitScale;

                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    // Grid background
                    const Positioned.fill(
                      child: WorkspaceGrid(scale: 0.8),
                    ),

                    // Transformed circuit elements
                    Positioned.fill(
                      child: Transform(
                        transform: Matrix4.identity()
                          ..translate(offsetX, offsetY)
                          ..scale(fitScale),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Wires
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: WirePainter(
                                    wires: widget.wires,
                                    esp32Pos: baseEsp32,
                                    components: widget.components,
                                  ),
                                ),
                              ),
                            ),

                            // ESP32 Board
                            Positioned(
                              left: baseEsp32.dx,
                              top: baseEsp32.dy,
                              child: IgnorePointer(
                                child: ESP32BoardWidget(
                                  onPinSelected: (_, __, ___) {},
                                  activePin: _liveLedOn && _activeHighPins.isNotEmpty
                                      ? _activeHighPins.first
                                      : null,
                                  activePins: _liveLedOn && _activeHighPins.isNotEmpty
                                      ? _activeHighPins
                                      : null,
                                ),
                              ),
                            ),

                            // Components
                            ...widget.components.map((comp) {
                              final sz = componentSize(comp.name);
                              final double containerW = (comp.rotation % 180 == 90) ? sz.height : sz.width;
                              final double containerH = (comp.rotation % 180 == 90) ? sz.width : sz.height;
                              final bool isLed = comp.name.toUpperCase().contains('LED');
                              bool isCompLedOn = false;
                              if (isLed) {
                                final connectedPin = CircuitValidator.findConnectedPin(
                                  widget.wires,
                                  widget.components,
                                  comp.name,
                                  'A',
                                ) ?? CircuitValidator.findConnectedPin(
                                  widget.wires,
                                  widget.components,
                                  comp.name,
                                  'B',
                                );
                                if (connectedPin != null) {
                                  isCompLedOn = _liveLedOn && _activeHighPins.contains(connectedPin);
                                } else {
                                  isCompLedOn = _liveLedOn;
                                }
                              }

                              Color primaryGlow = Colors.yellowAccent;
                              Color secondaryGlow = Colors.orangeAccent;
                              if (comp.name.toUpperCase().contains('RED') ||
                                  comp.name.toUpperCase() == 'LED' ||
                                  comp.name.toUpperCase().startsWith('LED')) {
                                primaryGlow = Colors.redAccent;
                                secondaryGlow = Colors.orangeAccent;
                              } else if (comp.name.toUpperCase().contains('GREEN')) {
                                primaryGlow = Colors.greenAccent;
                                secondaryGlow = Colors.tealAccent;
                              } else if (comp.name.toUpperCase().contains('YELLOW')) {
                                primaryGlow = Colors.amberAccent;
                                secondaryGlow = Colors.orangeAccent;
                              }

                              return Positioned(
                                left: comp.position.dx - (containerW - sz.width) / 2,
                                top: comp.position.dy - (containerH - sz.height) / 2,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    IgnorePointer(
                                      child: ComponentWidget(
                                        name: comp.name,
                                        selected: false,
                                        rotation: comp.rotation,
                                        flipped: comp.flipped,
                                      ),
                                    ),
                                    // Radiant LED Glow Effect when ON!
                                    if (isLed && isCompLedOn)
                                      Positioned(
                                        left: containerW / 2 - 28,
                                        top: containerH / 2 - 28,
                                        child: IgnorePointer(
                                          child: Container(
                                            width: 56,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: RadialGradient(
                                                colors: [
                                                  Colors.white.withValues(alpha: 0.95),
                                                  primaryGlow.withValues(alpha: 0.8),
                                                  secondaryGlow.withValues(alpha: 0.4),
                                                  Colors.transparent,
                                                ],
                                                stops: const [0.0, 0.35, 0.65, 1.0],
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: primaryGlow.withValues(alpha: 0.6),
                                                  blurRadius: 28,
                                                  spreadRadius: 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),

                    // Bottom info banner
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF121324).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isLoopCycling
                                ? Colors.cyanAccent.withValues(alpha: 0.5)
                                : _liveLedOn
                                    ? Colors.greenAccent.withValues(alpha: 0.4)
                                    : Colors.white12,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isLoopCycling
                                  ? Icons.autorenew_rounded
                                  : _liveLedOn
                                      ? Icons.lightbulb_rounded
                                      : Icons.lightbulb_outline_rounded,
                              color: _isLoopCycling
                                  ? Colors.cyanAccent
                                  : _liveLedOn
                                      ? Colors.amberAccent
                                      : Colors.white54,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _liveStatusMessage,
                                style: TextStyle(
                                  color: _isLoopCycling
                                      ? Colors.cyanAccent
                                      : _liveLedOn
                                          ? Colors.white
                                          : Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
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

                if (_isSplitStage1) ...[
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purpleAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      levels[widget.levelIndex].title,
                      style: const TextStyle(color: Colors.purpleAccent, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],

                const Spacer(),
                if (_isSplitStage1) ...[
                  ElevatedButton.icon(
                    key: _runLevelKey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('RUN CODE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: blocks.isNotEmpty ? _onRunPressed : null,
                  ),
                  const SizedBox(width: 12),
                ],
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
                             _openPalette();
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
      case 'READ DO VALUE':       return 'doVal = digitalRead(18) — read LDR digital threshold (HIGH=dark / LOW=light)';
      case 'READ AO VALUE':       return 'aoVal = analogRead(34) — read LDR analog light level (0–4095)';
      case 'SERIAL PRINT DO':     return 'Serial.println(doVal) — print digital LDR state to Serial Monitor';
      case 'SERIAL PRINT AO':     return 'Serial.println(aoVal) — print analog LDR value to Serial Monitor';
      case 'READ LDR AO':         return 'ldrValue = analogRead(34) — read raw light level (0–4095)';
      case 'MAP LDR TO PWM':      return 'pwmValue = ldrValue / 16 — scale 12-bit (0–4095) to 8-bit (0–255)';
      case 'ANALOG WRITE LED':    return 'analogWrite(2, pwmValue) — set LED brightness via PWM';
      case 'DELAY 10':            return 'delay(10) — wait 10 ms for stability';
      case 'READ LDR1 AO':        return 'aoVal = analogRead(34) — read LDR Sensor 1 analog value (0–4095)';
      case 'READ LDR2 DO':        return 'doVal = digitalRead(18) — read LDR Sensor 2 digital state (HIGH/LOW)';
      case 'DELAY 100':           return 'delay(100) — wait 100 ms between readings';
      case 'READ IR VALUE':       return 'irVal = digitalRead(18) — LOW = object detected, HIGH = no object';
      case 'SERIAL PRINT IR':     return 'Serial.println(irVal) — print IR sensor state to Serial Monitor';
      case 'DECLARE PREV STATE':  return 'int prevState = HIGH — remember previous IR sensor state';
      case 'DECLARE LED STATE':   return 'int ledState = LOW — track LED on/off state (LOW=off, HIGH=on)';
      case 'READ IR CURRENT':     return 'int currentState = digitalRead(18) — read current IR output';
      case 'IF EDGE DETECTED':    return 'if (prevState == HIGH && currentState == LOW) — hand just detected';
      case 'TOGGLE LED':          return 'ledState = !ledState — flip LED state (ON→OFF or OFF→ON)';
      case 'WRITE LED':           return 'digitalWrite(2, ledState) — update LED to new state';
      case 'UPDATE PREV':         return 'prevState = currentState — save current state for next loop';
      case 'DELAY 50':            return 'delay(50) — debounce delay after toggle';
      case 'DELAY 10':            return 'delay(10) — short loop delay for responsiveness';

      // ── OLED Display blocks ─────────────────────────────────────────────
      case 'BEGIN OLED':          return 'display.begin(SSD1306_SWITCHCAPVCC, 0x3C) — initialize I2C OLED at address 0x3C';
      case 'CLEAR DISPLAY':       return 'display.clearDisplay() — clear screen buffer';
      case 'SET CURSOR 0 0':      return 'display.setCursor(0, 0) — set text cursor to top-left corner';
      case 'SET TEXT SIZE 2':     return 'display.setTextSize(2) — set text to 2x normal size';
      case 'PRINT HELLO':         return 'display.println("Hello World") — print text to buffer';
      case 'DISPLAY':             return 'display.display() — show buffer on screen';
      case 'SET CURSOR 20 20':    return 'display.setCursor(20, 20) — position text at (20, 20)';
      case 'SET TEXT SIZE 3':     return 'display.setTextSize(3) — set text to 3x normal size';
      case 'READ LDR DO':         return 'doVal = digitalRead(18) — read LDR digital output (HIGH/LOW)';
      case 'IF DO LOW':           return 'if (doVal == LOW) — light detected (day)';
      case 'PRINT DAY':           return 'display.println("DAY") — show DAY on screen';
      case 'PRINT NIGHT':         return 'display.println("NIGHT") — show NIGHT on screen';
      case 'SET CURSOR 20 15':    return 'display.setCursor(20, 15) — position text at (20, 15)';
      case 'READ IR OUT':         return 'irVal = digitalRead(18) — read IR sensor state';
      case 'IF IR LOW':           return 'if (irVal == LOW) — object detected (too close)';
      case 'PRINT STOP':          return 'display.println("STOP") — show STOP warning';
      case 'PRINT SAFE':          return 'display.println("SAFE") — show SAFE message';
      case 'BUZZER ON':           return 'digitalWrite(26, HIGH) — turn buzzer ON';
      case 'BUZZER OFF':          return 'digitalWrite(26, LOW) — turn buzzer OFF';
      case 'DELAY 500':           return 'delay(500) — wait 500 ms';
      case 'DELAY 200':           return 'delay(200) — wait 200 ms';
      
      case 'OLED PRINT VOLTAGE':   return 'Display battery voltage on the OLED screen';
      case 'IF DISTANCE <= 30':    return 'if (distance <= 30) — check if car is within 30 cm';
      case 'IF DISTANCE < 20':     return 'if (distance < 20) — object detected on conveyor belt';
      case 'TRIGGER ULTRASONIC':   return 'digitalWrite TRIG HIGH for 10 µs to fire sound burst';
      case 'READ DISTANCE':        return 'duration = pulseIn(18, HIGH) — measure echo time';
      case 'OLED PRINT DISTANCE': return 'display.print("Dist: ") — show measured distance on OLED';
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
      case 'READ HALL SENSOR':    return 'hallState = digitalRead(26) — read magnetic sensor state';
      case 'SERIAL PRINT MAGNET': return 'Serial.println(hallState == LOW ? "DETECTED" : "CLEAR")';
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

// ── Dashed Slot Painter (pure drop-zone border for placing blockcodes) ────
class _DashedSlotPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;
  final double radius;

  const _DashedSlotPainter({
    required this.color,
    this.strokeWidth = 1.3,
    this.dashWidth = 5.0,
    this.dashSpace = 4.0,
    this.radius = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final dashedPath = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final length = (distance + dashWidth < metric.length)
            ? dashWidth
            : metric.length - distance;
        dashedPath.addPath(
            metric.extractPath(distance, distance + length), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }
    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(_DashedSlotPainter old) => old.color != color;
}

// ── Row Bridge Painter (connects block slot to instruction pill) ───────────
class _RowBridgePainter extends CustomPainter {
  final bool isDone;

  const _RowBridgePainter({this.isDone = false, Color? color});

  @override
  void paint(Canvas canvas, Size size) {
    final activeColor =
        isDone ? const Color(0xFF22C55E) : const Color(0xFF475266);
    final double midY = size.height / 2;

    final linePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, midY), Offset(size.width - 4, midY), linePaint);

    final arrowPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;
    final arrowPath = Path()
      ..moveTo(size.width, midY)
      ..lineTo(size.width - 4.5, midY - 3)
      ..lineTo(size.width - 4.5, midY + 3)
      ..close();
    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(_RowBridgePainter old) => old.isDone != isDone;
}

// ── F-Spine painter (connecting SETUP and LOOP as in Image 2) ─────────────
class _FSpinePainter extends CustomPainter {
  final double spineX;
  final double setupY;
  final double loopY;
  final double spineBottom;

  const _FSpinePainter({
    required this.spineX,
    required this.setupY,
    required this.loopY,
    required this.spineBottom,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const Color spineColor = Colors.orange;

    // Outer warm glow matching the block code (optimized)
    final glowPaint = Paint()
      ..color = spineColor.withValues(alpha: 0.22)
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    // Main spine core - bold & thick
    final spinePaint = Paint()
      ..color = spineColor
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    // Branch arms connecting to SETUP & LOOP blocks
    final armPaint = Paint()
      ..color = spineColor
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    // Subtle docking pips for child blocks
    final dockPaint = Paint()
      ..color = spineColor.withValues(alpha: 0.6)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final double topY = setupY - 12;
    final double botY = spineBottom;
    final double setupCenterY = setupY + 35;
    final double loopCenterY = loopY + 35;
    final double armEndX = spineX + 38;

    // Draw glow
    canvas.drawLine(Offset(spineX, topY), Offset(spineX, botY), glowPaint);
    canvas.drawLine(Offset(spineX, setupCenterY), Offset(armEndX, setupCenterY), glowPaint);
    canvas.drawLine(Offset(spineX, loopCenterY), Offset(armEndX, loopCenterY), glowPaint);

    // Draw main backbone
    canvas.drawLine(Offset(spineX, topY), Offset(spineX, botY), spinePaint);

    // Draw setup arm directly into block center
    canvas.drawLine(Offset(spineX, setupCenterY), Offset(armEndX, setupCenterY), armPaint);

    // Draw loop arm directly into block center
    canvas.drawLine(Offset(spineX, loopCenterY), Offset(armEndX, loopCenterY), armPaint);

    // Draw docking pips alongside child blocks, avoiding any arm overlap
    for (final childY in [145.0, 223.0, 301.0, 465.0, 543.0, 621.0, 699.0, 777.0, 855.0, 933.0, 1011.0, 1089.0]) {
      if (childY < botY && (childY - setupCenterY).abs() > 25 && (childY - loopCenterY).abs() > 25) {
        canvas.drawLine(Offset(spineX + 8, childY), Offset(spineX + 26, childY), dockPaint);
        canvas.drawCircle(Offset(spineX + 26, childY), 3.0, dockPaint);
      }
    }

    // Dot indicators at spine joints
    final Paint dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.95);
    canvas.drawCircle(Offset(spineX, setupCenterY), 6.5, dotPaint);
    canvas.drawCircle(Offset(spineX, loopCenterY), 6.5, dotPaint);

    // Bottom loop terminal node with outer glow
    canvas.drawCircle(Offset(spineX, botY), 7.0, spinePaint);
    canvas.drawCircle(Offset(spineX, botY), 4.0, dotPaint);
  }

  @override
  bool shouldRepaint(_FSpinePainter old) =>
      old.spineX != spineX ||
      old.setupY != setupY ||
      old.loopY != loopY ||
      old.spineBottom != spineBottom;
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
