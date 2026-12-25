import 'dart:math' as math;
import 'package:flutter/material.dart';

// ── Default 2-terminal component size ────────────────────────────────────
const double _defaultW = 140;
const double _defaultH = 80;

const Offset terminalALocalOffset = Offset(7,   40);
const Offset terminalBLocalOffset = Offset(133, 40);

// ── Multi-pin component sizes ─────────────────────────────────────────────
const double touchSensorW = 160;
const double touchSensorH = 120;
const double relayW = 220;
const double relayH = 140;
const double psW = 140;
const double psH = 100;
const double lampW = 140;
const double lampH = 120;
const double ldrW = 160;
const double ldrH = 120;
const double oledW = 180;
const double oledH = 140;
const double cd4051W = 200;
const double cd4051H = 150;

/// Returns the widget size for [componentName].
Size componentSize(String name) {
  final u = name.toUpperCase();
  if (u.contains('TOUCH'))  return const Size(touchSensorW, touchSensorH);
  if (u.contains('RELAY'))  return const Size(relayW, relayH);
  if (u.contains('POWER') || u.contains('SUPPLY') || u.contains('BATTERY')) return const Size(psW, psH);
  if (u.contains('LAMP'))   return const Size(lampW, lampH);
  if (u.contains('LDR'))    return const Size(ldrW, ldrH);
  if (u.contains('CD4051') || u.contains('MUX')) return const Size(cd4051W, cd4051H);
  if (u.contains('DHT11'))  return const Size(160, 120);
  if (u.contains('MQ-2') || u.contains('GAS SENSOR')) return const Size(160, 120);
  if (u.contains('FAN'))    return const Size(140, 140);
  if (u.contains('OLED'))   return const Size(oledW, oledH);
  if (u.contains('BMP'))    return const Size(160, 120);
  if (u.contains('MPU'))    return const Size(180, 140);
  if (u.contains('HC SR04') || u.contains('HC-SR04')) return const Size(160, 120);
  if (u.contains('BUZZER')) return const Size(140, 100);
  if (u.contains('IR SENSOR') || u.contains('IR-SENSOR')) return const Size(140, 100);
  if (u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR')) return const Size(140, 100);
  if (u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION')) return const Size(140, 100);
  if (u.contains('SERVO'))  return const Size(140, 100);
  if (u.contains('BO MOTOR')) return const Size(140, 100);
  if (u.contains('ENCODER')) return const Size(140, 120);
  if (u.contains('JOYSTICK')) return const Size(140, 120);
  if (u.contains('L298N')) return const Size(190, 180);
  if (u.contains('WATER PUMP') || u.contains('MOTOR')) return const Size(140, 120);
  if (u.contains('HALL'))   return const Size(140, 100);
  return const Size(_defaultW, _defaultH);
}

/// Returns the local offset of a named terminal inside a component widget.
/// When [flipped] is true, X is mirrored across the widget's centre.
Offset? terminalLocalOffset(String componentName, String terminalName,
    {bool flipped = false}) {
  final u = componentName.toUpperCase();
  final t = terminalName.toUpperCase();
  final Size sz = componentSize(componentName);

  Offset? raw;

  if (u.contains('TOUCH')) {
    switch (t) {
      case 'VCC': raw = const Offset(7, 30);   break;
      case 'GND': raw = const Offset(7, 60);   break;
      case 'SIG': raw = const Offset(7, 90);   break;
      case 'A':   raw = const Offset(7, 60);   break;
      case 'B':   raw = const Offset(153, 60); break;
    }
  } else if (u.contains('RELAY')) {
    switch (t) {
      case 'NC':  raw = const Offset(7,   30);  break;
      case 'COM': raw = const Offset(7,   70);  break;
      case 'NO':  raw = const Offset(7,   110); break;
      case 'IN':  raw = const Offset(213, 30);  break;
      case 'GND': raw = const Offset(213, 70);  break;
      case 'VCC': raw = const Offset(213, 110); break;
      case 'A':   raw = const Offset(7,   70);  break;
      case 'B':   raw = const Offset(213, 70);  break;
    }
  } else if (u.contains('POWER') || u.contains('SUPPLY')) {
    switch (t) {
      case 'PLUS':  raw = const Offset(35,  7); break;
      case 'MINUS': raw = const Offset(105, 7); break;
      case 'A':     raw = const Offset(35,  7); break;
      case 'B':     raw = const Offset(105, 7); break;
    }
  } else if (u.contains('LAMP')) {
    switch (t) {
      case 'PLUS':  raw = const Offset(28,  113); break;
      case 'MINUS': raw = const Offset(112, 113); break;
      case 'A':     raw = const Offset(28,  113); break;
      case 'B':     raw = const Offset(112, 113); break;
    }
  } else if (u.contains('LDR')) {
    switch (t) {
      case 'VCC': raw = const Offset(7,  25); break;
      case 'GND': raw = const Offset(7,  50); break;
      case 'DO':  raw = const Offset(7,  75); break;
      case 'AO':  raw = const Offset(7,  100); break;
      case 'A':   raw = const Offset(7,  50); break;
      case 'B':   raw = const Offset(153, 50); break;
    }
  } else if (u.contains('CD4051') || u.contains('MUX')) {
    switch (t) {
      case 'VCC': raw = const Offset(7,   20);  break;
      case 'GND': raw = const Offset(7,   40);  break;
      case 'S0':  raw = const Offset(7,   60);  break;
      case 'S1':  raw = const Offset(7,   80);  break;
      case 'S2':  raw = const Offset(7,   100); break;
      case 'Z':   raw = const Offset(7,   120); break;
      case 'Y0':  raw = const Offset(193, 15);  break;
      case 'Y1':  raw = const Offset(193, 32);  break;
      case 'Y2':  raw = const Offset(193, 49);  break;
      case 'Y3':  raw = const Offset(193, 66);  break;
      case 'Y4':  raw = const Offset(193, 83);  break;
      case 'Y5':  raw = const Offset(193, 100); break;
      case 'Y6':  raw = const Offset(193, 117); break;
      case 'Y7':  raw = const Offset(193, 134); break;
      case 'A':   raw = const Offset(7,   120); break;
      case 'B':   raw = const Offset(193, 15);  break;
    }
  } else if (u.contains('BATTERY')) {
    switch (t) {
      case '+':   raw = const Offset(7,  30); break;
      case '-':   raw = const Offset(7,  70); break;
      case 'A':   raw = const Offset(7,  30); break;
      case 'B':   raw = const Offset(7,  70); break;
    }
  } else if (u.contains('DHT11')) {
    switch (t) {
      case 'VCC':  raw = const Offset(7,  30); break;
      case 'GND':  raw = const Offset(7,  60); break;
      case 'DATA': raw = const Offset(7,  90); break;
      case 'A':    raw = const Offset(7,  60); break;
      case 'B':    raw = const Offset(153, 60); break;
    }
  } else if (u.contains('MQ-2') || u.contains('GAS SENSOR')) {
    switch (t) {
      case 'VCC': raw = const Offset(7,  20); break;
      case 'GND': raw = const Offset(7,  45); break;
      case 'AO':  raw = const Offset(7,  70); break;
      case 'DO':  raw = const Offset(7,  95); break;
      case 'A':   raw = const Offset(7,  20); break;
      case 'B':   raw = const Offset(7,  95); break;
    }
  } else if (u.contains('FAN')) {
    switch (t) {
      case 'PLUS':  raw = const Offset(28,  133); break;
      case 'MINUS': raw = const Offset(112, 133); break;
      case 'A':     raw = const Offset(28,  133); break;
      case 'B':     raw = const Offset(112, 133); break;
    }
  } else if (u.contains('OLED')) {
    switch (t) {
      case 'VCC': raw = const Offset(45,  7); break;
      case 'GND': raw = const Offset(75,  7); break;
      case 'SCL': raw = const Offset(105, 7); break;
      case 'SDA': raw = const Offset(135, 7); break;
      case 'A':   raw = const Offset(45,  7); break;
      case 'B':   raw = const Offset(135, 7); break;
    }
  } else if (u.contains('BMP')) {
    switch (t) {
      case 'VCC': raw = const Offset(35,  115); break;
      case 'GND': raw = const Offset(53,  115); break;
      case 'SCL': raw = const Offset(71,  115); break;
      case 'SDA': raw = const Offset(89,  115); break;
      case 'CSB': raw = const Offset(107, 115); break;
      case 'SDO': raw = const Offset(125, 115); break;
      case 'A':   raw = const Offset(35,  115); break;
      case 'B':   raw = const Offset(89,  115); break;
    }
  } else if (u.contains('MPU')) {
    switch (t) {
      case 'VCC': raw = const Offset(7,  13); break;
      case 'GND': raw = const Offset(7,  29); break;
      case 'SCL': raw = const Offset(7,  45); break;
      case 'SDA': raw = const Offset(7,  61); break;
      case 'XDA': raw = const Offset(7,  77); break;
      case 'XCL': raw = const Offset(7,  93); break;
      case 'ADO': raw = const Offset(7, 109); break;
      case 'INT': raw = const Offset(7, 125); break;
      case 'A':   raw = const Offset(7,  13); break;
      case 'B':   raw = const Offset(7, 125); break;
    }
  } else if (u.contains('HC SR04') || u.contains('HC-SR04')) {
    switch (t) {
      case 'VCC':  raw = const Offset(50,  113); break;
      case 'TRIG': raw = const Offset(70,  113); break;
      case 'ECHO': raw = const Offset(90,  113); break;
      case 'GND':  raw = const Offset(110, 113); break;
      case 'A':    raw = const Offset(50,  113); break;
      case 'B':    raw = const Offset(110, 113); break;
    }
  } else if (u.contains('BUZZER')) {
    switch (t) {
      case '+':
      case 'PLUS':  raw = const Offset(7,   50); break;
      case '-':
      case 'MINUS': raw = const Offset(133, 50); break;
      case 'A':     raw = const Offset(7,   50); break;
      case 'B':     raw = const Offset(133, 50); break;
    }
  } else if (u.contains('IR SENSOR') || u.contains('IR-SENSOR')) {
    switch (t) {
      case 'VCC': raw = const Offset(133, 25); break;
      case 'GND': raw = const Offset(133, 50); break;
      case 'OUT': raw = const Offset(133, 75); break;
      case 'A':   raw = const Offset(133, 25); break;
      case 'B':   raw = const Offset(133, 75); break;
    }
  } else if (u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR')) {
    switch (t) {
      case 'VCC': raw = const Offset(133, 20); break;
      case 'GND': raw = const Offset(133, 40); break;
      case 'DO':  raw = const Offset(133, 60); break;
      case 'AO':  raw = const Offset(133, 80); break;
      case 'A':   raw = const Offset(133, 20); break;
      case 'B':   raw = const Offset(133, 80); break;
    }
  } else if (u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION')) {
    switch (t) {
      case 'VCC': raw = const Offset(7, 20); break;
      case 'GND': raw = const Offset(7, 40); break;
      case 'DO':  raw = const Offset(7, 60); break;
      case 'AO':  raw = const Offset(7, 80); break;
      case 'A':   raw = const Offset(7, 20); break;
      case 'B':   raw = const Offset(7, 80); break;
    }
  } else if (u.contains('SERVO')) {
    switch (t) {
      case 'VCC': raw = const Offset(7, 30); break;
      case 'GND': raw = const Offset(7, 60); break;
      case 'SIG': raw = const Offset(7, 90); break;
      case 'A':   raw = const Offset(7, 30); break;
      case 'B':   raw = const Offset(7, 90); break;
    }
  } else if (u.contains('BO MOTOR')) {
    switch (t) {
      case 'PLUS':
      case 'A':   raw = const Offset(7, 35); break;
      case 'MINUS':
      case 'B':   raw = const Offset(7, 65); break;
    }
  } else if (u.contains('ENCODER')) {
    switch (t) {
      case 'CLK':
      case 'A':   raw = const Offset(133, 20); break;
      case 'DT':
      case 'B':   raw = const Offset(133, 40); break;
      case 'SW':  raw = const Offset(133, 60); break;
      case 'VCC': raw = const Offset(133, 80); break;
      case 'GND': raw = const Offset(133, 100); break;
    }
  } else if (u.contains('JOYSTICK')) {
    switch (t) {
      case 'GND': raw = const Offset(133, 20); break;
      case 'VCC': raw = const Offset(133, 40); break;
      case 'VRX': raw = const Offset(133, 60); break;
      case 'VRY': raw = const Offset(133, 80); break;
      case 'SW':  raw = const Offset(133, 100); break;
      case 'A':   raw = const Offset(133, 60); break;
      case 'B':   raw = const Offset(133, 80); break;
    }
  } else if (u.contains('L298N')) {
    switch (t) {
      case '12V': raw = const Offset(160, 152); break;
      case 'GND': raw = const Offset(160, 138); break;
      case '5V':  raw = const Offset(160, 124); break;
      case 'OUT1': raw = const Offset(78, 168); break;
      case 'OUT2': raw = const Offset(102, 168); break;
      case 'OUT3': raw = const Offset(102, 14); break;
      case 'OUT4': raw = const Offset(78, 14); break;
      case 'ENA': raw = const Offset(160, 114); break;
      case 'IN1': raw = const Offset(160, 96); break;
      case 'IN2': raw = const Offset(160, 78); break;
      case 'IN3': raw = const Offset(160, 60); break;
      case 'IN4': raw = const Offset(160, 42); break;
      case 'ENB': raw = const Offset(160, 24); break;
      case 'A':   raw = const Offset(160, 96); break;
      case 'B':   raw = const Offset(160, 78); break;
    }
  } else if (u.contains('WATER PUMP') || u.contains('MOTOR')) {
    switch (t) {
      case '+':
      case 'PLUS':  raw = const Offset(28, 113); break;
      case '-':
      case 'MINUS': raw = const Offset(112, 113); break;
      case 'A':     raw = const Offset(28, 113); break;
      case 'B':     raw = const Offset(112, 113); break;
    }
  } else if (u.contains('HALL')) {
    switch (t) {
      case 'VCC': raw = const Offset(7, 25); break;
      case 'GND': raw = const Offset(7, 50); break;
      case 'OUT': raw = const Offset(7, 75); break;
      case 'A':   raw = const Offset(7, 25); break;
      case 'B':   raw = const Offset(7, 75); break;
    }
  } else {
    if (t == 'A') raw = terminalALocalOffset;
    if (t == 'B') raw = terminalBLocalOffset;
  }

  if (raw == null) return null;
  if (!flipped) return raw;
  return Offset(sz.width - raw.dx, raw.dy);
}

// ═══════════════════════════════════════════════════════════════════════════
//  Shared drawing helpers
// ═══════════════════════════════════════════════════════════════════════════
void _drawLabel(Canvas canvas, String text, Offset pos, double fontSize, Color color,
    {TextAlign align = TextAlign.left}) {
  final tp = TextPainter(
    text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold)),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout();
  final Offset adjusted =
      align == TextAlign.center ? Offset(pos.dx - tp.width / 2, pos.dy) : pos;
  tp.paint(canvas, adjusted);
}

void _drawSidePin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color,
    {bool labelRight = true}) {
  canvas.drawLine(dot, lineEnd,
      Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round);
  canvas.drawCircle(dot, 5, Paint()..color = color);
  canvas.drawCircle(dot, 5,
      Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
  final tp = TextPainter(
    text: TextSpan(
        text: label,
        style: TextStyle(color: color, fontSize: 7, fontWeight: FontWeight.bold)),
    textDirection: TextDirection.ltr,
  )..layout();
  final double lx = labelRight ? lineEnd.dx + 3 : lineEnd.dx - tp.width - 3;
  tp.paint(canvas, Offset(lx, dot.dy - 5));
}

void _drawTopPin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color) {
  canvas.drawLine(dot, lineEnd,
      Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round);
  canvas.drawCircle(dot, 5, Paint()..color = color);
  canvas.drawCircle(dot, 5,
      Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
  final tp = TextPainter(
    text: TextSpan(
        text: label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(dot.dx - tp.width / 2, dot.dy - 15));
}

// ═══════════════════════════════════════════════════════════════════════════
//  LED Painter
// ═══════════════════════════════════════════════════════════════════════════
class _LEDPainter extends CustomPainter {
  final bool selected;
  final Color ledColor;
  final String? labelText;
  const _LEDPainter({required this.selected, required this.ledColor, this.labelText});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    final Paint leadPaint = Paint()
      ..color = const Color(0xFFB8B8B8)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, cy), Offset(cx - 18, cy), leadPaint);
    canvas.drawLine(Offset(cx + 18, cy), Offset(size.width, cy), leadPaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 10), width: 36, height: 9),
          const Radius.circular(3)),
      Paint()..color = const Color(0xFF2A2A2A),
    );

    final Color mid   = ledColor;
    final Color dark  = HSLColor.fromColor(ledColor)
        .withLightness((HSLColor.fromColor(ledColor).lightness * 0.45).clamp(0.0, 1.0))
        .toColor();
    final Color light = HSLColor.fromColor(ledColor)
        .withLightness((HSLColor.fromColor(ledColor).lightness * 1.35).clamp(0.0, 1.0))
        .toColor();

    final Paint domeFill = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        radius: 0.7,
        colors: [light, mid, dark],
      ).createShader(Rect.fromCenter(center: Offset(cx, cy - 6), width: 40, height: 40));

    final Path domePath = Path();
    domePath.addArc(
        Rect.fromCenter(center: Offset(cx, cy + 6), width: 36, height: 36), math.pi, math.pi);
    domePath.close();

    canvas.drawPath(domePath, domeFill);
    canvas.drawPath(domePath,
        Paint()..color = dark..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - 7, cy - 5), width: 10, height: 6),
        Paint()..color = Colors.white.withValues(alpha: 0.4));

    final Paint markerPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    final double mx = cx - 28;
    canvas.drawLine(Offset(mx, cy - 5), Offset(mx, cy + 5), markerPaint);
    canvas.drawLine(Offset(mx - 5, cy), Offset(mx + 5, cy), markerPaint);

    if (selected) {
      canvas.drawPath(domePath, Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    }

    final String label = labelText ?? _colorLabel(ledColor);
    final tp = TextPainter(
      text: TextSpan(
          text: label,
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 8,
              fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy + 14));

    // ── Terminal polarity labels: + (anode/A) and − (cathode/B) ──
    _drawLabel(canvas, '+', Offset(7, cy - 18), 11, Colors.white.withValues(alpha: 0.85),
        align: TextAlign.center);
    _drawLabel(canvas, '−', Offset(size.width - 7, cy - 18), 11, Colors.white.withValues(alpha: 0.85),
        align: TextAlign.center);
  }

  String _colorLabel(Color c) {
    if (c == Colors.red)    return 'RED';
    if (c == Colors.yellow) return 'YLW';
    if (c == Colors.green)  return 'GRN';
    return 'LED';
  }

  @override
  bool shouldRepaint(_LEDPainter old) =>
      old.selected != selected || old.ledColor != ledColor || old.labelText != labelText;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Resistor Painter
// ═══════════════════════════════════════════════════════════════════════════
class _ResistorPainter extends CustomPainter {
  final bool   selected;
  final String label;
  const _ResistorPainter({required this.selected, this.label = '1kΩ'});

