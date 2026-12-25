import 'package:flutter/material.dart';
import '../models/module_model.dart';

/// Learning modules shipped with the app.
final List<ModuleModel> modules = [
  ModuleModel(
    id: 'basics_of_esp32',
    title: 'Basics of ESP32',
    subtitle: 'Learn the pin families that power every ESP32 project',
    icon: Icons.memory_rounded,
    color: Colors.cyanAccent,
    levels: [
      // ── LEVEL 1 ─ Digital Pins ─────────────────────────────────────
      ModuleLevel(
        level: 1,
        title: 'Digital Pins',
        icon: Icons.toggle_on_rounded,
        color: Colors.cyanAccent,
        reward: 150,
        content: const [
          ContentSection(
            heading: 'What is a Digital GPIO Pin?',
            body:
                'A Digital GPIO (General Purpose Input/Output) pin in the ESP32 is a pin '
                'that can either receive digital signals or send digital signals. '
                'It has only 2 electrical states: HIGH (3.3 V) and LOW (0 V).',
            bullets: [
              'HIGH (1) – ON (about 3.3 V)',
              'LOW (0) – OFF (0 V / Ground)',
              'Reads or produces a clean on/off signal rather than a varying voltage',
            ],
          ),
          ContentSection(
            heading: 'Using a pin as Digital Input',
            body:
                'In Digital Input mode, the ESP32 receives signals from a sensor or switch. '
                'It reads only two states: HIGH (1) – ON, or LOW (0) – OFF.',
            bullets: [
              'ESP32 receives signals from a sensor or switch',
              'Reads only two states: HIGH (1) – ON, LOW (0) – OFF',
              'Examples: Push button, IR sensor, limit switch',
              'Code: pinMode(pin, INPUT) and digitalRead(pin)',
            ],
          ),
          ContentSection(
            heading: 'Using a pin as Digital Output',
            body:
                'In Digital Output mode, the ESP32 sends signals to control external devices. '
                'It produces two states: HIGH (1) – ON, or LOW (0) – OFF.',
            bullets: [
              'ESP32 sends signals to control external devices',
              'Produces two states: HIGH (1) – ON, LOW (0) – OFF',
              'Examples: LED, buzzer, relay, motor driver',
              'Code: pinMode(pin, OUTPUT) and digitalWrite(pin, HIGH / LOW)',
            ],
          ),
          ContentSection(
            heading: 'Which pins can I use?',
            body:
                'Safe general-purpose digital pins include GPIO 2, 4, 5, '
                '12-19, 21-23, 25-27, 32 and 33. A few rules to keep your board safe:',
            bullets: [
              'GPIO 6-11 are wired to the flash memory chip – never use them!',
              'GPIO 34-39 are INPUT ONLY (cannot be used as outputs).',
              'ESP32 logic is 3.3 V – the pins are NOT 5 V tolerant.',
            ],
          ),
        ],
        questions: const [
          QuizQuestion(
            question: 'What two voltage levels represent HIGH and LOW on a '
                'digital GPIO pin?',
            options: [
              '0 V and 5 V',
              '0 V and 3.3 V',
              '0 V and 12 V',
              '3.3 V and 5 V',
            ],
            correctIndex: 1,
            explanation:
                'ESP32 GPIOs are 3.3 V logic: HIGH is about 3.3 V and LOW is 0 V. '
                'They are not 5 V tolerant.',
          ),
          QuizQuestion(
            question: 'Which function reads the state of a pin configured as '
                'INPUT?',
            options: ['analogRead()', 'digitalRead()', 'digitalWrite()', 'pinMode()'],
            correctIndex: 1,
            explanation:
                'digitalRead(pin) returns either HIGH or LOW for a pin set with '
                'pinMode(pin, INPUT).',
          ),
          QuizQuestion(
            question: 'Why should GPIO 6-11 be avoided in your circuits?',
            options: [
              'They are input-only pins',
              'They are reserved for the WiFi antenna',
              'They are connected to the internal flash memory',
              'They run at 5 V',
            ],
            correctIndex: 2,
            explanation:
                'GPIO 6-11 are wired to the SPI flash chip that stores your '
                'program - using them can corrupt the firmware.',
          ),
        ],
      ),

      // ── LEVEL 2 ─ ADC Pins ─────────────────────────────────────────
      ModuleLevel(
        level: 2,
        title: 'ADC Pins',
        icon: Icons.show_chart_rounded,
        color: Colors.greenAccent,
        reward: 150,
        content: const [
          ContentSection(
            heading: 'What is an ADC?',
            body:
                'ADC (Analog-to-Digital Converter) in ESP32 is used to read analog '
                'signals from sensors and convert them into digital values that the '
                'ESP32 can understand.',
            bullets: [
              'Converts smooth varying voltages into digital numbers',
              'Read analog values in code using analogRead(pin)',
              'Lets the ESP32 measure real-world inputs like light, heat, or movement',
            ],
          ),
          ContentSection(
            heading: 'ADC Resolution',
            body:
                'ESP32 generally uses a 12-bit ADC resolution, providing a reading range '
                'from 0 to 4095.',
            bullets: [
              '12-bit resolution: 4096 possible steps (0 to 4095)',
              'Minimum value: 0 (represents approximately 0 V)',
              'Maximum value: 4095 (represents approximately 3.3 V reference)',
              'Voltages higher than 3.3 V must be scaled down using a voltage divider',
            ],
          ),
          ContentSection(
            heading: 'Applications of ADC Pins',
            body:
                'Connect any component that produces a varying voltage rather than '
                'a simple ON/OFF signal to an ADC pin.',
            bullets: [
              'Potentiometer (dial / volume knob)',
              'LDR sensor (detecting ambient light)',
              'Temperature sensor (measuring heat levels)',
              'Flex sensor (detecting bending)',
              'Joystick (measuring X and Y axis stick movement)',
            ],
          ),
          ContentSection(
            heading: 'ADC1 vs ADC2 (WiFi Note)',
            body:
                'The ESP32 has two separate ADC groups with one important difference:',
            bullets: [
              'ADC1 (GPIO 32–39): Always reliable and works even when WiFi is ON',
              'ADC2: Shared with the WiFi radio, so ADC2 readings fail while WiFi is running',
              'GPIO 34–39 are input-only, making them perfect for ADC sensor readings',
            ],
          ),
        ],
        questions: const [
          QuizQuestion(
            question: 'Which ADC block keeps working when WiFi is enabled?',
            options: ['ADC1', 'ADC2', 'Both', 'Neither'],
            correctIndex: 0,
            explanation:
                'ADC2 hardware is shared with the WiFi radio, so ADC2 reads fail '
                'with WiFi on. Use ADC1 (GPIO 32-39) for reliable analog reads.',
          ),
          QuizQuestion(
            question: 'What is the default resolution of the ESP32 ADC?',
            options: [
              '8-bit (0-255)',
              '10-bit (0-1023)',
              '12-bit (0-4095)',
              '16-bit (0-65535)',
            ],
            correctIndex: 2,
            explanation:
                'The ESP32 ADC defaults to 12-bit resolution, returning values '
                'from 0 to 4095.',
          ),
          QuizQuestion(
            question: 'How do you safely measure a voltage higher than 3.3 V '
                'with an ADC pin?',
            options: [
              'Connect it directly',
              'Use a voltage divider to scale it down',
              'Enable 5 V tolerance in code',
              'Just read with analogReadMilliVolts()',
            ],
            correctIndex: 1,
            explanation:
                'ADC pins are not 5 V tolerant. A resistor divider reduces the '
                'measured voltage into the safe 0-3.3 V range.',
          ),
        ],
      ),

      // ── LEVEL 3 ─ Communication Protocol Pins ─────────────────────
      ModuleLevel(
        level: 3,
        title: 'Communication Protocol Pins',
        icon: Icons.swap_horiz_rounded,
        color: Colors.amberAccent,
        reward: 150,
        content: const [
          ContentSection(
            heading: 'What is a Protocol Pin?',
            body:
                'Protocol pins in ESP32 are GPIO pins used to communicate with other '
                'electronic devices and sensors using communication protocols. '
                'A communication protocol is simply a set of rules that allows two '
                'electronic devices to exchange data.',
            bullets: [
              'Enables the ESP32 to talk to displays, sensors, and other chips',
              'Follows specific rules so data is transferred accurately',
              'Saves wiring: multiple devices can often share the same wires',
            ],
          ),
          ContentSection(
            heading: 'UART (Serial)',
            body:
                'UART uses 2 wires to send and receive serial data: TX (Transmit) and '
                'RX (Receive). It connects one device directly to another.',
            bullets: [
              'TX (Transmit): Sends data OUT to the other device',
              'RX (Receive): Receives incoming data IN',
              'UART0: GPIO 1 (TX0) & GPIO 3 (RX0) – used for uploading code and Serial Monitor',
              'UART1 & UART2: Available for GPS, Bluetooth, or another microcontroller',
            ],
          ),
          ContentSection(
            heading: 'I2C (Two-Wire Bus)',
            body:
                'I2C uses only 2 wires to connect multiple devices together on a shared bus, '
                'identifying each device by a unique address.',
            bullets: [
              'SDA (Serial Data): GPIO 21 – carries the data back and forth',
              'SCL (Serial Clock): GPIO 22 – keeps both devices in sync',
              'Shared bus: many sensors (OLED displays, MPU6050, BMP280) share the same 2 wires',
            ],
          ),
          ContentSection(
            heading: 'SPI (High-Speed 4-Wire)',
            body:
                'SPI is a high-speed communication protocol that typically uses 4 wires. '
                'It is much faster than I2C and is preferred for data-heavy components.',
            bullets: [
              'Uses 4 wires: MOSI (Data Out), MISO (Data In), SCK (Clock), and CS (Chip Select)',
              'Default VSPI pins: GPIO 23 (MOSI), GPIO 19 (MISO), GPIO 18 (SCK), GPIO 5 (CS)',
              'Ideal for SD card readers, TFT color displays, and RFID modules',
            ],
          ),
        ],
        questions: const [
          QuizQuestion(
            question: 'Which two pins are the default I2C SDA and SCL?',
            options: [
              'GPIO 4 and GPIO 5',
              'GPIO 21 (SDA) and GPIO 22 (SCL)',
              'GPIO 1 (TX) and GPIO 3 (RX)',
              'GPIO 18 and GPIO 19',
            ],
            correctIndex: 1,
            explanation:
                'The default I2C bus uses GPIO 21 for SDA (data) and GPIO 22 for '
                'SCL (clock).',
          ),
          QuizQuestion(
            question: 'How many wires does SPI typically need?',
            options: ['2', '3', '4 (MOSI, MISO, SCK, CS)', '6'],
            correctIndex: 2,
            explanation:
                'SPI uses MOSI, MISO and SCK, plus one CS (chip-select) line per '
                'device - four wires in total.',
          ),
          QuizQuestion(
            question: 'What is UART0 (GPIO 1 / GPIO 3) mainly used for?',
            options: [
              'Driving motors',
              'Reading analog sensors',
              'Uploading code and the Serial Monitor',
              'I2C communication',
            ],
            correctIndex: 2,
            explanation:
                'UART0 is the USB-serial port used to flash firmware and to print '
                'debug output to the Serial Monitor.',
          ),
        ],
      ),

      // ── LEVEL 4 ─ Reset & Boot Pins ────────────────────────────────
      ModuleLevel(
        level: 4,
        title: 'Reset & Boot Pins',
        icon: Icons.power_settings_new_rounded,
        color: Colors.deepOrangeAccent,
        reward: 150,
        content: const [
          ContentSection(
            heading: 'The EN (Enable) pin',
            body:
                'EN is the active-low enable / reset pin. Pulling EN low for a '
                'moment resets the ESP32 - this is exactly what the on-board '
                'RST/EN button does. Release it (let it return high) and the '
                'chip boots fresh.',
          ),
          ContentSection(
            heading: 'The BOOT / GPIO 0 pin',
            body:
                'GPIO 0 is a "strapping pin" and also the BOOT pin. Its level at '
                'the moment of reset decides which mode the chip enters.',
            bullets: [
              'GPIO 0 LOW during reset -> Download / Flash mode',
              'GPIO 0 HIGH during reset -> Normal run mode (your program)',
            ],
          ),
          ContentSection(
            heading: 'How to flash manually',
            body:
                'Because GPIO 0 selects the boot mode, the manual flashing '
                'sequence is: hold BOOT (keep GPIO 0 low), tap EN (pulse reset), '
                'then release BOOT. The board is now in the bootloader, ready to '
                'receive new firmware.',
          ),
          ContentSection(
            heading: 'Strapping pins',
            body:
                'Several pins are sampled by the chip at power-on to configure '
                'flash voltage, boot mode and timing. If your circuit holds one '
                'of them in the wrong state, the board may refuse to boot or '
                'refuse to flash - so wire them carefully.',
            bullets: [
              'Strapping pins: GPIO 0, 2, 5, 12, 15',
              'GPIO 12 must be LOW at boot (sets flash voltage)',
              'GPIO 2 must be LOW or floating at boot',
            ],
          ),
        ],
        questions: const [
          QuizQuestion(
            question: 'What happens if GPIO 0 is held LOW during a reset (EN '
                'pulse)?',
            options: [
              'The ESP32 enters download / flash mode',
              'The ESP32 runs the user program',
              'The ESP32 resets WiFi',
              'Nothing changes',
            ],
            correctIndex: 0,
            explanation:
                'GPIO 0 LOW at boot puts the chip into the bootloader (download) '
                'mode so new firmware can be uploaded.',
          ),
          QuizQuestion(
            question: 'Which pin, when pulled LOW, resets the ESP32?',
            options: ['GPIO 0', 'EN (Enable)', 'GPIO 2', '3V3'],
            correctIndex: 1,
            explanation:
                'EN is active-low - pulling it low resets the chip (this is the '
                'RST button).',
          ),
          QuizQuestion(
            question: 'Why must you be careful with strapping pins like GPIO 12 '
                'and GPIO 15 in a circuit?',
            options: [
              'They are 5 V only',
              'Their boot-time levels change the chip\'s flash and voltage config',
              'They cannot be read',
              'They are analog-only',
            ],
            correctIndex: 1,
            explanation:
                'Strapping pins set flash voltage and boot mode at power-on. '
                'Holding one at the wrong level can stop the board from booting '
                'or flashing.',
          ),
        ],
      ),
    ],
  ),

  // ── Module 2: LED (circuit-building, staged) ──────────────────────────
  ModuleModel(
    id: 'led',
    title: 'LED',
    subtitle: 'Wire and control an LED — from steady ON to blinking',
    icon: Icons.lightbulb_rounded,
    color: Colors.redAccent,
    stages: [
      ModuleStage(
        id: 'led_stage_1',
        title: 'Stage 1',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'LED Connection',
            icon: Icons.power_settings_new_rounded,
            color: Colors.cyanAccent,
            levelIndex: 22,
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Blink LED',
            icon: Icons.flare_rounded,
            color: Colors.amberAccent,
            levelIndex: 23,
          ),
        ],
      ),
      ModuleStage(
        id: 'led_stage_2',
        title: 'Stage 2',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Blink 2 LEDs Simultaneously',
            icon: Icons.highlight_rounded,
            color: Colors.lightGreenAccent,
            levelIndex: 24,
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Traffic Light',
            icon: Icons.traffic_rounded,
            color: Colors.deepOrangeAccent,
            levelIndex: 25,
          ),
        ],
      ),
      ModuleStage(
        id: 'led_stage_3',
        title: 'Stage 3',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Debugging the Circuit',
            icon: Icons.bug_report_rounded,
            color: Colors.purpleAccent,
            levelIndex: 26,
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Opposite Blink',
            icon: Icons.compare_arrows_rounded,
            color: Colors.tealAccent,
            levelIndex: 27,
          ),
        ],
      ),
    ],
  ),

  // ── Module 3: LDR Sensor ─────────────────────────────────────────────────
  ModuleModel(
    id: 'ldr_sensor',
    title: 'LDR Sensor',
    subtitle: 'Learn how a light-dependent resistor works and read its values',
    icon: Icons.wb_sunny_rounded,
    color: Colors.yellowAccent,
    stages: [
      // Stage 1: Level 1 = lesson, Level 2 = circuit
      ModuleStage(
        id: 'ldr_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          ModuleLevel(
            level: 1,
            title: 'All About the LDR Sensor',
            icon: Icons.menu_book_rounded,
            color: Colors.yellowAccent,
            reward: 200,
        content: const [
          ContentSection(
            heading: 'What is an LDR?',
            body:
                'An LDR (Light Dependent Resistor) — also called a photoresistor — '
                'is a passive component whose electrical resistance changes with the '
                'amount of light falling on it. In bright light its resistance drops '
                'to a few hundred ohms; in the dark it rises to several megaohms. '
                'The LDR Sensor Module combines the bare LDR with a comparator '
                'circuit and a potentiometer on a small PCB so it is easy to wire '
                'directly to a microcontroller.',
          ),
          ContentSection(
            heading: 'How it works',
            body:
                'The LDR and a fixed resistor form a voltage divider. As light '
                'increases, the LDR resistance drops, pulling the mid-point voltage '
                'higher. The onboard LM393 comparator compares that voltage against '
                'the reference set by the potentiometer and outputs a clean digital '
                'HIGH or LOW signal on the DO pin. The raw divided voltage is also '
                'available on the AO pin for precise analog readings.',
            bullets: [
              'Bright light → LDR resistance falls → voltage rises → DO goes LOW',
              'Dark / dim → LDR resistance rises → voltage falls → DO goes HIGH',
              'AO gives the raw 0–3.3 V analog value (read with analogRead)',
            ],
          ),
          ContentSection(
            heading: 'Pin description',
            body:
                'The module exposes four pins on its left edge. Power it from the '
                'ESP32\'s 3.3 V rail — never from 5 V, which would damage the '
                'ESP32\'s input pins.',
            bullets: [
              'VCC  — supply voltage: connect to 3V3',
              'GND  — ground: connect to GND',
              'DO   — digital output (HIGH = dark, LOW = bright): connect to any digital input GPIO',
              'AO   — analog output (0–3.3 V, proportional to light): connect to any ADC-capable GPIO',
            ],
          ),
          ContentSection(
            heading: 'Adjusting the threshold (potentiometer)',
            body:
                'The small blue potentiometer on the module sets the light level at '
                'which the DO pin switches. Turning it clockwise raises the threshold '
                '(module triggers in dimmer light); anticlockwise lowers it (module '
                'only triggers in near-darkness). Adjust it with a small screwdriver '
                'while monitoring the onboard LED — the LED lights when DO is HIGH.',
            bullets: [
              'Clockwise → higher sensitivity (triggers in less dark conditions)',
              'Anticlockwise → lower sensitivity (only triggers in very dark conditions)',
              'The onboard power LED (red) is always ON when VCC is connected',
              'The onboard DO LED (green) is ON when DO is HIGH (dark detected)',
            ],
          ),
          ContentSection(
            heading: 'Typical applications',
            body:
                'The LDR sensor module is used wherever automatic light-level '
                'detection is needed without writing complex analog code.',
            bullets: [
              'Automatic street / garden lights (turn ON at dusk)',
              'Smart blinds or curtains (open at dawn)',
              'Light-activated alarms and security systems',
              'Solar tracker — rotate a panel toward maximum light',
              'Display brightness auto-adjustment',
            ],
          ),
        ],
        questions: const [
          QuizQuestion(
            question:
                'What happens to the LDR\'s resistance when light intensity increases?',
            options: [
              'Resistance increases',
              'Resistance decreases',
              'Resistance stays the same',
              'Resistance becomes zero',
            ],
            correctIndex: 1,
            explanation:
                'An LDR is a light-dependent resistor — more light means lower '
                'resistance. In bright sunlight it can drop to a few hundred ohms.',
          ),
          QuizQuestion(
            question:
                'What is the state of the DO pin when the LDR detects darkness?',
            options: [
              'LOW (0 V)',
              'HIGH (3.3 V)',
              'Floating / undefined',
              'Depends only on the AO value',
            ],
            correctIndex: 1,
            explanation:
                'In darkness the LDR resistance is high, pulling the comparator '
                'input below the reference → DO goes HIGH. In bright light DO goes LOW.',
          ),
          QuizQuestion(
            question:
                'Which ESP32 pin type should the AO output be connected to?',
            options: [
              'Any digital output GPIO',
              'A PWM-capable GPIO only',
              'An ADC-capable analog input GPIO',
              'The 3V3 power pin',
            ],
            correctIndex: 2,
            explanation:
                'AO produces a variable analog voltage (0–3.3 V). It must be read '
                'with analogRead(), which only works on ADC-capable pins '
                '(e.g. GPIO 32, 33, 34, 35).',
          ),
          QuizQuestion(
            question:
                'What does the potentiometer on the LDR module adjust?',
            options: [
              'The supply voltage to the LDR',
              'The frequency of the DO signal',
              'The light-level threshold at which DO switches',
              'The gain of the analog output (AO)',
            ],
            correctIndex: 2,
            explanation:
                'The pot sets the comparator reference voltage, which determines '
                'the exact brightness level at which the DO pin flips between '
                'HIGH and LOW.',
          ),
          QuizQuestion(
            question:
                'You want a street light to turn ON automatically at dusk. '
                'Which LDR output pin should the ESP32 read?',
            options: [
              'VCC — checks power availability',
              'GND — detects ground state',
              'AO — to get the exact lux value',
              'DO — for a clean HIGH/LOW dark-detection signal',
            ],
            correctIndex: 3,
            explanation:
                'DO gives a ready-made HIGH (dark) / LOW (light) signal from the '
                'onboard comparator. Reading DO with digitalRead() is the simplest '
                'and most reliable approach for an on/off street-light decision.',
          ),
        ],       // closes questions: const [
      ),         // closes ModuleLevel(
      ],         // closes educationalLevels: [
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Reading LDR Sensor Values',
            icon: Icons.sensors_rounded,
            color: Colors.orangeAccent,
            levelIndex: 28,
          ),
        ],
      ),
      ModuleStage(
        id: 'ldr_stage_2',
        title: 'Stage 2',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Night Lamp',
            icon: Icons.nights_stay_rounded,
            color: Colors.indigoAccent,
            levelIndex: 29,
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Light Sensitive LED',
            icon: Icons.brightness_auto_rounded,
            color: Colors.amberAccent,
            levelIndex: 30,
          ),
        ],
      ),
      ModuleStage(
        id: 'ldr_stage_3',
        title: 'Stage 3',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Debug: Light Sensitive LED',
            icon: Icons.bug_report_rounded,
            color: Colors.redAccent,
            levelIndex: 31, // Level 32 — buggy circuit, fix wiring only
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Dual LDR Block Code',
            icon: Icons.code_rounded,
            color: Colors.tealAccent,
            levelIndex: 32, // Level 33 — circuit locked, build block code only
          ),
        ],
      ),
    ],
  ),

  // ── Module 4: IR Sensor ───────────────────────────────────────────────────
  ModuleModel(
    id: 'ir_sensor',
    title: 'IR Sensor',
    subtitle: 'Learn how an infrared obstacle sensor works and read its output',
    icon: Icons.sensors_rounded,
    color: Colors.deepOrangeAccent,
    stages: [
      ModuleStage(
        id: 'ir_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          ModuleLevel(
            level: 1,
            title: 'All About the IR Sensor',
            icon: Icons.menu_book_rounded,
            color: Colors.deepOrangeAccent,
            reward: 200,
            content: const [
              ContentSection(
                heading: 'What is an IR Obstacle Sensor?',
                body:
                    'An IR (Infrared) obstacle sensor detects nearby objects '
                    'without physical contact. It works by emitting an infrared '
                    'light beam from its transmitter LED and checking whether '
                    'that beam bounces back to its receiver LED. When an object '
                    'is close enough to reflect the beam, the sensor signals a '
                    'detection. The module packages the emitter, receiver and a '
                    'comparator circuit on one small PCB.',
              ),
              ContentSection(
                heading: 'How it works',
                body:
                    'The transmitter (TX) LED continuously emits IR light in '
                    'front of the sensor. The receiver (RX) photo-diode watches '
                    'for IR reflections. When the reflected IR intensity exceeds '
                    'the reference level set by the potentiometer, the onboard '
                    'LM393 comparator pulls the OUT pin LOW to signal detection.',
                bullets: [
                  'No object → IR beam not reflected back → OUT = HIGH',
                  'Object in range → IR reflected to RX → OUT = LOW',
                  'Onboard power LED (red) always ON when VCC connected',
                  'Onboard detection LED (green) lights when OUT = LOW',
                ],
              ),
              ContentSection(
                heading: 'Pin description',
                body:
                    'The IR sensor module has three pins on its right edge. '
                    'Always power it from the 3.3 V rail of the ESP32.',
                bullets: [
                  'VCC — supply voltage: connect to 3V3',
                  'GND — ground: connect to GND',
                  'OUT — digital output: LOW = object detected, HIGH = no object. '
                      'Connect to any digital input GPIO.',
                ],
              ),
              ContentSection(
                heading: 'Detection range and sensitivity',
                body:
                    'The detection range is typically 2–30 cm and can be fine-tuned '
                    'using the blue potentiometer on the module. Turning it '
                    'clockwise increases sensitivity (longer range); '
                    'anticlockwise decreases it (shorter range). Avoid pointing '
                    'the sensor at shiny or transparent surfaces — they can '
                    'produce unreliable readings.',
                bullets: [
                  'Typical range: 2–30 cm (depends on surface reflectivity)',
                  'Clockwise pot → longer detection range',
                  'Anticlockwise pot → shorter detection range',
                  'Black/dark surfaces absorb IR and reduce detection range',
                ],
              ),
              ContentSection(
                heading: 'Typical applications',
                body:
                    'IR obstacle sensors are used wherever proximity detection '
                    'without physical contact is needed.',
                bullets: [
                  'Line-following robots (detect line vs floor)',
                  'Obstacle avoidance for mobile robots',
                  'Object counting on a conveyor belt',
                  'Automatic hand-dryer and tap triggers',
                  'Smart parking sensors',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'What output state does the IR sensor OUT pin show when '
                    'an object is detected?',
                options: [
                  'HIGH (3.3 V)',
                  'LOW (0 V)',
                  'Floating / undefined',
                  'Analog voltage proportional to distance',
                ],
                correctIndex: 1,
                explanation:
                    'When the reflected IR beam is detected, the LM393 comparator '
                    'pulls the OUT pin LOW (0 V). HIGH means no object.',
              ),
              QuizQuestion(
                question: 'Which component on the IR sensor module sets the '
                    'detection sensitivity?',
                options: [
                  'The TX infrared LED',
                  'The LM393 comparator IC',
                  'The blue potentiometer (trim pot)',
                  'The power indicator LED',
                ],
                correctIndex: 2,
                explanation:
                    'The blue potentiometer adjusts the comparator reference '
                    'voltage, which controls the brightness threshold and '
                    'therefore the detection range.',
              ),
              QuizQuestion(
                question:
                    'Which GPIO pin type should the OUT pin be connected to?',
                options: [
                  'An ADC analog input GPIO',
                  'A PWM output GPIO',
                  'Any digital input GPIO',
                  'The 3V3 power pin',
                ],
                correctIndex: 2,
                explanation:
                    'OUT is a digital signal (HIGH or LOW). It should be '
                    'connected to a digital input GPIO and read with digitalRead().',
              ),
              QuizQuestion(
                question:
                    'A robot\'s IR sensor reliably detects a white wall but '
                    'misses a black object. Why?',
                options: [
                  'The sensor is broken',
                  'Black surfaces absorb IR light rather than reflecting it back',
                  'The GND connection is loose',
                  'The ESP32 ADC is saturated',
                ],
                correctIndex: 1,
                explanation:
                    'Dark/black surfaces absorb infrared radiation instead of '
                    'reflecting it, so the RX diode receives little or no '
                    'signal and detection fails.',
              ),
              QuizQuestion(
                question:
                    'You want to count boxes passing on a conveyor belt using '
                    'an IR sensor. When a box passes, the OUT pin goes ___.',
                options: [
                  'HIGH, because the IR beam is reflected',
                  'LOW, because the IR beam is reflected back to the receiver',
                  'Floating, because the beam is blocked',
                  'It produces an analog pulse',
                ],
                correctIndex: 1,
                explanation:
                    'When a box passes in front of the sensor the IR beam '
                    'reflects off it back to the RX diode → the comparator '
                    'pulls OUT LOW — signalling detection.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Reading IR Sensor Values',
            icon: Icons.sensors_rounded,
            color: Colors.orangeAccent,
            levelIndex: 33,
          ),
        ],
      ),
      ModuleStage(
        id: 'ir_stage_2',
        title: 'Stage 2',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Object Detection LED',
            icon: Icons.lightbulb_rounded,
            color: Colors.greenAccent,
            levelIndex: 34, // Level 35 — index 34
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Car Parking Alarm',
            icon: Icons.directions_car_rounded,
            color: Colors.redAccent,
            levelIndex: 35, // Level 36 — index 35
          ),
        ],
      ),
      ModuleStage(
        id: 'ir_stage_3',
        title: 'Stage 3',
        educationalLevels: [
          ModuleLevel(
            level: 38,
            title: 'IR Sensor Mastery Quiz',
            icon: Icons.quiz_rounded,
            color: Colors.amberAccent,
            content: [
              ContentSection(
                heading: '🎓 Test Your IR Sensor Knowledge',
                body:
                    'You\'ve completed all the hands-on projects with IR sensors! Now it\'s time to test your understanding of the concepts you\'ve learned.',
              ),
              ContentSection(
                heading: '📋 Quiz Format',
                body:
                    'This quiz contains 10 questions covering all three stages:\n'
                    '• Stage 1: IR sensor basics and wiring\n'
                    '• Stage 2: LED control and parking alarm\n'
                    '• Stage 3: Edge detection and state toggling',
              ),
              ContentSection(
                heading: '✅ Scoring',
                body:
                    'Answer all 10 questions to complete this level. Each question provides immediate feedback with an explanation to help you learn.',
              ),
              ContentSection(
                heading: '💡 Topics Covered',
                body:
                    '• IR sensor pin connections (VCC, GND, OUT)\n'
                    '• Digital signal states (HIGH/LOW)\n'
                    '• Object detection and reflection principles\n'
                    '• LED current limiting with resistors\n'
                    '• Buzzer wiring and control\n'
                    '• State variables and persistence\n'
                    '• Rising edge detection patterns\n'
                    '• Toggle logic with boolean operators',
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'How many pins does the IR sensor module have?',
                options: [
                  '2 pins (VCC and GND)',
                  '3 pins (VCC, GND, OUT)',
                  '4 pins',
                  '5 pins',
                ],
                correctIndex: 1,
                explanation:
                    'The IR sensor has 3 pins: VCC for power, GND for ground, and OUT for the digital signal.',
              ),
              QuizQuestion(
                question:
                    'Which ESP32 pin supplies power to the IR sensor?',
                options: [
                  'GPIO 2',
                  '5V',
                  '3V3',
                  'GND',
                ],
                correctIndex: 2,
                explanation:
                    'The IR sensor VCC pin connects to the ESP32 3V3 pin for power supply.',
              ),
              QuizQuestion(
                question:
                    'When the IR sensor detects an object, what does the OUT pin show?',
                options: [
                  'HIGH',
                  'LOW',
                  'No signal',
                  '3.3V',
                ],
                correctIndex: 1,
                explanation:
                    'When an object is detected, the OUT pin goes LOW. When no object is present, OUT is HIGH.',
              ),
              QuizQuestion(
                question:
                    'Where should the LED negative terminal connect?',
                options: [
                  'To 3V3',
                  'To another GPIO',
                  'To GND',
                  'To VCC',
                ],
                correctIndex: 2,
                explanation:
                    'The LED negative terminal must connect to GND to complete the circuit.',
              ),
              QuizQuestion(
                question:
                    'Why do we connect a resistor with the LED?',
                options: [
                  'To make it brighter',
                  'To protect the LED and GPIO from too much current',
                  'To change the LED color',
                  'Resistor is not needed',
                ],
                correctIndex: 1,
                explanation:
                    'A resistor limits the current to prevent damage to both the LED and the GPIO pin.',
              ),
              QuizQuestion(
                question:
                    'What component makes sound in the Car Parking Alarm?',
                options: [
                  'LED',
                  'Resistor',
                  'Buzzer',
                  'IR Sensor',
                ],
                correctIndex: 2,
                explanation:
                    'The buzzer is the component that makes sound when the car gets too close.',
              ),
              QuizQuestion(
                question:
                    'What triggers the parking alarm to beep?',
                options: [
                  'When the car is very far',
                  'When the car gets too close to the wall',
                  'When you press a button',
                  'The alarm beeps continuously',
                ],
                correctIndex: 1,
                explanation:
                    'The alarm beeps when the IR sensor detects the car is too close to the wall (less than 30 cm).',
              ),
              QuizQuestion(
                question:
                    'In the IR Reading level, what did you see on the Serial Monitor?',
                options: [
                  'Temperature values',
                  'HIGH or LOW messages from the IR sensor',
                  'LED brightness',
                  'WiFi connection status',
                ],
                correctIndex: 1,
                explanation:
                    'The Serial Monitor displayed HIGH when no object was detected and LOW when an object was detected.',
              ),
              QuizQuestion(
                question:
                    'In the Object Detection LED level, when does the LED turn ON?',
                options: [
                  'When IR sensor OUT is HIGH',
                  'When IR sensor OUT is LOW',
                  'The LED is always ON',
                  'When you press a button',
                ],
                correctIndex: 1,
                explanation:
                    'The LED turns ON when the IR sensor detects an object and OUT goes LOW.',
              ),
              QuizQuestion(
                question:
                    'What does the IR sensor detect?',
                options: [
                  'Temperature',
                  'Light brightness',
                  'Objects in front of it',
                  'Sound waves',
                ],
                correctIndex: 2,
                explanation:
                    'The IR sensor detects objects by sending infrared light and detecting reflections.',
              ),
            ],
            reward: 500,
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Hand-Activated Toggle Lamp',
            icon: Icons.front_hand_rounded,
            color: Colors.purpleAccent,
            levelIndex: 36, // Level 37 — index 36
          ),
        ],
      ),
    ],
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  //  Module 5: OLED Display
  // ═══════════════════════════════════════════════════════════════════════════
  ModuleModel(
    id: 'oled_module',
    title: 'OLED Display',
    subtitle: 'Display text and graphics on screen',
    icon: Icons.monitor_rounded,
    color: Colors.cyanAccent,
    stages: [
      ModuleStage(
        id: 'oled_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          ModuleLevel(
            level: 37,
            title: 'OLED Display Basics',
            icon: Icons.lightbulb_outline_rounded,
            color: Colors.cyanAccent,
            content: [
              ContentSection(
                heading: '🖥️ What is an OLED Display?',
                body:
                    'OLED stands for Organic Light-Emitting Diode. Unlike LCDs that need a backlight, '
                    'each pixel in an OLED display produces its own light. This makes them:\n'
                    '• Thinner and lighter\n'
                    '• More power-efficient (black pixels are OFF)\n'
                    '• Higher contrast (true black)\n'
                    '• Faster response time',
              ),
              ContentSection(
                heading: '📏 128x64 Resolution',
                body:
                    'Our OLED display is 128 pixels wide and 64 pixels tall. That gives us:\n'
                    '• 8,192 total pixels (128 × 64)\n'
                    '• Monochrome (single color, usually white or blue)\n'
                    '• 0.96 inch diagonal screen size\n'
                    '• Perfect for text, icons, and simple graphics',
              ),
              ContentSection(
                heading: '🔌 I2C Communication',
                body:
                    'The OLED uses I2C (Inter-Integrated Circuit) protocol to communicate with the ESP32.\n\n'
                    'I2C Benefits:\n'
                    '• Only 2 wires needed: SDA (data) and SCL (clock)\n'
                    '• Multiple devices can share the same I2C bus\n'
                    '• Each device has a unique address (OLED is usually 0x3C)\n\n'
                    'ESP32 Default I2C Pins:\n'
                    '• SDA → GPIO 21 (Serial Data)\n'
                    '• SCL → GPIO 22 (Serial Clock)',
              ),
              ContentSection(
                heading: '🎨 Display Buffer System',
                body:
                    'The OLED uses a buffer (memory) system:\n\n'
                    '1. You write text/graphics to a RAM buffer\n'
                    '2. Call display() to transfer buffer to screen\n'
                    '3. All changes appear at once (no flicker)\n\n'
                    'Common Commands:\n'
                    '• begin() - Initialize the display\n'
                    '• clearDisplay() - Clear the buffer\n'
                    '• setCursor(x, y) - Set text position\n'
                    '• setTextSize(n) - Set text size (1, 2, 3...)\n'
                    '• print() - Write text to buffer\n'
                    '• display() - Show buffer on screen',
              ),
              ContentSection(
                heading: '💡 Power Requirements',
                body:
                    'The OLED display needs:\n'
                    '• VCC → 3.3V power (use ESP32 3V3 pin)\n'
                    '• GND → Ground connection\n\n'
                    'Current consumption:\n'
                    '• Typical: 10-20 mA\n'
                    '• All pixels ON: ~40 mA\n'
                    '• Black screen: < 1 mA (very efficient!)',
              ),
            ],
            questions: const [
              QuizQuestion(
                question: 'What does OLED stand for?',
                options: [
                  'Optical Light Emitting Display',
                  'Organic Light-Emitting Diode',
                  'Outdoor LED Display',
                  'Opaque Liquid Electronic Device',
                ],
                correctIndex: 1,
                explanation:
                    'OLED stands for Organic Light-Emitting Diode. Each pixel creates its own light.',
              ),
              QuizQuestion(
                question: 'What is the resolution of our OLED display?',
                options: [
                  '64x32 pixels',
                  '128x64 pixels',
                  '256x128 pixels',
                  '96x64 pixels',
                ],
                correctIndex: 1,
                explanation:
                    'The display is 128 pixels wide and 64 pixels tall, giving 8,192 total pixels.',
              ),
              QuizQuestion(
                question: 'Which communication protocol does the OLED use?',
                options: [
                  'SPI',
                  'UART',
                  'I2C',
                  'WiFi',
                ],
                correctIndex: 2,
                explanation:
                    'The OLED uses I2C protocol, which only needs 2 wires: SDA for data and SCL for clock.',
              ),
              QuizQuestion(
                question: 'How many wires does I2C need for communication?',
                options: [
                  '1 wire',
                  '2 wires (SDA and SCL)',
                  '4 wires',
                  '6 wires',
                ],
                correctIndex: 1,
                explanation:
                    'I2C only needs 2 wires: SDA (Serial Data) and SCL (Serial Clock), plus power and ground.',
              ),
              QuizQuestion(
                question: 'What must you call to show changes on the OLED screen?',
                options: [
                  'show()',
                  'display()',
                  'update()',
                  'refresh()',
                ],
                correctIndex: 1,
                explanation:
                    'After writing to the buffer, you must call display() to transfer the buffer to the screen.',
              ),
            ],
            reward: 400,
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'OLED Hello World',
            icon: Icons.text_fields_rounded,
            color: Colors.cyanAccent,
            levelIndex: 37, // Level 38 — index 37
          ),
        ],
      ),
      ModuleStage(
        id: 'oled_stage_2',
        title: 'Stage 2',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Day/Night Display',
            icon: Icons.wb_sunny_rounded,
            color: Colors.orangeAccent,
            levelIndex: 38, // Level 39 — index 38
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Car Parking Warning Display',
            icon: Icons.warning_rounded,
            color: Colors.redAccent,
            levelIndex: 39, // Level 40 — index 39
          ),
        ],
      ),
      ModuleStage(
        id: 'oled_stage_3',
        title: 'Stage 3',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Debug the Circuit',
            icon: Icons.bug_report_rounded,
            color: Colors.orangeAccent,
            levelIndex: 40, // Level 41 — index 40
          ),
        ],
      ),
    ],
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  //  Module 6: Ultrasonic Sensor
  // ═══════════════════════════════════════════════════════════════════════════
  ModuleModel(
    id: 'ultrasonic_sensor',
    title: 'Ultrasonic Sensor',
    subtitle: 'Measure distances with sound — understand how HC-SR04 works',
    icon: Icons.sensors_rounded,
    color: Colors.indigoAccent,
    stages: [
      // ── Stage 1 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'ultrasonic_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          ModuleLevel(
            level: 1,
            title: 'All About Ultrasonic Sensor',
            icon: Icons.menu_book_rounded,
            color: Colors.indigoAccent,
            reward: 200,
            content: const [
              // ── Section 1 ──
              ContentSection(
                heading: 'What is an Ultrasonic Sensor?',
                body:
                    'An ultrasonic sensor measures the distance to an object '
                    'by sending out a burst of high-frequency sound (above '
                    '20 kHz — beyond human hearing) and timing how long the '
                    'echo takes to return. The most popular module used with '
                    'the ESP32 is the HC-SR04, a small 4-pin board that '
                    'handles the entire send-and-receive cycle for you and '
                    'delivers the result as a single pulse width on its ECHO '
                    'pin.',
              ),
              // ── Section 2 ──
              ContentSection(
                heading: 'How it works — step by step',
                body:
                    'The ESP32 triggers a measurement by sending a 10 µs HIGH '
                    'pulse on the TRIG pin. The sensor responds by sending '
                    'eight 40 kHz ultrasonic pulses from the transmitter, then '
                    'listening on the receiver for the echo. The ECHO pin goes '
                    'HIGH for exactly as long as the round-trip sound travel '
                    'takes, and the ESP32 measures that duration with '
                    'pulseIn(). Distance is then calculated with the '
                    'speed-of-sound formula.',
                bullets: [
                  'Step 1 — Trigger: send a 10 µs HIGH pulse on TRIG',
                  'Step 2 — Burst: sensor fires 8 × 40 kHz pulses',
                  'Step 3 — Echo: ECHO pin goes HIGH while waiting for return',
                  'Step 4 — Measure: record ECHO pulse width with pulseIn()',
                  'Step 5 — Calculate: distance (cm) = duration / 58',
                ],
              ),
              // ── Section 3 ──
              ContentSection(
                heading: 'Pin description',
                body:
                    'The HC-SR04 has four pins along its top edge. Power it '
                    'from the ESP32\'s 3.3 V or 5 V rail — the sensor itself '
                    'runs on 5 V but its ECHO pin outputs 5 V logic, so '
                    'always add a voltage divider (1 kΩ + 2 kΩ) or a level '
                    'shifter between ECHO and the ESP32 GPIO to protect the '
                    '3.3 V input.',
                bullets: [
                  'VCC  — supply: 5 V (from ESP32 VIN or external 5 V rail)',
                  'TRIG — trigger input: send a 10 µs HIGH pulse to start measurement',
                  'ECHO — distance output: HIGH pulse width = round-trip sound time',
                  'GND  — ground: connect to ESP32 GND',
                ],
              ),
              // ── Section 4 ──
              ContentSection(
                heading: 'Distance formula',
                body:
                    'Sound travels through air at roughly 343 m/s '
                    '(34,300 cm/s). Because the pulse makes a round trip '
                    '(out to the object and back), you divide by 2. '
                    'Combining those two constants gives the shortcut formula:',
                bullets: [
                  'distance (cm) = pulseIn duration (µs) ÷ 58',
                  'distance (mm) = pulseIn duration (µs) ÷ 5.8',
                  'distance (inch) = pulseIn duration (µs) ÷ 148',
                  'Reliable range: 2 cm – 400 cm (accuracy ±3 mm)',
                ],
              ),
              // ── Section 5 ──
              ContentSection(
                heading: 'Typical applications',
                body:
                    'The HC-SR04 is one of the most widely used sensors in '
                    'robotics and automation because it provides non-contact '
                    'distance measurement over a wide range at very low cost.',
                bullets: [
                  'Obstacle avoidance for autonomous robots',
                  'Smart parking sensors and reversing aids',
                  'Water-level monitoring in tanks',
                  'People/object counting at doorways',
                  'Height measurement systems',
                  'Gesture-controlled projects (hand distance → action)',
                ],
              ),
            ],
            questions: const [
              // Q1
              QuizQuestion(
                question:
                    'What type of wave does the HC-SR04 ultrasonic sensor use '
                    'to measure distance?',
                options: [
                  'Infrared (IR) light waves',
                  'Radio frequency (RF) waves',
                  'High-frequency sound waves above 20 kHz',
                  'Laser light pulses',
                ],
                correctIndex: 2,
                explanation:
                    'The HC-SR04 transmits ultrasonic sound pulses at 40 kHz — '
                    'well above the 20 kHz human hearing limit — and measures '
                    'the echo return time to calculate distance.',
              ),
              // Q2
              QuizQuestion(
                question:
                    'How long must the TRIG pulse be to start a measurement?',
                options: [
                  '1 µs',
                  '5 µs',
                  '10 µs',
                  '100 µs',
                ],
                correctIndex: 2,
                explanation:
                    'The HC-SR04 datasheet requires a minimum 10 µs HIGH pulse '
                    'on TRIG to trigger each distance measurement cycle.',
              ),
              // Q3
              QuizQuestion(
                question:
                    'Using the formula distance (cm) = duration ÷ 58, what '
                    'is the distance if pulseIn() returns 1160 µs?',
                options: [
                  '10 cm',
                  '20 cm',
                  '40 cm',
                  '58 cm',
                ],
                correctIndex: 1,
                explanation:
                    '1160 ÷ 58 = 20 cm. The division by 58 accounts for the '
                    'round-trip travel and the speed of sound in air.',
              ),
              // Q4
              QuizQuestion(
                question:
                    'Why should you NOT connect the ECHO pin directly to an '
                    'ESP32 GPIO without any protection?',
                options: [
                  'ECHO outputs too low a voltage (0.5 V)',
                  'ECHO outputs 5 V logic, which can damage 3.3 V ESP32 inputs',
                  'ECHO is an analog signal and ESP32 GPIOs are digital-only',
                  'No protection is needed — ECHO is 3.3 V by default',
                ],
                correctIndex: 1,
                explanation:
                    'The HC-SR04 ECHO pin goes to 5 V when active. ESP32 GPIO '
                    'inputs are only 3.3 V tolerant, so a direct connection '
                    'risks damaging the chip. Use a voltage divider or level '
                    'shifter.',
              ),
              // Q5
              QuizQuestion(
                question:
                    'What is the typical reliable measurement range of the '
                    'HC-SR04 ultrasonic sensor?',
                options: [
                  '0 cm – 10 cm',
                  '2 cm – 400 cm',
                  '10 cm – 800 cm',
                  '1 m – 10 m',
                ],
                correctIndex: 1,
                explanation:
                    'The HC-SR04 reliably measures from 2 cm (minimum — any '
                    'closer and the echo is missed) up to about 400 cm '
                    '(4 m) with an accuracy of ±3 mm.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Reading Ultrasonic Sensor',
            icon: Icons.sensors_rounded,
            color: Colors.indigoAccent,
            levelIndex: 41, // Next available index after OLED (40)
          ),
        ],
      ),

      // ── Stage 2 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'ultrasonic_stage_2',
        title: 'Stage 2',
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Parking Distance Alarm',
            icon: Icons.local_parking_rounded,
            color: Colors.amberAccent,
            levelIndex: 42, // Level 43 — index 42
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Conveyor Object Counter',
            icon: Icons.all_inbox_rounded,
            color: Colors.cyanAccent,
            levelIndex: 43, // Level 44 — index 43
          ),
        ],
      ),

      // ── Stage 3 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'ultrasonic_stage_3',
        title: 'Stage 3',
        educationalAfterCircuit: true,
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Debug: Object Counter',
            icon: Icons.bug_report_rounded,
            color: Colors.redAccent,
            levelIndex: 44, // Level 45 — index 44
          ),
        ],
        educationalLevels: [
          ModuleLevel(
            level: 2,
            title: 'Ultrasonic Conceptual Mastery',
            icon: Icons.psychology_rounded,
            color: Colors.indigoAccent,
            reward: 350,
            content: const [
              ContentSection(
                heading: '1. Time-of-Flight Principle',
                body:
                    'Ultrasonic distance sensors like the HC-SR04 operate on the '
                    'Time-of-Flight (ToF) principle. The module emits high-frequency '
                    'sound waves at 40 kHz (inaudible to human ears) and listens for '
                    'the acoustic echo reflected back from target surfaces. Distance '
                    'is proportional to the duration the sound wave takes to travel to '
                    'the object and return.',
                bullets: [
                  'Transmitter emits 8 bursts of 40 kHz ultrasound',
                  'Sound travels outward, reflects off target, returns to receiver',
                  'ECHO pin outputs a digital HIGH pulse whose width matches flight time',
                ],
              ),
              ContentSection(
                heading: '2. The Speed of Sound & Formula Derivation',
                body:
                    'Sound travels through dry air at approximately 343 m/s (34,300 cm/s '
                    'or 0.0343 cm/µs) at 20°C. Because the sound pulse travels to the '
                    'object and back, the one-way distance formula is:\n'
                    'distance = (time × speed) / 2 = time / (2 / 0.0343) ≈ time / 58.3.',
                bullets: [
                  'distance (cm) = pulseIn duration (µs) ÷ 58',
                  'distance (inch) = pulseIn duration (µs) ÷ 148',
                  'Air temperature affects velocity: sound travels faster in hot air and slower in cold air',
                ],
              ),
              ContentSection(
                heading: '3. Sensor Blind Zone & Acoustic Absorption',
                body:
                    'The HC-SR04 has physical and geometric limitations. The 8-cycle sonic burst '
                    'takes ~200 µs to transmit, during which the receiver is desensitized. This '
                    'creates a 2 cm minimum blind zone where echoes return too quickly to be measured. '
                    'Additionally, soft materials absorb sound, and steep angles cause specular deflection.',
                bullets: [
                  'Minimum blind zone: 2 cm — closer objects cannot be detected',
                  'Maximum reliable range: 400 cm (timeout after ~36 ms)',
                  'Soft textiles/foam absorb 40 kHz waves, creating weak or missed echoes',
                  'Smooth hard surfaces at steep angles (>45°) deflect pulses away from the receiver',
                ],
              ),
              ContentSection(
                heading: '4. ESP32 Interfacing & Voltage Safety',
                body:
                    'While newer HC-SR04P or RCWL-9610 modules support 3.3V, standard HC-SR04 '
                    'units run on 5V and output 5V logic pulses on the ECHO pin. ESP32 GPIO inputs '
                    'are rated for 3.3V logic. Connecting a 5V ECHO pin directly can overstress '
                    'the ESP32 input gate.',
                bullets: [
                  'TRIG requires a clean 10 µs HIGH trigger pulse from the ESP32',
                  '5V ECHO outputs should use a resistor divider (1kΩ / 2kΩ) to produce 3.3V logic',
                  'GPIO 34–39 are input-only ADC pins that cannot output the TRIG pulse or power sensors',
                ],
              ),
              ContentSection(
                heading: '5. Industrial Edge Detection & Debouncing',
                body:
                    'In conveyor counting applications, an object under the sensor may stay detected '
                    'for multiple loop cycles. If counting logic merely tests if (distance < threshold), '
                    'the tally would increment dozens of times for a single box. Robust systems use '
                    'state-change edge detection.',
                bullets: [
                  'Edge detection tracks current state vs previous state',
                  'Increment tally ONLY when state transitions from FALSE to TRUE (rising edge)',
                  'Debounce delays prevent double-counting from flutter or vibrations',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'How does the HC-SR04 ultrasonic sensor calculate the distance to an object?',
                options: [
                  'By measuring the reduction in sound loudness over distance',
                  'By measuring the round-trip Time-of-Flight of 40 kHz sound pulses',
                  'By measuring the phase shift between radio frequency waves',
                  'By detecting infrared thermal emissions bouncing off surfaces',
                ],
                correctIndex: 1,
                explanation:
                    'The HC-SR04 uses the Time-of-Flight (ToF) principle: it emits eight 40 kHz ultrasonic pulses, listens for the echo, and outputs an ECHO pulse whose duration equals the round-trip flight time.',
              ),
              QuizQuestion(
                question:
                    'What minimum digital pulse width must the ESP32 send to the TRIG pin to begin a reading?',
                options: [
                  '1 µs',
                  '10 µs',
                  '100 µs',
                  '10 ms',
                ],
                correctIndex: 1,
                explanation:
                    'The HC-SR04 datasheet specifies a minimum 10 microsecond (10 µs) HIGH trigger pulse to initiate the internal 8-cycle 40 kHz ultrasonic burst.',
              ),
              QuizQuestion(
                question:
                    'In the formula distance (cm) = duration (µs) ÷ 58, why is 58 used as the divisor?',
                options: [
                  '58 is the internal clock speed of the HC-SR04 oscillator in MHz',
                  'It accounts for round-trip sound travel (2 ÷ 0.0343 cm/µs ≈ 58.3)',
                  '58 represents the 58% relative humidity calibration standard',
                  'It is an empirical constant to prevent 32-bit floating point overflow',
                ],
                correctIndex: 1,
                explanation:
                    'Sound travels at ~0.0343 cm/µs in air. Because sound travels to the target and back (double the distance), the round-trip conversion factor is 2 / 0.0343 ≈ 58.3.',
              ),
              QuizQuestion(
                question:
                    'If the ambient air temperature increases significantly, how will an uncompensated ultrasonic reading change?',
                options: [
                  'The calculated distance will appear shorter than actual distance',
                  'The calculated distance will appear longer than actual distance',
                  'The sensor will fail because ultrasound cannot travel through warm air',
                  'No change occurs because the speed of sound is invariant to temperature',
                ],
                correctIndex: 0,
                explanation:
                    'Sound travels faster in warmer air (v ≈ 331.3 + 0.606 × T). The echo returns faster, so the measured pulse width is smaller. Dividing a smaller duration by 58 produces a calculated distance that is shorter than reality.',
              ),
              QuizQuestion(
                question:
                    'Why should a standard 5V-powered HC-SR04 ECHO pin NOT be connected directly to an ESP32 GPIO?',
                options: [
                  'ECHO draws too much current and will trip the ESP32 brownout detector',
                  'ECHO outputs a 5V logic signal that exceeds the ESP32 3.3V GPIO tolerance',
                  'The ECHO signal is differential and requires an RS-485 transceiver',
                  'The ESP32 digital inputs only accept analog AC signals',
                ],
                correctIndex: 1,
                explanation:
                    'The HC-SR04 outputs 5V on ECHO when powered by 5V. ESP32 GPIO inputs are strictly 3.3V tolerant (max 3.6V). A voltage divider or level shifter protects the ESP32 input from overvoltage damage.',
              ),
              QuizQuestion(
                question:
                    'What causes the HC-SR04 "blind zone" (inability to measure distances closer than ~2 cm)?',
                options: [
                  'The transducer membrane is mechanically locked at short distances',
                  'Sound waves undergo destructive interference below 2 cm',
                  'The transmitter is still ringing with the 8-pulse burst when the echo returns',
                  'Air pressure builds up into a vacuum in front of the receiver',
                ],
                correctIndex: 2,
                explanation:
                    'Transmitting the eight 40 kHz pulses takes ~200 µs. Sound travels ~6.8 cm round-trip in 200 µs (~3.4 cm one-way). If an obstacle is closer than 2-3 cm, the echo returns before the transmitter finishes ringing, blinding the receiver.',
              ),
              QuizQuestion(
                question:
                    'Why does an ultrasonic sensor struggle to detect thick fabrics, open-cell foam, or plush toys?',
                options: [
                  'Porous, soft materials absorb 40 kHz sound waves instead of reflecting an echo',
                  'Fabric generates electromagnetic interference that disables the trigger pin',
                  'Soft materials invert the phase of sound, cancelling out the receiver amplifier',
                  'Ultrasonic sensors can only measure magnetic or metallic targets',
                ],
                correctIndex: 0,
                explanation:
                    'Ultrasonic sensors rely on acoustic reflection. Porous and soft materials absorb acoustic energy like a silencer, leaving an echo too weak for the receiver transducer to detect.',
              ),
              QuizQuestion(
                question:
                    'What happens when the ultrasonic sound pulse strikes a smooth, rigid surface tilted at an angle greater than 45°?',
                options: [
                  'The measurement accuracy doubles due to corner reflection',
                  'The sound reflects away like light from an angled mirror and misses the receiver',
                  'The echo returns at double frequency (80 kHz) due to compression',
                  'The sensor automatically swivels its beam toward the reflection angle',
                ],
                correctIndex: 1,
                explanation:
                    'Smooth, hard surfaces cause specular reflection. If tilted beyond ~45°, the sonic burst bounces away from the sensor like light off an angled mirror, resulting in no echo return and a timeout reading.',
              ),
              QuizQuestion(
                question:
                    'When pulseIn() times out at approximately 36 ms (36,000 µs) with no obstacle detected, what range does this represent?',
                options: [
                  'Around 60 cm',
                  'Around 150 cm',
                  'Beyond ~400 cm to 600 cm (out of range / no object)',
                  'Over 10,000 cm',
                ],
                correctIndex: 2,
                explanation:
                    '36,000 µs ÷ 58 ≈ 620 cm. This timeout indicates that the pulse never encountered an obstacle within the sensor maximum effective range of ~400 cm.',
              ),
              QuizQuestion(
                question:
                    'In an automated conveyor object counter, what programming technique prevents a single long box from incrementing the count multiple times?',
                options: [
                  'State-change edge detection: increment only on the transition from CLEAR to DETECTED',
                  'Increasing the ultrasonic ping rate to 100,000 times per second',
                  'Dividing the measured duration by 29 instead of 58',
                  'Power-cycling the ESP32 after each parcel passes',
                ],
                correctIndex: 0,
                explanation:
                    'If you increment the counter whenever distance < threshold, the count would spike every millisecond while the parcel passes. Edge detection (only incrementing when previousState == false and currentState == true) ensures exactly one count per parcel.',
              ),
            ],
          ),
        ],
      ),
    ],
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  //  Module 7: Actuators
  // ═══════════════════════════════════════════════════════════════════════════
  ModuleModel(
    id: 'actuators',
    title: 'Actuators',
    subtitle: 'Control physical motion & high-power loads — relays, DC motors, and servo motors',
    icon: Icons.precision_manufacturing_rounded,
    color: Colors.tealAccent,
    stages: [
      // ── Stage 1 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'actuators_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          // ── Level 1: All About Relay ──────────────────────────────────────
          ModuleLevel(
            level: 1,
            title: 'All About Relay',
            icon: Icons.power_rounded,
            color: Colors.amberAccent,
            reward: 200,
            content: const [
              ContentSection(
                heading: 'What is a Relay?',
                body:
                    'A relay is an electrically operated electromechanical switch. '
                    'It allows a low-voltage, low-current microcontroller pin '
                    '(like the ESP32\'s 3.3 V GPIO, limited to ~20 mA) to safely '
                    'switch on and off high-voltage or high-power circuits '
                    '(such as 250 V AC household lamps, 12 V water pumps, and solenoids) '
                    'without any direct electrical contact between the two sides.',
                bullets: [
                  'Galvanic isolation protects the ESP32 from high voltages',
                  'Can switch both AC (alternating current) and DC (direct current)',
                  'Controlled by a single digital GPIO pin (HIGH or LOW)',
                ],
              ),
              ContentSection(
                heading: 'How a Relay Works — The Electromagnet',
                body:
                    'Inside an electromechanical relay is an electromagnetic coil '
                    'wrapped around an iron core, a movable armature (lever), and '
                    'a spring. When the ESP32 energizes the coil, current produces '
                    'a magnetic field that pulls the armature down, physically '
                    'closing or opening electrical switch contacts with a distinctive '
                    'audible "click". When current stops, the spring pulls the armature '
                    'back to its resting position.',
                bullets: [
                  'Coil unpowered: spring holds contacts in resting state',
                  'Coil energized: magnetic force overcomes spring to flip contacts',
                  'Mechanical switching time is typically 5 ms to 15 ms',
                ],
              ),
              ContentSection(
                heading: 'Terminal Configurations: COM, NO, and NC',
                body:
                    'Relay breakout modules feature a screw terminal block with three '
                    'connections on the high-voltage side:',
                bullets: [
                  'COM (Common): the moving contact terminal connected to your power source or load',
                  'NO (Normally Open): disconnected from COM when relay is OFF; connects to COM when relay is energized (ON). Use this for devices you want to switch ON on demand',
                  'NC (Normally Closed): connected to COM when relay is OFF; disconnects when relay is energized (ON). Use this for fail-safe or emergency-off devices',
                ],
              ),
              ContentSection(
                heading: 'Flyback Diode & Optocoupler Protection',
                body:
                    'When current through an inductor (the relay coil) is suddenly cut off, '
                    'the collapsing magnetic field induces a massive reverse-voltage spike '
                    '(hundreds of volts) known as "inductive kickback" or back-EMF. '
                    'A flyback (freewheeling) diode placed across the coil safely recirculates '
                    'and dissipates this energy. In addition, quality relay boards include an '
                    'optocoupler (light-based isolator) that completely isolates the ESP32 ground '
                    'from high-current electrical noise.',
                bullets: [
                  'Flyback diode clamps dangerous high-voltage spikes across the coil',
                  'Optocoupler uses an infrared LED and phototransistor for complete galvanic isolation',
                  'Protects delicate ESP32 GPIOs and prevents random microcontroller restarts',
                ],
              ),
              ContentSection(
                heading: 'Active-LOW vs Active-HIGH Modules',
                body:
                    'Most standard hobby relay boards are Active-LOW. Sending a LOW '
                    '(0 V) signal turns the relay ON, while sending a HIGH (3.3 V / 5 V) '
                    'turns it OFF. To prevent your relay from clicking ON momentarily '
                    'when the ESP32 boots up, always initialize the pin HIGH in setup():',
                bullets: [
                  'Active-LOW: digitalWrite(pin, LOW) = ON, digitalWrite(pin, HIGH) = OFF',
                  'Boot safety: digitalWrite(pin, HIGH) BEFORE pinMode(pin, OUTPUT)',
                  'Status LED on board lights up when the relay coil is energized',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'What is the primary purpose of using a relay with an ESP32?',
                options: [
                  'To boost the processor clock frequency of the ESP32',
                  'To allow a low-power 3.3V GPIO to safely switch high-power loads with electrical isolation',
                  'To convert digital output pulses into analog audio frequencies',
                  'To store sensor logs permanently when power is removed',
                ],
                correctIndex: 1,
                explanation:
                    'A relay acts as an electrically isolated switch, enabling the ESP32\'s 3.3V low-current GPIO to control high-voltage appliances (such as 240V AC lights or 12V motors) without risking damage to the chip.',
              ),
              QuizQuestion(
                question:
                    'If you want a water pump to turn ON only when the ESP32 activates the relay, which two terminals should you wire?',
                options: [
                  'NC (Normally Closed) and GND',
                  'COM (Common) and NO (Normally Open)',
                  'COM (Common) and NC (Normally Closed)',
                  'NO (Normally Open) and VCC',
                ],
                correctIndex: 1,
                explanation:
                    'In the default de-energized state, NO is disconnected from COM. When the ESP32 energizes the relay, COM connects to NO, completing the circuit and turning the water pump ON.',
              ),
              QuizQuestion(
                question:
                    'Why is a flyback (freewheeling) diode connected across a relay coil?',
                options: [
                  'To convert AC mains voltage into DC for the relay coil',
                  'To suppress high-voltage reverse spikes caused by the collapsing magnetic field when the coil turns off',
                  'To make the mechanical armature switch ten times faster',
                  'To prevent current from reaching the COM screw terminal',
                ],
                correctIndex: 1,
                explanation:
                    'When coil current abruptly stops, the collapsing magnetic field produces a high-voltage inductive kickback. The flyback diode safely recirculates and clamps this surge, protecting the driver transistor and ESP32.',
              ),
              QuizQuestion(
                question:
                    'If a relay module is specified as "Active-LOW", which command energizes the relay?',
                options: [
                  'digitalWrite(pin, HIGH);',
                  'digitalWrite(pin, LOW);',
                  'analogRead(pin);',
                  'pinMode(pin, INPUT);',
                ],
                correctIndex: 1,
                explanation:
                    'Active-LOW modules energize when the input line is pulled to 0 V (LOW). Pulling the line to 3.3 V or 5 V (HIGH) de-energizes the relay coil.',
              ),
              QuizQuestion(
                question:
                    'How should an Active-LOW relay GPIO pin be initialized in code to prevent false switching during ESP32 boot?',
                options: [
                  'Write LOW to the pin before configuring pinMode to OUTPUT',
                  'Write HIGH to the pin before or immediately upon configuring pinMode to OUTPUT',
                  'Configure pinMode to INPUT_PULLDOWN',
                  'Leave the GPIO pin floating without any configuration',
                ],
                correctIndex: 1,
                explanation:
                    'Since Active-LOW relays turn ON with LOW, writing digitalWrite(pin, HIGH) before or immediately upon setting pinMode(pin, OUTPUT) prevents an unwanted brief pulse from activating the relay during boot.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Relay Controlled DC Motor',
            icon: Icons.power_rounded,
            color: Colors.amberAccent,
            levelIndex: 45,
          ),
        ],
      ),

      // ── Stage 2 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'actuators_stage_2',
        title: 'Stage 2',
        educationalLevels: [
          // ── Level 1: All About Servo Motor ────────────────────────────────
          ModuleLevel(
            level: 2,
            title: 'All About Servo Motor',
            icon: Icons.precision_manufacturing_rounded,
            color: Colors.purpleAccent,
            reward: 200,
            content: const [
              ContentSection(
                heading: 'What is a Servo Motor?',
                body:
                    'Unlike a standard DC motor that spins continuously when power is applied, '
                    'a hobby servo motor (such as the SG90, MG995, or MG996R) is a '
                    'closed-loop position-controlled actuator. You send it an electrical '
                    'command specifying a target angle (typically between 0° and 180°), '
                    'and the servo rotates to that exact angle and actively holds its '
                    'position under load.',
                bullets: [
                  'Closed-loop control with built-in feedback system',
                  'Rotates to precise angles from 0° to 180°',
                  'Essential for robotic arms, steering linkages, pan-tilt cameras, and RC vehicles',
                ],
              ),
              ContentSection(
                heading: 'Internal Anatomy of a Servo',
                body:
                    'Inside a compact hobby servo casing, four key components work together:',
                bullets: [
                  'Small DC Motor: provides high-speed, low-torque rotational power',
                  'Gearbox: a set of reduction gears that steps down speed and multiplies output torque',
                  'Potentiometer: coupled directly to the output shaft, acting as an analog position sensor',
                  'Control Circuit: continuously compares potentiometer feedback with the target position and drives the motor to eliminate positional error',
                ],
              ),
              ContentSection(
                heading: 'Wiring and Power Considerations',
                body:
                    'A standard hobby servo has three color-coded wires:',
                bullets: [
                  'BROWN or BLACK: Ground (GND) — connect to ESP32 GND and power supply GND',
                  'RED: Power (VCC) — typically 4.8 V to 6.0 V (never power from ESP32 3.3V!)',
                  'ORANGE or YELLOW: Control Signal (PWM) — connect to any ESP32 digital GPIO pin',
                  'Power Warning: Servos draw sudden peak stall currents (500 mA to 1.5 A). Powering them from the ESP32 board causes brownout resets; always use an external 5V supply with shared ground!',
                ],
              ),
              ContentSection(
                heading: 'The 50 Hz PWM Control Protocol',
                body:
                    'Servo motors are controlled by varying the pulse width of a '
                    '50 Hz signal (a 20 millisecond repeat period). The duration of the '
                    'HIGH pulse dictates the exact shaft angle:',
                bullets: [
                  '1.0 ms pulse width ≈ 0° position (full counter-clockwise)',
                  '1.5 ms pulse width ≈ 90° position (neutral center position)',
                  '2.0 ms pulse width ≈ 180° position (full clockwise)',
                  'The pulse train repeats every 20 ms so the control loop continuously maintains shaft position against external torque',
                ],
              ),
              ContentSection(
                heading: 'Standard vs Continuous Rotation Servos',
                body:
                    'There are two main types of hobby servos encountered in robotics:',
                bullets: [
                  'Standard (180°) Servo: has physical mechanical end-stops and potentiometer feedback. Commands specify absolute angle (0° to 180°)',
                  'Continuous Rotation (360°) Servo: internal stops are removed and potentiometer is replaced with fixed resistors. Pulse width controls continuous speed and direction rather than angle (1.5 ms = STOP, 1.0 ms = Full Speed Reverse, 2.0 ms = Full Speed Forward)',
                  'Continuous servos make compact direct-drive wheel actuators for small mobile robots without external motor drivers',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'How does a standard hobby servo motor differ from a standard DC motor?',
                options: [
                  'A servo requires high-voltage AC mains power to operate',
                  'A servo is a closed-loop system that moves to and holds a specific commanded angle (0°–180°)',
                  'A servo can only spin continuously in one direction at fixed speed',
                  'A servo uses electromagnetic levitation rather than gears and windings',
                ],
                correctIndex: 1,
                explanation:
                    'Standard servos incorporate internal potentiometer feedback and a controller circuit, enabling precise angular positioning and holding torque anywhere between 0° and 180°.',
              ),
              QuizQuestion(
                question:
                    'In standard 50 Hz servo control, what pulse width corresponds to the neutral 90° center position?',
                options: [
                  '0.5 ms',
                  '1.5 ms',
                  '2.5 ms',
                  '10.0 ms',
                ],
                correctIndex: 1,
                explanation:
                    'Standard hobby servos use a 50 Hz (20 ms period) pulse train where 1.0 ms represents 0°, 1.5 ms represents the 90° center position, and 2.0 ms represents 180°. ',
              ),
              QuizQuestion(
                question:
                    'Why should servo motors NOT be powered directly from the ESP32\'s 3.3V pin?',
                options: [
                  'The signal wire will short-circuit directly to ground',
                  'Servos draw high peak stall currents (500mA–1.5A) that pull down system voltage, causing ESP32 brownout crashes',
                  'Servos only accept negative DC voltages',
                  'The ESP32 WiFi radio will permanently shut off',
                ],
                correctIndex: 1,
                explanation:
                    'Servo motors draw large current spikes during acceleration or when resisting a load. Powering them from the ESP32 board overloads its regulator and causes brownout resets. A dedicated 5V-6V supply with common ground should be used.',
              ),
              QuizQuestion(
                question:
                    'What internal component inside a standard servo motor senses the current rotational position of the output shaft?',
                options: [
                  'A high-resolution optical camera sensor',
                  'A rotary potentiometer connected to the output gear train',
                  'A temperature-sensitive thermistor',
                  'An ultrasonic transducer pair',
                ],
                correctIndex: 1,
                explanation:
                    'A rotary potentiometer is mechanically linked to the final output gear. Its variable resistance produces an analog voltage that indicates the exact rotational angle to the internal error amplifier.',
              ),
              QuizQuestion(
                question:
                    'On a continuous rotation (360°) servo motor, what occurs when you send a steady 1.5 ms pulse?',
                options: [
                  'The motor rotates forward at maximum speed',
                  'The motor comes to a complete stop (neutral zero speed)',
                  'The motor snaps to 90° and locks in place mechanically',
                  'The internal firmware resets to factory defaults',
                ],
                correctIndex: 1,
                explanation:
                    'On continuous rotation servos, 1.5 ms represents the neutral center point where the motor is stopped. Pulses below 1.5 ms rotate in reverse, and pulses above 1.5 ms rotate forward.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Servo Motor 0° to 90° Sweep',
            icon: Icons.precision_manufacturing_rounded,
            color: Colors.purpleAccent,
            levelIndex: 46,
          ),
        ],
      ),

      // ── Stage 3 ────────────────────────────────────────────────────────────
      ModuleStage(
        id: 'actuators_stage_3',
        title: 'Stage 3',
        educationalLevels: [
          // ── Level 1: All About L298N Motor Driver and DC Motor ────────────
          ModuleLevel(
            level: 3,
            title: 'All About L298N & DC Motor',
            icon: Icons.rotate_right_rounded,
            color: Colors.cyanAccent,
            reward: 200,
            content: const [
              ContentSection(
                heading: 'Why We Need Motor Drivers',
                body:
                    'DC motors convert electrical energy into rotational motion, '
                    'drawing hundreds of milliamperes to several amperes under load. '
                    'Because an ESP32 GPIO pin can only deliver around 20 mA to 40 mA '
                    'at 3.3 V, connecting a motor directly to a microcontroller pin '
                    'will instantly burn out the pin! A motor driver serves as a '
                    'high-current amplifier between the ESP32 and the motor.',
                bullets: [
                  'Amplifies low-current logic signals into high-current motor power',
                  'Separates 3.3 V logic from higher motor voltages (6 V to 24 V)',
                  'Enables bidirectional rotation (clockwise & counter-clockwise)',
                ],
              ),
              ContentSection(
                heading: 'The H-Bridge Architecture',
                body:
                    'To reverse the spin direction of a DC motor, you must reverse '
                    'the polarity of voltage applied across its terminals. An H-bridge '
                    'consists of four switches (transistors or MOSFETs) configured in '
                    'an "H" pattern around the motor:',
                bullets: [
                  'Top-Left + Bottom-Right closed: current flows left-to-right → FORWARD spin',
                  'Top-Right + Bottom-Left closed: current flows right-to-left → REVERSE spin',
                  'All switches open: motor coasts freely to a halt',
                  'Both bottom switches closed: dynamic electronic brake',
                  'Shoot-through: never close both switches on the same side, as this causes a direct short circuit!',
                ],
              ),
              ContentSection(
                heading: 'The Iconic L298N Module',
                body:
                    'The L298N is a dual H-bridge driver board capable of controlling '
                    'two DC motors (Motor A and Motor B) independently. Its connections include:',
                bullets: [
                  '12V Terminal: external DC power supply for motors (typically 7 V – 24 V)',
                  'GND: common ground — MUST connect to ESP32 GND so signals have a shared reference!',
                  '5V Terminal: outputs regulated 5 V if the onboard 5V regulator jumper is kept in place',
                  'IN1 & IN2: direction control pins for Motor A (HIGH/LOW = Forward, LOW/HIGH = Reverse)',
                  'ENA & ENB: speed enable pins; remove jumper to feed PWM signals for speed control',
                ],
              ),
              ContentSection(
                heading: 'Speed Control with ESP32 PWM (LEDC)',
                body:
                    'Motor speed is controlled by Pulse Width Modulation (PWM), which '
                    'rapidly switches power on and off thousands of times per second. '
                    'The percentage of ON time (duty cycle) determines the average voltage '
                    'delivered to the motor windings:',
                bullets: [
                  'The ESP32 uses its dedicated LEDC hardware peripheral for smooth PWM',
                  'Typically 1 kHz to 20 kHz PWM frequency eliminates audible motor whine',
                  '8-bit resolution provides 256 speed steps (0 = stopped, 255 = maximum speed)',
                  'Feed the PWM output into the L298N ENA or ENB pin to modulate speed',
                ],
              ),
              ContentSection(
                heading: 'Common Ground & Noise Decoupling',
                body:
                    'Two critical real-world engineering practices are essential '
                    'when driving motors with the ESP32:',
                bullets: [
                  'Common Ground: the negative battery terminal, L298N GND, and ESP32 GND must be tied together',
                  'Decoupling Capacitors: soldering a 0.1 µF ceramic capacitor across the motor terminals suppresses electrical brush sparks (EMI) that can reset the ESP32',
                  'Internal Drop: the L298N uses BJT transistors that drop ~1.5 V to 2 V as heat, which is why it features a large aluminum heatsink',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'What is the primary function of an H-bridge inside the L298N driver?',
                options: [
                  'To step down 12V DC into regulated 3.3V for the ESP32',
                  'To reverse the direction of current through the motor, allowing bidirectional rotation',
                  'To measure the RPM of the motor shaft using optical sensing',
                  'To filter high-frequency audio noise from the power supply',
                ],
                correctIndex: 1,
                explanation:
                    'An H-bridge uses four electronic switches arranged in an H pattern to alternate the polarity of voltage across the motor windings, enabling forward and reverse rotation.',
              ),
              QuizQuestion(
                question:
                    'To spin Motor A forward with speed control, how should IN1, IN2, and ENA be driven?',
                options: [
                  'IN1 = LOW, IN2 = LOW, ENA = 0',
                  'IN1 = HIGH, IN2 = LOW, ENA = PWM speed duty cycle',
                  'IN1 = HIGH, IN2 = HIGH, ENA = 255',
                  'IN1 = LOW, IN2 = HIGH, ENA = 0',
                ],
                correctIndex: 1,
                explanation:
                    'Setting IN1 = HIGH and IN2 = LOW establishes forward current flow, while applying a PWM signal to ENA controls the average voltage and rotational speed.',
              ),
              QuizQuestion(
                question:
                    'What happens if you power the L298N from a 12V battery and the ESP32 from USB, but forget to connect their GND pins together?',
                options: [
                  'The motor spins at twice its normal rated speed',
                  'The ESP32 cannot reliably control the driver because there is no common reference voltage for logic signals',
                  'The 12V battery will accidentally charge your computer via USB',
                  'The motor driver heatsink will instantly freeze',
                ],
                correctIndex: 1,
                explanation:
                    'Logic signals represent voltage relative to ground. Without a shared common ground, the ESP32 logic voltages float unpredictably relative to the L298N, causing control failure or erratic behavior.',
              ),
              QuizQuestion(
                question:
                    'How does the ESP32 vary the rotational speed of a DC motor via the L298N?',
                options: [
                  'By changing the resistance of internal GPIO pull-down resistors',
                  'By applying Pulse Width Modulation (PWM) to the enable pin to adjust the average voltage',
                  'By altering the 240 MHz clock frequency of the Xtensa processor',
                  'By reversing direction 10,000 times per second',
                ],
                correctIndex: 1,
                explanation:
                    'By varying the duty cycle of a PWM pulse train applied to the ENA pin, the average voltage delivered to the motor is adjusted from 0% to 100%, smoothly altering speed.',
              ),
              QuizQuestion(
                question:
                    'Why does the L298N motor driver feature a large metal heatsink?',
                options: [
                  'To shield the microcontroller from Bluetooth radio frequencies',
                  'Because its internal BJT transistors drop ~1.5V to 2V of power as dissipated heat',
                  'To increase the physical weight of mobile robotics chassis',
                  'To absorb mechanical vibration from the rotating motor axle',
                ],
                correctIndex: 1,
                explanation:
                    'The L298N is built with older bipolar junction transistors (BJTs) that have a significant internal forward voltage drop of 1.5 V to 2 V, converting substantial power into heat under moderate to heavy loads.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'L298N Bidirectional Motor Control',
            icon: Icons.rotate_right_rounded,
            color: Colors.cyanAccent,
            levelIndex: 47,
          ),
        ],
      ),
    ],
  ),
  ModuleModel(
    id: 'temperature_sensor',
    title: 'Temperature Sensor',
    subtitle: 'Sense ambient heat, build early warning alarms, and trigger cooling systems',
    icon: Icons.thermostat_rounded,
    color: const Color(0xFFF97316),
    stages: [
      // ═══════════════════════════════════════════════════════════════
      //  STAGE 1: Temperature Basics & Telemetry
      // ═══════════════════════════════════════════════════════════════
      ModuleStage(
        id: 'temperature_stage_1',
        title: 'Temperature Basics & Telemetry',
        educationalLevels: [
          ModuleLevel(
            level: 1,
            title: 'All about Temperature Sensor',
            icon: Icons.thermostat_rounded,
            color: const Color(0xFFF97316),
            reward: 200,
            content: const [
              ContentSection(
                heading: 'What is a Temperature Sensor?',
                body:
                    'A temperature sensor measures thermal energy in an environment '
                    'and converts it into an electrical signal that a microcontroller like '
                    'the ESP32 can understand. Temperature is one of the most widely monitored '
                    'physical parameters in everyday IoT and robotics systems.',
                bullets: [
                  'Thermistors (NTC/PTC): Resistive sensors whose resistance changes with heat.',
                  'Thermocouples: High-temperature probes generating micro-voltages via the Seebeck effect.',
                  'Semiconductor ICs: Integrated digital sensors like the DHT11, DHT22, and DS18B20.',
                ],
              ),
              ContentSection(
                heading: 'How the DHT11 Sensor Works',
                body:
                    'The DHT11 is an ultra-low-cost, composite digital sensor capable of '
                    'measuring both ambient temperature (0 °C to 50 °C with ±2 °C accuracy) '
                    'and relative humidity (20% to 90% RH with ±5% accuracy). Inside its iconic '
                    'blue vented casing, it houses an NTC thermistor, a resistive humidity sensor, '
                    'and an 8-bit calibration microcontroller.',
                bullets: [
                  'Negative Temperature Coefficient (NTC): Resistance drops predictably as temperature rises.',
                  'Built-in 8-bit MCU: Calibrates analog voltages internally and outputs digital numbers directly.',
                  'Single-bus communication: Sends both humidity and temperature over a single digital pin.',
                ],
              ),
              ContentSection(
                heading: 'The 1-Wire Digital Communication Protocol',
                body:
                    'Unlike simple analog sensors that output a continuous varying voltage, the '
                    'DHT11 communicates with the ESP32 using a custom single-wire serial protocol. '
                    'Both the master (ESP32) and slave (DHT11) share a single bidirectional DATA line '
                    'pulled HIGH by an external 4.7kΩ–10kΩ resistor.',
                bullets: [
                  'Start Signal: ESP32 pulls the DATA line LOW for at least 18ms, then releases it HIGH.',
                  'Response Pulse: DHT11 acknowledges by pulling the line LOW for 80µs, then HIGH for 80µs.',
                  '40-Bit Data Stream: DHT11 transmits 5 bytes of data sequentially (MSB first).',
                  'Bit Encoding: 50µs LOW followed by 26–28µs HIGH represents "0"; 50µs LOW followed by 70µs HIGH represents "1".',
                ],
              ),
              ContentSection(
                heading: 'Understanding the 40-Bit Data Packet',
                body:
                    'Each transmission delivers 40 bits of telemetry data. The ESP32 collects '
                    'all 40 bits and verifies the checksum byte to guarantee data integrity '
                    'before accepting the reading.',
                bullets: [
                  'Byte 1: Relative Humidity Integer data (e.g., 55 %)',
                  'Byte 2: Relative Humidity Decimal data (0 for DHT11)',
                  'Byte 3: Temperature Integer data in °C (e.g., 28 °C)',
                  'Byte 4: Temperature Decimal data (0 for DHT11)',
                  'Byte 5: Checksum = (Byte 1 + Byte 2 + Byte 3 + Byte 4) & 0xFF',
                ],
              ),
              ContentSection(
                heading: 'Wiring and Practical Applications',
                body:
                    'The DHT11 breakout module has 3 pins: VCC (connects to ESP32 3.3V or 5V), '
                    'GND (connects to ESP32 GND), and DATA (connects to any digital GPIO such as GPIO 4). '
                    'Because readings take ~1 second to stabilize, sampling should be spaced at least '
                    '1 to 2 seconds apart.',
                bullets: [
                  'HVAC & Smart Thermostats: Activating air conditioning or heating to maintain comfort.',
                  'Server Room Early Warning: Detecting equipment overheating before hardware damage occurs.',
                  'Greenhouses & Agriculture: Regulating temperature and humidity for optimal plant growth.',
                  'Weather Stations: Logging climate trends and heat index telemetry to cloud dashboards.',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'What type of temperature-sensing component is housed inside the DHT11 module?',
                options: [
                  'Thermocouple junction',
                  'Negative Temperature Coefficient (NTC) thermistor',
                  'Infrared photodiode',
                  'Piezoelectric crystal sensor',
                ],
                correctIndex: 1,
                explanation:
                    'The DHT11 contains an NTC (Negative Temperature Coefficient) thermistor whose electrical resistance decreases as temperature increases.',
              ),
              QuizQuestion(
                question:
                    'What serial communication interface does the DHT11 sensor use to transmit data to the ESP32?',
                options: [
                  'I2C bus (SDA and SCL pins)',
                  'SPI bus (MOSI, MISO, and SCK pins)',
                  'Single-bus (1-Wire) digital serial protocol',
                  'Differential CAN bus',
                ],
                correctIndex: 2,
                explanation:
                    'The DHT11 transmits both temperature and relative humidity telemetry packets over a single bidirectional digital DATA line.',
              ),
              QuizQuestion(
                question:
                    'How many bits of telemetry data does the DHT11 send in one full transmission frame?',
                options: [
                  '8 bits (1 byte)',
                  '16 bits (2 bytes)',
                  '40 bits (5 bytes)',
                  '64 bits (8 bytes)',
                ],
                correctIndex: 2,
                explanation:
                    'A complete DHT11 packet contains 40 bits (5 bytes): 16 bits for humidity, 16 bits for temperature, and an 8-bit checksum byte.',
              ),
              QuizQuestion(
                question:
                    'Why is a pull-up resistor (4.7kΩ to 10kΩ) needed on the DHT11 DATA line?',
                options: [
                  'To protect the sensor from high battery currents',
                  'To keep the shared bidirectional line in a default HIGH state when idle',
                  'To step down 5V power into 3.3V power',
                  'To calculate analog resistance using a voltage divider',
                ],
                correctIndex: 1,
                explanation:
                    'The 1-Wire bus uses open-drain / open-collector signaling. A pull-up resistor ensures the line defaults to HIGH when neither device is pulling it LOW.',
              ),
              QuizQuestion(
                question:
                    'How does the resistance of an NTC thermistor respond when the ambient temperature rises?',
                options: [
                  'The electrical resistance increases significantly',
                  'The electrical resistance drops / decreases',
                  'The resistance remains completely unchanged',
                  'The component becomes a perfect insulator',
                ],
                correctIndex: 1,
                explanation:
                    'In Negative Temperature Coefficient (NTC) materials, higher thermal energy frees more charge carriers, causing electrical resistance to drop as temperature rises.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Reading Temperature Sensor',
            icon: Icons.monitor_heart_rounded,
            color: const Color(0xFF38BDF8),
            levelIndex: 48,
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════
      //  STAGE 2: Thermal Alarms & Automated Cooling
      // ═══════════════════════════════════════════════════════════════
      ModuleStage(
        id: 'temperature_stage_2',
        title: 'Thermal Alarms & Automated Cooling',
        educationalLevels: const [],
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Overheating Alarm',
            icon: Icons.notification_important_rounded,
            color: const Color(0xFFEF4444),
            levelIndex: 49,
          ),
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Automatic Cooling Fan',
            icon: Icons.mode_fan_off_rounded,
            color: const Color(0xFF10B981),
            levelIndex: 50,
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════
      //  STAGE 3: Diagnostics & Conceptual Mastery
      // ═══════════════════════════════════════════════════════════════
      ModuleStage(
        id: 'temperature_stage_3',
        title: 'Stage 3',
        educationalAfterCircuit: true,
        levels: [
          CircuitModuleLevel(
            stageLevel: 1,
            title: 'Debug: Temperature Alarm',
            icon: Icons.bug_report_rounded,
            color: Colors.redAccent,
            levelIndex: 51,
          ),
        ],
        educationalLevels: [
          ModuleLevel(
            level: 2,
            title: 'Temperature Sensor Conceptual Quiz',
            icon: Icons.quiz_rounded,
            color: const Color(0xFFF97316),
            reward: 350,
            content: const [
              ContentSection(
                heading: 'How the DHT11 Sensor Works & What It Measures',
                body:
                    'The DHT11 is an integrated composite sensor capable of measuring both ambient '
                    'temperature (0 °C to 50 °C) and relative humidity (20% to 90% RH). Inside its blue '
                    'casing, temperature is sensed using a Negative Temperature Coefficient (NTC) thermistor, '
                    'while humidity is measured by a moisture-holding resistive substrate. An internal 8-bit '
                    'microcontroller converts the analog measurements into a calibrated digital signal.',
                bullets: [
                  'NTC Thermistor: Resistance decreases predictably as the temperature increases.',
                  'Dual Telemetry: Delivers both temperature in °C and relative humidity in % RH simultaneously.',
                  'Internal ADC: Converts analog voltages inside the sensor so the ESP32 receives pure digital bits.',
                ],
              ),
              ContentSection(
                heading: 'The 1-Wire Digital Communication Protocol',
                body:
                    'Instead of using analog pins or multi-wire buses like SPI or I2C, the DHT11 communicates '
                    'over a single bidirectional digital DATA line pulled HIGH with a resistor. The ESP32 and '
                    'DHT11 take turns controlling the wire through precise microsecond pulses.',
                bullets: [
                  'Start Signal: The ESP32 pulls the DATA line LOW for at least 18 ms, then releases it HIGH.',
                  'Sensor ACK: The DHT11 pulls the line LOW for 80 µs, then lets it float HIGH for 80 µs.',
                  'Bit Encoding: Every data bit starts with 50 µs LOW. A short 26–28 µs HIGH represents "0", whereas a long 70 µs HIGH represents "1".',
                ],
              ),
              ContentSection(
                heading: '40-Bit Data Packet, Checksums & Sampling Speed',
                body:
                    'Every transmission delivers 40 bits (5 bytes) of digital data. The first 4 bytes contain '
                    'humidity and temperature integers and decimals, and the 5th byte is a checksum to detect '
                    'electrical transmission errors.',
                bullets: [
                  'Checksum Verification: The ESP32 adds the first 4 bytes together; the sum must match Byte 5.',
                  'Sampling Interval: The sensor requires 1 to 2 seconds between readings for thermal and capacitive stabilization.',
                  'Reading Frequency: Sampling faster than 1 Hz produces stale duplicate data or communication timeouts.',
                ],
              ),
              ContentSection(
                heading: 'Overheating Alarm Systems (Stage 2 Level 1)',
                body:
                    'In the Overheating Alarm project, the ESP32 monitors continuous temperature readings '
                    'and compares them against a preset safety threshold (35.0 °C). If the threshold is crossed, '
                    'a conditional branch activates an acoustic piezo buzzer alert.',
                bullets: [
                  'Threshold Logic: IF (temperature > 35) { Buzzer ON } ELSE { Buzzer OFF }.',
                  'Safety Interlock: Provides rapid acoustic warning before equipment suffers thermal degradation.',
                  'Debounce & Filtering: Ensures transient temperature spikes do not trigger false nuisance alarms.',
                ],
              ),
              ContentSection(
                heading: 'Automatic Cooling & Relay Isolation (Stage 2 Level 2 & Debug)',
                body:
                    'In the Automatic Cooling Fan project, the ESP32 switches a DC motor fan using an electromechanical '
                    'relay. When the temperature rises above 30.0 °C, the relay energizes, closing the battery circuit '
                    'and blowing cool air until temperatures return to normal.',
                bullets: [
                  'Electrical Isolation: High motor current and inductive back-EMF are isolated from the delicate ESP32.',
                  'COM & NO Terminals: Using the Normally Open (NO) contact ensures the fan remains OFF until cooling is requested.',
                  'Component Polarity: Piezo buzzers and DC motors have dedicated positive (+) and negative (−) polarities that must be wired correctly.',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'Inside the DHT11 sensor casing, what electrical component measures temperature, and how does its resistance change when it gets hotter?',
                options: [
                  'An NTC thermistor whose electrical resistance decreases as temperature rises',
                  'A PTC thermistor whose electrical resistance increases as temperature rises',
                  'A mechanical bimetallic switch that physically breaks contact',
                  'A photoresistor whose resistance changes based on optical light',
                ],
                correctIndex: 0,
                explanation:
                    'The DHT11 houses a Negative Temperature Coefficient (NTC) thermistor. As heat increases, thermal energy releases more charge carriers, causing its electrical resistance to drop.',
              ),
              QuizQuestion(
                question:
                    'Besides ambient temperature, what other environmental parameter does the composite DHT11 sensor measure simultaneously?',
                options: [
                  'Barometric atmospheric pressure',
                  'Relative humidity (% RH)',
                  'Ambient light levels (lux)',
                  'Airborne carbon monoxide concentration',
                ],
                correctIndex: 1,
                explanation:
                    'The DHT11 is a dual-function sensor that measures both ambient temperature (0°C to 50°C) and relative humidity (20% to 90% RH).',
              ),
              QuizQuestion(
                question:
                    'When the ESP32 wants to request a new reading from the DHT11 over the shared 1-Wire data line, how does it initiate communication?',
                options: [
                  'By pulling the DATA line LOW for at least 18 milliseconds, then releasing it HIGH',
                  'By sending an I2C clock pulse on a separate SCL clock line',
                  'By rapidly cycling power to the VCC pin off and on',
                  'By transmitting an analog voltage ramp from 0V to 3.3V',
                ],
                correctIndex: 0,
                explanation:
                    'Under the DHT11 single-bus protocol, the master (ESP32) begins communication by pulling the bidirectional DATA line LOW for at least 18 ms to wake up the sensor, then releases it HIGH.',
              ),
              QuizQuestion(
                question:
                    'How does the ESP32 verify that the 40-bit data packet received from the DHT11 was not corrupted during transmission?',
                options: [
                  'It adds the first 4 bytes together and verifies that the sum matches the 5th byte (Checksum)',
                  'It compares the reading against a second internal ESP32 backup temperature sensor',
                  'It retransmits the entire 40-bit packet back to the sensor for confirmation',
                  'It measures the electrical resistance of the data jumper wire',
                ],
                correctIndex: 0,
                explanation:
                    'The 40-bit DHT11 payload contains 5 bytes. The ESP32 calculates (Byte 1 + Byte 2 + Byte 3 + Byte 4) & 0xFF. If the sum equals Byte 5 (Checksum), the data packet is confirmed valid.',
              ),
              QuizQuestion(
                question:
                    'In the DHT11 digital signal protocol, how does the sensor distinguish between a binary "0" bit and a binary "1" bit?',
                options: [
                  'Both bits start with 50 µs LOW, but "1" has a longer HIGH pulse (70 µs) than "0" (26–28 µs)',
                  'A "0" bit is transmitted at 0V, while a "1" bit is transmitted at 12V',
                  'A "0" bit is sent as an acoustic frequency, while a "1" bit is silent',
                  'A "0" bit is sent as a square wave, while a "1" bit is sent as a sine wave',
                ],
                correctIndex: 0,
                explanation:
                    'Every bit transmission begins with a 50 µs LOW period. The length of the subsequent HIGH level defines the bit: 26–28 µs HIGH represents "0", whereas 70 µs HIGH represents "1".',
              ),
              QuizQuestion(
                question:
                    'Why should an ESP32 program wait at least 1 to 2 seconds between consecutive readings from a DHT11 sensor?',
                options: [
                  'The sensor needs 1 to 2 seconds for thermal/humidity stabilization and internal processing',
                  'Reading faster than 1 second will permanently damage the ESP32 microcontroller',
                  'The data line needs 2 seconds to discharge high static voltage',
                  'The ESP32 flash memory cannot accept data more than once every 2 seconds',
                ],
                correctIndex: 0,
                explanation:
                    'The DHT11 has a maximum sampling rate of 1 Hz (once per second). Reading faster than this leads to duplicate data, inaccurate readings, or communication timeouts.',
              ),
              QuizQuestion(
                question:
                    'In the Overheating Alarm project, how does the program decide when to activate the safety buzzer?',
                options: [
                  'It checks if temperature is greater than the safety threshold (Temp > 35°C) to sound the buzzer; otherwise it stays silent',
                  'The buzzer sounds continuously and only turns off when an emergency occurs',
                  'The buzzer volume decreases linearly as the ambient temperature rises',
                  'The buzzer only activates when both temperature and humidity drop to 0',
                ],
                correctIndex: 0,
                explanation:
                    'In the Overheating Alarm level, the loop reads current temperature and executes conditional logic: IF Temp > 35°C, GPIO 26 is set HIGH to sound the alarm, ELSE it is set LOW.',
              ),
              QuizQuestion(
                question:
                    'In the Automatic Cooling Fan project, why is a relay module used between the ESP32 and the DC motor cooling fan?',
                options: [
                  'It allows a low-power 3.3V ESP32 signal to safely switch high-power battery current to the motor with electrical isolation',
                  'It converts the DC battery power into AC household electricity',
                  'It measures the rotational speed (RPM) of the cooling fan blades',
                  'It reduces the temperature of the motor windings using thermoelectric cooling',
                ],
                correctIndex: 0,
                explanation:
                    'DC motors draw significant electrical current and generate inductive noise. The relay acts as an electrically isolated switch, allowing the ESP32 to safely control the external motor battery circuit.',
              ),
              QuizQuestion(
                question:
                    'Which relay contacts are used to ensure the cooling fan motor remains OFF during normal temperatures and turns ON only when energized?',
                options: [
                  'COM (Common) and NO (Normally Open)',
                  'COM (Common) and NC (Normally Closed)',
                  'VCC and GND directly shorted together',
                  'IN and GND connected directly across the motor terminals',
                ],
                correctIndex: 0,
                explanation:
                    'The Normally Open (NO) terminal is disconnected from COM when the relay is unpowered. When the ESP32 energizes the relay (Temp > 30°C), COM and NO connect, completing the circuit to spin the fan.',
              ),
              QuizQuestion(
                question:
                    'When debugging an overheating alarm circuit, why will a piezo buzzer fail to make any sound if its terminals are reversed (+ to GND and − to control pin)?',
                options: [
                  'Polarized components only conduct and vibrate when positive voltage is applied to the anode (+) relative to cathode (−)',
                  'The buzzer will rotate backward and blow air away from the sensor',
                  'The sensor will automatically switch from Celsius to Fahrenheit mode',
                  'Reversing polarity causes the buzzer to act as a battery that powers the ESP32',
                ],
                correctIndex: 0,
                explanation:
                    'Piezo buzzers are polarized components. Current must flow from the positive (+) anode to the negative (−) cathode for the piezoelectric diaphragm to flex and produce acoustic sound waves.',
              ),
            ],
          ),
        ],
      ),
    ],
  ),

  // ── Module 9: Hall Effect Sensor ──────────────────────────────────────────
  ModuleModel(
    id: 'hall_effect_sensor',
    title: 'Hall Effect Sensor',
    subtitle: 'Detect magnetic fields, track contactless rotation, and measure proximity',
    icon: Icons.sensors_rounded,
    color: const Color(0xFFA855F7),
    stages: [
      // ═══════════════════════════════════════════════════════════════
      //  STAGE 1: Magnetic Sensing Basics
      // ═══════════════════════════════════════════════════════════════
      ModuleStage(
        id: 'hall_stage_1',
        title: 'Stage 1',
        educationalLevels: [
          ModuleLevel(
            level: 1,
            title: 'All about Hall Effect Sensor',
            icon: Icons.sensors_rounded,
            color: const Color(0xFFA855F7),
            reward: 200,
            content: const [
              ContentSection(
                heading: 'What is a Digital Hall Effect Sensor?',
                body:
                    'The A3144 is a digital unipolar Hall Effect switch, NOT an analog sensor. '
                    'While analog Hall sensors output a continuous variable voltage, the A3144 outputs '
                    'only two clean digital states: HIGH (1) or LOW (0). The ESP32 reads it using '
                    'digitalRead(), making it ideal for high-speed contactless switching.',
                bullets: [
                  'Digital Binary Output: Delivers crisp ON/OFF logic levels without requiring analog-to-digital (ADC) conversion.',
                  'Contactless Operation: Replaces mechanical switches with zero physical friction, zero wear, and zero contact bounce.',
                  'Extreme Reliability: Immune to dust, moisture, mud, oil, and vibrations in harsh industrial environments.',
                ],
              ),
              ContentSection(
                heading: 'Internal Architecture: From Lorentz Force to Digital Switch',
                body:
                    'How does the A3144 convert magnetic fields into a digital signal? '
                    'Internally, it integrates a Hall semiconductor plate, an amplifier, and a Schmitt trigger comparator.',
                bullets: [
                  'Lorentz Deflection: Current flowing through the internal plate is deflected by an external magnetic field (F = q · v × B).',
                  'Internal Hall Voltage: A tiny internal microvolt signal is generated across the plate.',
                  'Schmitt Trigger Comparator: The key component that makes it DIGITAL! It compares the internal voltage to a preset threshold.',
                  'Hysteresis (Bop & Brp): When flux exceeds the Operate Point (Bop), output snaps LOW. When flux drops below the Release Point (Brp), it snaps HIGH. This prevents noisy oscillations.',
                ],
              ),
              ContentSection(
                heading: 'Digital Switch vs Analog Hall Sensor (A3144 vs SS49E)',
                body:
                    'It is crucial to understand the difference between digital Hall switches and linear analog Hall sensors:',
                bullets: [
                  'A3144 (Digital Switch): Outputs ONLY binary 1 or 0 (3.3V or 0V). Used with digitalRead() for RPM tachometers, proximity limits, and door sensors.',
                  'SS49E / A1302 (Analog Linear): Outputs a continuous analog voltage (e.g. 0.8V to 4.2V) proportional to magnetic strength. Used with analogRead() to measure exact field intensity or joystick position.',
                  'Speed Advantage: Digital switches trigger within microseconds, easily reading motors spinning at 20,000+ RPM.',
                ],
              ),
              ContentSection(
                heading: 'Active-LOW Digital Logic & Open-Collector Output',
                body:
                    'The A3144 module has 3 pins: VCC, GND, and OUT. Its output uses an open-collector NPN transistor, creating active-LOW digital logic.',
                bullets: [
                  'No Magnet (Default HIGH): The internal transistor is OFF (open circuit). The pull-up resistor pulls the pin to 3.3V (Logic 1 / HIGH).',
                  'Magnet Detected (Active LOW): When a South (S) magnetic pole approaches, the transistor turns ON, sinking the pin to 0V (Logic 0 / LOW).',
                  'ESP32 Configuration: Set the GPIO as pinMode(26, INPUT_PULLUP) to enable the ESP32 internal pull-up resistor.',
                  'Onboard DO LED: The module SMD LED illuminates whenever the digital output is pulled LOW.',
                ],
              ),
              ContentSection(
                heading: 'Everyday Digital Sensing Applications',
                body:
                    'Because of its fast digital pulse generation, the A3144 is the standard sensor for contactless timing and safety:',
                bullets: [
                  'Vehicle Speedometer & ABS: Magnet on the brake disc sends digital pulses to the ECU to calculate vehicle speed.',
                  'BLDC Motor Commutation: 3 digital Hall switches detect rotor position every 60°/120° to fire motor phase coils.',
                  'Laptop Lid Sleep Switch: A small magnet in the laptop screen pulls the chassis Hall switch LOW when closed.',
                  'Conveyor Parcel Counter: Counts passing magnetic tags on an industrial assembly line without touching the packages.',
                ],
              ),
            ],
            questions: const [
              QuizQuestion(
                question:
                    'What kind of sensor is the A3144, and what type of signal does it send to the ESP32?',
                options: [
                  'It is a digital Hall switch that outputs only binary states: HIGH (3.3V) or LOW (0V)',
                  'It is an analog sensor that outputs a continuous variable voltage from 0V to 5V',
                  'It is an AC frequency generator that outputs audio tones',
                  'It is a passive resistor that changes ohms with temperature',
                ],
                correctIndex: 0,
                explanation:
                    'The A3144 is a digital unipolar Hall Effect switch. Its output is purely binary (digital HIGH or LOW) and is read using digitalRead(), not analogRead().',
              ),
              QuizQuestion(
                question:
                    'Which internal component inside the A3144 converts the internal magnetic voltage into a clean digital ON/OFF output?',
                options: [
                  'A Schmitt trigger comparator with hysteresis',
                  'An analog-to-digital converter (ADC) running at 10-bit resolution',
                  'A mechanical relay coil',
                  'A step-down transformer',
                ],
                correctIndex: 0,
                explanation:
                    'The A3144 integrates an on-chip Schmitt trigger comparator. It evaluates the amplified Hall plate voltage and snaps the output cleanly to LOW when the operate threshold (Bop) is exceeded.',
              ),
              QuizQuestion(
                question:
                    'What digital logic level does an A3144 Hall Effect sensor output when the South pole of a magnet is brought close to its sensing face?',
                options: [
                  'Digital LOW (0V), because the internal NPN transistor conducts and pulls the output to ground',
                  'Digital HIGH (3.3V), because the magnet injects positive voltage into the pin',
                  'A high-frequency AC audio waveform',
                  'The pin goes into high-impedance tri-state mode',
                ],
                correctIndex: 0,
                explanation:
                    'The A3144 features an active-LOW open-collector output. When sufficient South pole magnetic flux is detected, the internal output transistor switches ON, pulling the OUT pin LOW to 0V.',
              ),
              QuizQuestion(
                question:
                    'Why does an A3144 Hall Effect sensor\'s signal line require a pull-up resistor (or an ESP32 GPIO configured as INPUT_PULLUP)?',
                options: [
                  'Because it has an open-collector output that can only pull the line LOW, requiring a resistor to establish the default HIGH state',
                  'To limit high battery current that could melt the permanent magnet',
                  'To convert the digital pulses into an analog sine wave',
                  'To provide 5V stepping down to 3.3V',
                ],
                correctIndex: 0,
                explanation:
                    'An open-collector (open-drain) transistor can only sink current to ground (LOW). It cannot source positive voltage on its own, so a pull-up resistor is necessary to pull the pin HIGH when no magnet is present.',
              ),
              QuizQuestion(
                question:
                    'What is the key operational difference between a digital Hall switch (like A3144) and an analog/linear Hall sensor (like SS49E)?',
                options: [
                  'A digital switch outputs binary HIGH/LOW (ON/OFF) states, while an analog sensor outputs a continuous variable voltage proportional to field strength',
                  'A digital switch requires liquid cooling, while an analog sensor does not',
                  'A digital switch can only detect plastic objects, while analog sensors detect magnets',
                  'A digital switch only works in outer space, while analog sensors work on Earth',
                ],
                correctIndex: 0,
                explanation:
                    'A digital Hall switch (A3144) gives a binary 1 or 0, perfect for counting RPM or door proximity. An analog Hall sensor (SS49E) gives a continuous voltage (e.g. 0.8V to 4.2V) to measure exact field strength.',
              ),
            ],
          ),
        ],
        levels: [
          CircuitModuleLevel(
            stageLevel: 2,
            title: 'Connection of Hall Effect Sensor',
            icon: Icons.sensors_rounded,
            color: const Color(0xFF38BDF8),
            levelIndex: 52,
          ),
        ],
      ),
    ],
  ),
];

