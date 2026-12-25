import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/esp32_pin_model.dart';
import '../data/esp32_pins_data.dart';

class ESP32BoardWidget extends StatelessWidget {
  final void Function(
    String pin,
    Offset globalPosition,
    Offset pinLocalOffset,
  ) onPinSelected;

  final double width;
  final double height;
  final String? activePin;
  final Set<String>? activePins;
  final Map<String, Key>? pinKeys;

  const ESP32BoardWidget({
    super.key,
    required this.onPinSelected,
    this.width = 260,
    this.height = 430,
    this.activePin,
    this.activePins,
    this.pinKeys,
  });

  @override
  Widget build(BuildContext context) {
    const leftPins = [
      '3V3',
      'GND',
      '15',
      '2',
      '4',
      '16',
      '17',
      '5',
      '18',
      '19',
      '21',
      '3',
      '1',
      '22',
      '23',
    ];

    const rightPins = [
      'VIN',
      'GND',
      '13',
      '12',
      '14',
      '27',
      '26',
      '25',
      '33',
      '32',
      '35',
      '34',
      'VN',
      'VP',
      'EN',
    ];

    final double boardWidth = width;
    final double boardHeight = height;

    final double pinColumnWidth =
        math.max(48, boardWidth * 0.19);

    final double chipWidth =
        math.max(60, boardWidth * 0.31);

    final double wifiWidth =
        math.max(90, boardWidth * 0.44);

    final double footerWidth =
        math.max(70, boardWidth * 0.38);

    return SizedBox(
      width: boardWidth,
      height: boardHeight,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF232323),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.black,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            // LEFT PINS
            SizedBox(
              width: pinColumnWidth,
              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.spaceEvenly,
                children: leftPins
                    .map(
                      (pin) => _PinWidget(
                        key: pinKeys?[pin],
                        pin: pin,
                        isLeft: true,
                        boardWidth: boardWidth,
                        boardHeight: boardHeight,
                        onSelected: onPinSelected,
                        isActive: (activePins?.contains(pin) ?? false) || activePin == pin,
                      ),
                    )
                    .toList(),
              ),
            ),

            // CENTER ESP32 BODY
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(
                  vertical: boardHeight * 0.023,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius:
                      BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: boardHeight * 0.035,
                    ),