  static const List<Color> _bands = [
    Color(0xFF8B4513), Color(0xFF111111), Color(0xFFCC2200), Color(0xFFFFD700),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double cy       = size.height / 2;
    final double bodyLeft = size.width * 0.20;
    final double bodyRight= size.width * 0.80;
    final double bodyW    = bodyRight - bodyLeft;
    const double bodyH    = 20.0;
    final double bodyTop  = cy - bodyH / 2;

    final Paint leadPaint = Paint()
      ..color = const Color(0xFFB8B8B8)..strokeWidth = 2.5..strokeCap = StrokeCap.butt;
    canvas.drawLine(Offset(0, cy), Offset(bodyLeft, cy), leadPaint);
    canvas.drawLine(Offset(bodyRight, cy), Offset(size.width, cy), leadPaint);

    final RRect bodyRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bodyLeft, bodyTop, bodyW, bodyH), const Radius.circular(5));
    canvas.drawRRect(bodyRect, Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: const [Color(0xFFD4A96A), Color(0xFFC4955A), Color(0xFFB08040)],
      ).createShader(Rect.fromLTWH(bodyLeft, bodyTop, bodyW, bodyH)));

    const bandPositions = [0.18, 0.34, 0.50, 0.78];
    for (int i = 0; i < _bands.length; i++) {
      final double bx = bodyLeft + bodyW * bandPositions[i];
      canvas.drawLine(Offset(bx, bodyTop + 2), Offset(bx, bodyTop + bodyH - 2),
          Paint()..color = _bands[i]..strokeWidth = 5..strokeCap = StrokeCap.butt);
    }
    canvas.drawRRect(bodyRect, Paint()
      ..color = const Color(0xFF7A5A30)..style = PaintingStyle.stroke..strokeWidth = 1);

    if (selected) {
      canvas.drawRRect(bodyRect, Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    final tp = TextPainter(
      text: TextSpan(
          text: label,
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 8,
              fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(bodyLeft + (bodyW - tp.width) / 2, bodyTop + (bodyH - tp.height) / 2));
  }

  @override
  bool shouldRepaint(_ResistorPainter old) =>
      old.selected != selected || old.label != label;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Push Button Painter
// ═══════════════════════════════════════════════════════════════════════════
class _PushButtonPainter extends CustomPainter {
  final bool selected;
  const _PushButtonPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    final Paint leadPaint = Paint()
      ..color = const Color(0xFFB8B8B8)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, cy), Offset(cx - 22, cy), leadPaint);
    canvas.drawLine(Offset(cx + 22, cy), Offset(size.width, cy), leadPaint);

    const double bodyS = 38.0;
    final Rect bodyRect = Rect.fromCenter(center: Offset(cx, cy), width: bodyS, height: bodyS);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(4)),
        Paint()..color = const Color(0xFF1E1E2E));

    final Paint padPaint = Paint()..color = const Color(0xFFB8B8B8);
    for (final dx in [-14.0, 14.0]) {
      for (final dy in [-14.0, 14.0]) {
        canvas.drawCircle(Offset(cx + dx, cy + dy), 3.5, padPaint);
      }
    }

    canvas.drawCircle(Offset(cx, cy), 12, Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3), radius: 0.8,
        colors: [Colors.blueGrey.shade300, Colors.blueGrey.shade700, Colors.blueGrey.shade900],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 12)));
    canvas.drawCircle(Offset(cx, cy), 12, Paint()
      ..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(Offset(cx - 4, cy - 4), 3,
        Paint()..color = Colors.white.withValues(alpha: 0.3));

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(4)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    final tp = TextPainter(
      text: TextSpan(text: 'BTN',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85),
              fontSize: 8, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy + 17));
  }

  @override
  bool shouldRepaint(_PushButtonPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Touch Sensor Painter — 160 × 120, LEFT pins: VCC, GND, SIG
// ═══════════════════════════════════════════════════════════════════════════
class _TouchSensorPainter extends CustomPainter {
  final bool selected;
  const _TouchSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 120.0, 100.0);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()..color = const Color(0xFF0D3B0D));

    const Offset padCenter = Offset(90.0, 55.0);
    final Paint padStroke = Paint()
      ..color = const Color(0xFFFFC107)..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.drawCircle(padCenter, 26, padStroke);
    canvas.drawCircle(padCenter, 16, padStroke);
    canvas.drawCircle(padCenter, 6, Paint()..color = const Color(0xFFFFC107));

    _drawLabel(canvas, 'TOUCH SENSOR', const Offset(90, 100), 7, Colors.white,
        align: TextAlign.center);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    _drawSidePin(canvas, 'VCC', const Offset(7, 30), const Offset(30, 30), Colors.redAccent,    labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 60), const Offset(30, 60), Colors.grey,         labelRight: true);
    _drawSidePin(canvas, 'SIG', const Offset(7, 90), const Offset(30, 90), Colors.orangeAccent, labelRight: true);
  }

  @override
  bool shouldRepaint(_TouchSensorPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  LDR Sensor Painter — 160 × 120, LEFT pins: VCC, GND, DO
// ═══════════════════════════════════════════════════════════════════════════
class _LDRSensorPainter extends CustomPainter {
  final bool selected;
  const _LDRSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 120.0, 100.0);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()..color = const Color(0xFF1A0D2E));

    const Offset center = Offset(90.0, 52.0);
    canvas.drawCircle(center, 24,
        Paint()..color = const Color(0xFF2D1B4E)..style = PaintingStyle.fill);
    canvas.drawCircle(center, 24, Paint()
      ..color = const Color(0xFFFFD700)..style = PaintingStyle.stroke..strokeWidth = 2);

    final Paint rPaint = Paint()
      ..color = const Color(0xFFFFD700)..strokeWidth = 1.8
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final Path rPath = Path()
      ..moveTo(center.dx - 16, center.dy)
      ..lineTo(center.dx - 10, center.dy)
      ..lineTo(center.dx - 7, center.dy - 7)
      ..lineTo(center.dx - 3, center.dy + 7)
      ..lineTo(center.dx + 1, center.dy - 7)
      ..lineTo(center.dx + 5, center.dy + 7)
      ..lineTo(center.dx + 9, center.dy - 7)
      ..lineTo(center.dx + 12, center.dy)
      ..lineTo(center.dx + 16, center.dy);
    canvas.drawPath(rPath, rPaint);

    final Paint arrowPaint = Paint()
      ..color = Colors.yellowAccent..strokeWidth = 1.5
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    for (final angle in [-0.6, 0.0, 0.6]) {
      final double ax = center.dx - 34 + math.cos(angle) * 4;
      final double ay = center.dy - 14 + math.sin(angle) * 4;
      canvas.drawLine(Offset(ax - 8, ay - 8), Offset(ax, ay), arrowPaint);
      canvas.drawLine(Offset(ax, ay), Offset(ax - 3, ay - 1), arrowPaint);
      canvas.drawLine(Offset(ax, ay), Offset(ax - 1, ay - 3), arrowPaint);
    }

    _drawLabel(canvas, 'LDR SENSOR', const Offset(90, 100), 7, Colors.white,
        align: TextAlign.center);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    _drawSidePin(canvas, 'VCC', const Offset(7, 25), const Offset(30, 25), Colors.redAccent,    labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 50), const Offset(30, 50), Colors.grey,         labelRight: true);
    _drawSidePin(canvas, 'DO',  const Offset(7, 75), const Offset(30, 75), Colors.yellowAccent, labelRight: true);
    _drawSidePin(canvas, 'AO',  const Offset(7, 100), const Offset(30, 100), Colors.blueAccent,   labelRight: true);
  }

  @override
  bool shouldRepaint(_LDRSensorPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Relay Painter — 220 × 140
// ═══════════════════════════════════════════════════════════════════════════
class _RelayPainter extends CustomPainter {
  final bool selected;
  const _RelayPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect pcbRect = Rect.fromLTWH(30, 10, 160, 120);

    // PCB Base board background shadow/glow if selected
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // PCB Base board
    final Paint pcbPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F2547), Color(0xFF07152B)],
      ).createShader(pcbRect);
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)), pcbPaint);

    // PCB Gold border line
    final Paint borderPaint = Paint()
      ..color = const Color(0xFFC5A059).withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect.deflate(2), const Radius.circular(6)), borderPaint);

    // ── LEFT TERMINAL BLOCK (NC, COM, NO) ──
    const Rect termBlockRect = Rect.fromLTWH(30, 15, 28, 110);
    final Paint blockPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E5BB4), Color(0xFF133F80)],
      ).createShader(termBlockRect);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        termBlockRect,
        topLeft: const Radius.circular(4),
        bottomLeft: const Radius.circular(4),
      ),
      blockPaint,
    );

    // Terminal vertical segments/grooves divider
    final Paint dividerPaint = Paint()
      ..color = Colors.black45
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(30, 50), const Offset(58, 50), dividerPaint);
    canvas.drawLine(const Offset(30, 90), const Offset(58, 90), dividerPaint);

    // Draw the 3 metallic screw connectors
    final List<double> leftYOffsets = [30.0, 70.0, 110.0];
    for (final ty in leftYOffsets) {
      // Dark inner recess
      final Offset slotCenter = Offset(44, ty);
      canvas.drawCircle(slotCenter, 8, Paint()..color = const Color(0xFF0F172A));

      // Brass metal contact barrel inside
      final Paint brassPaint = Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFFFFD370), Color(0xFFCC7A29)],
        ).createShader(Rect.fromCircle(center: slotCenter, radius: 6));
      canvas.drawCircle(slotCenter, 6, brassPaint);

      // Flathead screw slot (dark diagonal line)
      canvas.drawLine(
        Offset(slotCenter.dx - 4, slotCenter.dy - 2),
        Offset(slotCenter.dx + 4, slotCenter.dy + 2),
        Paint()..color = const Color(0xFF26180B)..strokeWidth = 1.5..strokeCap = StrokeCap.round,
      );
    }

    // ── BLUE RELAY CASING (Songle Cube) ──
    const Rect relayBodyRect = Rect.fromLTWH(65, 15, 95, 110);
    // Darker blue bottom/right shadow for 3D depth
    canvas.drawRRect(
      RRect.fromRectAndRadius(relayBodyRect.shift(const Offset(2, 2)), const Radius.circular(5)),
      Paint()..color = Colors.black38,
    );

    // Relay main blue casing
    final Paint relayCasingPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2C7BE5), Color(0xFF1E5BB4)],
      ).createShader(relayBodyRect);
    canvas.drawRRect(RRect.fromRectAndRadius(relayBodyRect, const Radius.circular(5)), relayCasingPaint);

    // Relay plastic casing highlight (inner bevel)
    canvas.drawRRect(
      RRect.fromRectAndRadius(relayBodyRect, const Radius.circular(5)),
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Slanted bars logo (top-left)
    final Path logo = Path();
    for (double dx = 0; dx < 15; dx += 6) {
      logo.moveTo(76 + dx, 25);
      logo.lineTo(81 + dx, 25);
      logo.lineTo(77 + dx, 33);
      logo.lineTo(72 + dx, 33);
      logo.close();
    }
    canvas.drawPath(logo, Paint()..color = Colors.white.withValues(alpha: 0.85));

    // Logo text
   
    canvas.drawCircle(const Offset(148, 29), 2.5, Paint()..color = Colors.white70);

    // Standard markings
    canvas.drawOval(Rect.fromCenter(center: const Offset(82, 48), width: 16, height: 10),
        Paint()..color = Colors.white70..style = PaintingStyle.stroke..strokeWidth = 0.8);
    _drawLabel(canvas, 'CQC', const Offset(82, 45), 4.0, Colors.white70, align: TextAlign.center);

    final Path tri = Path()
      ..moveTo(105, 43)
      ..lineTo(111, 53)
      ..lineTo(99, 53)
      ..close();
    canvas.drawPath(tri, Paint()..color = Colors.white70..style = PaintingStyle.stroke..strokeWidth = 0.8);

    _drawLabel(canvas, 'c Я Uus', const Offset(132, 44), 5.5, Colors.white70);

    _drawLabel(canvas, '10A 250VAC   10A 125VAC', const Offset(74, 65), 5.5, Colors.white70);
    _drawLabel(canvas, '10A  30VDC   10A  28VDC', const Offset(74, 80), 5.5, Colors.white70);

    _drawLabel(canvas, 'SRD-05VDC-SL-C', const Offset(112, 98), 8.5, Colors.white, align: TextAlign.center);

    // ── RIGHT SMD COMPONENTS & LEDS ──
    final Paint smdBody = Paint()..color = const Color(0xFF1E293B);
    final Paint smdCap = Paint()..color = const Color(0xFF94A3B8);
    void drawSMD(double rx, double ry, double w, double h) {
      final Rect r = Rect.fromLTWH(rx, ry, w, h);
      canvas.drawRect(r, smdBody);
      canvas.drawRect(Rect.fromLTWH(rx, ry, 2, h), smdCap);
      canvas.drawRect(Rect.fromLTWH(rx + w - 2, ry, 2, h), smdCap);
    }
    // Tiny resistors/diodes
    drawSMD(174, 45, 10, 5);
    drawSMD(174, 57, 10, 5);
    drawSMD(174, 69, 10, 5);

    // Red Power LED (Top-Right)
    final Offset redLedCenter = const Offset(180, 20);
    canvas.drawCircle(redLedCenter, 6, Paint()..color = const Color(0xFF500F0F));
    canvas.drawCircle(redLedCenter, 4, Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFFFF8B8B), Color(0xFFDC2626)],
      ).createShader(Rect.fromCircle(center: redLedCenter, radius: 4)));

    // Green Status LED (Bottom-Right)
    final Offset greenLedCenter = const Offset(180, 120);
    canvas.drawCircle(greenLedCenter, 6, Paint()..color = const Color(0xFF0F500F));
    canvas.drawCircle(greenLedCenter, 4, Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFF8BFF8B), Color(0xFF16A34A)],
      ).createShader(Rect.fromCircle(center: greenLedCenter, radius: 4)));

    // ── PIN LEADS & BLACK HEADERS ──
    final List<double> rightYOffsets = [30.0, 70.0, 110.0];
    for (final ty in rightYOffsets) {
      // Black plastic header base on right board edge
      canvas.drawRect(Rect.fromCenter(center: Offset(187, ty), width: 6, height: 8), Paint()..color = const Color(0xFF1E293B));
    }

    // ── LABELS PRINT ON PCB ──
    _drawLabel(canvas, 'NC', const Offset(12, 16), 7.5, Colors.greenAccent);
    _drawLabel(canvas, 'COM', const Offset(12, 56), 7.5, Colors.white70);
    _drawLabel(canvas, 'NO', const Offset(12, 96), 7.5, Colors.redAccent);

    _drawLabel(canvas, 'IN', const Offset(172, 26), 6.5, Colors.white70);
    _drawLabel(canvas, 'GND', const Offset(172, 66), 6.5, Colors.white70);
    _drawLabel(canvas, 'VCC', const Offset(172, 106), 6.5, Colors.white70);

    // Draw lines and pin dots via helpers (NC/COM/NO on left, IN/GND/VCC on right)
    _drawSidePin(canvas, '', const Offset(7, 30), const Offset(30, 30), Colors.greenAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 70), const Offset(30, 70), Colors.orangeAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 110), const Offset(30, 110), Colors.redAccent, labelRight: true);

    _drawSidePin(canvas, '', const Offset(213, 30), const Offset(190, 30), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(213, 70), const Offset(190, 70), Colors.grey, labelRight: false);
    _drawSidePin(canvas, '', const Offset(213, 110), const Offset(190, 110), Colors.redAccent, labelRight: false);
  }

  @override
  bool shouldRepaint(_RelayPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Power Supply Painter — 140 × 100
// ═══════════════════════════════════════════════════════════════════════════
class _PowerSupplyPainter extends CustomPainter {
  final bool selected;
  const _PowerSupplyPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(14, 18, 112, 72);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()..color = const Color(0xFF2E2E2E));

    const double cx = 70, cy = 55;
    final Paint p = Paint()..color = const Color(0xFFFF5722)..strokeWidth = 2..style = PaintingStyle.stroke;
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(cx - 18, cy), width: 18, height: 28),
        const Radius.circular(3)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(cx + 18, cy), width: 18, height: 28),
        const Radius.circular(3)), p);

    _drawLabel(canvas, '+', const Offset(57, 42), 11, Colors.redAccent);
    _drawLabel(canvas, '−', const Offset(84, 41), 13, Colors.blueAccent);
    _drawLabel(canvas, 'PWR SUPPLY', const Offset(70, 78), 7.5, Colors.white70, align: TextAlign.center);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    _drawTopPin(canvas, '+', const Offset(35,  7), const Offset(35,  18), Colors.redAccent);
    _drawTopPin(canvas, '−', const Offset(105, 7), const Offset(105, 18), Colors.blueAccent);
  }

  @override
  bool shouldRepaint(_PowerSupplyPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Lamp Painter — 140 × 120
// ═══════════════════════════════════════════════════════════════════════════
class _LampPainter extends CustomPainter {
  final bool selected;
  const _LampPainter({required this.selected});

  static const double _cx = 70.0;

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bulbRect = Rect.fromLTWH(22, 14, 96, 72);
    canvas.drawOval(bulbRect, Paint()..color = const Color(0xFF2E2408));
    canvas.drawOval(bulbRect, Paint()
      ..color = const Color(0xFFFFD54F)..style = PaintingStyle.stroke..strokeWidth = 2.0);

    final Paint filPaint = Paint()
      ..color = const Color(0xFFFFCC02)..strokeWidth = 1.5
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final Path fil = Path()
      ..moveTo(_cx - 10, 66)..lineTo(_cx - 5, 50)
      ..lineTo(_cx, 66)..lineTo(_cx + 5, 50)..lineTo(_cx + 10, 66);
    canvas.drawPath(fil, filPaint);

    final Paint wirePaint = Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 1.5;
    canvas.drawLine(const Offset(_cx - 10, 66), const Offset(_cx - 10, 82), wirePaint);
    canvas.drawLine(const Offset(_cx + 10, 66), const Offset(_cx + 10, 82), wirePaint);

    canvas.drawRect(const Rect.fromLTWH(60, 82, 20, 11), Paint()..color = const Color(0xFF404040));

    canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(52, 91, 36, 14), const Radius.circular(3)),
        Paint()..color = const Color(0xFF888888));
    for (double ty = 94.0; ty < 103; ty += 3.0) {
      canvas.drawLine(Offset(52, ty), Offset(88, ty),
          Paint()..color = Colors.black26..strokeWidth = 1);
    }
    canvas.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(56, 104, 28, 5),
            bottomLeft: const Radius.circular(2), bottomRight: const Radius.circular(2)),
        Paint()..color = const Color(0xFF555555));

    if (selected) {
      canvas.drawOval(bulbRect.inflate(2), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    _drawLabel(canvas, 'LAMP', const Offset(_cx, 52), 8, Colors.white70, align: TextAlign.center);

    _drawVertPin(canvas, '+',  const Offset(28,  113), const Offset(28,  108), Colors.redAccent);
    _drawVertPin(canvas, '−', const Offset(112, 113), const Offset(112, 108), Colors.blueAccent);
  }

  static void _drawVertPin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color) {
    canvas.drawLine(dot, lineEnd,
        Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round);
    canvas.drawCircle(dot, 5, Paint()..color = color);
    canvas.drawCircle(dot, 5,
        Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    final tp = TextPainter(
      text: TextSpan(text: label,
          style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(dot.dx - tp.width / 2, dot.dy + 3));
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  ComponentWidget
// ═══════════════════════════════════════════════════════════════════════════
class ComponentWidget extends StatefulWidget {
  final String name;
  final bool   selected;
  final int    rotation;
  final bool   flipped;

  final Function(String terminal, Offset globalPos, Offset localOffset)? onPinTap;
  final VoidCallback? onRotateCW;
  final VoidCallback? onRotateCCW;
  final VoidCallback? onFlip;
  final VoidCallback? onDelete;
  final String? activeTerminal;
  final Map<String, Key>? terminalKeys;

  const ComponentWidget({
    super.key,
    required this.name,
    required this.selected,
    this.rotation = 0,
    this.flipped  = false,
    this.activeTerminal,
    this.onPinTap,
    this.onRotateCW,
    this.onRotateCCW,
    this.onFlip,
    this.onDelete,
    this.terminalKeys,
  });

  @override
  State<ComponentWidget> createState() => _ComponentWidgetState();
}

class _ComponentWidgetState extends State<ComponentWidget> {

  void _showContextMenu(BuildContext context, Offset globalPos) {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    showMenu(
      context: context,
      color: const Color(0xFF1E1E2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPos.dx, globalPos.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        _item(Icons.rotate_right, 'Rotate CW',  Colors.cyanAccent),
        _item(Icons.rotate_left,  'Rotate CCW', Colors.cyanAccent),
        _item(Icons.flip,         'Flip',        Colors.purpleAccent),
        _item(Icons.delete,       'Delete',      Colors.redAccent),
      ],
    ).then((v) {
      if (v == 'Rotate CW')  widget.onRotateCW?.call();
      if (v == 'Rotate CCW') widget.onRotateCCW?.call();
      if (v == 'Flip')       widget.onFlip?.call();
      if (v == 'Delete')     widget.onDelete?.call();
    });
  }

  PopupMenuItem<String> _item(IconData icon, String label, Color color) =>
      PopupMenuItem(
        value: label,
        child: Row(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color, fontSize: 14)),
        ]),
      );

  static CustomPainter _painterForName(String name, bool selected, bool flipped) {
    final String upper = name.toUpperCase();
    if (upper.contains('LED') && !upper.contains('OLED')) {
      Color ledColor = Colors.red;
      if (upper.contains('YELLOW')) ledColor = Colors.yellow;
      if (upper.contains('GREEN'))  ledColor = Colors.green;
      String? customLabel;
      final match = RegExp(r'(\d+)$').firstMatch(name.trim());
      if (match != null) {
        customLabel = 'LED ${match.group(1)}';
      }
      return _LEDPainter(selected: selected, ledColor: ledColor, labelText: customLabel);
    }
    if (upper.contains('BUTTON') || upper.contains('BTN')) {
      return _PushButtonPainter(selected: selected);
    }
    if (upper.contains('TOUCH')) return _TouchSensorPainter(selected: selected);
    if (upper.contains('LDR'))   return _LDRSensorPainter(selected: selected);
    if (upper.contains('CD4051') || upper.contains('MUX')) return _CD4051Painter(selected: selected);
    if (upper.contains('RELAY')) return _RelayPainter(selected: selected);
    if (upper.contains('POWER') || upper.contains('SUPPLY')) {
      return _PowerSupplyPainter(selected: selected);
    }
    if (upper.contains('BATTERY')) {
      return _BatteryPainter(selected: selected);
    }
    if (upper.contains('LAMP')) return _LampPainter(selected: selected);
    if (upper.contains('DHT11')) return _DHT11Painter(selected: selected);
    if (upper.contains('MQ-2') || upper.contains('GAS SENSOR')) {
      return _MQ2SensorPainter(selected: selected);
    }
    if (upper.contains('FAN'))   return _TableFanPainter(selected: selected);
    if (upper.contains('OLED'))  return _OLEDPainter(selected: selected);
    if (upper.contains('BMP'))   return _BMP280Painter(selected: selected);
    if (upper.contains('MPU'))   return _MPU6050Painter(selected: selected);
    if (upper.contains('HC SR04') || upper.contains('HC-SR04')) {
      return _HCSR04Painter(selected: selected);
    }
    if (upper.contains('BUZZER')) {
      return _BuzzerPainter(selected: selected);
    }
    if (upper.contains('IR SENSOR') || upper.contains('IR-SENSOR')) {
      return _IRSensorPainter(selected: selected);
    }
    if (upper.contains('SOIL MOISTURE') || upper.contains('SOIL SENSOR')) {
      return _SoilMoistureSensorPainter(selected: selected);
    }
    if (upper.contains('RAIN SENSOR') || upper.contains('RAIN DETECTION')) {
      return _RainSensorPainter(selected: selected);
    }
    if (upper.contains('SERVO')) {
      return _ServoMotorPainter(selected: selected);
    }
    if (upper.contains('BO MOTOR')) {
      return _BOMotorPainter(selected: selected);
    }
    if (upper.contains('ENCODER')) {
      return _RotaryEncoderPainter(selected: selected);
    }
    if (upper.contains('JOYSTICK')) {
      return _JoystickPainter(selected: selected);
    }
    if (upper.contains('L298N')) {
      return _L298NMotorDriverPainter(selected: selected);
    }
    if (upper.contains('WATER PUMP') || upper.contains('MOTOR')) {
      return _WaterPumpMotorPainter(selected: selected);
    }
    if (upper.contains('HALL')) {
      return _HallSensorPainter(selected: selected);
    }

    final RegExp numRe = RegExp(r'\d+$');
    final match = numRe.firstMatch(name.trim());
    final String resistorLabel = match != null ? 'R${match.group(0)}' : '1kΩ';
    return _ResistorPainter(selected: selected, label: resistorLabel);
  }

  @override
  Widget build(BuildContext context) {
    final bool  flipped    = widget.flipped;
    final Size  sz         = componentSize(widget.name);
    final bool  isMultiPin = _isMultiPin(widget.name);

    final double containerW = (widget.rotation % 180 == 90) ? sz.height : sz.width;
    final double containerH = (widget.rotation % 180 == 90) ? sz.width : sz.height;

    return GestureDetector(
      onSecondaryTapDown: (d) => _showContextMenu(context, d.globalPosition),
      onLongPressStart:   (d) => _showContextMenu(context, d.globalPosition),
      child: SizedBox(
        width:  containerW,
        height: containerH,
        child: OverflowBox(
          minWidth: sz.width,
          maxWidth: sz.width,
          minHeight: sz.height,
          maxHeight: sz.height,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(flipped ? -1.0 : 1.0, 1.0, 1.0)
              ..rotateZ(widget.rotation * math.pi / 180),
            child: SizedBox(
              width: sz.width,
              height: sz.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ── Visual body ─────────────────────────────────────────
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _painterForName(widget.name, widget.selected, flipped),
                    ),
                  ),

                  // ── Hit targets (use flipped: false — Transform handles flip) ──
                  if (isMultiPin)
                    ..._buildMultiPinTargets(widget.name, false)
                  else ...[
                    Positioned(
                      left: terminalLocalOffset(widget.name, 'A')!.dx - 18,
                      top:  terminalLocalOffset(widget.name, 'A')!.dy - 18,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        key: widget.terminalKeys?['A'],
                        onPointerDown: (event) {
                          final off = terminalLocalOffset(widget.name, 'A')!;
                          widget.onPinTap?.call('A', event.position, off);
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          child: _pinDot(isActive: widget.activeTerminal == 'A'),
                        ),
                      ),
                    ),
                    Positioned(
                      left: terminalLocalOffset(widget.name, 'B')!.dx - 18,
                      top:  terminalLocalOffset(widget.name, 'B')!.dy - 18,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        key: widget.terminalKeys?['B'],
                        onPointerDown: (event) {
                          final off = terminalLocalOffset(widget.name, 'B')!;
                          widget.onPinTap?.call('B', event.position, off);
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          child: _pinDot(isActive: widget.activeTerminal == 'B'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _isMultiPin(String name) {
    final u = name.toUpperCase();
    return u.contains('TOUCH') || u.contains('LDR') || u.contains('RELAY') ||
        u.contains('POWER') || u.contains('SUPPLY') || u.contains('LAMP') ||
        u.contains('DHT11') || u.contains('MQ-2') || u.contains('GAS SENSOR') || u.contains('FAN') || u.contains('OLED') ||
        u.contains('HC SR04') || u.contains('HC-SR04') || u.contains('BUZZER') ||
        u.contains('IR SENSOR') || u.contains('IR-SENSOR') ||
        u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR') ||
        u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION') ||
        u.contains('WATER PUMP') || u.contains('MOTOR') || u.contains('BMP') || u.contains('MPU') || u.contains('HALL') || u.contains('SERVO') || u.contains('ENCODER') || u.contains('JOYSTICK') || u.contains('MUX') || u.contains('CD4051') || u.contains('BATTERY');
  }

  List<Widget> _buildMultiPinTargets(String compName, bool flipped) {
    final List<_PinSpec> pins = _pinsFor(compName);
    final List<Widget> targets = [];
    for (final pin in pins) {
      final Offset? off = terminalLocalOffset(compName, pin.name, flipped: flipped);
      if (off != null) {
        final bool isActive = widget.activeTerminal == pin.name;
        targets.add(Positioned(
          left: off.dx - 11,
          top:  off.dy - 11,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            key: widget.terminalKeys?[pin.name],
            onPointerDown: (event) =>
                widget.onPinTap?.call(pin.name, event.position, off),
            child: Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              child: Container(
                width: 14, height: 14,
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.cyanAccent.withValues(alpha: 0.5)
                      : pin.color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: isActive ? Colors.cyanAccent : pin.color,
                    width: isActive ? 2.5 : 1.5,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.7),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ));
      }
    }
    return targets;
  }

  static List<_PinSpec> _pinsFor(String name) {
    final u = name.toUpperCase();
    if (u.contains('TOUCH')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('SIG', Colors.orangeAccent),
      ];
    }
    if (u.contains('RELAY')) {
      return [
        _PinSpec('NC',  Colors.greenAccent),
        _PinSpec('COM', Colors.orangeAccent),
        _PinSpec('NO',  Colors.redAccent),
        _PinSpec('IN',  Colors.cyanAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('VCC', Colors.redAccent),
      ];
    }
    if (u.contains('POWER') || u.contains('SUPPLY')) {
      return [
        _PinSpec('PLUS',  Colors.redAccent),
        _PinSpec('MINUS', Colors.blueAccent),
      ];
    }
    if (u.contains('BATTERY')) {
      return [
        _PinSpec('+', Colors.redAccent),
        _PinSpec('-', Colors.blueAccent),
      ];
    }
    if (u.contains('LAMP')) {
      return [
        _PinSpec('PLUS',  Colors.redAccent),
        _PinSpec('MINUS', Colors.blueAccent),
      ];
    }
    if (u.contains('LDR')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('DO',  Colors.yellowAccent),
        _PinSpec('AO',  Colors.blueAccent),
      ];
    }
    if (u.contains('CD4051') || u.contains('MUX')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('S0',  Colors.orangeAccent),
        _PinSpec('S1',  Colors.yellowAccent),
        _PinSpec('S2',  Colors.greenAccent),
        _PinSpec('Z',   Colors.blueAccent),
        _PinSpec('Y0',  Colors.cyanAccent),
        _PinSpec('Y1',  Colors.cyanAccent),
        _PinSpec('Y2',  Colors.cyanAccent),
        _PinSpec('Y3',  Colors.cyanAccent),
        _PinSpec('Y4',  Colors.cyanAccent),
        _PinSpec('Y5',  Colors.cyanAccent),
        _PinSpec('Y6',  Colors.cyanAccent),
        _PinSpec('Y7',  Colors.cyanAccent),
      ];
    }
    if (u.contains('DHT11')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('DATA', Colors.blueAccent),
      ];
    }
    if (u.contains('MQ-2') || u.contains('GAS SENSOR')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('AO',  Colors.blueAccent),
        _PinSpec('DO',  Colors.yellowAccent),
      ];
    }
    if (u.contains('FAN')) {
      return [
        _PinSpec('PLUS', Colors.redAccent),
        _PinSpec('MINUS', Colors.blueAccent),
      ];
    }
    if (u.contains('OLED')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('SCL', Colors.yellowAccent),
        _PinSpec('SDA', Colors.orangeAccent),
      ];
    }
    if (u.contains('BMP')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('SCL', Colors.yellowAccent),
        _PinSpec('SDA', Colors.orangeAccent),
        _PinSpec('CSB', Colors.blueAccent),
        _PinSpec('SDO', Colors.purpleAccent),
      ];
    }
    if (u.contains('MPU')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('SCL', Colors.yellowAccent),
        _PinSpec('SDA', Colors.orangeAccent),
        _PinSpec('XDA', Colors.blueAccent),
        _PinSpec('XCL', Colors.cyanAccent),
        _PinSpec('ADO', Colors.tealAccent),
        _PinSpec('INT', Colors.purpleAccent),
      ];
    }
    if (u.contains('HC SR04') || u.contains('HC-SR04')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('TRIG', Colors.orangeAccent),
        _PinSpec('ECHO', Colors.yellowAccent),
        _PinSpec('GND', Colors.grey),
      ];
    }
    if (u.contains('BUZZER')) {
      return [
        _PinSpec('+', Colors.redAccent),
        _PinSpec('-', Colors.blueAccent),
      ];
    }
    if (u.contains('IR SENSOR') || u.contains('IR-SENSOR')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('OUT', Colors.blueAccent),
      ];
    }
    if (u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('DO',  Colors.yellowAccent),
        _PinSpec('AO',  Colors.blueAccent),
      ];
    }
    if (u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('DO',  Colors.yellowAccent),
        _PinSpec('AO',  Colors.blueAccent),
      ];
    }
    if (u.contains('SERVO')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('SIG', Colors.pinkAccent),
      ];
    }
    if (u.contains('BO MOTOR')) {
      return [
        _PinSpec('PLUS', Colors.redAccent),
        _PinSpec('MINUS', Colors.blueAccent),
      ];
    }
    if (u.contains('ENCODER')) {
      return [
        _PinSpec('CLK', Colors.yellowAccent),
        _PinSpec('DT',  Colors.orangeAccent),
        _PinSpec('SW',  Colors.lightGreenAccent),
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
      ];
    }
    if (u.contains('JOYSTICK')) {
      return [
        _PinSpec('GND', Colors.grey),
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('VRX', Colors.yellowAccent),
        _PinSpec('VRY', Colors.orangeAccent),
        _PinSpec('SW',  Colors.lightGreenAccent),
      ];
    }
    if (u.contains('L298N')) {
      return [
        _PinSpec('12V',  Colors.redAccent),
        _PinSpec('GND',  Colors.grey),
        _PinSpec('5V',   Colors.orangeAccent),
        _PinSpec('OUT1', Colors.lightBlueAccent),
        _PinSpec('OUT2', Colors.blueAccent),
        _PinSpec('OUT3', Colors.lightBlueAccent),
        _PinSpec('OUT4', Colors.blueAccent),
        _PinSpec('ENA',  Colors.cyanAccent),
        _PinSpec('IN1',  Colors.yellowAccent),
        _PinSpec('IN2',  Colors.yellowAccent),
        _PinSpec('IN3',  Colors.orangeAccent),
        _PinSpec('IN4',  Colors.orangeAccent),
        _PinSpec('ENB',  Colors.cyanAccent),
      ];
    }
    if (u.contains('WATER PUMP') || u.contains('MOTOR')) {
      return [
        _PinSpec('PLUS', Colors.redAccent),
        _PinSpec('MINUS', Colors.blueAccent),
      ];
    }
    if (u.contains('HALL')) {
      return [
        _PinSpec('VCC', Colors.redAccent),
        _PinSpec('GND', Colors.grey),
        _PinSpec('OUT', Colors.lightGreenAccent),
      ];
    }
    return [];
  }

  static Widget _pinDot({bool isActive = false}) => Container(
    width: 14, height: 14,
    decoration: BoxDecoration(
      color: isActive
          ? Colors.cyanAccent.withValues(alpha: 0.5)
          : const Color(0xFF1A1A2A),
      borderRadius: BorderRadius.circular(3),
      border: Border.all(
        color: isActive ? Colors.cyanAccent : Colors.white54,
        width: isActive ? 2.5 : 1.5,
      ),
      boxShadow: isActive
          ? [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.7),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ]
          : null,
    ),
  );
}

