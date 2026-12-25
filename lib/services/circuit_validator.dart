import 'dart:ui';
import '../models/wire_model.dart';
import '../models/component_model.dart';
import '../models/level_model.dart';
import '../models/esp32_pin_model.dart';
import '../data/esp32_pins_data.dart';

class CircuitValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> hints;

  const CircuitValidationResult({
    required this.isValid,
    required this.errors,
    required this.hints,
  });
}

class CircuitValidator {
  static CircuitValidationResult validate({
    required LevelModel level,
    required List<CircuitComponent> components,
    required List<WireModel> wires,
  }) {
    final errors = <String>[];
    final hints  = <String>[];

    // 1. Component presence
    final placed = components.map((c) => c.name.toUpperCase()).toList();
    for (final req in level.requiredComponents) {
      if (!placed.contains(req.toUpperCase())) {
        errors.add('Missing component: $req');
        hints.add('Add a $req from the component panel.');
      }
    }
    if (errors.isNotEmpty) {
      return CircuitValidationResult(isValid: false, errors: errors, hints: hints);
    }

    // 2. Connections validation
    final nonGpio = {'3V3', '3.3V', 'GND', 'VIN', 'EN'};
    for (final req in level.requiredConnections) {
      if (req.esp32Pin != null) {
        final reqPin = req.esp32Pin!;
        if (nonGpio.contains(reqPin)) {
          final bool connected = _espToComp(
            wires: wires,
            components: components,
            esp32Pin: reqPin,
            toName: req.componentName,
            toTerminal: req.terminal,
          );
          if (!connected) {
            errors.add('Missing connection: ${req.description}');
            hints.add('Wire ${req.description} to complete the circuit.');
          }
        } else {
          final actualPin = _findConnectedPin(wires, components, req.componentName, req.terminal);
          if (actualPin == null) {
            errors.add('Missing connection: ${req.description}');
            hints.add('Connect ${req.componentName} (${req.terminal}) to a control GPIO pin.');
          } else if (nonGpio.contains(actualPin)) {
            errors.add('Wrong connection: ${req.description} (Cannot connect to power/ground pin $actualPin).');
            hints.add('Wire it to a control GPIO pin instead.');
          } else {
            final pinNo = _resolvePinNumber(actualPin);
            final requiredCap = _getRequiredCapabilityForPin(wires, components, actualPin);
            
            final inputOnly = {'34', '35', '36', '39'};
            // Build the ADC-capable pin set from the board definition
            // so any GPIO marked with PinCapability.adc is accepted.
            final adcPins = esp32Pins
                .where((p) => p.capabilities.contains(PinCapability.adc))
                .map((p) => _resolvePinNumber(p.name))
                .toSet();

            if (requiredCap == PinCapability.adc) {
              if (!adcPins.contains(pinNo)) {
                errors.add('Wrong connection: Pin $actualPin is not an Analog/ADC input pin.');
                hints.add('Connect to one of the dedicated analog input pins: 25, 26, 27, 32, or 33.');
              }
            } else if (requiredCap == PinCapability.digitalOutput || requiredCap == PinCapability.pwm) {
              if (inputOnly.contains(pinNo)) {
                errors.add('Wrong connection: Pin $actualPin is input-only and cannot power an output. Connect ${req.componentName.toLowerCase()} to a digital output GPIO pin (e.g., GPIO 2, 4, 18, 19, 21, 22).');
                hints.add('Pin 34, 35, 36, and 39 are input-only on the ESP32. Move the wire to an output-capable GPIO pin.');
              }
            }
          }
        }
      } else if (req.fromComponentName != null) {
        if (level.level == 22 && req.fromComponentName!.toUpperCase().contains('LDR') && req.componentName.toUpperCase().contains('CD4051')) {
          continue;
        }
        final bool connected = _compToComp(
          wires: wires,
          components: components,
          fromName: req.fromComponentName!,
          fromTerminal: req.fromTerminal!,
          toName: req.componentName,
          toTerminal: req.terminal,
        );
        if (!connected) {
          errors.add('Missing connection: ${req.description}');
          hints.add('Wire ${req.description} to complete the current loop.');
        }
      }
    }
    // Check that all resistors have connections on both terminals if they are connected
    for (final comp in components) {
      if (comp.name.toUpperCase().contains('RESISTOR')) {
        final connectedTerminals = <String>{};
        for (final w in wires) {
          if (w.startAnchor.type == AnchorType.componentTerminal && w.startAnchor.componentId == comp.id) {
            connectedTerminals.add(w.startAnchor.terminalName ?? '');
          }
          if (w.endAnchor.type == AnchorType.componentTerminal && w.endAnchor.componentId == comp.id) {
            connectedTerminals.add(w.endAnchor.terminalName ?? '');
          }
        }
        if (connectedTerminals.isNotEmpty && (connectedTerminals.length < 2 || !connectedTerminals.contains('A') || !connectedTerminals.contains('B'))) {
          errors.add('Wrong connection: ${comp.name} is not connected properly. Both terminals (A and B) must be used.');
          hints.add('Ensure you wire one connection to terminal A and the other to terminal B of ${comp.name}.');
        }
      }
    }

    // Check that every flexible-GPIO required connection resolves to a DISTINCT pin.
    // This catches cases like wiring two LEDs to the same GPIO, which makes the
    // block-code palette show only one pin block instead of two.
    {
      final seenActualPins = <String, String>{}; // actualPin → reqPin that claimed it first
      for (final req in level.requiredConnections) {
        if (req.esp32Pin == null || nonGpio.contains(req.esp32Pin)) continue;
        final reqPin = req.esp32Pin!;
        final actualPin = _findConnectedPin(wires, components, req.componentName, req.terminal);
        if (actualPin == null || nonGpio.contains(actualPin)) continue;
        if (seenActualPins.containsKey(actualPin) && seenActualPins[actualPin] != reqPin) {
          errors.add(
            'Wrong connection: ${req.componentName} and another component are both connected '
            'to pin $actualPin. Each component needs its own separate GPIO pin.',
          );
          hints.add(
            'Use a different digital GPIO for ${req.componentName}. '
            'Each LED chain must be on its own unique pin.',
          );
        } else {
          seenActualPins[actualPin] = reqPin;
        }
      }
    }

    if (level.level == 22) {
      // Custom validation for Level 22 LDR to MUX connections (allow any LDR in any order)
      final muxComp = components.firstWhere((c) => c.name.toUpperCase().contains('CD4051'), orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
      if (muxComp.id != -1) {
        final connectedLdrIds = <int>{};
        final channels = ['Y0', 'Y1', 'Y2', 'Y3'];
        final missingChannels = <String>[];
        
        for (final chan in channels) {
          int? connectedLdrId;
          for (final w in wires) {
            final a = w.startAnchor;
            final b = w.endAnchor;
            if (a.type == AnchorType.componentTerminal && b.type == AnchorType.componentTerminal) {
              if (a.componentId == muxComp.id && a.terminalName == chan) {
                final otherComp = components.firstWhere((c) => c.id == b.componentId, orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
                if (otherComp.id != -1 && otherComp.name.toUpperCase().contains('LDR') && b.terminalName == 'AO') {
                  connectedLdrId = otherComp.id;
                }
              }
              if (b.componentId == muxComp.id && b.terminalName == chan) {
                final otherComp = components.firstWhere((c) => c.id == a.componentId, orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
                if (otherComp.id != -1 && otherComp.name.toUpperCase().contains('LDR') && a.terminalName == 'AO') {
                  connectedLdrId = otherComp.id;
                }
              }
            }
          }
          if (connectedLdrId == null) {
            missingChannels.add(chan);
          } else {
            connectedLdrIds.add(connectedLdrId);
          }
        }
        
        if (missingChannels.isNotEmpty) {
          for (final chan in missingChannels) {
            errors.add('Missing connection: An LDR (AO) must be connected to MUX ($chan)');
            hints.add('Connect an available LDR sensor\'s AO pin to the MUX $chan terminal.');
          }
        } else if (connectedLdrIds.length < 4) {
          errors.add('Wrong connection: Each MUX channel (Y0-Y3) must be connected to a different LDR sensor.');
          hints.add('Ensure you don\'t connect the same LDR sensor to multiple MUX channels.');
        }
      }
    }

    return CircuitValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      hints: hints,
    );
  }

  static Map<String, String> getConnectedPinMap({
    required LevelModel level,
    required List<CircuitComponent> components,
    required List<WireModel> wires,
  }) {
    final pinMap = <String, String>{};
    final nonGpio = {'3V3', '3.3V', 'GND', 'VIN', 'EN'};

    for (final req in level.requiredConnections) {
      if (req.esp32Pin == null || nonGpio.contains(req.esp32Pin)) continue;
      final reqPin = req.esp32Pin!;
      final actualPin = _findConnectedPin(wires, components, req.componentName, req.terminal);
      if (actualPin != null && !nonGpio.contains(actualPin)) {
        pinMap[reqPin] = actualPin;
      }
    }
    return pinMap;
  }

  static String getDisplayDescription({
    required LevelModel level,
    required List<CircuitComponent> components,
    required List<WireModel> wires,
  }) {
    final cleanLines = <String>[];
    for (final line in level.description.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('•') || trimmed.contains('→') || trimmed.contains('  →') || trimmed.endsWith(':')) {
        continue;
      }
      cleanLines.add(line);
    }
    final collapsedLines = <String>[];
    bool lastWasEmpty = false;
    for (final line in cleanLines) {
      if (line.trim().isEmpty) {
        if (!lastWasEmpty) {
          collapsedLines.add(line);
          lastWasEmpty = true;
        }
      } else {
        collapsedLines.add(line);
        lastWasEmpty = false;
      }
    }
    String desc = collapsedLines.join('\n').trim();

    final nonGpio = {'3V3', '3.3V', 'GND', 'VIN', 'EN'};
    for (final req in level.requiredConnections) {
      if (req.esp32Pin == null || nonGpio.contains(req.esp32Pin)) continue;
      final reqPin = req.esp32Pin!;

      final cap = _getExpectedCapabilityForConnection(level, req);
      final capStr = cap != null ? _capabilityToName(cap) : 'GPIO';
      final article = (capStr.startsWith('a') || capStr.startsWith('e') || capStr.startsWith('i') || capStr.startsWith('o') || capStr.startsWith('u')) ? 'an' : 'a';

      desc = desc
          .replaceAll('GPIO $reqPin', '$article $capStr GPIO')
          .replaceAll('PIN $reqPin', '$article $capStr GPIO')
          .replaceAll('Pin $reqPin', '$article $capStr pin');
    }
    return desc;
  }

  static String getDisplayBlockDescription({
    required LevelModel level,
    required List<CircuitComponent> components,
    required List<WireModel> wires,
  }) {
    String desc = level.blockCodeDescription;
    final nonGpio = {'3V3', '3.3V', 'GND', 'VIN', 'EN'};

    for (final req in level.requiredConnections) {
      if (req.esp32Pin == null || nonGpio.contains(req.esp32Pin)) continue;
      final reqPin = req.esp32Pin!;

      final cap = _getExpectedCapabilityForConnection(level, req);
      final capStr = cap != null ? _capabilityToName(cap) : 'GPIO';
      final article = (capStr.startsWith('a') || capStr.startsWith('e') || capStr.startsWith('i') || capStr.startsWith('o') || capStr.startsWith('u')) ? 'an' : 'a';

      desc = desc
          .replaceAll('GPIO $reqPin', '$article $capStr GPIO')
          .replaceAll('PIN $reqPin', '$article $capStr GPIO')
          .replaceAll('Pin $reqPin', '$article $capStr pin');
    }
    return desc;
  }

  static String _resolvePinNumber(String pinName) {
    switch (pinName) {
      case 'RX2': return '16';
      case 'TX2': return '17';
      case 'RX1': return '9';
      case 'TX1': return '10';
      case 'RX0': return '3';
      case 'TX0': return '1';
      case 'VN': return '39';
      case 'VP': return '36';
      default: return pinName;
    }
  }

  static PinCapability? _getRequiredCapabilityForTerminal(String compName, String terminal) {
    final uComp = compName.toUpperCase();
    final uTerm = terminal.toUpperCase();

    if (uComp.contains('LED') && !uComp.contains('OLED')) {
      if (uTerm == 'A' || uTerm == '+') return PinCapability.digitalOutput;
    }
    if (uComp.contains('BUTTON') || uComp.contains('BTN')) {
      return PinCapability.digitalInput;
    }
    if (uComp.contains('TOUCH SENSOR')) {
      if (uTerm == 'SIG') return PinCapability.digitalInput;
    }
    if (uComp.contains('RELAY')) {
      if (uTerm == 'IN') return PinCapability.digitalOutput;
    }
    if (uComp.contains('LDR SENSOR')) {
      if (uTerm == 'DO') return PinCapability.digitalInput;
      if (uTerm == 'AO') return PinCapability.adc;
    }
    if (uComp.contains('CD4051') || uComp.contains('MUX')) {
      if (uTerm == 'S0' || uTerm == 'S1' || uTerm == 'S2') return PinCapability.digitalOutput;
      if (uTerm == 'Z') return PinCapability.adc;
    }
    if (uComp.contains('DHT11 MODULE')) {
      if (uTerm == 'DATA') return PinCapability.digitalInput;
    }
    if (uComp.contains('HC-SR04 SENSOR') || uComp.contains('HC SR04')) {
      if (uTerm == 'TRIG') return PinCapability.digitalOutput;
      if (uTerm == 'ECHO') return PinCapability.digitalInput;
    }
    if (uComp.contains('BUZZER')) {
      if (uTerm == '+' || uTerm == 'PLUS' || uTerm == 'A') return PinCapability.digitalOutput;
    }
    if (uComp.contains('IR SENSOR')) {
      if (uTerm == 'OUT') return PinCapability.digitalInput;
    }
    if (uComp.contains('SOIL MOISTURE') || uComp.contains('SOIL SENSOR')) {
      if (uTerm == 'SIG' || uTerm == 'AO') return PinCapability.adc;
      if (uTerm == 'DO') return PinCapability.digitalInput;
    }
    if (uComp.contains('RAIN SENSOR')) {
      if (uTerm == 'DO') return PinCapability.digitalInput;
      if (uTerm == 'AO') return PinCapability.adc;
    }
    if (uComp.contains('MQ-2 SENSOR') || uComp.contains('GAS')) {
      if (uTerm == 'DO') return PinCapability.digitalInput;
      if (uTerm == 'AO') return PinCapability.adc;
    }
    if (uComp.contains('SERVO')) {
      if (uTerm == 'PWM' || uTerm == 'SIG') return PinCapability.pwm;
    }
    if (uComp.contains('ROTARY ENCODER')) {
      if (uTerm == 'CLK' || uTerm == 'DT' || uTerm == 'SW') return PinCapability.digitalInput;
    }
    if (uComp.contains('L298N')) {
      if (uTerm == 'IN1' || uTerm == 'IN2' || uTerm == 'IN3' || uTerm == 'IN4') return PinCapability.digitalOutput;
      if (uTerm == 'ENA' || uTerm == 'ENB') return PinCapability.pwm;
    }
    if (uComp.contains('HALL EFFECT')) {
      if (uTerm == 'OUT' || uTerm == 'S') return PinCapability.digitalInput;
    }
    if (uComp.contains('OLED') || uComp.contains('BMP280') || uComp.contains('MPU6050')) {
      if (uTerm == 'SCL' || uTerm == 'SDA') return PinCapability.digitalOutput;
    }
    return null;
  }

  static PinCapability? _getExpectedCapabilityForConnection(LevelModel level, RequiredConnection req) {
    final cap = _getRequiredCapabilityForTerminal(req.componentName, req.terminal);
    if (cap != null) return cap;

    if (req.componentName.toUpperCase().contains('RESISTOR')) {
      if (level.level == 8) {
        return PinCapability.adc;
      }
      for (final req2 in level.requiredConnections) {
        if (req2.fromComponentName == req.componentName) {
          final cap2 = _getRequiredCapabilityForTerminal(req2.componentName, req2.terminal);
          if (cap2 != null) return cap2;
        }
      }
    }
    return null;
  }

  static String _capabilityToName(PinCapability cap) {
    switch (cap) {
      case PinCapability.digitalInput:
        return 'digital input';
      case PinCapability.digitalOutput:
        return 'digital output';
      case PinCapability.pwm:
        return 'PWM (analog output)';
      case PinCapability.adc:
        return 'analog input (ADC)';
      case PinCapability.touch:
        return 'capacitive touch';
    }
  }

  static String? findConnectedPin(
    List<WireModel> wires,
    List<CircuitComponent> components,
    String compName,
    String terminal,
  ) => _findConnectedPin(wires, components, compName, terminal);

  static String? _findConnectedPin(
    List<WireModel> wires,
    List<CircuitComponent> components,
    String compName,
    String terminal,
  ) {
    final compIds = _idsFor(components, compName);
    final isSymmetric = compName.toUpperCase().contains('RESISTOR') ||
        compName.toUpperCase().contains('BUTTON') ||
        compName.toUpperCase().contains('BTN');

    // First pass: Prioritize direct connection to ESP32 pin
    for (final w in wires) {
      final a = w.startAnchor;
      final b = w.endAnchor;

      if (a.type == AnchorType.componentTerminal && b.type == AnchorType.esp32Pin) {
        if (compIds.contains(a.componentId) && _termMatch(a.terminalName, terminal, isSymmetric)) {
          return b.pinName;
        }
      }
      if (b.type == AnchorType.componentTerminal && a.type == AnchorType.esp32Pin) {
        if (compIds.contains(b.componentId) && _termMatch(b.terminalName, terminal, isSymmetric)) {
          return a.pinName;
        }
      }
    }

    // Second pass: Follow series resistor connections if no direct connection exists
    for (final w in wires) {
      final a = w.startAnchor;
      final b = w.endAnchor;

      if (a.type == AnchorType.componentTerminal && b.type == AnchorType.componentTerminal) {
        if (compIds.contains(a.componentId) && _termMatch(a.terminalName, terminal, isSymmetric)) {
          final otherComp = components.firstWhere((c) => c.id == b.componentId, orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
          if (otherComp.id != -1 && otherComp.name.toUpperCase().contains('RESISTOR')) {
            final resTerminal = b.terminalName;
            final otherResTerminal = resTerminal == 'A' ? 'B' : 'A';
            for (final w2 in wires) {
              final a2 = w2.startAnchor;
              final b2 = w2.endAnchor;
              if (a2.type == AnchorType.componentTerminal && a2.componentId == otherComp.id && a2.terminalName == otherResTerminal && b2.type == AnchorType.esp32Pin) {
                return b2.pinName;
              }
              if (b2.type == AnchorType.componentTerminal && b2.componentId == otherComp.id && b2.terminalName == otherResTerminal && a2.type == AnchorType.esp32Pin) {
                return a2.pinName;
              }
            }
          }
        }
        if (compIds.contains(b.componentId) && _termMatch(b.terminalName, terminal, isSymmetric)) {
          final otherComp = components.firstWhere((c) => c.id == a.componentId, orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
          if (otherComp.id != -1 && otherComp.name.toUpperCase().contains('RESISTOR')) {
            final resTerminal = a.terminalName;
            final otherResTerminal = resTerminal == 'A' ? 'B' : 'A';
            for (final w2 in wires) {
              final a2 = w2.startAnchor;
              final b2 = w2.endAnchor;
              if (a2.type == AnchorType.componentTerminal && a2.componentId == otherComp.id && a2.terminalName == otherResTerminal && b2.type == AnchorType.esp32Pin) {
                return b2.pinName;
              }
              if (b2.type == AnchorType.componentTerminal && b2.componentId == otherComp.id && b2.terminalName == otherResTerminal && a2.type == AnchorType.esp32Pin) {
                return a2.pinName;
              }
            }
          }
        }
      }
    }
    return null;
  }

  static PinCapability? _getRequiredCapabilityForPin(
    List<WireModel> wires,
    List<CircuitComponent> components,
    String startPin,
  ) {
    final visited = <String>{};
    final queue = ['ESP32:$startPin'];
    visited.add('ESP32:$startPin');

    PinCapability? resolvedCap;

    while (queue.isNotEmpty) {
      final curr = queue.removeAt(0);

      if (curr.startsWith('COMP:')) {
        final parts = curr.split(':');
        final compId = int.parse(parts[1]);
        final term = parts[2];
        final comp = components.firstWhere((c) => c.id == compId, orElse: () => CircuitComponent(id: -1, name: '', position: Offset.zero));
        if (comp.id != -1) {
          final cap = _getRequiredCapabilityForTerminal(comp.name, term);
          if (cap != null) {
            resolvedCap = cap;
          }
          
          if (comp.name.toUpperCase().contains('RESISTOR')) {
            final otherTerm = term == 'A' ? 'B' : 'A';
            final otherNode = 'COMP:$compId:$otherTerm';
            if (!visited.contains(otherNode)) {
              visited.add(otherNode);
              queue.add(otherNode);
            }
          }
        }
      }

      for (final w in wires) {
        final nodeA = _anchorToNode(w.startAnchor);
        final nodeB = _anchorToNode(w.endAnchor);

        if (nodeA == curr && !visited.contains(nodeB)) {
          visited.add(nodeB);
          queue.add(nodeB);
        } else if (nodeB == curr && !visited.contains(nodeA)) {
          visited.add(nodeA);
          queue.add(nodeA);
        }
      }
    }

    return resolvedCap;
  }

  static String _anchorToNode(WireAnchor a) {
    if (a.type == AnchorType.esp32Pin) {
      return 'ESP32:${a.pinName}';
    } else {
      return 'COMP:${a.componentId}:${a.terminalName}';
    }
  }

  static bool _compToComp({
    required List<WireModel> wires,
    required List<CircuitComponent> components,
    required String fromName, required String fromTerminal,
    required String toName,   required String toTerminal,
  }) {
    final fromIds = _idsFor(components, fromName);
    final toIds   = _idsFor(components, toName);
    final fromIsSymmetric = fromName.toUpperCase().contains('RESISTOR') ||
        fromName.toUpperCase().contains('BUTTON') ||
        fromName.toUpperCase().contains('BTN');
    final toIsSymmetric = toName.toUpperCase().contains('RESISTOR') ||
        toName.toUpperCase().contains('BUTTON') ||
        toName.toUpperCase().contains('BTN');

    for (final w in wires) {
      final a = w.startAnchor;
      final b = w.endAnchor;

      if (a.type == AnchorType.componentTerminal &&
          b.type == AnchorType.componentTerminal) {
        if (fromIds.contains(a.componentId) &&
            _termMatch(a.terminalName, fromTerminal, fromIsSymmetric) &&
            toIds.contains(b.componentId) &&
            _termMatch(b.terminalName, toTerminal, toIsSymmetric)) {
          return true;
        }
        if (fromIds.contains(b.componentId) &&
            _termMatch(b.terminalName, fromTerminal, fromIsSymmetric) &&
            toIds.contains(a.componentId) &&
            _termMatch(a.terminalName, toTerminal, toIsSymmetric)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _espToComp({
    required List<WireModel> wires,
    required List<CircuitComponent> components,
    required String esp32Pin,
    required String toName, required String toTerminal,
  }) {
    final toIds = _idsFor(components, toName);
    final toIsSymmetric = toName.toUpperCase().contains('RESISTOR') ||
        toName.toUpperCase().contains('BUTTON') ||
        toName.toUpperCase().contains('BTN');

    for (final w in wires) {
      final a = w.startAnchor;
      final b = w.endAnchor;

      if (a.type == AnchorType.esp32Pin && b.type == AnchorType.componentTerminal) {
        if (a.pinName == esp32Pin &&
            toIds.contains(b.componentId) &&
            _termMatch(b.terminalName, toTerminal, toIsSymmetric)) {
          return true;
        }
      }
      if (b.type == AnchorType.esp32Pin && a.type == AnchorType.componentTerminal) {
        if (b.pinName == esp32Pin &&
            toIds.contains(a.componentId) &&
            _termMatch(a.terminalName, toTerminal, toIsSymmetric)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _termMatch(String? termName, String expected, bool isSymmetric) {
    if (termName == null) return false;
    if (isSymmetric) return true;
    if (termName == expected) return true;
    final t = termName.toUpperCase().trim();
    final e = expected.toUpperCase().trim();
    if (t == e) return true;
    if ((t == '+' || t == 'PLUS') && (e == '+' || e == 'PLUS')) return true;
    if ((t == '-' || t == 'MINUS') && (e == '-' || e == 'MINUS')) return true;
    return false;
  }

  static Set<int> _idsFor(List<CircuitComponent> components, String name) {
    final searchName = name.toUpperCase();
    // Numbered resistors (e.g. "RESISTOR 1", "10K RESISTOR 2") must match
    // exactly so chains for different resistors don't bleed into each other.
    if (searchName.contains('RESISTOR')) {
      // If the search name ends with a digit it is a specific numbered resistor
      // — use exact matching. Plain "RESISTOR" still matches all resistors.
      final hasNumber = RegExp(r'\d$').hasMatch(searchName);
      if (hasNumber) {
        return components
            .where((c) => c.name.toUpperCase() == searchName)
            .map((c) => c.id)
            .toSet();
      }
      return components
          .where((c) => c.name.toUpperCase().contains('RESISTOR'))
          .map((c) => c.id)
          .toSet();
    }
    // Numbered LEDs (e.g. "LED 1", "LED 2") must also match exactly so each
    // chain is traced independently.
    final hasNumber = RegExp(r'\d$').hasMatch(searchName);
    if (hasNumber) {
      return components
          .where((c) => c.name.toUpperCase() == searchName)
          .map((c) => c.id)
          .toSet();
    }
    return components
        .where((c) => c.name.toUpperCase().startsWith(searchName))
        .map((c) => c.id)
        .toSet();
  }
}