                    Container(
                      width: chipWidth,
                      height: boardHeight * 0.21,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius:
                            BorderRadius.circular(4),
                      ),
                      child: const Center(
                        child: Text(
                          'ESP32',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(
                      height: boardHeight * 0.03,
                    ),

                    Container(
                      width: wifiWidth,
                      height: boardHeight * 0.37,
                      decoration: BoxDecoration(
                        color: Colors.grey,
                        borderRadius:
                            BorderRadius.circular(6),
                      ),
                      child: const Center(
                        child: Text(
                          'WiFi\nBluetooth',
                          textAlign:
                              TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const Spacer(),

                    Container(
                      width: footerWidth,
                      height: boardHeight * 0.046,
                      decoration: BoxDecoration(
                        color: Colors.grey,
                        borderRadius:
                            BorderRadius.circular(4),
                      ),
                    ),

                    SizedBox(
                      height: boardHeight * 0.035,
                    ),
                  ],
                ),
              ),
            ),

            // RIGHT PINS
            SizedBox(
              width: pinColumnWidth,
              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.spaceEvenly,
                children: rightPins
                    .map(
                      (pin) => _PinWidget(
                        key: pin == 'GND' ? null : pinKeys?[pin],
                        pin: pin,
                        isLeft: false,
                        boardWidth: boardWidth,
                        boardHeight: boardHeight,
                        onSelected: onPinSelected,
                        isActive: (activePins?.contains(pin) ?? false) || activePin == pin,
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinMetadata {
  final String label;
  final String function;
  final Color color;

  const _PinMetadata(this.label, this.function, this.color);
}

class _PinFunctionTag {
  final String text;
  final String category; // 'power', 'gnd', 'en', 'gpio', 'spi', 'i2c', 'adc', 'dac', 'touch', 'uart', 'control'

  const _PinFunctionTag(this.text, this.category);
}

Color _getCategoryColor(String category) {
  switch (category) {
    case 'power': return const Color(0xFFD32F2F);   // Red
    case 'gnd': return const Color(0xFF424242);     // Dark Grey
    case 'en': return const Color(0xFF00BCD4);      // Cyan
    case 'gpio': return const Color(0xFF9C27B0);    // Purple
    case 'spi': return const Color(0xFF1976D2);     // Blue
    case 'i2c': return const Color(0xFF0D47A1);     // Dark Blue
    case 'adc': return const Color(0xFFE65100);     // Orange
    case 'dac': return const Color(0xFFFBC02D);     // Yellow/Amber
    case 'touch': return const Color(0xFF00796B);   // Greenish Teal
    case 'uart': return const Color(0xFF388E3C);    // Green
    case 'control': return const Color(0xFF78909C); // Light Blue Grey
    default: return Colors.grey;
  }
}

const Map<String, List<_PinFunctionTag>> _pinFunctionTags = {
  '3V3': [
    _PinFunctionTag('3.3V', 'power'),
    _PinFunctionTag('Power Output', 'power'),
  ],
  'GND': [
    _PinFunctionTag('GND', 'gnd'),
    _PinFunctionTag('Ground', 'gnd'),
  ],
  '15': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_3', 'adc'),
    _PinFunctionTag('Touch3', 'touch'),
    _PinFunctionTag('HSPI_CS', 'spi'),
  ],
  '2': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_2', 'adc'),
    _PinFunctionTag('Touch2', 'touch'),
    _PinFunctionTag('CS', 'control'),
  ],
  '4': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_0', 'adc'),
    _PinFunctionTag('Touch0', 'touch'),
  ],
  '16': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('U2_RXD', 'uart'),
  ],
  '17': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('U2_TXD', 'uart'),
  ],
  '5': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('VSPI_CS', 'spi'),
  ],
  '18': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('SCK', 'spi'),
    _PinFunctionTag('VSPI_CLK', 'spi'),
  ],
  '19': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('MISO', 'spi'),
    _PinFunctionTag('VSPI_MISO', 'spi'),
  ],
  '21': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('SDA', 'i2c'),
  ],
  '3': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('U0_RXD', 'uart'),
    _PinFunctionTag('CLK2', 'control'),
  ],
  '1': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('U0_TXD', 'uart'),
    _PinFunctionTag('CLK3', 'control'),
  ],
  '22': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('SCL', 'i2c'),
  ],
  '23': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('MOSI', 'spi'),
    _PinFunctionTag('VSPI_MOSI', 'spi'),
  ],
  'VIN': [
    _PinFunctionTag('VIN', 'power'),
    _PinFunctionTag('5V Power', 'power'),
  ],
  '13': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_4', 'adc'),
    _PinFunctionTag('Touch4', 'touch'),
    _PinFunctionTag('HSPI_MOSI', 'spi'),
  ],
  '12': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_5', 'adc'),
    _PinFunctionTag('Touch5', 'touch'),
    _PinFunctionTag('HSPI_MISO', 'spi'),
  ],
  '14': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_6', 'adc'),
    _PinFunctionTag('Touch6', 'touch'),
    _PinFunctionTag('HSPI_CLK', 'spi'),
  ],
  '27': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_7', 'adc'),
    _PinFunctionTag('Touch7', 'touch'),
  ],
  '26': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_9', 'adc'),
    _PinFunctionTag('DAC2', 'dac'),
  ],
  '25': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC2_8', 'adc'),
    _PinFunctionTag('DAC1', 'dac'),
  ],
  '33': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC1_5', 'adc'),
    _PinFunctionTag('Touch8', 'touch'),
    _PinFunctionTag('XTAL32', 'control'),
  ],
  '32': [
    _PinFunctionTag('Digital Input/Output', 'gpio'),
    _PinFunctionTag('ADC1_4', 'adc'),
    _PinFunctionTag('Touch9', 'touch'),
    _PinFunctionTag('XTAL32', 'control'),
  ],
  '35': [
    _PinFunctionTag('Digital Input', 'gpio'),
    _PinFunctionTag('ADC1_7', 'adc'),
  ],
  '34': [
    _PinFunctionTag('Digital Input', 'gpio'),
    _PinFunctionTag('ADC1_6', 'adc'),
  ],
  'VN': [
    _PinFunctionTag('Digital Input', 'gpio'),
    _PinFunctionTag('ADC1_3', 'adc'),
    _PinFunctionTag('SensVN', 'control'),
  ],
  'VP': [
    _PinFunctionTag('Digital Input', 'gpio'),
    _PinFunctionTag('ADC1_0', 'adc'),
    _PinFunctionTag('SensVP', 'control'),
  ],
  'EN': [
    _PinFunctionTag('EN', 'en'),
    _PinFunctionTag('RST', 'en'),
  ],
};