class _PinSpec {
  final String name;
  final Color  color;
  const _PinSpec(this.name, this.color);
}

class _DHT11Painter extends CustomPainter {
  final bool selected;
  const _DHT11Painter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 120.0, 100.0);
    // Draw module body (dark blue board)
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()..color = const Color(0xFF0C2540));

    // Draw the DHT11 blue plastic sensor casing
    const Rect sensorRect = Rect.fromLTWH(45.0, 25.0, 90.0, 60.0);
    canvas.drawRRect(RRect.fromRectAndRadius(sensorRect, const Radius.circular(4)),
        Paint()..color = const Color(0xFF1E88E5));

    // Draw grid pattern on the plastic casing
    final gridPaint = Paint()
      ..color = const Color(0xFF0D47A1)
      ..style = PaintingStyle.fill;
    for (double x = 53.0; x < 130.0; x += 12.0) {
      for (double y = 33.0; y < 80.0; y += 12.0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 6, 6), const Radius.circular(1)),
          gridPaint,
        );
      }
    }

    _drawLabel(canvas, 'DHT11 MODULE', const Offset(90, 95), 7.5, Colors.white,
        align: TextAlign.center);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    _drawSidePin(canvas, 'VCC', const Offset(7, 30), const Offset(30, 30), Colors.redAccent,    labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 60), const Offset(30, 60), Colors.grey,         labelRight: true);
    _drawSidePin(canvas, 'DATA', const Offset(7, 90), const Offset(30, 90), Colors.blueAccent,  labelRight: true);
  }

  @override
  bool shouldRepaint(_DHT11Painter old) => old.selected != selected;
}

class _TableFanPainter extends CustomPainter {
  final bool selected;
  const _TableFanPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2 - 10;
    
    // Draw fan base
    final Paint basePaint = Paint()..color = const Color(0xFF2E2E2E);
    canvas.drawPath(
      Path()
        ..moveTo(cx - 30, size.height - 20)
        ..lineTo(cx + 30, size.height - 20)
        ..lineTo(cx + 15, cy + 30)
        ..lineTo(cx - 15, cy + 30)
        ..close(),
      basePaint,
    );

    // Draw fan outer cage (circle)
    final double radius = 42.0;
    canvas.drawCircle(Offset(cx, cy), radius, Paint()..color = const Color(0xFF1E1E1E));
    canvas.drawCircle(Offset(cx, cy), radius, Paint()
      ..color = const Color(0xFF00E5FF)..style = PaintingStyle.stroke..strokeWidth = 2.0);

