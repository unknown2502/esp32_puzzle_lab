import 'package:flutter/material.dart';
import '../services/game_state.dart';
import '../services/audio_service.dart';

class ComponentPanel extends StatelessWidget {
  final Function(String) onAdd;
  final ValueChanged<String>? onDragStarted;
  final VoidCallback? onDragEnd;
  final List<String> components;
  final double? width;
  final Map<String, GlobalKey>? itemKeys;
  final GlobalKey? activeTargetKey;
  final bool showHeader;

  const ComponentPanel({
    super.key,
    required this.onAdd,
    required this.components,
    this.width,
    this.onDragStarted,
    this.onDragEnd,
    this.itemKeys,
    this.activeTargetKey,
    this.showHeader = true,
  });

  IconData _icon(String name) {
    final u = name.toUpperCase();

    if (u.contains('LED') && !u.contains('OLED')) return Icons.lightbulb;
    if (u.contains('RESISTOR')) return Icons.linear_scale;
    if (u.contains('BUTTON') || u.contains('BTN')) {
      return Icons.radio_button_checked;
    }
    if (u.contains('TOUCH')) return Icons.touch_app;
    if (u.contains('LDR')) return Icons.wb_sunny_outlined;
    if (u.contains('RELAY')) return Icons.power;
    if (u.contains('POWER') || u.contains('SUPPLY')) {
      return Icons.battery_charging_full;
    }
    if (u.contains('LAMP')) return Icons.lightbulb_outline;
    if (u.contains('DHT11')) return Icons.thermostat;
    if (u.contains('MQ-2') || u.contains('GAS')) return Icons.co2;
    if (u.contains('FAN')) return Icons.wind_power;
    if (u.contains('OLED')) return Icons.screenshot_monitor;
    if (u.contains('HC SR04') || u.contains('HC-SR04')) return Icons.sensors;
    if (u.contains('BUZZER')) return Icons.campaign;
    if (u.contains('IR SENSOR') || u.contains('IR-SENSOR')) return Icons.radar;
    if (u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR')) return Icons.grass;
    if (u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION')) return Icons.umbrella;
    if (u.contains('BO MOTOR')) return Icons.toys;
    if (u.contains('ENCODER')) return Icons.adjust;
    if (u.contains('L298N')) return Icons.developer_board;
    if (u.contains('WATER PUMP') || u.contains('MOTOR')) return Icons.water_drop;
    if (u.contains('BMP')) return Icons.air;
    if (u.contains('MPU')) return Icons.screen_rotation;
    if (u.contains('HALL')) return Icons.settings_input_hdmi;
    if (u.contains('SERVO')) return Icons.rotate_right;
    if (u.contains('JOYSTICK')) return Icons.sports_esports;
    if (u.contains('CD4051') || u.contains('MUX')) return Icons.developer_board;
    if (u.contains('BATTERY')) return Icons.battery_charging_full;

    return Icons.memory;
  }

  Color _color(String name) {
    final u = name.toUpperCase();

    if (u.contains('RED')) return Colors.red;
    if (u.contains('YELLOW')) return Colors.yellow;
    if (u.contains('GREEN')) return Colors.green;
    if (u.contains('LED') && !u.contains('OLED')) return Colors.orangeAccent;
    if (u.contains('BUTTON') || u.contains('BTN')) {
      return Colors.blueAccent;
    }
    if (u.contains('TOUCH')) return Colors.orange;
    if (u.contains('LDR')) return Colors.yellowAccent;
    if (u.contains('RELAY')) return Colors.blue;
    if (u.contains('POWER') || u.contains('SUPPLY')) {
      return Colors.deepOrange;
    }
    if (u.contains('LAMP')) return Colors.amber;
    if (u.contains('DHT11')) return Colors.tealAccent;
    if (u.contains('MQ-2') || u.contains('GAS')) return Colors.tealAccent;
    if (u.contains('FAN')) return Colors.cyanAccent;
    if (u.contains('OLED')) return Colors.blueAccent;
    if (u.contains('HC SR04') || u.contains('HC-SR04')) return Colors.purpleAccent;
    if (u.contains('BUZZER')) return Colors.redAccent;
    if (u.contains('IR SENSOR') || u.contains('IR-SENSOR')) return Colors.indigoAccent;
    if (u.contains('SOIL MOISTURE') || u.contains('SOIL SENSOR')) return Colors.lightGreenAccent;
    if (u.contains('RAIN SENSOR') || u.contains('RAIN DETECTION')) return Colors.lightBlueAccent;
    if (u.contains('BO MOTOR')) return Colors.amberAccent;
    if (u.contains('ENCODER')) return Colors.deepPurpleAccent;
    if (u.contains('L298N')) return Colors.redAccent;
    if (u.contains('WATER PUMP') || u.contains('MOTOR')) return Colors.blueAccent;
    if (u.contains('BMP')) return Colors.purpleAccent;
    if (u.contains('MPU')) return Colors.tealAccent;
    if (u.contains('HALL')) return Colors.lightGreenAccent;
    if (u.contains('SERVO')) return Colors.pinkAccent;
    if (u.contains('JOYSTICK')) return Colors.indigo;
    if (u.contains('CD4051') || u.contains('MUX')) return Colors.purpleAccent;
    if (u.contains('BATTERY')) return Colors.blueAccent;

    return Colors.blueGrey;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: width != null
          ? BoxConstraints(maxWidth: width!)
          : const BoxConstraints.expand(),
      decoration: const BoxDecoration(
        color: Color(0xFF12122A),
        border: Border(
          right: BorderSide(
            color: Color(0xFF2A2A4A),
          ),
        ),
      ),
      child: Column(
        children: [
          if (showHeader)
            Container(
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFF1A1A3A),
                border: Border(
                  bottom: BorderSide(
                    color: Color(0xFF2A2A4A),
                  ),
                ),
              ),
              child: const Text(
                'COMPONENTS',
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),

          Expanded(
            child: ListenableBuilder(
              listenable: GameState.instance,
              builder: (context, child) {
                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: components.length,
                  itemBuilder: (context, index) {
                    final name = components[index];
                    final color = _color(name);
                    final key = itemKeys?[name];
                    final bool isIgnored = activeTargetKey != null && key != null && key != activeTargetKey;

                    final Widget itemWidget = Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        key: key,
                        color: Colors.transparent,
                        child: LongPressDraggable<String>(
                          data: name,
                          maxSimultaneousDrags: isIgnored ? 0 : 1,
                          feedback: Material(
                            color: Colors.transparent,
                            child: Container(
                              width: 180,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white24,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      _icon(name),
                                      color: color,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          childWhenDragging: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onDragStarted: () {
                            onDragStarted?.call(name);
                          },
                          onDragEnd: (_) {
                            onDragEnd?.call();
                          },
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: isIgnored ? null : () => onAdd(name),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isIgnored
                                    ? color.withValues(alpha: 0.02)
                                    : color.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isIgnored
                                      ? color.withValues(alpha: 0.1)
                                      : color.withValues(alpha: 0.4),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: isIgnored
                                          ? color.withValues(alpha: 0.05)
                                          : color.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      _icon(name),
                                      color: isIgnored
                                          ? color.withValues(alpha: 0.3)
                                          : color,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: TextStyle(
                                        color: isIgnored
                                            ? Colors.white30
                                            : Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.add,
                                    color: isIgnored
                                        ? color.withValues(alpha: 0.15)
                                        : color.withValues(alpha: 0.6),
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );

                    return itemWidget;
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

