const Map<String, _PinMetadata> _pinMetadata = {
  '3V3': _PinMetadata('3V3', '3.3V', Colors.redAccent),
  'GND': _PinMetadata('GND', 'GND', Color(0xFF888888)),
  '15': _PinMetadata('15', 'CS', Colors.cyanAccent),
  '2': _PinMetadata('2', 'LED', Colors.yellowAccent),
  '4': _PinMetadata('4', 'TOUCH', Colors.lightGreenAccent),
  '16': _PinMetadata('16', 'RX2', Colors.tealAccent),
  '17': _PinMetadata('17', 'TX2', Colors.tealAccent),
  '5': _PinMetadata('5', 'CS', Colors.cyanAccent),
  '18': _PinMetadata('18', 'SCK', Colors.cyanAccent),
  '19': _PinMetadata('19', 'MISO', Colors.cyanAccent),
  '21': _PinMetadata('21', 'SDA', Colors.orangeAccent),
  '3': _PinMetadata('3', 'RX0', Colors.tealAccent),
  '1': _PinMetadata('1', 'TX0', Colors.tealAccent),
  '22': _PinMetadata('22', 'SCL', Colors.orangeAccent),
  '23': _PinMetadata('23', 'MOSI', Colors.cyanAccent),
  'VIN': _PinMetadata('VIN', '5V', Colors.redAccent),
  '13': _PinMetadata('13', 'MOSI', Colors.cyanAccent),
  '12': _PinMetadata('12', 'MISO', Colors.cyanAccent),
  '14': _PinMetadata('14', 'SCK', Colors.cyanAccent),
  '27': _PinMetadata('27', 'ADC', Colors.purpleAccent),
  '26': _PinMetadata('26', 'DAC', Colors.pinkAccent),
  '25': _PinMetadata('25', 'DAC', Colors.pinkAccent),
  '33': _PinMetadata('33', 'ADC', Colors.purpleAccent),
  '32': _PinMetadata('32', 'ADC', Colors.purpleAccent),
  '35': _PinMetadata('35', 'ADC', Colors.purpleAccent),
  '34': _PinMetadata('34', 'ADC', Colors.purpleAccent),
  'VN': _PinMetadata('39', 'VN', Colors.redAccent),
  'VP': _PinMetadata('36', 'VP', Colors.redAccent),
  'EN': _PinMetadata('EN', 'RST', Colors.amberAccent),
};

class _PinWidget extends StatefulWidget {
  final String pin;
  final bool isLeft;
  final double boardWidth;
  final double boardHeight;
  final bool isActive;

  final void Function(
    String,
    Offset,
    Offset,
  ) onSelected;

  const _PinWidget({
    super.key,
    required this.pin,
    required this.isLeft,
    required this.boardWidth,
    required this.boardHeight,
    required this.onSelected,
    this.isActive = false,
  });

  @override
  State<_PinWidget> createState() => _PinWidgetState();
}

class _PinWidgetState extends State<_PinWidget> {
  final GlobalKey<TooltipState> _tooltipKey = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final double pinColumnWidth =
        math.max(48, widget.boardWidth * 0.19);

    final tags = _pinFunctionTags[widget.pin] ?? [];

    final tooltipSpan = TextSpan(
      children: [
        TextSpan(
          text: 'Pin ${widget.pin} Functions:\n\n',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        ...tags.map((tag) => WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.only(right: 4, bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
            decoration: BoxDecoration(
              color: _getCategoryColor(tag.category),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              tag.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        )),
      ],
    );

    return Builder(
      builder: (ctx) {
        return Tooltip(
          key: _tooltipKey,
          triggerMode: TooltipTriggerMode.tap,
          richMessage: tooltipSpan,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E3F).withOpacity(0.95),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.5), width: 1.2),
          ),
          preferBelow: false,
          waitDuration: const Duration(milliseconds: 300),
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              _tooltipKey.currentState?.ensureTooltipVisible();

              final RenderBox pinBox =
                  ctx.findRenderObject()
                      as RenderBox;

              final Offset globalPos =
                  pinBox.localToGlobal(
                Offset(
                  pinBox.size.width / 2,
                  pinBox.size.height / 2,
                ),
              );

              widget.onSelected(
                widget.pin,
                globalPos,
                Offset(
                  pinBox.size.width / 2,
                  pinBox.size.height / 2,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  if (widget.isLeft) _dot(widget.pin),

                  if (widget.isLeft)
                    SizedBox(
                      width: widget.boardWidth * 0.008,
                    ),

                  SizedBox(
                    width: pinColumnWidth * 0.58,
                    child: Builder(
                      builder: (context) {
                        final meta = _pinMetadata[widget.pin];
                        final double baseFontSize = math.max(7.0, widget.boardWidth * 0.028);
                        if (meta != null) {
                          return Text(
                            meta.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: baseFontSize,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }
                        return Text(
                          widget.pin,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: baseFontSize,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),

                  if (!widget.isLeft)
                    SizedBox(
                      width: widget.boardWidth * 0.008,
                    ),

                  if (!widget.isLeft) _dot(widget.pin),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _dot(String pinName) {
    Color pinColor = Colors.green;

    if (pinName == "GND") {
      pinColor = const Color(0xFF555555);
    } else if (pinName == "3V3" ||
        pinName == "VIN") {
      pinColor = Colors.red;
    }

    return Container(
      width: widget.isActive ? 18 : 14,
      height: widget.isActive ? 14 : 10,
      decoration: BoxDecoration(
        color: widget.isActive ? Colors.cyanAccent : pinColor,
        borderRadius: BorderRadius.circular(widget.isActive ? 4 : 3),
        border: Border.all(
          color: widget.isActive ? Colors.cyanAccent : Colors.white24,
          width: 1.0,
        ),
        boxShadow: widget.isActive
            ? [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.8),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
    );
  }
}