    // Draw fan grill lines (radial lines)
    final Paint grillPaint = Paint()
      ..color = const Color(0xFF006064)..strokeWidth = 1.0;
    for (int i = 0; i < 8; i++) {
      final double angle = i * math.pi / 4;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + math.cos(angle) * radius, cy + math.sin(angle) * radius),
        grillPaint,
      );
    }

    // Draw fan blades (4 nice curved blades)
    final Paint bladePaint = Paint()
      ..color = const Color(0xFF00B0FF)..style = PaintingStyle.fill;
    for (int i = 0; i < 4; i++) {
      final double angle = i * math.pi / 2 + 0.2;
      final Path bladePath = Path();
      bladePath.moveTo(cx, cy);
      bladePath.quadraticBezierTo(
        cx + math.cos(angle + 0.3) * radius * 0.8,
        cy + math.sin(angle + 0.3) * radius * 0.8,
        cx + math.cos(angle) * radius * 0.9,
        cy + math.sin(angle) * radius * 0.9,
      );
      bladePath.quadraticBezierTo(
        cx + math.cos(angle - 0.2) * radius * 0.6,
        cy + math.sin(angle - 0.2) * radius * 0.6,
        cx, cy,
      );
      canvas.drawPath(bladePath, bladePaint);
    }

    // Center cap
    canvas.drawCircle(Offset(cx, cy), 8, Paint()..color = const Color(0xFFE0E0E0));

    _drawLabel(canvas, 'TABLE FAN', Offset(cx, size.height - 35), 7.5, Colors.white, align: TextAlign.center);

    if (selected) {
      canvas.drawCircle(Offset(cx, cy), radius + 2, Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    _drawVertPin(canvas, '+', const Offset(28, 133), const Offset(28, 120), Colors.redAccent);
    _drawVertPin(canvas, '−', const Offset(112, 133), const Offset(112, 120), Colors.blueAccent);
  }

  static void _drawVertPin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color) {
    canvas.drawLine(dot, lineEnd,
        Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round);
    canvas.drawCircle(dot, 5, Paint()..color = color);
    canvas.drawCircle(dot, 5,
        Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    final tp = TextPainter(
      text: TextSpan(text: label,
          style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(dot.dx - tp.width / 2, dot.dy + 3));
  }

  @override
  bool shouldRepaint(_TableFanPainter old) => old.selected != selected;
}

class _OLEDPainter extends CustomPainter {
  final bool selected;
  const _OLEDPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    // OLED PCB body (classic blue board)
    final Rect bodyRect = Rect.fromLTWH(10.0, 10.0, 160.0, 120.0);
    final Paint pcbPaint = Paint()..color = const Color(0xFF1D4ED8); // Royal Blue
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), pcbPaint);

    // Screen area (black glass slightly offset towards bottom)
    final Rect screenRect = Rect.fromLTWH(20.0, 38.0, 140.0, 78.0);
    final Paint screenPaint = Paint()..color = const Color(0xFF020617); // Slate 950
    canvas.drawRRect(RRect.fromRectAndRadius(screenRect, const Radius.circular(4)), screenPaint);

    // Screen border
    final Paint screenBorderPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(RRect.fromRectAndRadius(screenRect, const Radius.circular(4)), screenBorderPaint);

    // Glowing active simulation display text (cyan/neon blue)
    final textPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(RRect.fromRectAndRadius(screenRect, const Radius.circular(4)), textPaint);

    // Mock text on OLED screen
    _drawLabel(canvas, 'OLED', const Offset(90, 72), 16, const Color(0xFF00E5FF), align: TextAlign.center);

    // Bottom screen ribbon connector (orange-brown connector ribbon)
    final Rect ribbonRect = Rect.fromLTWH(70.0, 116.0, 40.0, 8.0);
    canvas.drawRect(ribbonRect, Paint()..color = const Color(0xFFB45309)); // Amber 700 / copper brown
    // Ribbon copper stripes
    final Paint stripePaint = Paint()..color = const Color(0xFF78350F)..strokeWidth = 1.0;
    for (double rx = 74.0; rx < 110.0; rx += 4.0) {
      canvas.drawLine(Offset(rx, 116.0), Offset(rx, 124.0), stripePaint);
    }

    // Corner mounting holes (metallic circles)
    final Paint metalHole = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final Paint innerHole = Paint()..color = const Color(0xFF1E293B);
    final List<Offset> holes = [
      const Offset(20.0, 20.0),   // Top Left
      const Offset(160.0, 20.0),  // Top Right
      const Offset(20.0, 120.0),  // Bottom Left
      const Offset(160.0, 120.0), // Bottom Right
    ];
    for (final h in holes) {
      canvas.drawCircle(h, 6.0, Paint()..color = const Color(0xFF64748B)); // washer
      canvas.drawCircle(h, 6.0, metalHole);
      canvas.drawCircle(h, 3.5, innerHole);
    }

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // Draw the 4 header pins at the top: VCC, GND, SCL, SDA
    _drawHeaderPin(canvas, 'VCC', const Offset(45, 7), Colors.redAccent);
    _drawHeaderPin(canvas, 'GND', const Offset(75, 7), Colors.grey);
    _drawHeaderPin(canvas, 'SCL', const Offset(105, 7), Colors.yellowAccent);
    _drawHeaderPin(canvas, 'SDA', const Offset(135, 7), Colors.orangeAccent);
  }

  static void _drawHeaderPin(Canvas canvas, String label, Offset dot, Color color) {
    // Draw copper ring on PCB around header pad
    canvas.drawCircle(dot, 6.5, Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0);
    // Draw silver pad
    canvas.drawCircle(dot, 5.0, Paint()..color = const Color(0xFFCBD5E1));
    // Draw center hole
    canvas.drawCircle(dot, 2.0, Paint()..color = const Color(0xFF0F172A));

    // Outer lead pin contact representation line extending to the top boundary
    canvas.drawLine(dot, Offset(dot.dx, 0.0), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 2);
    canvas.drawCircle(Offset(dot.dx, 0.0), 3.5, Paint()..color = color);

    // Text label printed on PCB below pad
    final tp = TextPainter(
      text: TextSpan(text: label,
          style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(dot.dx - tp.width / 2, dot.dy + 12));
  }

  @override
  bool shouldRepaint(_OLEDPainter old) => old.selected != selected;
}

class _BMP280Painter extends CustomPainter {
  final bool selected;
  const _BMP280Painter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 100.0, 90.0);
    // Draw module body (deep plum-purple board)
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF4C1D5C),
    );

    // Draw gold-rimmed mounting holes at the top corners
    final Paint goldPad = Paint()..color = const Color(0xFFD4AF37); // Metallic Gold
    final Paint silverRing = Paint()..color = const Color(0xFFCBD5E1);
    final Paint holePaint = Paint()..color = const Color(0xFF1E293B); // Inner dark hole

    void drawMountingHole(Offset center) {
      canvas.drawCircle(center, 9.0, goldPad);
      canvas.drawCircle(center, 7.5, silverRing);
      canvas.drawCircle(center, 5.0, holePaint);
    }
    drawMountingHole(const Offset(45.0, 25.0));   // Top Left
    drawMountingHole(const Offset(115.0, 25.0));  // Top Right

    // Draw copper tracks or PCB detail
    final Paint trackPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.25)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    
    // Draw gold trace lines from pins to sensor area
    for (int i = 0; i < 6; i++) {
      final double x = 35.0 + (i * 18.0);
      canvas.drawLine(Offset(x, 92), Offset(x, 80 + (i % 2) * 2), trackPaint);
    }

    // Draw the BMP280 metal sensor package (silver rectangle with a tiny hole)
    final Rect sensorRect = Rect.fromCenter(center: const Offset(80.0, 50.0), width: 24.0, height: 18.0);
    final Paint sensorPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE2E8F0), Color(0xFF94A3B8)],
      ).createShader(sensorRect);
    canvas.drawRRect(RRect.fromRectAndRadius(sensorRect, const Radius.circular(2)), sensorPaint);
    
    // Tiny pressure inlet hole in the sensor (top-left)
    canvas.drawCircle(const Offset(72.5, 45.5), 1.5, Paint()..color = const Color(0xFF1E293B));
    
    // Subtle sensor label
    _drawLabel(canvas, 'BMP280', const Offset(80, 48), 4.5, const Color(0xFF64748B), align: TextAlign.center);

    // Draw horizontal SMD component above the sensor
    final Rect smdTop = Rect.fromCenter(center: const Offset(80.0, 36.0), width: 8.0, height: 4.0);
    canvas.drawRect(smdTop, Paint()..color = const Color(0xFFB45309)); // Capacitor brown
    canvas.drawRect(Rect.fromLTWH(76.0, 34.0, 1.5, 4.0), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(82.5, 34.0, 1.5, 4.0), Paint()..color = const Color(0xFFCBD5E1));

    // Draw 4 tiny vertical SMD resistors/capacitors below the sensor
    final List<double> smdX = [68.0, 76.0, 84.0, 92.0];
    final List<Color> smdColors = [
      const Color(0xFF1E2022), // Resistor black
      const Color(0xFF1E2022), // Resistor black
      const Color(0xFF1E2022), // Resistor black
      const Color(0xFF1E2022), // Resistor black
    ];
    for (int i = 0; i < 4; i++) {
      final double cx = smdX[i];
      final Rect rRect = Rect.fromCenter(center: Offset(cx, 68.0), width: 4.0, height: 8.0);
      canvas.drawRect(rRect, Paint()..color = smdColors[i]);
      // Solder ends
      canvas.drawRect(Rect.fromLTWH(cx - 2.0, 64.0, 4.0, 1.5), Paint()..color = const Color(0xFFCBD5E1));
      canvas.drawRect(Rect.fromLTWH(cx - 2.0, 70.5, 4.0, 1.5), Paint()..color = const Color(0xFFCBD5E1));
    }

    // White silkscreen label for module name
    _drawLabel(canvas, 'BMP280', const Offset(80, 18), 7.5, Colors.white.withValues(alpha: 0.9),
        align: TextAlign.center);

    // Draw gold solder pads at the bottom of the PCB
    for (int i = 0; i < 6; i++) {
      final double x = 35.0 + (i * 18.0);
      final Offset padCenter = Offset(x, 92.0);
      canvas.drawCircle(padCenter, 4.5, goldPad);
      canvas.drawCircle(padCenter, 3.2, silverRing);
      canvas.drawCircle(padCenter, 1.6, holePaint);
    }

    // White silkscreen text labels for the pins printed on PCB above the pads
    final List<String> labels = ['VCC', 'GND', 'SCL', 'SDA', 'CSB', 'SDO'];
    for (int i = 0; i < 6; i++) {
      final double x = 35.0 + (i * 18.0);
      _drawLabel(
        canvas,
        labels[i],
        Offset(x, 80.0),
        5.5,
        Colors.white70,
        align: TextAlign.center,
      );
    }

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // Draw the header pins extending down and connection terminal dots
    final List<Color> pinColors = [
      Colors.redAccent,
      Colors.grey,
      Colors.yellowAccent,
      Colors.orangeAccent,
      Colors.blueAccent,
      Colors.purpleAccent,
    ];

    for (int i = 0; i < 6; i++) {
      final double x = 35.0 + (i * 18.0);
      final Offset dot = Offset(x, 115.0);

      // Silver header pin lead line extending down from PCB
      canvas.drawLine(
        Offset(x, 92.0),
        dot,
        Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round,
      );

      // Black plastic spacer block
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, 100.0), width: 8, height: 8),
        Paint()..color = const Color(0xFF1E293B),
      );

      // Colorful terminal dot for wire snap
      canvas.drawCircle(dot, 5, Paint()..color = pinColors[i]);
      canvas.drawCircle(dot, 5,
          Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    }
  }

  @override
  bool shouldRepaint(_BMP280Painter old) => old.selected != selected;
}

class _MPU6050Painter extends CustomPainter {
  final bool selected;
  const _MPU6050Painter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 140.0, 120.0);
    // Draw module body (deep GY-521 royal blue board)
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF0F5A9E),
    );

    // Draw realistic copper track details on the PCB
    final Paint trackPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.15)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    
    // Aesthetic tracks
    for (int i = 0; i < 8; i++) {
      final double y = 13.0 + (i * 16.0);
      canvas.drawLine(Offset(38, y), Offset(76, y), trackPaint);
      canvas.drawLine(Offset(76, y), Offset(86, y < 68 ? y + 8 : y - 8), trackPaint);
    }
    canvas.drawRect(const Rect.fromLTWH(86, 20, 32, 96), trackPaint);

    // Draw 8 gold circular solder pads on the PCB left edge
    final Paint padGold = Paint()..color = const Color(0xFFC5A059);
    final Paint padSilver = Paint()..color = const Color(0xFFCBD5E1);
    final Paint padHole = Paint()..color = const Color(0xFF0F172A);

    final List<String> pinLabels = ['VCC', 'GND', 'SCL', 'SDA', 'XDA', 'XCL', 'ADO', 'INT'];
    final List<Color> pinColors = [
      Colors.redAccent,
      Colors.grey,
      Colors.yellowAccent,
      Colors.orangeAccent,
      Colors.blueAccent,
      Colors.cyanAccent,
      Colors.tealAccent,
      Colors.purpleAccent
    ];

    for (int i = 0; i < 8; i++) {
      final double y = 13.0 + (i * 16.0);
      final Offset padCenter = Offset(38.0, y);

      // Gold outer ring
      canvas.drawCircle(padCenter, 4.5, padGold);
      // Silver inner pad
      canvas.drawCircle(padCenter, 3.2, padSilver);
      // Center hole
      canvas.drawCircle(padCenter, 1.6, padHole);

      // White silkscreen label next to pad
      final labelTp = TextPainter(
        text: TextSpan(
          text: pinLabels[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 7.0,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelTp.paint(canvas, Offset(46.0, y - labelTp.height / 2));
    }

    // Draw two gold-rimmed mounting holes on the right side
    void drawMountingHole(Offset center) {
      canvas.drawCircle(center, 9.5, padGold);
      canvas.drawCircle(center, 7.5, padSilver);
      canvas.drawCircle(center, 5.5, padHole);
    }
    drawMountingHole(const Offset(152.0, 24.0));   // Top Right
    drawMountingHole(const Offset(152.0, 116.0));  // Bottom Right

    // Vertical text "ITG/MPU" on right side
    canvas.save();
    canvas.translate(160.0, 70.0);
    canvas.rotate(-math.pi / 2);
    _drawLabel(canvas, 'ITG/MPU', Offset.zero, 8.5, Colors.white.withValues(alpha: 0.85), align: TextAlign.center);
    canvas.restore();

    // Draw main MPU6050 QFN Chip in the center
    final Offset chipCenter = const Offset(102.0, 68.0);
    final Rect chipRect = Rect.fromCenter(center: chipCenter, width: 32.0, height: 32.0);
    canvas.drawRect(chipRect, Paint()..color = const Color(0xFF1E2022));

    // Silver pin leads on the 4 sides of the QFN chip
    final Paint leadPaint = Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 0.8;
    for (int i = 0; i < 6; i++) {
      final double offset = -10.0 + (i * 4.0);
      // Left pins
      canvas.drawLine(Offset(84.0, chipCenter.dy + offset), Offset(86.0, chipCenter.dy + offset), leadPaint);
      // Right pins
      canvas.drawLine(Offset(118.0, chipCenter.dy + offset), Offset(120.0, chipCenter.dy + offset), leadPaint);
      // Top pins
      canvas.drawLine(Offset(chipCenter.dx + offset, 50.0), Offset(chipCenter.dx + offset, 52.0), leadPaint);
      // Bottom pins
      canvas.drawLine(Offset(chipCenter.dx + offset, 84.0), Offset(chipCenter.dx + offset, 86.0), leadPaint);
    }

    // Chip pin 1 indicator dot (top-left corner)
    canvas.drawCircle(const Offset(91.0, 57.0), 1.0, Paint()..color = const Color(0xFF94A3B8));

    // Chip text markings
    final String chipText = "INVENSENSE\nMPU-6050\nD4M073LB1\nEL 1544 E";
    final chipTp = TextPainter(
      text: TextSpan(
        text: chipText,
        style: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 4.0,
          fontWeight: FontWeight.w500,
          height: 1.2,
          fontFamily: 'monospace',
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    chipTp.paint(canvas, Offset(chipCenter.dx - chipTp.width / 2, chipCenter.dy - chipTp.height / 2));

    // Draw SOT-23-5 voltage regulator at top center
    const Offset regCenter = Offset(102.0, 24.0);
    final Rect regRect = Rect.fromCenter(center: regCenter, width: 10.0, height: 7.0);
    canvas.drawRect(regRect, Paint()..color = const Color(0xFF1E2022));
    // SOT-23 leads
    final Paint regLeadPaint = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1.0;
    canvas.drawLine(const Offset(98.0, 20.5), const Offset(96.0, 19.0), regLeadPaint);
    canvas.drawLine(const Offset(102.0, 20.5), const Offset(102.0, 19.0), regLeadPaint);
    canvas.drawLine(const Offset(106.0, 20.5), const Offset(108.0, 19.0), regLeadPaint);
    canvas.drawLine(const Offset(99.0, 27.5), const Offset(97.0, 29.0), regLeadPaint);
    canvas.drawLine(const Offset(105.0, 27.5), const Offset(107.0, 29.0), regLeadPaint);
    _drawLabel(canvas, 'S20I', const Offset(102.0, 22.0), 3.0, const Color(0xFF888888), align: TextAlign.center);

    // Draw Tantalum Capacitor (rectangular orange component with brown stripe)
    const Rect capRect = Rect.fromLTWH(126.0, 54.0, 8.0, 20.0);
    canvas.drawRect(capRect, Paint()..color = const Color(0xFFD97706)); // Amber/Orange
    // Tantalum stripe (polarity)
    canvas.drawRect(const Rect.fromLTWH(126.0, 54.0, 8.0, 4.0), Paint()..color = const Color(0xFF78350F)); // Dark brown
    // Metal solder terminals
    canvas.drawRect(const Rect.fromLTWH(126.0, 51.5, 8.0, 2.5), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(const Rect.fromLTWH(126.0, 74.0, 8.0, 2.5), Paint()..color = const Color(0xFFCBD5E1));
    _drawLabel(canvas, '476C', const Offset(130.0, 62.0), 3.5, const Color(0xFF78350F), align: TextAlign.center);

    // Draw other tiny SMD resistors and capacitors for high fidelity
    void drawSMD(Offset center, Color bodyColor, String code) {
      final Rect rRect = Rect.fromCenter(center: center, width: 8.0, height: 4.0);
      canvas.drawRect(rRect, Paint()..color = bodyColor);
      canvas.drawRect(Rect.fromLTWH(center.dx - 4.0, center.dy - 2.0, 1.5, 4.0), Paint()..color = const Color(0xFFCBD5E1));
      canvas.drawRect(Rect.fromLTWH(center.dx + 2.5, center.dy - 2.0, 1.5, 4.0), Paint()..color = const Color(0xFFCBD5E1));
      if (code.isNotEmpty) {
        _drawLabel(canvas, code, Offset(center.dx, center.dy - 1.5), 3.0, Colors.white70, align: TextAlign.center);
      }
    }
    // Capacitors (brown) and resistors (black)
    drawSMD(const Offset(88.0, 24.0), const Color(0xFFB45309), '');     // Cap
    drawSMD(const Offset(116.0, 24.0), const Color(0xFFB45309), '');    // Cap
    drawSMD(const Offset(88.0, 42.0), const Color(0xFF1E2022), '472');   // Resistor
    drawSMD(const Offset(116.0, 42.0), const Color(0xFF1E2022), '472');  // Resistor
    drawSMD(const Offset(88.0, 94.0), const Color(0xFF1E2022), '102');   // Resistor
    drawSMD(const Offset(116.0, 94.0), const Color(0xFF1E2022), '241');  // Resistor
    drawSMD(const Offset(102.0, 106.0), const Color(0xFFCBD5E1), '');   // Small crystal/diode

    // Draw X-Y-Z Axes silkscreen indicator at the bottom center
    final Paint axesPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    
    // X axis (horizontal right)
    canvas.drawLine(const Offset(110.0, 122.0), const Offset(124.0, 122.0), axesPaint);
    canvas.drawLine(const Offset(124.0, 122.0), const Offset(121.0, 120.0), axesPaint);
    canvas.drawLine(const Offset(124.0, 122.0), const Offset(121.0, 124.0), axesPaint);
    _drawLabel(canvas, 'X', const Offset(126.0, 118.0), 6.0, Colors.white.withValues(alpha: 0.8));

    // Y axis (vertical up)
    canvas.drawLine(const Offset(110.0, 122.0), const Offset(110.0, 112.0), axesPaint);
    canvas.drawLine(const Offset(110.0, 112.0), const Offset(108.0, 115.0), axesPaint);
    canvas.drawLine(const Offset(110.0, 112.0), const Offset(112.0, 115.0), axesPaint);
    _drawLabel(canvas, 'Y', const Offset(109.0, 105.0), 6.0, Colors.white.withValues(alpha: 0.8), align: TextAlign.center);

    // Z axis/gimbal curved arrow
    final Rect zArcRect = Rect.fromCircle(center: const Offset(110.0, 122.0), radius: 3.5);
    canvas.drawArc(zArcRect, 0.2, 4.5, false, axesPaint);
    canvas.drawCircle(const Offset(110.0, 122.0), 1.0, Paint()..color = Colors.white.withValues(alpha: 0.8));

    // Outer glow highlight when selected
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Call drawSidePin helper to draw connection wires and terminal dots, leaving labels empty
    // since we've already drawn high-quality white silkscreen text labels directly on the board.
    for (int i = 0; i < 8; i++) {
      final double y = 13.0 + (i * 16.0);
      _drawSidePin(
        canvas,
        '', // Empty label to avoid overlapping colored text
        Offset(7.0, y),
        Offset(30.0, y),
        pinColors[i],
        labelRight: true,
      );
    }
  }

  @override
  bool shouldRepaint(_MPU6050Painter old) => old.selected != selected;
}

class _HCSR04Painter extends CustomPainter {
  final bool selected;
  const _HCSR04Painter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect pcbRect = Rect.fromLTWH(10.0, 15.0, 140.0, 75.0);

    // Glow if selected
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // PCB board (classic blue)
    final Paint pcbPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F3D7A), Color(0xFF0A2B56)],
      ).createShader(pcbRect);
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)), pcbPaint);

    // PCB border
    canvas.drawRRect(
      RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)),
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // ── MOUNTING HOLES IN CORNERS ──
    final List<Offset> holes = [
      const Offset(18, 23),
      const Offset(142, 23),
      const Offset(18, 82),
      const Offset(142, 82),
    ];
    for (final hole in holes) {
      canvas.drawCircle(hole, 4, Paint()..color = const Color(0xFFE2E8F0));
      canvas.drawCircle(hole, 2.5, Paint()..color = const Color(0xFF1E293B));
    }

    // ── TRANSDUCERS (T and R) ──
    void drawTransducer(Offset center) {
      // Outer metallic cylinder shell
      final Paint shellPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: const [Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF475569)],
        ).createShader(Rect.fromCircle(center: center, radius: 24));
      canvas.drawCircle(center, 24, shellPaint);
      canvas.drawCircle(center, 24, Paint()..color = Colors.black26..style = PaintingStyle.stroke..strokeWidth = 1);

      // Inner black mesh recess
      final Paint meshPaint = Paint()
        ..shader = RadialGradient(
          colors: const [Color(0xFF3A3A3A), Color(0xFF121212)],
        ).createShader(Rect.fromCircle(center: center, radius: 21));
      canvas.drawCircle(center, 21, meshPaint);

      // Mesh grid lines
      final Paint gridLinePaint = Paint()
        ..color = Colors.black87
        ..strokeWidth = 0.5;
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: 21)));
      for (double d = -21; d <= 21; d += 4) {
        canvas.drawLine(Offset(center.dx + d, center.dy - 21), Offset(center.dx + d, center.dy + 21), gridLinePaint);
        canvas.drawLine(Offset(center.dx - 21, center.dy + d), Offset(center.dx + 21, center.dy + d), gridLinePaint);
      }
      canvas.restore();

      // Center core dome
      final Paint corePaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.2),
          colors: const [Color(0xFF94A3B8), Color(0xFF334155)],
        ).createShader(Rect.fromCircle(center: center, radius: 8));
      canvas.drawCircle(center, 8, corePaint);
      canvas.drawCircle(center, 8, Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 0.8);
    }

    drawTransducer(const Offset(40.0, 52.5));
    drawTransducer(const Offset(120.0, 52.5));

    // ── TEXT LABELS ──
    _drawLabel(canvas, 'HC-SR04', const Offset(80, 20), 8, Colors.white, align: TextAlign.center);
    _drawLabel(canvas, 'T', const Offset(22, 80), 9, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'R', const Offset(138, 80), 9, Colors.white70, align: TextAlign.center);

    // ── BOTTOM PINS ──
    final List<Map<String, dynamic>> pinsData = [
      {'name': 'VCC',  'x': 50.0, 'color': Colors.redAccent},
      {'name': 'TRIG', 'x': 70.0, 'color': Colors.orangeAccent},
      {'name': 'ECHO', 'x': 90.0, 'color': Colors.yellowAccent},
      {'name': 'GND',  'x': 110.0, 'color': Colors.grey},
    ];

    for (final pin in pinsData) {
      final double px = pin['x'] as double;
      final Color pColor = pin['color'] as Color;

      // Silver header pin lead
      canvas.drawLine(
        Offset(px, 90.0),
        Offset(px, 113.0),
        Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round,
      );

      // Black plastic spacer block
      canvas.drawRect(
        Rect.fromCenter(center: Offset(px, 93.0), width: 6, height: 6),
        Paint()..color = const Color(0xFF1E293B),
      );

      // Connector pin dot
      canvas.drawCircle(Offset(px, 113.0), 5, Paint()..color = pColor);
      canvas.drawCircle(Offset(px, 113.0), 5,
          Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    }

    // Vertical text labels printed on PCB
    void drawVerticalLabel(String text, Offset bottomCenter) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(color: Colors.white70, fontSize: 6.0, fontWeight: FontWeight.bold, height: 1.1),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();
      tp.paint(canvas, Offset(bottomCenter.dx - tp.width / 2, bottomCenter.dy - tp.height));
    }

    drawVerticalLabel('V\nC\nC', const Offset(50.0, 85.0));
    drawVerticalLabel('T\nR\nI\nG', const Offset(70.0, 85.0));
    drawVerticalLabel('E\nC\nH\nO', const Offset(90.0, 85.0));
    drawVerticalLabel('G\nN\nD', const Offset(110.0, 85.0));
  }

  @override
  bool shouldRepaint(_HCSR04Painter old) => old.selected != selected;
}

