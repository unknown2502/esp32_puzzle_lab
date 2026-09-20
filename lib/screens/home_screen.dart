import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020B1A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [

              // TOP BAR
              SizedBox(
                height: 70,
                child: Row(
                  children: [

                    _smallButton(Icons.menu),

                    const SizedBox(width: 8),

                    _numberBox(),

                    const SizedBox(width: 8),

                    _qtyBox(),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Container(
                        alignment: Alignment.center,
                        decoration: _panelDecoration(),
                        child: const Text(
                          "LEVEL - 1",
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: Row(
                  children: [

                    // LEFT PANEL
                    SizedBox(
                      width: 280,
                      child: Column(
                        children: [

                          Container(
                            height: 60,
                            width: double.infinity,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 15),
                            decoration: _panelDecoration(),
                            child: const Text(
                              "DESCRIPTION",
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Expanded(
                            child: Container(
                              decoration: _panelDecoration(),
                              child: Column(
                                children: [

                                  const SizedBox(height: 15),

                                  const Text(
                                    "COMPONENTS",
                                    style: TextStyle(
                                      color: Colors.cyan,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  Expanded(
                                    child: ListView(
                                      padding: const EdgeInsets.all(10),
                                      children: const [

                                        ComponentTile(
                                          title: "ESP32",
                                          icon: Icons.memory,
                                        ),

                                        ComponentTile(
                                          title: "LED",
                                          icon: Icons.lightbulb,
                                        ),

                                        ComponentTile(
                                          title: "RESISTOR",
                                          icon: Icons.linear_scale,
                                        ),

                                        ComponentTile(
                                          title: "PUSH BUTTON",
                                          icon: Icons.radio_button_checked,
                                        ),

                                        ComponentTile(
                                          title: "LDR",
                                          icon: Icons.wb_sunny,
                                        ),

                                        ComponentTile(
                                          title: "PIR SENSOR",
                                          icon: Icons.sensors,
                                        ),

                                        ComponentTile(
                                          title: "SERVO MOTOR",
                                          icon: Icons.settings,
                                        ),

                                        ComponentTile(
                                          title: "RELAY",
                                          icon: Icons.power,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Container(
                            height: 90,
                            decoration: _panelDecoration(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // WORKSPACE
                    Expanded(
                      child: Column(
                        children: [

                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [

                              _actionButton(
                                "BLOCK",
                                Colors.amber,
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Expanded(
                            child: Container(
                              decoration: _workspaceDecoration(),
                              child: CustomPaint(
                                painter: GridPainter(),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          SizedBox(
                            height: 90,
                            child: Row(
                              children: [

                                _iconButton(
                                  Icons.delete,
                                  Colors.red,
                                ),

                                const SizedBox(width: 10),

                                _iconButton(
                                  Icons.undo,
                                  Colors.cyan,
                                ),

                                const Spacer(),

                                _actionButton(
                                  "DESCRIPTION",
                                  Colors.cyan,
                                ),

                                const SizedBox(width: 15),

                                _actionButton(
                                  "SAVE",
                                  Colors.blue,
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).pushNamed('/endless_way'),
                                  child: Container(
                                    width: 180,
                                    height: 70,
                                    alignment: Alignment.center,
                                    decoration: HomeScreen._panelDecoration(),
                                    child: const Text(
                                      "ENDLESS WAY",
                                      style: TextStyle(
                                        color: Colors.orange,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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
    );
  }

  static BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: const Color(0xFF020C1F),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: const Color(0xFF2D7DD2),
      ),
    );
  }

  static BoxDecoration _workspaceDecoration() {
    return BoxDecoration(
      color: const Color(0xFF031125),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: const Color(0xFF2D7DD2),
      ),
    );
  }

  Widget _smallButton(IconData icon) {
    return Container(
      width: 70,
      decoration: _panelDecoration(),
      child: Icon(
        icon,
        color: Colors.cyan,
        size: 35,
      ),
    );
  }

  Widget _numberBox() {
    return Container(
      width: 90,
      alignment: Alignment.center,
      decoration: _panelDecoration(),
      child: const Text(
        "11",
        style: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _qtyBox() {
    return Container(
      width: 180,
      alignment: Alignment.center,
      decoration: _panelDecoration(),
      child: const Text(
        "Q'TY 0/7",
        style: TextStyle(
          color: Colors.cyan,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _actionButton(String text, Color color) {
    return Container(
      width: 180,
      height: 70,
      alignment: Alignment.center,
      decoration: _panelDecoration(),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, Color color) {
    return Container(
      width: 80,
      decoration: _panelDecoration(),
      child: Icon(
        icon,
        size: 35,
        color: color,
      ),
    );
  }
}

class ComponentTile extends StatelessWidget {
  final String title;
  final IconData icon;

  const ComponentTile({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 75,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: HomeScreen._panelDecoration(),
      child: Row(
        children: [
          const SizedBox(width: 15),
          Icon(
            icon,
            size: 35,
            color: Colors.white,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.cyan.withValues(alpha: 0.15)
      ..strokeWidth = 1;

    const double gap = 50;

    for (double x = 0; x < size.width; x += gap) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }

    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}