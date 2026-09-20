import 'package:flutter/material.dart';
import '../services/audio_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  KnowledgeItem — data structure for the learning entries
// ═══════════════════════════════════════════════════════════════════════════
class KnowledgeItem {
  final String title;
  final String category;
  final IconData icon;
  final Color color;
  final String description;
  final String howItWorks;
  final String connection;
  final String proTip;
  final String levelsUsed;

  const KnowledgeItem({
    required this.title,
    required this.category,
    required this.icon,
    required this.color,
    required this.description,
    required this.howItWorks,
    required this.connection,
    required this.proTip,
    required this.levelsUsed,
  });
}

// ═══════════════════════════════════════════════════════════════════════════
//  KnowledgeScreen — Main Encyclopedia Hub
// ═══════════════════════════════════════════════════════════════════════════
class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = ['All', 'Controller', 'Sensors', 'Actuators', 'Basics'];

  final List<KnowledgeItem> _items = const [
    KnowledgeItem(
      title: 'ESP32 Development Board',
      category: 'Controller',
      icon: Icons.developer_board,
      color: Colors.cyanAccent,
      description: 'A powerful, low-cost microcontroller with integrated Wi-Fi and dual-mode Bluetooth.',
      howItWorks: 'Runs programs stored in its flash memory. It features dual core processors, rich GPIO pins, built-in ADC/DACs, and communication buses (I2C, SPI, UART).',
      connection: 'Acts as the central brain of all projects. Wires connect the GPIO pins to inputs (sensors) and outputs (actuators) to run automated systems.',
      proTip: 'Ensure you feed correct voltages (3.3V max for signal pins) to avoid blowing up the pins. Use logic level shifters when connecting 5V devices.',
      levelsUsed: 'All Levels',
    ),
    KnowledgeItem(
      title: 'LED (Light Emitting Diode)',
      category: 'Actuators',
      icon: Icons.lightbulb_outline,
      color: Colors.redAccent,
      description: 'A semiconductor light source that emits light when electric current flows through it.',
      howItWorks: 'When voltage is applied, electrons recombine with electron holes in the P-N junction, releasing energy in the form of light (photons).',
      connection: 'The longer leg (Anode/+) connects to an output GPIO pin through a current-limiting resistor. The shorter leg (Cathode/-) connects to a GND pin.',
      proTip: 'Always put a resistor (e.g. 220Ω or 330Ω) in series with the LED. Without it, the LED will draw too much current and burn out!',
      levelsUsed: 'Level 1 (Blink), Level 2 (Traffic Light), Level 3 (Push Button Toggle), Level 4 (Smart Light Switch), Level 15 (Smart Door)',
    ),
    KnowledgeItem(
      title: 'Resistor',
      category: 'Basics',
      icon: Icons.linear_scale_rounded,
      color: Colors.orangeAccent,
      description: 'A passive electrical component that restricts or limits the flow of electric current.',
      howItWorks: 'Implements electrical resistance under Ohm\'s Law (Voltage = Current × Resistance). It opposes electrical flow and converts excess electrical energy into heat.',
      connection: 'Placed in series (inline) with components like LEDs to reduce current, or as pull-up/pull-down resistors on input pins to prevent floating states.',
      proTip: 'Resistance is measured in Ohms (Ω). Use the color-coded bands printed on resistors or a digital multimeter to determine their values.',
      levelsUsed: 'Used alongside LEDs across all circuit builder levels.',
    ),
    KnowledgeItem(
      title: 'Tactile Push Button',
      category: 'Sensors',
      icon: Icons.touch_app,
      color: Colors.blueAccent,
      description: 'A simple tactile switch that opens or closes an electric circuit when pressed.',
      howItWorks: 'Contains a spring mechanism. Pressing the button closes metal contacts together to complete the circuit, allowing electricity to pass.',
      connection: 'One terminal connects to an input GPIO pin (configured with INPUT_PULLUP in code) and the opposite terminal connects directly to GND.',
      proTip: 'Push buttons suffer from "contact bounce," where the switch rapidly opens and closes for a few milliseconds. Always implement debounce timers in code.',
      levelsUsed: 'Level 3 (Button input), Level 4 (Interactive Smart Switch)',
    ),
    KnowledgeItem(
      title: 'LDR (Photoresistor)',
      category: 'Sensors',
      icon: Icons.wb_sunny_outlined,
      color: Colors.yellowAccent,
      description: 'A light-sensitive variable resistor. Its electrical resistance decreases in bright light.',
      howItWorks: 'Made of light-sensitive semiconductor materials. Photons strike the material, releasing free electrons and dropping the resistance from megaohms to hundreds of ohms.',
      connection: 'Connected in series with a fixed resistor to form a "voltage divider." The voltage drop at the midpoint connects to an analog input (ADC) pin on the ESP32.',
      proTip: 'Ideal for light/dark detection projects, such as solar trackers, street lights, and morning alarms.',
      levelsUsed: 'Level 5 (Ambient Light Controller)',
    ),
    KnowledgeItem(
      title: 'DHT11 Temp & Humidity Sensor',
      category: 'Sensors',
      icon: Icons.thermostat,
      color: Colors.tealAccent,
      description: 'A basic digital sensor that measures ambient air temperature and relative humidity.',
      howItWorks: 'Utilizes a capacitive humidity sensor and a negative temperature coefficient (NTC) thermistor. An onboard 8-bit microcontroller handles calibrations and outputs digital packets.',
      connection: 'VCC to 3V3 power, GND to GND, and the DATA pin to a digital input GPIO. Often requires a 10kΩ pull-up resistor on the data wire.',
      proTip: 'The DHT11 has a slow response rate. Do not attempt to read data from it more than once every 1 or 2 seconds in your code loops.',
      levelsUsed: 'Level 6 (Thermostat controller), Level 16 (Automatic Cooling Fan)',
    ),
    KnowledgeItem(
      title: 'SSD1306 OLED Display (I2C)',
      category: 'Actuators',
      icon: Icons.screenshot_monitor,
      color: Colors.purpleAccent,
      description: 'A compact, high-contrast display module that can show text, variables, and monochrome graphics.',
      howItWorks: 'Uses organic light-emitting diodes where each pixel lights up individually. Communicates using the I2C serial protocol, requiring only SDA and SCL wires.',
      connection: 'VCC to 3V3, GND to GND, SDA connects to default GPIO 21, and SCL connects to default GPIO 22 on the ESP32.',
      proTip: 'Because OLED pixels emit their own light, they consume much less power than LCDs with backlights. Switch off unused pixels/drawings to save battery.',
      levelsUsed: 'Level 7 (Screen HUD), Level 12 (Altitude Pressure HUD), Level 14 (Speedometer display)',
    ),
    KnowledgeItem(
      title: 'HC-SR04 Ultrasonic Sensor',
      category: 'Sensors',
      icon: Icons.sensors,
      color: Colors.pinkAccent,
      description: 'A contactless distance sensor that uses ultrasonic high-frequency sound waves.',
      howItWorks: 'Sends out an ultrasonic chirp (40 kHz) via the transmitter. It measures the duration of time (echo) it takes for the bounce-back signal to hit the receiver.',
      connection: 'VCC to 5V (or 3V3 if using a newer model), GND to GND, Trigger pin to an output GPIO, and Echo pin to an input GPIO (using a voltage divider to protect the pin).',
      proTip: 'Calculate distance using the speed of sound: Distance = (Time × 0.0343) ÷ 2. Avoid using it against soft fabric targets, which absorb sound waves.',
      levelsUsed: 'Level 8 (Distance measurement sensor), Level 9 (Counter Alarm)',
    ),
    KnowledgeItem(
      title: 'Buzzer (Piezo/Magnetic)',
      category: 'Actuators',
      icon: Icons.campaign,
      color: Colors.deepOrangeAccent,
      description: 'An audio transducer that produces beeps, warnings, and custom melodies.',
      howItWorks: 'Active buzzers sound a single set frequency when powered. Passive buzzers require an oscillating AC signal or PWM frequency to vibrate a piezo crystal and play various notes.',
      connection: 'Negative pin to GND, and positive pin to a digital GPIO. For higher volumes, drive it using a transistor switch rather than directly from a GPIO.',
      proTip: 'Use ESP32\'s LEDC peripheral library (`ledcWriteTone`) to easily program musical notes, sirens, and alarm sounds on passive buzzers.',
      levelsUsed: 'Level 9 (Distance Warning Alarm), Level 11 (Rain warning system), Level 13 (Fall alarm system)',
    ),
    KnowledgeItem(
      title: 'Soil Moisture Sensor',
      category: 'Sensors',
      icon: Icons.grass,
      color: Colors.greenAccent,
      description: 'Estimates water content in soil by measuring electrical resistance between two probes.',
      howItWorks: 'Since water conducts electricity, wet soil has low resistance, yielding a low analog output voltage. Dry soil has high resistance, giving a high output voltage.',
      connection: 'VCC to 3V3 (or to a digital pin to turn on only when reading), GND to GND, and SIG to an analog ADC input pin.',
      proTip: 'Constant electric current corrodes the metal probes due to electrolysis. Power the sensor from a GPIO pin, turn it ON only to take a reading, then turn it OFF.',
      levelsUsed: 'Level 10 (Plant monitor)',
    ),
    KnowledgeItem(
      title: 'Rain Drop Sensor',
      category: 'Sensors',
      icon: Icons.umbrella,
      color: Colors.lightBlueAccent,
      description: 'Detects the presence of raindrops on a flat, nickel-coated trace sensing board.',
      howItWorks: 'When raindrops land on the traces, they bridge connections, dropping the board resistance. A comparator module outputs a digital HIGH/LOW and an analog reading.',
      connection: 'VCC to 3V3, GND to GND, and DO (Digital Out) connects to a digital input pin. AO (Analog Out) can optionally connect to an ADC pin.',
      proTip: 'Use the potentiometer dial on the companion comparator module to adjust the sensitivity threshold for light rain vs heavy downpours.',
      levelsUsed: 'Level 11 (Rain Alert alarm)',
    ),
    KnowledgeItem(
      title: 'MPU6050 Accelerometer & Gyro',
      category: 'Sensors',
      icon: Icons.screen_rotation,
      color: Colors.teal,
      description: 'An integrated 6-axis motion tracking sensor containing an accelerometer and gyroscope.',
      howItWorks: 'Measures acceleration on 3 axes (X, Y, Z) and rotational velocity over I2C. Perfect for detecting angle tilts, free falls, and rapid impacts.',
      connection: 'VCC to 3V3, GND to GND, SDA to GPIO 21, and SCL to GPIO 22.',
      proTip: 'Often used for balance systems in self-balancing robots, quadcopters, gaming controllers, and fall detection for elderly care.',
      levelsUsed: 'Level 13 (Fall Detection alarm)',
    ),
    KnowledgeItem(
      title: 'Hall Effect Sensor',
      category: 'Sensors',
      icon: Icons.directions_bike,
      color: Colors.limeAccent,
      description: 'A magnetic sensor that output voltages in response to magnetic fields.',
      howItWorks: 'Uses the Hall effect principle. A magnetic field passing through the sensor shifts charge carriers, creating a measurable voltage difference.',
      connection: 'VCC to 3V3, GND to GND, and OUT connects to a digital input GPIO.',
      proTip: 'Excellent for counting wheel revolutions (RPM) or detecting closed doors because it operates without mechanical contacts and does not wear down.',
      levelsUsed: 'Level 14 (Bicycle speed calculator)',
    ),
    KnowledgeItem(
      title: 'Servo Motor (SG90)',
      category: 'Actuators',
      icon: Icons.door_sliding,
      color: Colors.orange,
      description: 'A small motor that can rotate to precise angles (usually 0 to 180 degrees).',
      howItWorks: 'Uses a potentiometer to feed back the shaft angle. Tightly controlled by a 50Hz PWM signal where pulse width determines the target angle.',
      connection: 'VCC connects to a 5V power source (external power is recommended), GND to GND, and Signal connects to a PWM-capable GPIO pin.',
      proTip: 'Avoid powering servos directly from the ESP32 chip pin. High current spikes under mechanical load can trigger brownout resets on the microcontroller.',
      levelsUsed: 'Level 15 (Smart Gate lock)',
    ),
    KnowledgeItem(
      title: 'Rotary Encoder',
      category: 'Sensors',
      icon: Icons.sync,
      color: Colors.lightBlueAccent,
      description: 'An input device that senses rotation speed and direction, rotating infinitely without physical limits.',
      howItWorks: 'Translates rotational movement into electrical signals. It features two output pins (CLK and DT) that produce pulse patterns. By observing the phase difference between CLK and DT, the ESP32 determines if it turned clockwise or counter-clockwise.',
      connection: 'VCC to 3V3, GND to GND, CLK to GPIO 32, DT to GPIO 33, and SW (push button) to GPIO 25.',
      proTip: 'Ideal for navigating complex menu screens or fine-tuning variables (like motor speed or volume) because it can turn endlessly in either direction.',
      levelsUsed: 'Level 17 (Speed Controlled Table Fan)',
    ),
    KnowledgeItem(
      title: 'L298N Motor Driver',
      category: 'Basics',
      icon: Icons.settings_input_component,
      color: Colors.redAccent,
      description: 'A high-power dual H-Bridge driver module used to control the direction and speed of DC motors.',
      howItWorks: 'Contains H-bridge circuits of power transistors. Digital signals (IN1, IN2) control current direction through the motor coils to set rotation direction, while PWM signal (ENA) controls voltage level to regulate speed.',
      connection: 'GND to GND (common ground), ENA to GPIO 14 (PWM), IN1 to GPIO 26, IN2 to GPIO 27, 12V terminal to external Power Supply (+), and OUT1/OUT2 terminals to the DC motor.',
      proTip: 'Microcontrollers cannot output enough current to drive motors directly and can be damaged if attempted. Always use a motor driver and external power supply to drive motors.',
      levelsUsed: 'Level 17 (Speed Controlled Table Fan)',
    ),
    KnowledgeItem(
      title: 'DC Motor (BO Motor)',
      category: 'Actuators',
      icon: Icons.toys,
      color: Colors.orangeAccent,
      description: 'A basic electric motor that converts direct current electrical energy into mechanical rotation.',
      howItWorks: 'Works on electromagnetism. When current passes through the armature coil inside a magnetic field, magnetic forces produce a torque that rotates the shaft.',
      connection: 'Connects to OUT1 and OUT2 terminals of the L298N Motor Driver. Direction is controlled by swapping which terminal receives positive voltage.',
      proTip: 'Connecting a motor directly to power spins it at full speed. To regulate speed, drive it using Pulse Width Modulation (PWM) from a microcontroller via a motor driver.',
      levelsUsed: 'Level 17 (Speed Controlled Table Fan)',
    ),
    KnowledgeItem(
      title: 'MQ-2 Gas Sensor',
      category: 'Sensors',
      icon: Icons.gas_meter,
      color: Colors.yellowAccent,
      description: 'A chemical sensor that detects smoke, liquefied petroleum gas (LPG), butane, propane, and other combustible gases.',
      howItWorks: 'Contains a tin dioxide (SnO2) sensing element that increases conductivity in the presence of combustible gases. The companion comparator board outputs a digital threshold signal (DO) and an analog reading (AO).',
      connection: 'VCC to 3V3 (or 5V for accuracy), GND to GND, and DO pin connects to a digital input GPIO (e.g. GPIO 34).',
      proTip: 'MQ-2 sensors require a pre-heating phase (warm-up) of at least 20-30 seconds before readings become stable. The sensor board will feel slightly warm to the touch during operation.',
      levelsUsed: 'Level 18 (Gas Leakage Detection)',
    ),
    KnowledgeItem(
      title: 'Dual-Axis Joystick',
      category: 'Sensors',
      icon: Icons.gamepad,
      color: Colors.purpleAccent,
      description: 'An input module that provides analog coordinate readings based on X and Y movements, plus a push button.',
      howItWorks: 'Consists of two independent 10kΩ potentiometers that output variable voltages corresponding to horizontal (X) and vertical (Y) shaft tilt, along with a tactile push button (SW).',
      connection: 'VCC to 3V3, GND to GND, VRX to analog input GPIO 34, VRY to analog input GPIO 35, and SW pin to digital input GPIO 32.',
      proTip: 'At rest, the analog joystick should output approximately half of the reference voltage (e.g., 1.6V or ~2048 in 12-bit ADC). Always add dead-zone logic in code to filter out small resting drifts.',
      levelsUsed: 'Level 19 (Joystick Controlled Panel)',
    ),
    KnowledgeItem(
      title: 'CD4051 8-Channel Multiplexer',
      category: 'Basics',
      icon: Icons.alt_route,
      color: Colors.cyanAccent,
      description: 'An analog multiplexer/demultiplexer that allows multiple input signals to share a single analog input pin.',
      howItWorks: 'Acts as a digitally controlled multi-position switch. By writing binary values to three select pins (S0, S1, S2), the device connects one of eight input channels (Y0-Y7) directly to the common Z channel output.',
      connection: 'VCC to 3V3, GND to GND, select pins S0, S1, S2 connect to GPIO 25, 26, 27 respectively, and the Z channel connects to ADC input GPIO 34.',
      proTip: 'Multiplexers are essential for expanding the I/O capacity of a microcontroller. With only 3 control pins, you can read 8 analog sensors using just one ADC input!',
      levelsUsed: 'Level 22 (Smart Building)',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Filter items based on category and search query
    final filteredItems = _items.where((item) {
      final matchesCategory = _selectedCategory == 'All' || item.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesSearch = item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                            item.description.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF07071A),
      body: Stack(
        children: [
          // ── Background Grid Accent ────────────────────────────────
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: GridPaper(
                color: Colors.cyanAccent.withValues(alpha: 0.4),
                interval: 40.0,
                divisions: 1,
                subdivisions: 1,
              ),
            ),
          ),

          // ── Main Content Area ─────────────────────────────────────
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header Bar ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 20),
                        tooltip: 'Back to Menu',
                        onPressed: () {
                          AudioService.play('click.mp3');
                          Navigator.pop(context);
                        },
                      ),
                      const SizedBox(width: 8),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KNOWLEDGE BANK',
                            style: TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          Text(
                            'Hardware Guide',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Search Bar ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: TextField(
                      style: const TextStyle(color: Colors.white),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search sensors, actuators, and controllers...',
                        hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
                        prefixIcon: const Icon(Icons.search, color: Colors.white54),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),

                // ── Categories Horizontal Filter ───────────────────────
                SizedBox(
                  height: 48,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
                    itemCount: _categories.length,
                    itemBuilder: (context, idx) {
                      final cat = _categories[idx];
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: GestureDetector(
                          onTap: () {
                            AudioService.play('click.mp3');
                            setState(() {
                              _selectedCategory = cat;
                            });
                          },
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16.0),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.greenAccent : Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: isSelected ? Colors.greenAccent : Colors.white12,
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                color: isSelected ? Colors.black : Colors.white70,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 8),

                // ── Component Grid List ───────────────────────────────
                Expanded(
                  child: filteredItems.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                          padding: const EdgeInsets.all(20.0),
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            crossAxisSpacing: 16.0,
                            mainAxisSpacing: 16.0,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: filteredItems.length,
                          itemBuilder: (context, idx) {
                            final item = filteredItems[idx];
                            return _buildComponentCard(context, item);
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search_off_rounded, size: 64, color: Colors.white24),
          const SizedBox(height: 16),
          const Text(
            'No components found',
            style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching for something else or changing categories.',
            style: TextStyle(color: Colors.white30, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildComponentCard(BuildContext context, KnowledgeItem item) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101026),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: item.color.withValues(alpha: 0.15), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: item.color.withValues(alpha: 0.02),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            AudioService.play('click.mp3');
            _showItemDetails(context, item);
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon / Type Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: item.color.withValues(alpha: 0.25)),
                      ),
                      child: Icon(item.icon, color: item.color, size: 24),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Text(
                        item.category.toUpperCase(),
                        style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // Title
                Text(
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                // Description snippet
                Text(
                  item.description,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showItemDetails(BuildContext context, KnowledgeItem item) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (context, anim, secondaryAnim, child) {
        final scaleVal = Tween<double>(begin: 0.9, end: 1.0).evaluate(anim);
        final opacityVal = Tween<double>(begin: 0.0, end: 1.0).evaluate(anim);

        return Transform.scale(
          scale: scaleVal,
          child: Opacity(
            opacity: opacityVal,
            child: AlertDialog(
              backgroundColor: const Color(0xFF0F0F28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: item.color.withValues(alpha: 0.3), width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(24),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.85,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: item.color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: item.color.withValues(alpha: 0.3)),
                            ),
                            child: Icon(item.icon, color: item.color, size: 36),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.category.toUpperCase(),
                                  style: TextStyle(
                                    color: item.color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Description
                      const Text(
                        'WHAT IT IS',
                        style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.description,
                        style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 16),

                      // How it Works
                      const Text(
                        'HOW IT WORKS',
                        style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.howItWorks,
                        style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 16),

                      // Connection
                      const Text(
                        'ESP32 CONNECTION',
                        style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.connection,
                        style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 16),

                      // Pro Tip
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb, color: Colors.amber, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'PRO TIP',
                                    style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.proTip,
                                    style: const TextStyle(color: Colors.amber, fontSize: 12, height: 1.4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Levels Used
                      const Text(
                        'LEVELS IN GAME',
                        style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.levelsUsed,
                        style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    AudioService.play('click.mp3');
                    Navigator.pop(context);
                  },
                  child: const Text('CLOSE', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