class _BuzzerPainter extends CustomPainter {
  final bool selected;
  const _BuzzerPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    // Draw lead lines to the left and right edges
    final Paint leadPaint = Paint()
      ..color = const Color(0xFFB8B8B8)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, cy), Offset(cx - 30, cy), leadPaint);
    canvas.drawLine(Offset(cx + 30, cy), Offset(size.width, cy), leadPaint);

    // Draw buzzer body (black circular cylinder)
    final Paint bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.25),
        radius: 0.8,
        colors: [Colors.grey.shade800, Colors.grey.shade900, Colors.black],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 36))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), 36, bodyPaint);
    canvas.drawCircle(Offset(cx, cy), 36, Paint()
      ..color = Colors.grey.shade700..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Draw sound emission hole in the middle
    canvas.drawCircle(Offset(cx, cy), 8, Paint()..color = const Color(0xFF111111));
    canvas.drawCircle(Offset(cx, cy), 8, Paint()
      ..color = Colors.grey.shade800..style = PaintingStyle.stroke..strokeWidth = 1);

    // Plus (+) sign near the left pin
    _drawLabel(canvas, '+', Offset(cx - 24, cy - 24), 14, Colors.redAccent, align: TextAlign.center);
    _drawLabel(canvas, 'BUZZER', Offset(cx, cy + 18), 7.5, Colors.white70, align: TextAlign.center);

    if (selected) {
      canvas.drawCircle(Offset(cx, cy), 38, Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // Terminals at the edges
    _drawSidePin(canvas, '+', Offset(7, cy), Offset(cx - 36, cy), Colors.redAccent, labelRight: true);
    _drawSidePin(canvas, '−', Offset(size.width - 7, cy), Offset(cx + 36, cy), Colors.blueAccent, labelRight: false);
  }

  @override
  bool shouldRepaint(_BuzzerPainter old) => old.selected != selected;
}

class _IRSensorPainter extends CustomPainter {
  final bool selected;
  const _IRSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(10.0, 10.0, 100.0, 80.0);
    // Draw module body (dark blue board)
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(6)),
        Paint()..color = const Color(0xFF0C1B40));

    // Draw copper tracks or PCB detail for realism
    final Paint trackPaint = Paint()
      ..color = const Color(0xFF1E3A8A).withValues(alpha: 0.3)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRect(const Rect.fromLTWH(20, 20, 80, 60), trackPaint);
    canvas.drawLine(const Offset(20, 45), const Offset(100, 45), trackPaint);

    // Draw LM393 IC in the middle (black rectangle with legs)
    const Rect icRect = Rect.fromLTWH(50.0, 35.0, 20.0, 30.0);
    canvas.drawRect(icRect, Paint()..color = const Color(0xFF1F1F1F));
    // Silver legs for IC
    final Paint legPaint = Paint()
      ..color = const Color(0xFFCCCCCC)
      ..strokeWidth = 1.5;
    for (double ly = 38.0; ly <= 62.0; ly += 8.0) {
      canvas.drawLine(Offset(46.0, ly), Offset(50.0, ly), legPaint);
      canvas.drawLine(Offset(70.0, ly), Offset(74.0, ly), legPaint);
    }
    // Dot on IC indicating pin 1
    canvas.drawCircle(const Offset(53.0, 38.0), 1.5, Paint()..color = const Color(0xFF888888));
    _drawLabel(canvas, 'LM393', const Offset(60, 48), 5.5, const Color(0xFF888888), align: TextAlign.center);

    // Blue potentiometer (square with circular dial/brass screw)
    const Rect potRect = Rect.fromLTWH(25.0, 38.0, 16.0, 16.0);
    canvas.drawRRect(RRect.fromRectAndRadius(potRect, const Radius.circular(2)), Paint()..color = const Color(0xFF0284C7));
    canvas.drawCircle(const Offset(33.0, 46.0), 5.0, Paint()..color = const Color(0xFF0369A1));
    canvas.drawCircle(const Offset(33.0, 46.0), 2.5, Paint()..color = const Color(0xFFF59E0B));

    // TX LED (Clear Blue/transparent) facing left (left edge of PCB is at x=10)
    final Paint txLedBody = Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.7);
    final Paint rxLedBody = Paint()..color = const Color(0xFF4B5563);

    // TX LED at y = 25
    canvas.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-3, 20, 13, 10),
            topLeft: const Radius.circular(4), bottomLeft: const Radius.circular(4)),
        txLedBody);
    canvas.drawLine(const Offset(10, 23), const Offset(20, 23), legPaint);
    canvas.drawLine(const Offset(10, 27), const Offset(20, 27), legPaint);

    // RX LED at y = 75
    canvas.drawRRect(
        RRect.fromRectAndCorners(const Rect.fromLTWH(-3, 70, 13, 10),
            topLeft: const Radius.circular(4), bottomLeft: const Radius.circular(4)),
        rxLedBody);
    canvas.drawLine(const Offset(10, 73), const Offset(20, 73), legPaint);
    canvas.drawLine(const Offset(10, 77), const Offset(20, 77), legPaint);

    // Silk screen labels
    _drawLabel(canvas, 'IR SENSOR', const Offset(60, 15), 7, Colors.white, align: TextAlign.center);
    _drawLabel(canvas, 'TX', const Offset(15, 32), 6, Colors.lightBlueAccent);
    _drawLabel(canvas, 'RX', const Offset(15, 62), 6, Colors.grey);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(6)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    _drawSidePin(canvas, 'VCC', const Offset(133, 25), const Offset(110, 25), Colors.redAccent,    labelRight: false);
    _drawSidePin(canvas, 'GND', const Offset(133, 50), const Offset(110, 50), Colors.grey,         labelRight: false);
    _drawSidePin(canvas, 'OUT', const Offset(133, 75), const Offset(110, 75), Colors.blueAccent,    labelRight: false);
  }

  @override
  bool shouldRepaint(_IRSensorPainter old) => old.selected != selected;
}

class _SoilMoistureSensorPainter extends CustomPainter {
  final bool selected;
  const _SoilMoistureSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Connecting Jumper Wires (Red & Grey/Black curves between board and probe)
    final Paint wireRedPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    final Paint wireGreyPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;

    final Path pathRed = Path()
      ..moveTo(93.0, 18.0)
      ..cubicTo(82.0, -1.0, 48.0, -1.0, 32.0, 14.0);
    final Path pathGrey = Path()
      ..moveTo(98.0, 18.0)
      ..cubicTo(86.0, 2.0, 52.0, 2.0, 38.0, 14.0);

    canvas.drawPath(pathRed, wireRedPaint);
    canvas.drawPath(pathGrey, wireGreyPaint);

    // 2. Draw Soil Probe (Left side)
    // Probe head (Black rectangular top piece)
    final Rect probeHeadRect = Rect.fromLTWH(18.0, 16.0, 34.0, 14.0);
    canvas.drawRRect(RRect.fromRectAndCorners(probeHeadRect, topLeft: const Radius.circular(3), topRight: const Radius.circular(3)), Paint()..color = const Color(0xFF18181B));
    
    // Gold/silver text on probe head
    _drawLabel(canvas, 'YL-69', const Offset(35.0, 20.0), 4.5, Colors.white60, align: TextAlign.center);
    // Silver rim mounting hole in center of probe head
    canvas.drawCircle(const Offset(35.0, 25.5), 1.8, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(const Offset(35.0, 25.5), 1.8, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 0.6);

    // Probe 2-pin connector at top of head
    canvas.drawRect(const Rect.fromLTWH(30.0, 10.0, 10.0, 6.0), Paint()..color = const Color(0xFFF59E0B)); // Yellow header block
    canvas.drawRect(const Rect.fromLTWH(31.5, 7.0, 1.5, 3.0), Paint()..color = const Color(0xFF94A3B8));
    canvas.drawRect(const Rect.fromLTWH(37.0, 7.0, 1.5, 3.0), Paint()..color = const Color(0xFF94A3B8));

    // Two prongs extending down (Pale greenish-yellow PCB)
    final Paint pcbProngPaint = Paint()..color = const Color(0xFFD9D99E);
    final Paint pcbProngBorder = Paint()
      ..color = const Color(0x33B8860B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Left Prong path
    final Path leftProng = Path()
      ..moveTo(20.0, 30.0)
      ..lineTo(31.0, 30.0)
      ..lineTo(31.0, 80.0)
      ..lineTo(25.5, 93.0) // Pointy tip
      ..lineTo(20.0, 80.0)
      ..close();

    // Right Prong path
    final Path rightProng = Path()
      ..moveTo(39.0, 30.0)
      ..lineTo(50.0, 30.0)
      ..lineTo(50.0, 80.0)
      ..lineTo(44.5, 93.0) // Pointy tip
      ..lineTo(39.0, 80.0)
      ..close();

    canvas.drawPath(leftProng, pcbProngPaint);
    canvas.drawPath(leftProng, pcbProngBorder);
    canvas.drawPath(rightProng, pcbProngPaint);
    canvas.drawPath(rightProng, pcbProngBorder);

    // Conductive silver grid rungs on prongs (ladder pattern)
    final Paint rungPaint = Paint()
      ..color = const Color(0xFFCBD5E1) // Silver color
      ..strokeWidth = 1.0;
    final Paint traceCenterPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 0.8;

    // Left prong grids
    canvas.drawLine(const Offset(25.5, 30.0), const Offset(25.5, 80.0), traceCenterPaint);
    // Right prong grids
    canvas.drawLine(const Offset(44.5, 30.0), const Offset(44.5, 80.0), traceCenterPaint);

    for (double ry = 36.0; ry <= 78.0; ry += 7.0) {
      // Left prong horizontal rungs
      canvas.drawLine(Offset(22.0, ry), Offset(29.0, ry), rungPaint);
      // Right prong horizontal rungs
      canvas.drawLine(Offset(41.0, ry), Offset(48.0, ry), rungPaint);
    }

    // 3. Draw Control Module (Right side)
    final Rect moduleRect = Rect.fromLTWH(82.0, 15.0, 28.0, 70.0);
    // Blue PCB Board
    canvas.drawRRect(RRect.fromRectAndRadius(moduleRect, const Radius.circular(2.5)), Paint()..color = const Color(0xFF0F5A82));
    // Gold edge border
    final Paint goldTrace = Paint()
      ..color = const Color(0x33F59E0B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawRRect(RRect.fromRectAndRadius(moduleRect.deflate(0.8), const Radius.circular(2.0)), goldTrace);

    // Trimmer Potentiometer (Blue square + silver dial)
    final Offset potCenter = Offset(96.0, 32.0);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: potCenter, width: 9.0, height: 9.0), const Radius.circular(1.0)), Paint()..color = const Color(0xFF2563EB));
    canvas.drawCircle(potCenter, 3.0, Paint()..color = const Color(0xFF94A3B8));
    final Paint screwPaint = Paint()..color = const Color(0xFF334155)..strokeWidth = 0.8;
    canvas.drawLine(Offset(potCenter.dx - 1.8, potCenter.dy), Offset(potCenter.dx + 1.8, potCenter.dy), screwPaint);
    canvas.drawLine(Offset(potCenter.dx, potCenter.dy - 1.8), Offset(potCenter.dx, potCenter.dy + 1.8), screwPaint);

    // LM393 Comparator IC (Black rectangle + silver legs)
    final Offset icCenter = Offset(96.0, 52.0);
    canvas.drawRect(Rect.fromCenter(center: icCenter, width: 10.0, height: 6.0), Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(icCenter.dx - 4.0, icCenter.dy - 2.0), 0.5, Paint()..color = Colors.white38);
    // IC Legs
    final Paint icLegs = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 0.8;
    for (double ly = icCenter.dy - 2.0; ly <= icCenter.dy + 2.0; ly += 1.5) {
      canvas.drawLine(Offset(icCenter.dx - 5.0, ly), Offset(icCenter.dx - 6.5, ly), icLegs);
      canvas.drawLine(Offset(icCenter.dx + 5.0, ly), Offset(icCenter.dx + 6.5, ly), icLegs);
    }

    // Probe 2-pin connector at top-center of control board
    canvas.drawRect(const Rect.fromLTWH(91.0, 15.0, 10.0, 4.0), Paint()..color = const Color(0xFF18181B)); // black block

    // SMT indicator LEDs near the bottom edge
    final Offset pwrLedPos = Offset(90.0, 72.0);
    final Offset sigLedPos = Offset(102.0, 72.0);
    
    // LED packages
    canvas.drawRect(Rect.fromCenter(center: pwrLedPos, width: 2.0, height: 1.2), Paint()..color = const Color(0xFFD1D5DB));
    canvas.drawRect(Rect.fromCenter(center: sigLedPos, width: 2.0, height: 1.2), Paint()..color = const Color(0xFFD1D5DB));
    
    // PWR LED (Red, always ON)
    canvas.drawCircle(pwrLedPos, 0.8, Paint()..color = const Color(0xFFEF4444));
    // Signal LED (Green, active)
    canvas.drawCircle(sigLedPos, 0.8, Paint()..color = const Color(0x3310B981)); // Dim when not triggered

    // Mounting hole in middle-left of control board
    final Offset holeCenter = Offset(96.0, 68.0);
    canvas.drawCircle(holeCenter, 2.0, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(holeCenter, 2.0, Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 0.6);

    // Labels
    _drawLabel(canvas, 'YL-38', const Offset(96.0, 20.0), 3.5, Colors.white38, align: TextAlign.center);

    // Highlight border when selected
    if (selected) {
      final Rect glowRect = Rect.fromLTRB(14.0, 6.0, 114.0, 96.0);
      canvas.drawRRect(RRect.fromRectAndRadius(glowRect, const Radius.circular(6)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 2.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    // 4 pin connectors on the right: VCC, GND, DO, AO
    _drawSidePin(canvas, 'VCC', const Offset(133, 20), const Offset(110, 20), Colors.redAccent,    labelRight: false);
    _drawSidePin(canvas, 'GND', const Offset(133, 40), const Offset(110, 40), Colors.grey,         labelRight: false);
    _drawSidePin(canvas, 'DO',  const Offset(133, 60), const Offset(110, 60), Colors.yellowAccent, labelRight: false);
    _drawSidePin(canvas, 'AO',  const Offset(133, 80), const Offset(110, 80), Colors.blueAccent,   labelRight: false);
  }

  @override
  bool shouldRepaint(_SoilMoistureSensorPainter old) => old.selected != selected;
}

class _WaterPumpMotorPainter extends CustomPainter {
  final bool selected;
  const _WaterPumpMotorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    
    // Lead lines to the bottom pins
    final Paint leadPaint = Paint()
      ..color = const Color(0xFFB8B8B8)..strokeWidth = 2.5..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(28, 113), const Offset(28, 90), leadPaint);
    canvas.drawLine(const Offset(112, 113), const Offset(112, 90), leadPaint);

    // Motor cylinder body (metallic silver-grey)
    final Rect motorRect = Rect.fromLTWH(40, 25, 60, 50);
    final Paint motorPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Colors.grey.shade400, Colors.grey.shade600, Colors.grey.shade800],
      ).createShader(motorRect);
    canvas.drawRRect(RRect.fromRectAndRadius(motorRect, const Radius.circular(4)), motorPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(motorRect, const Radius.circular(4)),
        Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);

    // Black plastic cap on the left (the actual impeller chamber)
    const Rect pumpHead = Rect.fromLTWH(25, 20, 15, 60);
    canvas.drawRRect(RRect.fromRectAndRadius(pumpHead, const Radius.circular(3)),
        Paint()..color = const Color(0xFF1E293B));

    // Water inlet nozzle (extending left)
    const Rect inletRect = Rect.fromLTWH(10, 45, 15, 10);
    canvas.drawRect(inletRect, Paint()..color = const Color(0xFF475569));
    
    // Water outlet nozzle (extending up)
    const Rect outletRect = Rect.fromLTWH(28, 5, 10, 15);
    canvas.drawRect(outletRect, Paint()..color = const Color(0xFF475569));

    // Labeling
    _drawLabel(canvas, 'PUMP MOTOR', Offset(cx, 82), 8, Colors.white, align: TextAlign.center);

    if (selected) {
      final Rect bounds = Rect.fromLTWH(25, 20, 75, 60);
      canvas.drawRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(4)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }

    // Bottom terminals
    _drawVertPin(canvas, '+', const Offset(28, 113), const Offset(28, 108), Colors.redAccent);
    _drawVertPin(canvas, '−', const Offset(112, 113), const Offset(112, 108), Colors.blueAccent);
  }

  static void _drawVertPin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color) {
    canvas.drawLine(dot, lineEnd,
        Paint()..color = const Color(0xFFB8B8B8)..strokeWidth = 2..strokeCap = StrokeCap.round);
    canvas.drawCircle(dot, 5, Paint()..color = color);
    canvas.drawCircle(dot, 5,
        Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1);
    final tp = TextPainter(
      text: TextSpan(text: label,
          style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(dot.dx - tp.width / 2, dot.dy + 3));
  }

  @override
  bool shouldRepaint(_WaterPumpMotorPainter old) => old.selected != selected;
}

class _RainSensorPainter extends CustomPainter {
  final bool selected;
  const _RainSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Blue PCB Amplifier Board on the left side
    const Rect ampRect = Rect.fromLTWH(18.0, 15.0, 22.0, 70.0);
    // PCB background with gradient for 3D look
    final Paint pcbPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)], // light royal blue to dark navy blue
      ).createShader(ampRect);
    canvas.drawRRect(RRect.fromRectAndRadius(ampRect, const Radius.circular(3)), pcbPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ampRect, const Radius.circular(3)),
      Paint()
        ..color = const Color(0xFF172554)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // PCB Copper Traces (subtle light blue lines to look like internal wiring)
    final Paint pcbTracePaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.25)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(23, 20), const Offset(23, 30), pcbTracePaint);
    canvas.drawLine(const Offset(35, 20), const Offset(35, 30), pcbTracePaint);
    canvas.drawLine(const Offset(29, 15), const Offset(29, 30), pcbTracePaint);
    canvas.drawLine(const Offset(29, 42), const Offset(29, 50), pcbTracePaint);
    canvas.drawLine(const Offset(25, 78), const Offset(25, 85), pcbTracePaint);
    canvas.drawLine(const Offset(33, 78), const Offset(33, 85), pcbTracePaint);

    // Draw comparator IC (LM393) with 3D bevel and notch
    const Rect icRect = Rect.fromLTWH(21.0, 32.0, 16.0, 10.0);
    canvas.drawRect(icRect, Paint()..color = const Color(0xFF111827)); // Very dark grey/black
    // 3D notch (Pin 1 marker)
    canvas.drawCircle(const Offset(23.0, 34.0), 0.8, Paint()..color = const Color(0xFF374151));
    // Legs
    final Paint legPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.0;
    for (double lx = 23.0; lx <= 35.0; lx += 4.0) {
      canvas.drawLine(Offset(lx, 29.5), Offset(lx, 32.0), legPaint);
      canvas.drawLine(Offset(lx, 42.0), Offset(lx, 44.5), legPaint);
    }
    _drawLabel(canvas, 'LM393', const Offset(29, 35.5), 3.5, const Color(0xFF94A3B8), align: TextAlign.center);

    // Blue potentiometer (Bourns square style trimmer pot)
    const Rect potRect = Rect.fromLTWH(23.0, 50.0, 12.0, 12.0);
    canvas.drawRRect(RRect.fromRectAndRadius(potRect, const Radius.circular(1.5)), Paint()..color = const Color(0xFF1D4ED8));
    // Screw dial (brass/silver trim core)
    canvas.drawCircle(const Offset(29.0, 56.0), 3.8, Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawCircle(const Offset(29.0, 56.0), 2.2, Paint()..color = const Color(0xFFB45309)); // brass screw center
    // Screw cross slot
    final Paint slotPaint = Paint()
      ..color = const Color(0xFF451A03)
      ..strokeWidth = 0.6;
    canvas.drawLine(const Offset(27.8, 56.0), const Offset(30.2, 56.0), slotPaint);
    canvas.drawLine(const Offset(29.0, 54.8), const Offset(29.0, 57.2), slotPaint);

    // Power and Signal LEDs with glass domes
    canvas.drawCircle(const Offset(24.0, 22.0), 1.5, Paint()..color = Colors.redAccent); // Power LED
    canvas.drawCircle(const Offset(24.0, 22.0), 0.7, Paint()..color = Colors.white.withValues(alpha: 0.7)); // Reflection
    canvas.drawCircle(const Offset(34.0, 22.0), 1.5, Paint()..color = Colors.lightGreenAccent.withValues(alpha: 0.5)); // Signal LED

    // 2-pin connector male header pins at the top of the blue PCB board
    canvas.drawRect(Rect.fromLTWH(25.0, 11.0, 8.0, 4.0), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRect(Rect.fromLTWH(27.0, 9.0, 1.0, 2.0), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(31.0, 9.0, 1.0, 2.0), Paint()..color = const Color(0xFFCBD5E1));

    // 2. Black Rain Sensor Plate on the right side
    const Rect plateRect = Rect.fromLTWH(68.0, 20.0, 52.0, 60.0);
    // Dark matte black texture
    canvas.drawRRect(RRect.fromRectAndRadius(plateRect, const Radius.circular(4)), Paint()..color = const Color(0xFF18181B));
    canvas.drawRRect(RRect.fromRectAndRadius(plateRect, const Radius.circular(4)), Paint()..color = const Color(0xFF3F3F46)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Corner silver/grey screw holes with inner dark circles and washers
    final Offset h1 = const Offset(72, 24);
    final Offset h2 = const Offset(116, 24);
    final Offset h3 = const Offset(72, 76);
    final Offset h4 = const Offset(116, 76);
    final Paint holeRimPaint = Paint()..color = const Color(0xFFCBD5E1);
    final Paint washerPaint = Paint()..color = const Color(0xFF94A3B8)..style = PaintingStyle.stroke..strokeWidth = 0.8;
    final Paint holeInnerPaint = Paint()..color = const Color(0xFF0F172A);
    for (final Offset h in [h1, h2, h3, h4]) {
      canvas.drawCircle(h, 2.5, holeRimPaint);
      canvas.drawCircle(h, 3.5, washerPaint);
      canvas.drawCircle(h, 1.2, holeInnerPaint);
    }

    // 2-pin connector male header on the left edge of the plate
    canvas.drawRect(Rect.fromLTWH(64.0, 46.0, 4.0, 8.0), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRect(Rect.fromLTWH(62.0, 47.5, 2.0, 1.2), Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawRect(Rect.fromLTWH(62.0, 51.5, 2.0, 1.2), Paint()..color = const Color(0xFFCBD5E1));

    // Vertical text label FC-37 written vertically on the left side of the sensor plate
    canvas.save();
    canvas.translate(72.0, 42.0);
    canvas.rotate(-math.pi / 2);
    _drawLabel(canvas, 'FC-37', Offset.zero, 4.5, Colors.white38, align: TextAlign.left);
    canvas.restore();

    // Metallic silver parallel tracks (Interdigitated interleaving comb design)
    final Paint trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0) // Silver metallic tracks
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    // Draw the two main comb rails (VCC and GND rails)
    // Left vertical rail
    canvas.drawLine(const Offset(78.0, 30.0), const Offset(78.0, 70.0), trackPaint);
    // Right vertical rail
    canvas.drawLine(const Offset(110.0, 30.0), const Offset(110.0, 70.0), trackPaint);

    // Left fingers (connected to left rail, extending right to x=106)
    final Paint fingerPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.4;
    for (double y = 33.0; y <= 67.0; y += 8.0) {
      canvas.drawLine(Offset(78.0, y), Offset(106.0, y), fingerPaint);
    }
    // Right fingers (connected to right rail, extending left to x=82)
    for (double y = 37.0; y <= 69.0; y += 8.0) {
      canvas.drawLine(Offset(82.0, y), Offset(110.0, y), fingerPaint);
    }

    // Connect edge connector pins to the VCC and GND rails (PCB traces on the plate)
    final Paint plateTracePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    // Connect pin 1 (y=48.5) to left rail top (y=30)
    canvas.drawPath(
      Path()
        ..moveTo(68.0, 48.5)
        ..lineTo(74.0, 48.5)
        ..lineTo(78.0, 44.5)
        ..lineTo(78.0, 30.0),
      plateTracePaint,
    );
    // Connect pin 2 (y=51.5) to right rail bottom (y=70)
    canvas.drawPath(
      Path()
        ..moveTo(68.0, 51.5)
        ..lineTo(74.0, 51.5)
        ..lineTo(76.0, 53.5)
        ..lineTo(76.0, 74.0)
        ..lineTo(110.0, 74.0)
        ..lineTo(110.0, 70.0),
      plateTracePaint,
    );

    // 3. Orange & Yellow Looping Jumper Wires with 3D Shadows & Black connector housing plugs
    // Crimp housings (plastic plugs)
    const Rect plug1 = Rect.fromLTWH(24.0, 8.0, 10.0, 4.0);
    const Rect plug2 = Rect.fromLTWH(60.0, 45.0, 4.0, 10.0);
    canvas.drawRect(plug1, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRect(plug2, Paint()..color = const Color(0xFF1E293B));

    // Shadows of looping wires (rendered below wires with an offset)
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final Path pathOrangeShadow = Path()
      ..moveTo(27.0, 8.0)
      ..cubicTo(19.0, -11.0, 44.0, -9.0, 51.0, 20.0)
      ..cubicTo(55.0, 32.0, 47.0, 49.0, 61.0, 49.0);
    final Path pathYellowShadow = Path()
      ..moveTo(31.0, 8.0)
      ..cubicTo(23.0, -9.0, 48.0, -7.0, 55.0, 22.0)
      ..cubicTo(59.0, 34.0, 51.0, 51.0, 61.0, 51.0);
    
    // Draw wire shadows
    canvas.save();
    canvas.translate(1.0, 1.5); // 3D depth offset
    canvas.drawPath(pathOrangeShadow, shadowPaint);
    canvas.drawPath(pathYellowShadow, shadowPaint);
    canvas.restore();

    // Loop wire color layers
    final Paint orangeWire = Paint()
      ..color = const Color(0xFFF97316)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final Path pathOrange = Path()
      ..moveTo(27.0, 8.0)
      ..cubicTo(19.0, -11.0, 44.0, -9.0, 51.0, 20.0)
      ..cubicTo(55.0, 32.0, 47.0, 49.0, 61.0, 48.0);
    canvas.drawPath(pathOrange, orangeWire);

    final Paint yellowWire = Paint()
      ..color = const Color(0xFFEAB308)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final Path pathYellow = Path()
      ..moveTo(31.0, 8.0)
      ..cubicTo(23.0, -9.0, 48.0, -7.0, 55.0, 22.0)
      ..cubicTo(59.0, 34.0, 51.0, 51.0, 61.0, 52.0);
    canvas.drawPath(pathYellow, yellowWire);

    if (selected) {
      // Glow when selected
      final Rect totalRect = Rect.fromLTWH(5.0, 5.0, 130.0, 90.0);
      canvas.drawRRect(RRect.fromRectAndRadius(totalRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // 4 pin connectors on the left: VCC, GND, DO, AO
    _drawSidePin(canvas, 'VCC', const Offset(7, 20), const Offset(18, 20), Colors.redAccent,    labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 40), const Offset(18, 40), Colors.grey,         labelRight: true);
    _drawSidePin(canvas, 'DO',  const Offset(7, 60), const Offset(18, 60), Colors.yellowAccent, labelRight: true);
    _drawSidePin(canvas, 'AO',  const Offset(7, 80), const Offset(18, 80), Colors.blueAccent,   labelRight: true);
  }

  @override
  bool shouldRepaint(_RainSensorPainter old) => old.selected != selected;
}

class _MQ2SensorPainter extends CustomPainter {
  final bool selected;
  const _MQ2SensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. PCB Board (Dark Blue/Grey)
    const Rect pcbRect = Rect.fromLTWH(30.0, 10.0, 120.0, 100.0);
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)),
        Paint()..color = const Color(0xFF0F2537)); // Dark steel-blue PCB

    // Draw grid mesh sensor body (MQ-2) on the right side of the board
    const Offset sensorCenter = Offset(105.0, 60.0);
    
    // Outer metal ring
    canvas.drawCircle(sensorCenter, 28, Paint()..color = const Color(0xFF64748B));
    canvas.drawCircle(sensorCenter, 28, Paint()
      ..color = const Color(0xFF475569)
      ..style = PaintingStyle.stroke..strokeWidth = 2);

    // Silver inner mesh area
    canvas.drawCircle(sensorCenter, 24, Paint()..color = const Color(0xFF94A3B8));
    
    // Mesh grid lines (Crosshatch pattern)
    final Paint meshPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 1.0;
    
    // Clip the crosshatch lines to the mesh circle
    canvas.save();
    final Path clipPath = Path()..addOval(Rect.fromCircle(center: sensorCenter, radius: 24));
    canvas.clipPath(clipPath);
    
    for (double i = -30; i <= 30; i += 6) {
      canvas.drawLine(
        Offset(sensorCenter.dx + i - 30, sensorCenter.dy - 30),
        Offset(sensorCenter.dx + i + 30, sensorCenter.dy + 30),
        meshPaint,
      );
      canvas.drawLine(
        Offset(sensorCenter.dx + i - 30, sensorCenter.dy + 30),
        Offset(sensorCenter.dx + i + 30, sensorCenter.dy - 30),
        meshPaint,
      );
    }
    canvas.restore();

    // Center dark core
    canvas.drawCircle(sensorCenter, 8, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(sensorCenter, 8, Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // LM393 IC (Small 8-pin package)
    const Rect icRect = Rect.fromLTWH(42.0, 20.0, 12.0, 16.0);
    canvas.drawRect(icRect, Paint()..color = const Color(0xFF1F1F1F));
    final Paint legPaint = Paint()..color = const Color(0xFFCCCCCC)..strokeWidth = 1.0;
    for (double ly = 23.0; ly <= 33.0; ly += 4.5) {
      canvas.drawLine(Offset(38.0, ly), Offset(42.0, ly), legPaint);
      canvas.drawLine(Offset(54.0, ly), Offset(58.0, ly), legPaint);
    }
    _drawLabel(canvas, '393', const Offset(48, 25), 4.5, const Color(0xFF888888), align: TextAlign.center);

    // Blue potentiometer
    const Rect potRect = Rect.fromLTWH(42.0, 48.0, 12.0, 12.0);
    canvas.drawRRect(RRect.fromRectAndRadius(potRect, const Radius.circular(1.5)), Paint()..color = const Color(0xFF0284C7));
    canvas.drawCircle(const Offset(48.0, 54.0), 3.5, Paint()..color = const Color(0xFF0369A1));
    canvas.drawCircle(const Offset(48.0, 54.0), 1.5, Paint()..color = const Color(0xFFF59E0B));

    // Power (Red) and DO (Green) status LEDs
    canvas.drawCircle(const Offset(44.0, 78.0), 2.2, Paint()..color = Colors.redAccent); // Power
    canvas.drawCircle(const Offset(52.0, 78.0), 2.2, Paint()..color = Colors.lightGreenAccent.withValues(alpha: 0.5)); // Digital Out

    // Label
    _drawLabel(canvas, 'MQ-2', const Offset(48, 90), 6.5, Colors.white, align: TextAlign.center);

    if (selected) {
      canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)), Paint()
        ..color = Colors.cyanAccent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // Connectors on the left: VCC, GND, AO, DO
    _drawSidePin(canvas, 'VCC', const Offset(7, 20), const Offset(30, 20), Colors.redAccent,    labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 45), const Offset(30, 45), Colors.grey,         labelRight: true);
    _drawSidePin(canvas, 'AO',  const Offset(7, 70), const Offset(30, 70), Colors.blueAccent,   labelRight: true);
    _drawSidePin(canvas, 'DO',  const Offset(7, 95), const Offset(30, 95), Colors.yellowAccent, labelRight: true);
  }

  @override
  bool shouldRepaint(_MQ2SensorPainter old) => old.selected != selected;
}

class _HallSensorPainter extends CustomPainter {
  final bool selected;
  const _HallSensorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30.0, 10.0, 100.0, 80.0);
    // Draw module body (matte black PCB)
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF1E2022),
    );

    // PCB outline border (white/light grey silkscreen outline)
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect.deflate(2.0), const Radius.circular(5.0)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Draw gold trace details
    final Paint trackPaint = Paint()
      ..color = const Color(0xFFC5A059).withValues(alpha: 0.25)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(60, 45), const Offset(65, 20), trackPaint);
    canvas.drawLine(const Offset(80, 45), const Offset(80, 20), trackPaint);
    canvas.drawLine(const Offset(100, 45), const Offset(95, 20), trackPaint);

    // Draw two mounting holes (silver ring with dark hole)
    void drawHole(Offset center, String label) {
      canvas.drawCircle(center, 5.0, Paint()..color = const Color(0xFFCBD5E1));
      canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFF0F172A));
      if (label.isNotEmpty) {
        _drawLabel(canvas, label, Offset(center.dx - 10, center.dy - 3), 7.0, Colors.white.withValues(alpha: 0.5));
      }
    }
    drawHole(const Offset(42.0, 20.0), 'L');  // Top-Left
    drawHole(const Offset(118.0, 20.0), '');   // Top-Right

    // Draw the 3 transistor solder pads in the center fanning out
    final Paint padGold = Paint()..color = const Color(0xFFC5A059);
    final Paint padSilver = Paint()..color = const Color(0xFFCBD5E1);
    final Paint padHole = Paint()..color = const Color(0xFF0F172A);

    final List<Offset> padOffsets = [
      const Offset(68.0, 42.0),
      const Offset(80.0, 42.0),
      const Offset(92.0, 42.0),
    ];

    for (final pad in padOffsets) {
      // White box around each pad
      canvas.drawRect(
        Rect.fromCenter(center: pad, width: 9.0, height: 9.0),
        Paint()..color = Colors.white.withValues(alpha: 0.15)..style = PaintingStyle.stroke..strokeWidth = 0.8,
      );
      canvas.drawCircle(pad, 3.5, padGold);
      canvas.drawCircle(pad, 2.5, padSilver);
      canvas.drawCircle(pad, 1.2, padHole);
    }

    // Draw the TO-92 Hall Effect Sensor chip fanned/bent at the top
    final Offset chipPos = const Offset(80.0, 0.0);
    // Draw the 3 bent silver leads fanning out from the pads to the chip
    final Paint leadPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(padOffsets[0], Offset(chipPos.dx - 3.5, chipPos.dy + 8), leadPaint);
    canvas.drawLine(padOffsets[1], Offset(chipPos.dx, chipPos.dy + 8), leadPaint);
    canvas.drawLine(padOffsets[2], Offset(chipPos.dx + 3.5, chipPos.dy + 8), leadPaint);

    // Draw the transistor body (angled TO-92)
    final Path packagePath = Path()
      ..moveTo(chipPos.dx - 7.5, chipPos.dy + 8)
      ..lineTo(chipPos.dx + 7.5, chipPos.dy + 8)
      ..lineTo(chipPos.dx + 5.5, chipPos.dy - 3)
      ..lineTo(chipPos.dx - 5.5, chipPos.dy - 3)
      ..close();
    canvas.drawPath(packagePath, Paint()..color = const Color(0xFF151515));
    canvas.drawPath(packagePath, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 0.8);

    // Chip text
    final chipTp1 = TextPainter(
      text: const TextSpan(
        text: '3144\nOH011',
        style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 4.0, fontWeight: FontWeight.bold, height: 1.1, fontFamily: 'monospace'),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    chipTp1.paint(canvas, Offset(chipPos.dx - chipTp1.width / 2, chipPos.dy));

    // Draw SMD Resistor R1
    const Rect r1Rect = Rect.fromLTWH(42.0, 30.0, 6.0, 11.0);
    canvas.drawRect(r1Rect, Paint()..color = const Color(0xFF101010)); // black resistor body
    canvas.drawRect(const Rect.fromLTWH(42.0, 30.0, 6.0, 2.0), padSilver);
    canvas.drawRect(const Rect.fromLTWH(42.0, 39.0, 6.0, 2.0), padSilver);
    _drawLabel(canvas, '103', const Offset(45, 34), 3.0, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'R1', const Offset(36, 31), 6.5, Colors.white.withValues(alpha: 0.6));

    // Draw power LED
    const Rect ledRect = Rect.fromLTWH(42.0, 55.0, 6.0, 10.0);
    canvas.drawRect(ledRect, Paint()..color = const Color(0x664ADE80)); // translucent green
    canvas.drawRect(const Rect.fromLTWH(42.0, 55.0, 6.0, 1.5), padSilver);
    canvas.drawRect(const Rect.fromLTWH(42.0, 63.5, 6.0, 1.5), padSilver);
    canvas.drawCircle(const Offset(45.0, 60.0), 2.0, Paint()..color = const Color(0xFF4ADE80)); // green diode core

    // Silk screen labels for pins on PCB next to header
    _drawLabel(canvas, '+', const Offset(38, 20), 9, Colors.white.withValues(alpha: 0.75));
    _drawLabel(canvas, '−', const Offset(38, 44), 10, Colors.white.withValues(alpha: 0.75));
    _drawLabel(canvas, 'S', const Offset(38, 70), 8, Colors.white.withValues(alpha: 0.75));

    // Black plastic pin header block on the left
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26.0, 18.0, 5.0, 64.0), const Radius.circular(1.0)),
      Paint()..color = const Color(0xFF111111),
    );

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Call drawSidePin to connect external wires (label is empty since we drew silkscreen on board)
    _drawSidePin(canvas, '', const Offset(7, 25), const Offset(26, 25), Colors.redAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 50), const Offset(26, 50), Colors.grey, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 75), const Offset(26, 75), Colors.lightGreenAccent, labelRight: true);
  }

  @override
  bool shouldRepaint(_HallSensorPainter old) => old.selected != selected;
}

class _ServoMotorPainter extends CustomPainter {
  final bool selected;
  const _ServoMotorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30, 10, 100, 80);
    final double cx = 90.0;
    final double cy = 38.0;

    // 1. Draw cable exit rubber grommet on the left of the body
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(27, 71, 4, 8), const Radius.circular(1)),
      Paint()..color = const Color(0xFF1E293B),
    );

    // 2. Draw sweeping ribbon cable wires from the grommet to the pins
    // Orange wire (Signal -> SIG pin at y=90)
    final Path orangePath = Path()
      ..moveTo(27, 73)
      ..cubicTo(15, 73, 10, 90, 30, 90);
    canvas.drawPath(
      orangePath,
      Paint()
        ..color = const Color(0xFFF97316) // Orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Red wire (VCC -> VCC pin at y=30)
    final Path redPath = Path()
      ..moveTo(27, 75)
      ..cubicTo(10, 75, 10, 30, 30, 30);
    canvas.drawPath(
      redPath,
      Paint()
        ..color = const Color(0xFFEF4444) // Red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Brown wire (GND -> GND pin at y=60)
    final Path brownPath = Path()
      ..moveTo(27, 77)
      ..cubicTo(12, 77, 10, 60, 30, 60);
    canvas.drawPath(
      brownPath,
      Paint()
        ..color = const Color(0xFF78350F) // Brown
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // 3. Draw internal cavity background for translucency
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFF0F172A),
    );

    // 4. Draw internal gears (visible through translucent blue housing)
    final Paint gearMetalPaint = Paint()
      ..color = const Color(0xFFEAB308).withValues(alpha: 0.25) // Brass gear glow
      ..style = PaintingStyle.fill;
    final Paint gearPlasticPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15) // White plastic gear glow
      ..style = PaintingStyle.fill;

    // Brass gear at (74, 38)
    canvas.drawCircle(const Offset(74, 38), 13, gearMetalPaint);
    canvas.drawCircle(const Offset(74, 38), 13, Paint()..color = const Color(0xFFCA8A04).withValues(alpha: 0.2)..style = PaintingStyle.stroke..strokeWidth = 2);

    // Main drive gear at (cx, cy)
    canvas.drawCircle(Offset(cx, cy), 16, gearPlasticPaint);
    canvas.drawCircle(Offset(cx, cy), 16, Paint()..color = Colors.white12..style = PaintingStyle.stroke..strokeWidth = 2);

    // Smaller gear at (104, 42)
    canvas.drawCircle(const Offset(104, 42), 9, gearPlasticPaint);

    // 5. Draw translucent blue body over internal gears
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()..color = const Color(0xCC1D4ED8), // 80% opacity blue
    );

    // 6. Draw mounting flanges/tabs (classic SG90 wings)
    final Paint tabPaint = Paint()..color = const Color(0xFF1E40AF);
    // Left tab
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(18, 40, 12, 16), const Radius.circular(2)),
      tabPaint,
    );
    // Right tab
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(130, 40, 12, 16), const Radius.circular(2)),
      tabPaint,
    );
    // Hole + washer in left tab
    canvas.drawCircle(const Offset(24, 48), 3.5, Paint()..color = Colors.grey.shade600..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(const Offset(24, 48), 2.0, Paint()..color = Colors.black);
    // Hole + washer in right tab
    canvas.drawCircle(const Offset(136, 48), 3.5, Paint()..color = Colors.grey.shade600..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawCircle(const Offset(136, 48), 2.0, Paint()..color = Colors.black);

    // 7. Draw top gear housing cylinder
    canvas.drawCircle(Offset(cx, cy), 18, Paint()..color = const Color(0xDD1D4ED8));
    // Curved highlight on cylinder
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: 14),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 8. Draw white plastic cross-horn (4-arm horn)
    final Paint hornPaint = Paint()
      ..color = const Color(0xFAECEFF1)
      ..style = PaintingStyle.fill;
    
    // Draw the 4 arms
    final Path hornPath = Path()
      ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: 9));

    // Up arm
    hornPath.moveTo(cx - 5, cy);
    hornPath.lineTo(cx - 3, cy - 25);
    hornPath.quadraticBezierTo(cx, cy - 28, cx + 3, cy - 25);
    hornPath.lineTo(cx + 5, cy);
    // Down arm
    hornPath.moveTo(cx - 5, cy);
    hornPath.lineTo(cx - 3, cy + 25);
    hornPath.quadraticBezierTo(cx, cy + 28, cx + 3, cy + 25);
    hornPath.lineTo(cx + 5, cy);
    // Left arm
    hornPath.moveTo(cx, cy - 5);
    hornPath.lineTo(cx - 25, cy - 3);
    hornPath.quadraticBezierTo(cx - 28, cy, cx - 25, cy + 3);
    hornPath.lineTo(cx, cy + 5);
    // Right arm
    hornPath.moveTo(cx, cy - 5);
    hornPath.lineTo(cx + 25, cy - 3);
    hornPath.quadraticBezierTo(cx + 28, cy, cx + 25, cy + 3);
    hornPath.lineTo(cx, cy + 5);

    canvas.drawPath(hornPath, hornPaint);
    canvas.drawPath(hornPath, Paint()..color = Colors.black12..style = PaintingStyle.stroke..strokeWidth = 0.5);

    // Draw holes in the arms (micro details!)
    final Paint holePaint = Paint()..color = Colors.black54;
    canvas.drawCircle(Offset(cx, cy - 14), 1.0, holePaint);
    canvas.drawCircle(Offset(cx, cy - 20), 1.0, holePaint);
    canvas.drawCircle(Offset(cx, cy + 14), 1.0, holePaint);
    canvas.drawCircle(Offset(cx, cy + 20), 1.0, holePaint);
    canvas.drawCircle(Offset(cx - 14, cy), 1.0, holePaint);
    canvas.drawCircle(Offset(cx - 20, cy), 1.0, holePaint);
    canvas.drawCircle(Offset(cx + 14, cy), 1.0, holePaint);
    canvas.drawCircle(Offset(cx + 20, cy), 1.0, holePaint);

    // 9. Draw horn screw in center
    canvas.drawCircle(Offset(cx, cy), 4.5, Paint()..color = Colors.grey.shade400);
    canvas.drawCircle(Offset(cx, cy), 4.5, Paint()..color = Colors.grey.shade600..style = PaintingStyle.stroke..strokeWidth = 0.5);
    // Phillips screw head lines (+)
    final Paint screwThreadPaint = Paint()..color = Colors.black54..strokeWidth = 1.0;
    canvas.drawLine(Offset(cx - 2, cy), Offset(cx + 2, cy), screwThreadPaint);
    canvas.drawLine(Offset(cx, cy - 2), Offset(cx, cy + 2), screwThreadPaint);

    // 10. Draw 3D reflective highlight lines along top & left of the body
    final Path highlightPath = Path()
      ..moveTo(30, 80)
      ..quadraticBezierTo(30, 10, 40, 10)
      ..lineTo(120, 10);
    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Shadow on bottom/right edges of body
    final Path shadowPath = Path()
      ..moveTo(130, 18)
      ..lineTo(130, 82)
      ..quadraticBezierTo(130, 90, 120, 90)
      ..lineTo(40, 90);
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // 11. Draw the "TOWER PRO" sticker label
    final Rect stickerRect = Rect.fromLTWH(38, 62, 84, 23);
    canvas.drawRRect(
      RRect.fromRectAndRadius(stickerRect, const Radius.circular(2)),
      Paint()..color = const Color(0xFF0F172A),
    );
    // Gold inner border
    canvas.drawRRect(
      RRect.fromRectAndRadius(stickerRect.deflate(1.5), const Radius.circular(1)),
      Paint()
        ..color = const Color(0xFFEAB308)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
    // Label Texts
    _drawLabel(canvas, 'TOWER PRO', Offset(cx, 64), 4.5, const Color(0xFFEAB308), align: TextAlign.center);
    _drawLabel(canvas, 'Micro Servo 9g', Offset(cx, 70), 3.5, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'SG90', Offset(cx, 74), 6.5, const Color(0xFFEAB308), align: TextAlign.center);

    // 12. Draw subtle name label 'SERVO MOTOR' at top center
    _drawLabel(canvas, 'SERVO MOTOR', const Offset(80, 14), 5.5, Colors.white24, align: TextAlign.center);

    // 13. Draw selection outline if selected
    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // 14. Connection pins/terminals on the left
    _drawSidePin(canvas, 'VCC', const Offset(7, 30), const Offset(30, 30), Colors.redAccent, labelRight: true);
    _drawSidePin(canvas, 'GND', const Offset(7, 60), const Offset(30, 60), Colors.grey, labelRight: true);
    _drawSidePin(canvas, 'SIG', const Offset(7, 90), const Offset(30, 90), Colors.pinkAccent, labelRight: true);
  }

  @override
  bool shouldRepaint(_ServoMotorPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _RotaryEncoderPainter
// ═══════════════════════════════════════════════════════════════════════════
class _RotaryEncoderPainter extends CustomPainter {
  final bool selected;
  const _RotaryEncoderPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect pcbRect = Rect.fromLTWH(10, 10, 120, 100);
    final Paint pcbPaint = Paint()..color = const Color(0xFF0F172A); // Black PCB
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)), pcbPaint);

    // Silkscreen white border
    final Paint screenPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect.deflate(4), const Radius.circular(4)), screenPaint);

    // Keyes / label texts
    _drawLabel(canvas, 'ROTARY ENCODER', const Offset(70, 18), 6.5, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'CLK', const Offset(115, 20), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'DT', const Offset(115, 40), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'SW', const Offset(115, 60), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, '+', const Offset(115, 80), 6.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'GND', const Offset(115, 100), 5.5, Colors.white30, align: TextAlign.right);
    
    // Keyes brand logo at bottom left
    _drawLabel(canvas, 'Keyes', const Offset(20, 96), 6.0, Colors.white38);

    // Knob Shaft Center
    final double cx = 65.0;
    final double cy = 60.0;

    // Metal casing base (silver square)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: 34, height: 34), const Radius.circular(2)),
      Paint()..color = const Color(0xFF94A3B8),
    );
    // Brass ring
    canvas.drawCircle(Offset(cx, cy), 12, Paint()..color = const Color(0xFFCA8A04));
    // Shaft cylinder
    canvas.drawCircle(Offset(cx, cy), 9, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawCircle(Offset(cx, cy), 9, Paint()..color = Colors.grey..style = PaintingStyle.stroke..strokeWidth = 1);
    
    // Center screw thread circle
    canvas.drawCircle(Offset(cx, cy), 3, Paint()..color = Colors.grey.shade400);

    // D-flat shadow edge
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: 8),
      -math.pi * 0.25,
      math.pi * 0.5,
      false,
      Paint()..color = Colors.black38..style = PaintingStyle.stroke..strokeWidth = 2,
    );

    // Connection pins on the right
    _drawSidePin(canvas, 'CLK', const Offset(133, 20), const Offset(118, 20), Colors.yellowAccent, labelRight: false);
    _drawSidePin(canvas, 'DT', const Offset(133, 40), const Offset(118, 40), Colors.orangeAccent, labelRight: false);
    _drawSidePin(canvas, 'SW', const Offset(133, 60), const Offset(118, 60), Colors.lightGreenAccent, labelRight: false);
    _drawSidePin(canvas, 'VCC', const Offset(133, 80), const Offset(118, 80), Colors.redAccent, labelRight: false);
    _drawSidePin(canvas, 'GND', const Offset(133, 100), const Offset(118, 100), Colors.grey, labelRight: false);

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  @override
  bool shouldRepaint(_RotaryEncoderPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _JoystickPainter
// ═══════════════════════════════════════════════════════════════════════════
class _JoystickPainter extends CustomPainter {
  final bool selected;
  const _JoystickPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect pcbRect = Rect.fromLTWH(10, 10, 120, 100);
    final Paint pcbPaint = Paint()..color = const Color(0xFF0F172A); // Black PCB
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)), pcbPaint);

    // Silkscreen white border
    final Paint screenPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect.deflate(4), const Radius.circular(4)), screenPaint);

    // Labels
    _drawLabel(canvas, 'JOYSTICK MODULE', const Offset(70, 18), 6.5, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'GND', const Offset(115, 20), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'VCC', const Offset(115, 40), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'VRX', const Offset(115, 60), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'VRY', const Offset(115, 80), 5.5, Colors.white30, align: TextAlign.right);
    _drawLabel(canvas, 'SW', const Offset(115, 100), 5.5, Colors.white30, align: TextAlign.right);

    // Gimbal Base (Circle)
    final double cx = 65.0;
    final double cy = 60.0;
    
    // Gimbal base casing (black outer circle, silver inner)
    canvas.drawCircle(Offset(cx, cy), 28, Paint()..color = const Color(0xFF1E293B));
    canvas.drawCircle(Offset(cx, cy), 28, Paint()..color = Colors.white10..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(Offset(cx, cy), 24, Paint()..color = Colors.black);
    
    // Joystick Knob handle (larger concentric circle with radial shading for 3D look)
    final Offset knobCenter = Offset(cx, cy);
    final double knobRadius = 16.0;
    canvas.drawCircle(
      knobCenter,
      knobRadius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF64748B), Color(0xFF0F172A)],
        ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius)),
    );
    canvas.drawCircle(knobCenter, knobRadius, Paint()..color = Colors.white24..style = PaintingStyle.stroke..strokeWidth = 1);
    
    // Tiny center knob thumb indent
    canvas.drawCircle(knobCenter, 6, Paint()..color = const Color(0xFF1E293B));

    // Connection pins on the right
    _drawSidePin(canvas, 'GND', const Offset(133, 20), const Offset(118, 20), Colors.grey, labelRight: false);
    _drawSidePin(canvas, 'VCC', const Offset(133, 40), const Offset(118, 40), Colors.redAccent, labelRight: false);
    _drawSidePin(canvas, 'VRX', const Offset(133, 60), const Offset(118, 60), Colors.yellowAccent, labelRight: false);
    _drawSidePin(canvas, 'VRY', const Offset(133, 80), const Offset(118, 80), Colors.orangeAccent, labelRight: false);
    _drawSidePin(canvas, 'SW', const Offset(133, 100), const Offset(118, 100), Colors.lightGreenAccent, labelRight: false);

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  @override
  bool shouldRepaint(_JoystickPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _L298NMotorDriverPainter
// ═══════════════════════════════════════════════════════════════════════════
class _L298NMotorDriverPainter extends CustomPainter {
  final bool selected;
  const _L298NMotorDriverPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(0, 10);
    const Rect pcbRect = Rect.fromLTWH(12, 12, 136, 136);
    final Paint pcbPaint = Paint()..color = const Color(0xFF991B1B); // Dark red PCB
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)), pcbPaint);

    // Silkscreen white border
    final Paint screenPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect.deflate(4), const Radius.circular(6)), screenPaint);

    // ── Corner Mounting Holes ──
    final Paint metalHolePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final List<Offset> holes = [
      const Offset(20, 20),
      const Offset(140, 20),
      const Offset(20, 140),
      const Offset(140, 140),
    ];
    for (final h in holes) {
      canvas.drawCircle(h, 4.5, Paint()..color = const Color(0xFF64748B)); // Washer
      canvas.drawCircle(h, 4.5, metalHolePaint);
      canvas.drawCircle(h, 2.5, Paint()..color = const Color(0xFF1E293B)); // Inner hole
    }

    // ── Heatsink (large black block on the left) ──
    const Rect heatRect = Rect.fromLTWH(16, 25, 30, 80);
    canvas.drawRect(heatRect, Paint()..color = const Color(0xFF1E293B)); // Dark grey base
    // Silver vertical fins on heatsink
    final Paint finPaint = Paint()..color = const Color(0xFF64748B)..strokeWidth = 1.5;
    for (double x = 20; x <= 42; x += 4) {
      canvas.drawLine(Offset(x, 25), Offset(x, 105), finPaint);
    }

    // L298 IC Package in front of heatsink
    const Rect icRect = Rect.fromLTWH(42, 35, 10, 56);
    canvas.drawRect(icRect, Paint()..color = const Color(0xFF0F172A));
    const Rect tabRect = Rect.fromLTWH(40, 35, 2, 56);
    canvas.drawRect(tabRect, Paint()..color = const Color(0xFF94A3B8));
    // Silver pins connecting to board
    final Paint pinLinePaint = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1.0;
    for (double y = 41; y <= 85; y += 4) {
      canvas.drawLine(Offset(52, y), Offset(60, y), pinLinePaint);
      canvas.drawCircle(Offset(60, y), 0.8, Paint()..color = const Color(0xFFF59E0B)); // Copper pads
    }

    // ── Diodes (micro details) ──
    final Paint diodeBody = Paint()..color = const Color(0xFF0F172A);
    final Paint diodeStripe = Paint()..color = const Color(0xFF94A3B8);
    // Top diodes
    for (double dx = 18; dx <= 42; dx += 8) {
      canvas.drawRect(Rect.fromLTWH(dx, 16, 6, 3), diodeBody);
      canvas.drawRect(Rect.fromLTWH(dx + 4, 16, 2, 3), diodeStripe);
      canvas.drawLine(Offset(dx - 2, 17.5), Offset(dx, 17.5), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 0.8);
      canvas.drawLine(Offset(dx + 6, 17.5), Offset(dx + 8, 17.5), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 0.8);
    }
    // Bottom diodes
    for (double dx = 18; dx <= 42; dx += 8) {
      canvas.drawRect(Rect.fromLTWH(dx, 138, 6, 3), diodeBody);
      canvas.drawRect(Rect.fromLTWH(dx + 4, 138, 2, 3), diodeStripe);
      canvas.drawLine(Offset(dx - 2, 139.5), Offset(dx, 139.5), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 0.8);
      canvas.drawLine(Offset(dx + 6, 139.5), Offset(dx + 8, 139.5), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 0.8);
    }

    // ── Electrolytic Capacitors & Regulator ──
    // Capacitor 1
    final Offset capCenter1 = const Offset(70, 75);
    canvas.drawCircle(capCenter1, 8.0, Paint()..color = const Color(0xFF334155));
    canvas.drawCircle(capCenter1, 8.0, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawArc(Rect.fromCircle(center: capCenter1, radius: 7.5), math.pi * 0.75, math.pi * 0.5, true, Paint()..color = const Color(0xFFCBD5E1));

    // Capacitor 2
    final Offset capCenter2 = const Offset(98, 50);
    canvas.drawCircle(capCenter2, 8.0, Paint()..color = const Color(0xFF334155));
    canvas.drawCircle(capCenter2, 8.0, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.drawArc(Rect.fromCircle(center: capCenter2, radius: 7.5), math.pi * 0.75, math.pi * 0.5, true, Paint()..color = const Color(0xFFCBD5E1));

    // 5V Regulator
    const Rect regRect = Rect.fromLTWH(76, 50, 14, 16);
    canvas.drawRect(regRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRect(const Rect.fromLTWH(76, 47, 14, 3), Paint()..color = const Color(0xFF94A3B8));

    // ── Blue Terminal Blocks ──
    final Paint blueBlockPaint = Paint()..color = const Color(0xFF1D4ED8);
    final Paint dividerPaint = Paint()..color = const Color(0xFF1E40AF)..strokeWidth = 1;

    // Motor 2 Out Block (top)
    const Rect topBlock = Rect.fromLTWH(68, 12, 44, 18);
    canvas.drawRect(topBlock, blueBlockPaint);
    canvas.drawLine(const Offset(90, 12), const Offset(90, 30), dividerPaint);
    
    final Offset screwTopL = const Offset(78, 21);
    final Offset screwTopR = const Offset(102, 21);
    _drawScrewHead(canvas, screwTopL);
    _drawScrewHead(canvas, screwTopR);
    
    _drawLabel(canvas, 'OUT4', const Offset(78, 32), 4.5, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'OUT3', const Offset(102, 32), 4.5, Colors.white70, align: TextAlign.center);

    // Motor 1 Out Block (bottom)
    const Rect bottomBlock = Rect.fromLTWH(68, 130, 44, 18);
    canvas.drawRect(bottomBlock, blueBlockPaint);
    canvas.drawLine(const Offset(90, 130), const Offset(90, 148), dividerPaint);
    
    final Offset screwBotL = const Offset(78, 139);
    final Offset screwBotR = const Offset(102, 139);
    _drawScrewHead(canvas, screwBotL);
    _drawScrewHead(canvas, screwBotR);

    _drawLabel(canvas, 'OUT1', const Offset(78, 122), 4.5, Colors.white70, align: TextAlign.center);
    _drawLabel(canvas, 'OUT2', const Offset(102, 122), 4.5, Colors.white70, align: TextAlign.center);

    // Power Terminal Block (right bottom)
    const Rect powerBlock = Rect.fromLTWH(116, 106, 32, 42);
    canvas.drawRect(powerBlock, blueBlockPaint);
    canvas.drawLine(const Offset(116, 120), const Offset(148, 120), dividerPaint);
    canvas.drawLine(const Offset(116, 134), const Offset(148, 134), dividerPaint);

    final Offset screwPwrT = const Offset(132, 114);
    final Offset screwPwrM = const Offset(132, 128);
    final Offset screwPwrB = const Offset(132, 142);
    _drawScrewHead(canvas, screwPwrT);
    _drawScrewHead(canvas, screwPwrM);
    _drawScrewHead(canvas, screwPwrB);

    _drawLabel(canvas, '5V', const Offset(108, 111), 4.5, Colors.white70, align: TextAlign.right);
    _drawLabel(canvas, 'GND', const Offset(108, 125), 4.5, Colors.white70, align: TextAlign.right);
    _drawLabel(canvas, '12V', const Offset(108, 139), 4.5, Colors.white70, align: TextAlign.right);

    // ── Black Header Pin Block (right top) ──
    const Rect headerRect = Rect.fromLTWH(136, 10, 12, 98);
    canvas.drawRect(headerRect, Paint()..color = const Color(0xFF1E293B));
    
    final Paint goldPinPaint = Paint()..color = const Color(0xFFF59E0B);
    final List<double> pinYs = [14, 32, 50, 68, 86, 104];
    final List<String> pLabels = ['ENB', 'IN4', 'IN3', 'IN2', 'IN1', 'ENA'];
    for (int i = 0; i < 6; i++) {
      canvas.drawRect(Rect.fromCenter(center: Offset(142, pinYs[i]), width: 4, height: 4), goldPinPaint);
      _drawLabel(canvas, pLabels[i], Offset(130, pinYs[i] - 3), 4.5, Colors.white54, align: TextAlign.right);
    }

    // Module name text in the center
    _drawLabel(canvas, 'L298N', const Offset(90, 72), 7.5, Colors.white60, align: TextAlign.center);
    _drawLabel(canvas, 'DRIVER', const Offset(90, 81), 5.5, Colors.white38, align: TextAlign.center);

    // ── External Connection Pins (Snap Dots) ──
    // Top
    _drawL298NExternalPin(canvas, 'OUT4', const Offset(78, 4), const Offset(78, 15), Colors.blueAccent, position: 'top');
    _drawL298NExternalPin(canvas, 'OUT3', const Offset(102, 4), const Offset(102, 15), Colors.blueAccent, position: 'top');
    // Bottom
    _drawL298NExternalPin(canvas, 'OUT1', const Offset(78, 158), const Offset(78, 145), Colors.lightBlueAccent, position: 'bottom');
    _drawL298NExternalPin(canvas, 'OUT2', const Offset(102, 158), const Offset(102, 145), Colors.lightBlueAccent, position: 'bottom');
    // Right upper controls
    _drawL298NExternalPin(canvas, 'ENB', const Offset(160, 14), const Offset(142, 14), Colors.cyanAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'IN4', const Offset(160, 32), const Offset(142, 32), Colors.orangeAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'IN3', const Offset(160, 50), const Offset(142, 50), Colors.orangeAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'IN2', const Offset(160, 68), const Offset(142, 68), Colors.yellowAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'IN1', const Offset(160, 86), const Offset(142, 86), Colors.yellowAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'ENA', const Offset(160, 104), const Offset(142, 104), Colors.cyanAccent, position: 'right');
    // Right lower power
    _drawL298NExternalPin(canvas, '5V', const Offset(160, 114), const Offset(132, 114), Colors.orangeAccent, position: 'right');
    _drawL298NExternalPin(canvas, 'GND', const Offset(160, 128), const Offset(132, 128), Colors.grey, position: 'right');
    _drawL298NExternalPin(canvas, '12V', const Offset(160, 142), const Offset(132, 142), Colors.redAccent, position: 'right');

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.restore();
  }

  void _drawScrewHead(Canvas canvas, Offset center) {
    final Paint metalScrewPaint = Paint()..color = const Color(0xFF94A3B8);
    canvas.drawCircle(center, 3.5, metalScrewPaint);
    canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFF475569)..style = PaintingStyle.stroke..strokeWidth = 0.5);
    canvas.drawLine(center - const Offset(2.2, 2.2), center + const Offset(2.2, 2.2), Paint()..color = const Color(0xFF475569)..strokeWidth = 0.8);
  }

  void _drawL298NExternalPin(Canvas canvas, String label, Offset dot, Offset lineEnd, Color color, {required String position}) {
    // Draw the pointer line
    canvas.drawLine(dot, lineEnd,
        Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1.5..strokeCap = StrokeCap.round);
    // Draw the pin dot circle
    canvas.drawCircle(dot, 4.5, Paint()..color = color);
    canvas.drawCircle(dot, 4.5,
        Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 0.8);
    
    // Draw the text label positioned cleanly outside
    final tp = TextPainter(
      text: TextSpan(
          text: label,
          style: TextStyle(color: color, fontSize: 7.0, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    
    Offset textOffset;
    switch (position) {
      case 'right':
        textOffset = Offset(dot.dx + 10, dot.dy - tp.height / 2);
        break;
      case 'left':
        textOffset = Offset(dot.dx - tp.width - 10, dot.dy - tp.height / 2);
        break;
      case 'top':
        textOffset = Offset(dot.dx - tp.width / 2, dot.dy + 8);
        break;
      case 'bottom':
        textOffset = Offset(dot.dx - tp.width / 2, dot.dy - tp.height - 8);
        break;
      default:
        textOffset = Offset(dot.dx + 10, dot.dy - tp.height / 2);
    }
    tp.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(_L298NMotorDriverPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  _BOMotorPainter
// ═══════════════════════════════════════════════════════════════════════════
class _BOMotorPainter extends CustomPainter {
  final bool selected;
  const _BOMotorPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    // ── Yellow Gearbox ──
    const Rect boxRect = Rect.fromLTWH(56, 18, 54, 64);
    const Rect neckRect = Rect.fromLTWH(36, 26, 20, 48);
    const Rect stubRect = Rect.fromLTWH(110, 46, 6, 8);
    
    // Rich gradient for molded yellow gearbox body
    final Shader gearboxShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFDE047), Color(0xFFEAB308), Color(0xFFCA8A04)],
    ).createShader(boxRect);
    final Paint yellowPaint = Paint()..shader = gearboxShader;
    
    canvas.drawRRect(RRect.fromRectAndRadius(boxRect, const Radius.circular(5)), yellowPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(neckRect, const Radius.circular(3)), yellowPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(stubRect, const Radius.circular(1.5)), yellowPaint);

    // Gearbox details/lines
    final Paint linePaint = Paint()
      ..color = Colors.black26
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(boxRect.deflate(4), const Radius.circular(3)), linePaint);
    canvas.drawLine(const Offset(83, 18), const Offset(83, 82), linePaint);

    // ── Internal Gear Silkscreens ──
    final Paint gearPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(const Offset(76, 40), 10.0, gearPaint);
    canvas.drawCircle(const Offset(76, 40), 5.0, gearPaint);
    canvas.drawCircle(const Offset(88, 60), 7.0, gearPaint);

    // ── Gearbox Mounting Holes ──
    void drawBOMountingHole(Offset center) {
      canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFF64748B).withValues(alpha: 0.8)); // silver ring
      canvas.drawCircle(center, 2.0, Paint()..color = const Color(0xFF0F172A)); // hollow center
    }
    drawBOMountingHole(const Offset(66, 32));
    drawBOMountingHole(const Offset(66, 68));

    // ── Output Shaft Axle (White plastic) ──
    final Paint axlePaint = Paint()..color = const Color(0xFFF8FAFC);
    final Paint axleBorderPaint = Paint()
      ..color = Colors.black38
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    // Protruding axles (top & bottom)
    const Rect topAxle = Rect.fromLTWH(86, 4, 10, 14);
    const Rect bottomAxle = Rect.fromLTWH(86, 82, 10, 14);
    canvas.drawRRect(RRect.fromRectAndRadius(topAxle, const Radius.circular(1.5)), axlePaint);
    canvas.drawRRect(RRect.fromRectAndRadius(topAxle, const Radius.circular(1.5)), axleBorderPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(bottomAxle, const Radius.circular(1.5)), axlePaint);
    canvas.drawRRect(RRect.fromRectAndRadius(bottomAxle, const Radius.circular(1.5)), axleBorderPaint);

    // Flat D-cut lines on protruding axles
    canvas.drawLine(const Offset(86, 8), const Offset(96, 8), linePaint);
    canvas.drawLine(const Offset(86, 92), const Offset(96, 92), linePaint);

    // Axle center ring inside yellow block
    canvas.drawCircle(const Offset(91, 50), 6, Paint()..color = const Color(0xFFE2E8F0));
    canvas.drawCircle(const Offset(91, 50), 6, linePaint);

    // ── DC Motor Cylinder (Metallic Shading) ──
    const Rect motorRect = Rect.fromLTWH(18, 30, 20, 40);
    final Shader motorShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF64748B), Color(0xFFCBD5E1), Color(0xFF94A3B8), Color(0xFF475569)],
      stops: [0.0, 0.35, 0.7, 1.0],
    ).createShader(motorRect);
    canvas.drawRRect(RRect.fromRectAndRadius(motorRect, const Radius.circular(3)), Paint()..shader = motorShader);
    
    // Metallic reflection highlight
    canvas.drawRect(
      const Rect.fromLTWH(20, 30, 4, 40),
      Paint()..color = Colors.white.withValues(alpha: 0.25),
    );

    // End cap (dark grey plastic)
    const Rect capRect = Rect.fromLTWH(14, 32, 4, 36);
    canvas.drawRRect(RRect.fromRectAndRadius(capRect, const Radius.circular(1)), Paint()..color = const Color(0xFF1E293B));

    // Brass tabs on end cap
    final Paint tabPaint = Paint()..color = const Color(0xFFD97706);
    canvas.drawRect(const Rect.fromLTWH(14, 35, 2.0, 4.0), tabPaint);
    canvas.drawRect(const Rect.fromLTWH(14, 61, 2.0, 4.0), tabPaint);

    // Clear plastic strap securing the motor
    const Rect strapRect = Rect.fromLTWH(24, 28, 6, 44);
    canvas.drawRRect(RRect.fromRectAndRadius(strapRect, const Radius.circular(1)), Paint()..color = Colors.white.withValues(alpha: 0.3));
    canvas.drawRRect(RRect.fromRectAndRadius(strapRect, const Radius.circular(1)), Paint()..color = Colors.black12..style = PaintingStyle.stroke..strokeWidth = 0.5);

    // ── Lead Wires ──
    final Paint wireRedPaint = Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    final Paint wireBlackPaint = Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1.5..strokeCap = StrokeCap.round;

    final Path wireRed = Path()
      ..moveTo(16, 37)
      ..quadraticBezierTo(9, 31, 7, 35);
    final Path wireBlack = Path()
      ..moveTo(16, 63)
      ..quadraticBezierTo(9, 69, 7, 65);
    canvas.drawPath(wireRed, wireRedPaint);
    canvas.drawPath(wireBlack, wireBlackPaint);

    // Polarity signs
    _drawLabel(canvas, '+', const Offset(14, 23), 8, Colors.redAccent);
    _drawLabel(canvas, '−', const Offset(14, 66), 10, Colors.blueAccent);

    // Brand Label
    _drawLabel(canvas, 'BO MOTOR', const Offset(83, 46), 6.5, Colors.black87, align: TextAlign.center);

    // Connection pins on the left (Snap nodes)
    _drawSidePin(canvas, 'PLUS', const Offset(7, 35), const Offset(16, 35), Colors.redAccent, labelRight: false);
    _drawSidePin(canvas, 'MINUS', const Offset(7, 65), const Offset(16, 65), Colors.blueAccent, labelRight: false);

    if (selected) {
      final Path selectPath = Path()
        ..addRRect(RRect.fromRectAndRadius(boxRect, const Radius.circular(5)))
        ..addRRect(RRect.fromRectAndRadius(neckRect, const Radius.circular(3)));
      canvas.drawPath(
        selectPath,
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
  }

  @override
  bool shouldRepaint(_BOMotorPainter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  CD4051 8-Channel Analog MUX Painter — 200 × 150
// ═══════════════════════════════════════════════════════════════════════════
class _CD4051Painter extends CustomPainter {
  final bool selected;
  const _CD4051Painter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect pcbRect = Rect.fromLTWH(30, 10, 140, 130);

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Purple PCB
    final Paint pcbPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3B1E54), Color(0xFF1E0A2A)],
      ).createShader(pcbRect);
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect, const Radius.circular(8)), pcbPaint);

    // Golden trace/border line
    final Paint borderPaint = Paint()
      ..color = const Color(0xFFC5A059).withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(RRect.fromRectAndRadius(pcbRect.deflate(2), const Radius.circular(6)), borderPaint);

    // Black chip in the middle
    const Rect chipRect = Rect.fromLTWH(75, 45, 50, 60);
    canvas.drawRRect(
      RRect.fromRectAndRadius(chipRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1A1A1A),
    );
    // White dot / notch on top of chip to show orientation
    canvas.drawCircle(const Offset(100, 52), 2.5, Paint()..color = Colors.grey.shade400);

    // Chip text label
    final tpChip = TextPainter(
      text: const TextSpan(
        text: "CD4051BE",
        style: TextStyle(color: Colors.white60, fontSize: 6.5, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpChip.paint(canvas, Offset(100 - tpChip.width / 2, 75 - tpChip.height / 2));

    // White text labels for pins on PCB
    // Left side: VCC, GND, S0, S1, S2, Z
    _drawLabel(canvas, 'VCC', const Offset(36, 17), 6.5, Colors.white60);
    _drawLabel(canvas, 'GND', const Offset(36, 37), 6.5, Colors.white60);
    _drawLabel(canvas, 'S0',  const Offset(36, 57), 6.5, Colors.white60);
    _drawLabel(canvas, 'S1',  const Offset(36, 77), 6.5, Colors.white60);
    _drawLabel(canvas, 'S2',  const Offset(36, 97), 6.5, Colors.white60);
    _drawLabel(canvas, 'Z',   const Offset(36, 117), 6.5, Colors.white60);

    // Right side: Y0, Y1, Y2, Y3, Y4, Y5, Y6, Y7
    _drawLabel(canvas, 'Y0', const Offset(150, 11), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y1', const Offset(150, 28), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y2', const Offset(150, 45), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y3', const Offset(150, 62), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y4', const Offset(150, 79), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y5', const Offset(150, 96), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y6', const Offset(150, 113), 6.5, Colors.white60);
    _drawLabel(canvas, 'Y7', const Offset(150, 130), 6.5, Colors.white60);

    // Main Title on PCB
    _drawLabel(canvas, '8-CH MUX', const Offset(100, 118), 7, Colors.purpleAccent, align: TextAlign.center);

    // Draw lines and pin dots via helpers
    // Left side: VCC, GND, S0, S1, S2, Z
    _drawSidePin(canvas, '', const Offset(7, 20),  const Offset(30, 20), Colors.redAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 40),  const Offset(30, 40), Colors.grey, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 60),  const Offset(30, 60), Colors.orangeAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 80),  const Offset(30, 80), Colors.yellowAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 100), const Offset(30, 100), Colors.greenAccent, labelRight: true);
    _drawSidePin(canvas, '', const Offset(7, 120), const Offset(30, 120), Colors.blueAccent, labelRight: true);

    // Right side: Y0 to Y7
    _drawSidePin(canvas, '', const Offset(193, 15),  const Offset(170, 15), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 32),  const Offset(170, 32), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 49),  const Offset(170, 49), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 66),  const Offset(170, 66), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 83),  const Offset(170, 83), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 100), const Offset(170, 100), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 117), const Offset(170, 117), Colors.cyanAccent, labelRight: false);
    _drawSidePin(canvas, '', const Offset(193, 134), const Offset(170, 134), Colors.cyanAccent, labelRight: false);
  }

  @override
  bool shouldRepaint(_CD4051Painter old) => old.selected != selected;
}

// ═══════════════════════════════════════════════════════════════════════════
//  3.7V Battery Painter — 140 × 100
// ═══════════════════════════════════════════════════════════════════════════
class _BatteryPainter extends CustomPainter {
  final bool selected;
  const _BatteryPainter({required this.selected});

  @override
  void paint(Canvas canvas, Size size) {
    const Rect bodyRect = Rect.fromLTWH(30, 20, 100, 60);

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
        Paint()
          ..color = Colors.cyanAccent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Battery Body (Blue gradient)
    final Paint bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0072FF), Color(0xFF00C6FF)],
      ).createShader(bodyRect);
    canvas.drawRRect(RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)), bodyPaint);

    // Golden Positive Cap
    const Rect capRect = Rect.fromLTWH(130, 38, 5, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(capRect, const Radius.circular(2)),
      Paint()..color = const Color(0xFFD4AF37),
    );

    // Positive terminal wire (Red)
    canvas.drawLine(const Offset(7, 30), const Offset(30, 30), Paint()..color = Colors.red..strokeWidth = 2);
    // Negative terminal wire (Black)
    canvas.drawLine(const Offset(7, 70), const Offset(30, 70), Paint()..color = Colors.black..strokeWidth = 2);

    // Label: 3.7V Li-ion
    final tp = TextPainter(
      text: const TextSpan(
        text: "3.7V Li-ion",
        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(80 - tp.width / 2, 50 - tp.height / 2));

    // Pin labels
    _drawLabel(canvas, '+', const Offset(20, 18), 11, Colors.redAccent);
    _drawLabel(canvas, '−', const Offset(20, 68), 13, Colors.blueAccent);
  }

  @override
  bool shouldRepaint(_BatteryPainter old) => old.selected != selected;
}

