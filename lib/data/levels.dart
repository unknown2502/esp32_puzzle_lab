import '../models/level_model.dart';

final List<LevelModel> levels = [
  // ── LEVEL 1 ─ Blinking LED ──────────────────────────────────────────────
  LevelModel(
    level: 1,
    title: "Blinking LED",
    description:
        "Connect an LED with a resistor to GPIO 2 and make it blink.\n\n"
        "• GPIO 2  →  Resistor (either end)\n"
        "• Resistor (other end)  →  LED (+) — terminal A (anode)\n"
        "• GND  →  LED (−) — terminal B (cathode)\n\n"
        "⚠ LED is polarised — (+) faces resistor, (−) faces GND.",
    requiredComponents: ["LED", "RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set GPIO 2 as output\n"
        "3. LOOP — starts the repeating section\n"
        "4. GPIO 2 HIGH — turn LED ON\n"
        "5. DELAY — wait 1 second (1000 ms)\n"
        "6. GPIO 2 LOW — turn LED OFF\n"
        "7. DELAY — wait 1 second again\n\n"
        "The loop repeats steps 4–7 forever, making the LED blink.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "DELAY",
      "GPIO 2 LOW",
      "DELAY",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "GPIO 2 → Resistor → LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR",
        fromTerminal: "B",
        componentName: "LED",
        terminal: "A",
        description: "Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 200,
  ),
  // ── LEVEL 2 ─ Traffic Light ─────────────────────────────────────────────
  LevelModel(
    level: 2,
    title: "Traffic Light",
    description:
        "Connect LED(+) to resistor. Do for 3 LEDs and resistors. Connect resistors to any 3 digital input/output.",
    requiredComponents: [
      "RED LED", "YELLOW LED", "GREEN LED",
      "RESISTOR 1", "RESISTOR 2", "RESISTOR 3",
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set GPIO 2 as output\n"
        "3. PIN 18 OUTPUT — set GPIO 18 as output\n"
        "4. PIN 22 OUTPUT — set GPIO 22 as output\n"
        "5. LOOP — starts the repeating section\n\n"
        "Red light phase:\n"
        "6. GPIO 2 HIGH — RED LED ON\n"
        "7. DELAY 3000 — wait 3 seconds\n"
        "8. GPIO 2 LOW — RED LED OFF\n\n"
        "Yellow light phase:\n"
        "9. GPIO 18 HIGH — YELLOW LED ON\n"
        "10. DELAY 3000 — wait 3 seconds\n"
        "11. GPIO 18 LOW — YELLOW LED OFF\n\n"
        "Green light phase:\n"
        "12. GPIO 22 HIGH — GREEN LED ON\n"
        "13. DELAY 3000 — wait 3 seconds\n"
        "14. GPIO 22 LOW — GREEN LED OFF\n\n"
        "The loop cycles through Red → Yellow → Green continuously.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "PIN 18 OUTPUT",
      "PIN 22 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "DELAY 3000",
      "GPIO 2 LOW",
      "GPIO 18 HIGH",
      "DELAY 3000",
      "GPIO 18 LOW",
      "GPIO 22 HIGH",
      "DELAY 3000",
      "GPIO 22 LOW",
    ],
    requiredConnections: [
      // ── RED LED chain ─────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "RED LED",
        terminal: "A",
        description: "GPIO 2 → Resistor 1 → RED LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR 1",
        fromTerminal: "B",
        componentName: "RED LED",
        terminal: "A",
        description: "Resistor 1 → RED LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RED LED",
        terminal: "B",
        description: "GND → RED LED (−)",
      ),
      // ── YELLOW LED chain ──────────────────────────────────────
      RequiredConnection(
        esp32Pin: "18",
        componentName: "YELLOW LED",
        terminal: "A",
        description: "GPIO 18 → Resistor 2 → YELLOW LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR 2",
        fromTerminal: "B",
        componentName: "YELLOW LED",
        terminal: "A",
        description: "Resistor 2 → YELLOW LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "YELLOW LED",
        terminal: "B",
        description: "GND → YELLOW LED (−)",
      ),
      // ── GREEN LED chain ───────────────────────────────────────
      RequiredConnection(
        esp32Pin: "22",
        componentName: "GREEN LED",
        terminal: "A",
        description: "GPIO 22 → Resistor 3 → GREEN LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR 3",
        fromTerminal: "B",
        componentName: "GREEN LED",
        terminal: "A",
        description: "Resistor 3 → GREEN LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "GREEN LED",
        terminal: "B",
        description: "GND → GREEN LED (−)",
      ),
    ],
    reward: 400,
  ),
  // ── LEVEL 3 ─ Push Button Controlled LED ───────────────────────────────
  LevelModel(
    level: 3,
    title: "Push Button LED",
    description:
        "Control an LED with a push button.\n\n"
        "Push Button connections:\n"
        "• Button to 3V3 and any digital input/output.\n\n"
        "LED connections:\n"
        "• LED to resistor connected to any digital input/output.\n"
        "• GND to LED (−).",
    requiredComponents: ["PUSH BUTTON", "RESISTOR", "LED"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN INPUT — set the button pin as input\n"
        "3. PIN OUTPUT — set the LED pin as output\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF DIGITAL READ — check if button is pressed\n"
        "6. GPIO HIGH — turn LED ON when pressed\n"
        "7. ELSE — otherwise…\n"
        "8. GPIO LOW — turn LED OFF when released\n"
        "9. END IF — closes the if/else block\n\n"
        "Logic: Button pressed → Input pin HIGH → LED ON.\n"
        "Button released → Input pin LOW → LED OFF.",
    requiredBlocks: [
      "SETUP",
      "PIN 21 INPUT",
      "PIN 27 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 21",
      "GPIO 27 HIGH",
      "ELSE",
      "GPIO 27 LOW",
      "END IF",
    ],
    requiredConnections: [
      // ── Push button ───────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "PUSH BUTTON",
        terminal: "A",
        description: "3V3 → Push Button",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "PUSH BUTTON",
        terminal: "B",
        description: "Push Button → digital input GPIO",
      ),
      // ── LED chain ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "27",
        componentName: "RESISTOR",
        terminal: "A",
        description: "digital output GPIO → Resistor",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR",
        fromTerminal: "B",
        componentName: "LED",
        terminal: "A",
        description: "Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 300,
  ),
  // ── LEVEL 4 ─ Touch Controlled Lamp ─────────────────────────────────────
  LevelModel(
    level: 4,
    title: "Touch Controlled Lamp",
    description:
        "Control an external lamp using a capacitive touch sensor and a relay.\n\n"
        "Touch Sensor pins (left side): VCC, GND, SIG\n"
        "• 3V3  →  Touch Sensor (VCC)\n"
        "• GND  →  Touch Sensor (GND)\n"
        "• GPIO 4  →  Touch Sensor (SIG)\n\n"
        "Relay control pins (right side): VCC, GND, IN\n"
        "• 3V3  →  Relay (VCC)\n"
        "• GND  →  Relay (GND)\n"
        "• GPIO 5  →  Relay (IN)\n\n"
        "Relay switch pins (left side): NO, COM, NC\n"
        "External Power Supply terminals: +, −\n"
        "Lamp terminals: +, −\n\n"
        "• Power Supply (+)  →  Relay (COM)\n"
        "• Relay (NO)  →  Lamp (+)\n"
        "• Lamp (−)  →  Power Supply (−)\n\n"
        "Logic: Touch the sensor to toggle the lamp ON/OFF via the relay.",
    requiredComponents: ["TOUCH SENSOR", "RELAY", "POWER SUPPLY", "LAMP"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 4 INPUT — set GPIO 4 as input (reads touch sensor)\n"
        "3. PIN 5 OUTPUT — set GPIO 5 as output (drives relay)\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF DIGITAL READ 4 — check if touch sensor is triggered\n"
        "6. TOGGLE GPIO 5 — flip the relay state (ON→OFF or OFF→ON)\n"
        "7. DELAY 500 — debounce delay (500 ms)\n"
        "8. END IF — closes the if block\n\n"
        "Logic: Each touch toggles the lamp ON/OFF via the relay.\n"
        "The 500 ms delay prevents multiple toggles from one touch.",
    requiredBlocks: [
      "SETUP",
      "PIN 4 INPUT",
      "PIN 5 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 4",
      "TOGGLE GPIO 5",
      "DELAY 500",
      "END IF",
    ],
    requiredConnections: [
      // ── Touch Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "TOUCH SENSOR",
        terminal: "VCC",
        description: "3V3 → Touch Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "TOUCH SENSOR",
        terminal: "GND",
        description: "GND → Touch Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "TOUCH SENSOR",
        terminal: "SIG",
        description: "GPIO 4 → Touch Sensor (SIG)",
      ),
      // ── Relay control side ────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "RELAY",
        terminal: "IN",
        description: "GPIO 5 → Relay (IN)",
      ),
      // ── Relay switch side → external circuit ─────────────────────
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "RELAY",
        terminal: "COM",
        description: "Power Supply (+) → Relay (COM)",
      ),
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "LAMP",
        terminal: "PLUS",
        description: "Relay (NO) → Lamp (+)",
      ),
      RequiredConnection(
        fromComponentName: "LAMP",
        fromTerminal: "MINUS",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "Lamp (−) → Power Supply (−)",
      ),
    ],
    reward: 500,
  ),
  // ── LEVEL 5 ─ LDR Auto Street Light ─────────────────────────────────────
  LevelModel(
    level: 5,
    title: "Auto Street Light",
    description:
        "Build an automatic street light using an LDR sensor and relay.\n\n"
        "LDR Sensor pins (left side): VCC, GND, DO\n"
        "• 3V3  →  LDR Sensor (VCC)\n"
        "• GND  →  LDR Sensor (GND)\n"
        "• GPIO 18  →  LDR Sensor (DO)\n\n"
        "Relay control pins (right side): VCC, GND, IN\n"
        "• 3V3  →  Relay (VCC)\n"
        "• GND  →  Relay (GND)\n"
        "• GPIO 33  →  Relay (IN)\n\n"
        "Relay switch side + external circuit (same as Level 4):\n"
        "• Power Supply (+)  →  Relay (COM)\n"
        "• Relay (NO)  →  Lamp (+)\n"
        "• Lamp (−)  →  Power Supply (−)\n\n"
        "Logic: When it is dark, the LDR DO pin goes HIGH → GPIO 18 reads HIGH\n"
        "→ GPIO 33 drives the relay ON → lamp turns ON.\n"
        "When light returns, DO goes LOW → lamp turns OFF.",
    requiredComponents: ["LDR SENSOR", "RELAY", "POWER SUPPLY", "LAMP"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 18 INPUT — set GPIO 18 as input (reads LDR DO pin)\n"
        "3. PIN 33 OUTPUT — set GPIO 33 as output (drives relay)\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF DIGITAL READ 18 — check if darkness detected\n"
        "6. GPIO 33 HIGH — turn relay ON → lamp lights up\n"
        "7. ELSE — otherwise (light detected)…\n"
        "8. GPIO 33 LOW — turn relay OFF → lamp turns off\n"
        "9. END IF — closes the if/else block\n"
        "10. DELAY 100 — small delay for stability\n\n"
        "Logic: Dark → LDR DO HIGH → relay ON → lamp ON.\n"
        "Light returns → LDR DO LOW → relay OFF → lamp OFF.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 33 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 18",
      "GPIO 33 HIGH",
      "ELSE",
      "GPIO 33 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── LDR Sensor ────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR",
        terminal: "DO",
        description: "GPIO 18 → LDR Sensor (DO)",
      ),
      // ── Relay control side ────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "33",
        componentName: "RELAY",
        terminal: "IN",
        description: "GPIO 33 → Relay (IN)",
      ),
      // ── External lamp circuit ─────────────────────────────────────
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "RELAY",
        terminal: "COM",
        description: "Power Supply (+) → Relay (COM)",
      ),
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "LAMP",
        terminal: "PLUS",
        description: "Relay (NO) → Lamp (+)",
      ),
      RequiredConnection(
        fromComponentName: "LAMP",
        fromTerminal: "MINUS",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "Lamp (−) → Power Supply (−)",
      ),
    ],
    reward: 600,
  ),
  // ── LEVEL 6 ─ Temperature Monitor ───────────────────────────────────────
  LevelModel(
    level: 6,
    title: "Temperature Monitor",
    description:
        "Build a temperature monitor circuit using a DHT11 sensor and a relay to control a table fan.\n\n"
        "DHT11 Sensor connections:\n"
        "• 3V3  →  DHT11 (VCC)\n"
        "• GND  →  DHT11 (GND)\n"
        "• DHT11 (DATA)  →  digital I/O\n\n"
        "Relay control connections:\n"
        "• 3V3  →  Relay (VCC)\n"
        "• GND  →  Relay (GND)\n"
        "• Relay (IN)  →  digital I/O\n\n"
        "External fan circuit connections:\n"
        "• Power Supply (+)  →  Relay (COM)\n"
        "• Relay (NO)  →  Table Fan (+)\n"
        "• Table Fan (−)  →  Power Supply (−)\n\n"
        "Logic: When temperature rises above 30 °C, turn the fan ON via the relay.",
    requiredComponents: ["DHT11 MODULE", "RELAY", "POWER SUPPLY", "TABLE FAN"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN INPUT — set the sensor pin as input\n"
        "3. PIN OUTPUT — set the relay pin as output\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF TEMP > 30 — check if temperature is above 30 °C\n"
        "6. GPIO HIGH — turn relay ON → fan spins\n"
        "7. ELSE — otherwise (temp is 30 °C or below)…\n"
        "8. GPIO LOW — turn relay OFF → fan stops\n"
        "9. END IF — closes the if/else block\n"
        "10. DELAY — wait 1 second for stability\n\n"
        "Logic: Temp > 30 °C → relay ON → fan ON.\n"
        "Temp ≤ 30 °C → relay OFF → fan OFF.",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT",
      "PIN 19 OUTPUT",
      "LOOP",
      "IF TEMP > 30",
      "GPIO 19 HIGH",
      "ELSE",
      "GPIO 19 LOW",
      "END IF",
      "DELAY",
    ],
    requiredConnections: [
      // ── DHT11 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "DHT11 (DATA) → digital I/O",
      ),
      // ── Relay control side ────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "19",
        componentName: "RELAY",
        terminal: "IN",
        description: "Relay (IN) → digital I/O",
      ),
      // ── External fan circuit ─────────────────────────────────────
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "RELAY",
        terminal: "COM",
        description: "Power Supply (+) → Relay (COM)",
      ),
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "TABLE FAN",
        terminal: "PLUS",
        description: "Relay (NO) → Table Fan (+)",
      ),
      RequiredConnection(
        fromComponentName: "TABLE FAN",
        fromTerminal: "MINUS",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "Table Fan (−) → Power Supply (−)",
      ),
    ],
    reward: 700,
  ),
  // ── LEVEL 7 ─ Temperature Display ───────────────────────────────────────
  LevelModel(
    level: 7,
    title: "Temperature Display",
    description:
        "Build a temperature display and monitor circuit. Show DHT11 reading on OLED 0.96 Display, and control a table fan via relay.\n\n"
        "DHT11 Sensor connections:\n"
        "• 3V3  →  DHT11 (VCC)\n"
        "• GND  →  DHT11 (GND)\n"
        "• DHT11 (DATA)  →  digital I/O\n\n"
        "OLED Display connections:\n"
        "• 3V3  →  OLED (VCC)\n"
        "• GND  →  OLED (GND)\n"
        "• OLED (SCL)  →  ESP32 (SCL)\n"
        "• OLED (SDA)  →  ESP32 (SDA)\n\n"
        "Relay control connections:\n"
        "• 3V3  →  Relay (VCC)\n"
        "• GND  →  Relay (GND)\n"
        "• Relay (IN)  →  digital I/O\n\n"
        "External fan circuit connections:\n"
        "• Power Supply (+)  →  Relay (COM)\n"
        "• Relay (NO)  →  Table Fan (+)\n"
        "• Table Fan (−)  →  Power Supply (−)\n\n"
        "Logic: Initialise display, show real-time temperature, and turn on the table fan when temp is above 30 °C.",
    requiredComponents: [
      "DHT11 MODULE", "OLED 0.96 DISPLAY", "RELAY", "POWER SUPPLY", "TABLE FAN"
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN INPUT — set the sensor pin as input\n"
        "3. PIN OUTPUT — set the relay pin as output\n"
        "4. OLED BEGIN — initialises I2C OLED display\n"
        "5. LOOP — starts the repeating section\n"
        "6. OLED CLEAR — clears the display buffer\n"
        "7. OLED PRINT TEMP — print temperature & status to OLED\n"
        "8. IF TEMP > 30 — check if temperature is above 30 °C\n"
        "9. GPIO HIGH — turn relay ON → fan spins\n"
        "10. ELSE — otherwise (temp is 30 °C or below)…\n"
        "11. GPIO LOW — turn relay OFF → fan stops\n"
        "12. END IF — closes the if/else block\n"
        "13. DELAY — wait 1 second for stability\n\n"
        "Logic: Temperature is displayed on OLED. If it exceeds 30 °C, fan runs.",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT",
      "PIN 15 OUTPUT",
      "OLED BEGIN",
      "LOOP",
      "OLED CLEAR",
      "OLED PRINT TEMP",
      "IF TEMP > 30",
      "GPIO 15 HIGH",
      "ELSE",
      "GPIO 15 LOW",
      "END IF",
      "DELAY",
    ],
    requiredConnections: [
      // ── DHT11 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "DHT11 (DATA) → digital I/O",
      ),
      // ── OLED Display ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "OLED (SCL) → ESP32 (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "OLED (SDA) → ESP32 (SDA)",
      ),
      // ── Relay control side ────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "15",
        componentName: "RELAY",
        terminal: "IN",
        description: "Relay (IN) → digital I/O",
      ),
      // ── External fan circuit ─────────────────────────────────────
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "RELAY",
        terminal: "COM",
        description: "Power Supply (+) → Relay (COM)",
      ),
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "TABLE FAN",
        terminal: "PLUS",
        description: "Relay (NO) → Table Fan (+)",
      ),
      RequiredConnection(
        fromComponentName: "TABLE FAN",
        fromTerminal: "MINUS",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "Table Fan (−) → Power Supply (−)",
      ),
    ],
    reward: 800,
  ),
  // ── LEVEL 8 ─ Battery Voltage Detection ─────────────────────────────────────────
  LevelModel(
    level: 8,
    title: "Battery Voltage Detection",
    description:
        "Measure a 3.7V rechargeable battery's voltage safely using a 10k/10k voltage divider network and print the values to an OLED screen.\n\n"
        "Voltage Divider connections:\n"
        "• Battery (+) → R1 (A)\n"
        "• R1 (B) → ESP32 GPIO 34 (analog read)\n"
        "• R1 (B) → R2 (A)\n"
        "• R2 (B) → ESP32 GND\n"
        "• R2 (B) → Battery (-)\n\n"
        "OLED display connections:\n"
        "• VCC → 3.3V, GND → GND\n"
        "• SDA → GPIO 21, SCL → GPIO 22\n\n"
        "Formula: voltage = reading * 3.3 / 4095 * 2 (multiplier of 2 accounts for 1:2 divider factor).",
    requiredComponents: ["3.7V BATTERY", "10K RESISTOR 1", "10K RESISTOR 2", "OLED 0.96 DISPLAY"],
    blockCodeDescription:
        "Arrange blocks in this sequence:\n"
        "1. SETUP — Initialise Serial and components\n"
        "2. PIN 34 INPUT — Set GPIO 34 as input\n"
        "3. OLED BEGIN — Set up the OLED display at address 0x3C\n"
        "4. LOOP — Repeat code continuously\n"
        "5. READ BATTERY VALUE — Read analog ADC value from pin 34\n"
        "6. CALCULATE VOLTAGE — Convert reading to voltage (factor in multiplier)\n"
        "7. OLED CLEAR — Clear display buffers\n"
        "8. OLED PRINT VOLTAGE — Write 'Battery' and voltage readout on OLED\n"
        "9. DELAY 1000 — Wait 1 second before next cycle",
    requiredBlocks: [
      "SETUP",
      "PIN 34 INPUT",
      "OLED BEGIN",
      "LOOP",
      "READ BATTERY VALUE",
      "CALCULATE VOLTAGE",
      "OLED CLEAR",
      "OLED PRINT VOLTAGE",
      "DELAY 1000",
    ],
    requiredConnections: [
      // OLED Connections
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "OLED VCC → 3.3V",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "OLED GND → GND",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "OLED SDA → GPIO 21",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "OLED SCL → GPIO 22",
      ),

      // Battery positive wire to Resistor 1 Terminal A
      RequiredConnection(
        fromComponentName: "3.7V BATTERY",
        fromTerminal: "+",
        componentName: "10K RESISTOR 1",
        terminal: "A",
        description: "Battery (+) → Resistor 1 (A)",
      ),

      // Resistor 1 Terminal B to Resistor 2 Terminal A
      RequiredConnection(
        fromComponentName: "10K RESISTOR 1",
        fromTerminal: "B",
        componentName: "10K RESISTOR 2",
        terminal: "A",
        description: "Resistor 1 (B) → Resistor 2 (A)",
      ),

      // Resistor 1 Terminal B to ESP32 Pin 34
      RequiredConnection(
        esp32Pin: "34",
        componentName: "10K RESISTOR 1",
        terminal: "B",
        description: "Resistor 1 (B) → GPIO 34 (ADC)",
      ),

      // Resistor 2 Terminal B to ESP32 GND
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "10K RESISTOR 2",
        terminal: "B",
        description: "Resistor 2 (B) → GND",
      ),

      // Resistor 2 Terminal B to Battery negative
      RequiredConnection(
        fromComponentName: "10K RESISTOR 2",
        fromTerminal: "B",
        componentName: "3.7V BATTERY",
        terminal: "-",
        description: "Resistor 2 (B) → Battery (−)",
      ),
    ],
    reward: 1000,
  ),

  // ── LEVEL 9 ─ Distance Detection ─────────────────────────────────────────
  LevelModel(
    level: 9,
    title: "Distance Detection",
    description:
        "Build a reverse parking sensor system using an HC-SR04 ultrasonic sensor and a buzzer.\n\n"
        "HC-SR04 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• TRIG  →  GPIO 5\n"
        "• ECHO  →  GPIO 18\n\n"
        "Buzzer connections:\n"
        "• (+)  →  GPIO 26\n"
        "• (−)  →  GND\n\n"
        "Logic: Trigger the HC-SR04 sensor to read distance. If an object is closer than 20 cm, sound the buzzer to warn the driver.",
    requiredComponents: ["HC-SR04 SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 5 OUTPUT — set GPIO 5 as output (TRIG trigger pin)\n"
        "3. PIN 18 INPUT — set GPIO 18 as input (ECHO receive pin)\n"
        "4. PIN 26 OUTPUT — set GPIO 26 as output (Buzzer control pin)\n"
        "5. LOOP — starts the repeating section\n"
        "6. IF DISTANCE < 20 — check if reverse distance is under 20 cm\n"
        "7. GPIO 26 HIGH — turn Buzzer ON\n"
        "8. ELSE — otherwise…\n"
        "9. GPIO 26 LOW — turn Buzzer OFF\n"
        "10. END IF — closes the if/else block\n"
        "11. DELAY 100 — delay for sensor stability",
    requiredBlocks: [
      "SETUP",
      "PIN 5 OUTPUT",
      "PIN 18 INPUT",
      "PIN 26 OUTPUT",
      "LOOP",
      "IF DISTANCE < 20",
      "GPIO 26 HIGH",
      "ELSE",
      "GPIO 26 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── HC-SR04 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HC-SR04 SENSOR",
        terminal: "VCC",
        description: "3V3 → HC-SR04 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HC-SR04 SENSOR",
        terminal: "GND",
        description: "GND → HC-SR04 GND",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "HC-SR04 SENSOR",
        terminal: "TRIG",
        description: "GPIO 5 → HC-SR04 TRIG",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "HC-SR04 SENSOR",
        terminal: "ECHO",
        description: "GPIO 18 → HC-SR04 ECHO",
      ),
      // ── Buzzer ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 1000,
  ),
  LevelModel(
    level: 10,
    title: "Object Counter",
    description:
        "Build a factory automated parcel counting system using an IR obstacle sensor and an OLED Display.\n\n"
        "OLED Display connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "IR Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• OUT  →  GPIO 25\n\n"
        "Logic: Count the objects passing by the IR sensor and display the current tally on the OLED screen.",
    requiredComponents: ["OLED 0.96 DISPLAY", "IR SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 25 INPUT — set GPIO 25 as input (IR sensor OUT)\n"
        "3. OLED BEGIN — initialises the OLED screen\n"
        "4. LOOP — starts the repeating section\n"
        "5. OLED CLEAR — clears the display buffer\n"
        "6. IF OBJECT DETECTED — check if object passes IR sensor (GPIO 25 LOW)\n"
        "7. INCREMENT COUNT — add 1 to object counter\n"
        "8. OLED PRINT COUNT — show count on OLED screen\n"
        "9. END IF — closes the if block\n"
        "10. DELAY 100 — delay for stability",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT",
      "OLED BEGIN",
      "LOOP",
      "OLED CLEAR",
      "IF OBJECT DETECTED",
      "INCREMENT COUNT",
      "OLED PRINT COUNT",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── OLED ──────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED (SDA)",
      ),
      // ── IR Sensor ─────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 25 → IR Sensor (OUT)",
      ),
    ],
    reward: 1200,
  ),
  LevelModel(
    level: 11,
    title: "Crop Moisture Checker",
    description:
        "Build a crop field moisture checking and automated watering system using a soil moisture sensor and a relay-controlled water pump.\n\n"
        "Soil Moisture Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• DO   →  GPIO 2\n\n"
        "Relay control connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• IN   →  GPIO 35\n\n"
        "Water Pump connections:\n"
        "• (+)  →  Relay (NO)\n"
        "• (−)  →  Power Supply (−)\n"
        "• Power Supply (+)  →  Relay (COM)\n\n"
        "Logic: Read the digital status of the soil sensor. If the soil is dry (GPIO 2 HIGH), trigger the relay to start the water pump motor.",
    requiredComponents: ["SOIL MOISTURE SENSOR", "RELAY", "POWER SUPPLY", "WATER PUMP MOTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 INPUT — set GPIO 2 as input (reads Soil Moisture DO)\n"
        "3. PIN 35 OUTPUT — set GPIO 35 as output (drives relay)\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF SOIL DRY — check if soil is dry (GPIO 2 HIGH)\n"
        "6. GPIO 35 HIGH — turn relay ON → starts water pump\n"
        "7. ELSE — otherwise…\n"
        "8. GPIO 35 LOW — turn relay OFF → stops pump\n"
        "9. END IF — closes the if block\n"
        "10. DELAY 100 — delay for stability",
    requiredBlocks: [
      "SETUP",
      "PIN 2 INPUT",
      "PIN 35 OUTPUT",
      "LOOP",
      "IF SOIL DRY",
      "GPIO 35 HIGH",
      "ELSE",
      "GPIO 35 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── Soil Moisture Sensor ──────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "SOIL MOISTURE SENSOR",
        terminal: "VCC",
        description: "3V3 → Soil Moisture VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "SOIL MOISTURE SENSOR",
        terminal: "GND",
        description: "GND → Soil Moisture GND",
      ),
      RequiredConnection(
        esp32Pin: "2",
        componentName: "SOIL MOISTURE SENSOR",
        terminal: "DO",
        description: "GPIO 2 → Soil Moisture DO",
      ),
      // ── Relay control side ────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "35",
        componentName: "RELAY",
        terminal: "IN",
        description: "GPIO 35 → Relay (IN)",
      ),
      // ── Water Pump external circuit ───────────────────────────────
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "RELAY",
        terminal: "COM",
        description: "Power Supply (+) → Relay (COM)",
      ),
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "WATER PUMP MOTOR",
        terminal: "PLUS",
        description: "Relay (NO) → Water Pump (+)",
      ),
      RequiredConnection(
        fromComponentName: "WATER PUMP MOTOR",
        fromTerminal: "MINUS",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "Water Pump (−) → Power Supply (−)",
      ),
    ],
    reward: 1400,
  ),
  LevelModel(
    level: 12,
    title: "Rain Detection System",
    description:
        "Build a rain detection warning system using a rain sensor module and a buzzer.\n\n"
        "Rain Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• DO   →  GPIO 15\n\n"
        "Buzzer connections:\n"
        "• (+)  →  GPIO 27\n"
        "• (−)  →  GND\n\n"
        "Logic: Read the digital status of the rain sensor DO pin. If rain is detected (GPIO 15 HIGH), trigger the buzzer to give indication.",
    requiredComponents: ["RAIN SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 15 INPUT — set GPIO 15 as input (reads Rain Sensor DO)\n"
        "3. PIN 27 OUTPUT — set GPIO 27 as output (drives Buzzer)\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF RAINING — check if rain starts (GPIO 15 HIGH)\n"
        "6. GPIO 27 HIGH — turn buzzer ON\n"
        "7. ELSE — otherwise…\n"
        "8. GPIO 27 LOW — turn buzzer OFF\n"
        "9. END IF — closes the if block\n"
        "10. DELAY 100 — delay for stability",
    requiredBlocks: [
      "SETUP",
      "PIN 15 INPUT",
      "PIN 27 OUTPUT",
      "LOOP",
      "IF RAINING",
      "GPIO 27 HIGH",
      "ELSE",
      "GPIO 27 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── Rain Sensor ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RAIN SENSOR",
        terminal: "VCC",
        description: "3V3 → Rain Sensor VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RAIN SENSOR",
        terminal: "GND",
        description: "GND → Rain Sensor GND",
      ),
      RequiredConnection(
        esp32Pin: "15",
        componentName: "RAIN SENSOR",
        terminal: "DO",
        description: "GPIO 15 → Rain Sensor DO",
      ),
      // ── Buzzer ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "27",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 27 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 1600,
  ),
  // ── LEVEL 13 ─ Altitude Pressure Meter ───────────────────────────────────
  LevelModel(
    level: 13,
    title: "Altitude Pressure Meter",
    description:
        "Build an altitude and atmospheric pressure monitoring system using a BMP280 sensor and an OLED Display.\n\n"
        "OLED Display connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "BMP280 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "Logic: Initialise the OLED display and print the real-time pressure read from the BMP280 sensor.",
    requiredComponents: ["OLED 0.96 DISPLAY", "BMP280 SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. WIRE BEGIN 21 22 — set I2C pins for Wire library\n"
        "3. BMP BEGIN — initialises BMP sensor\n"
        "4. OLED BEGIN — initialises OLED display\n"
        "5. LOOP — starts the repeating section\n"
        "6. READ PRESSURE — read barometric pressure\n"
        "7. OLED CLEAR — clears the display buffer\n"
        "8. OLED PRINT PRESSURE — print pressure to OLED\n"
        "9. DELAY 1500 — wait 1.5 seconds",
    requiredBlocks: [
      "SETUP",
      "WIRE BEGIN 21 22",
      "BMP BEGIN",
      "OLED BEGIN",
      "LOOP",
      "READ PRESSURE",
      "OLED CLEAR",
      "OLED PRINT PRESSURE",
      "DELAY 1500",
    ],
    requiredConnections: [
      // ── OLED ──────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED (SDA)",
      ),
      // ── BMP280 ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BMP280 SENSOR",
        terminal: "GND",
        description: "GND → BMP280 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "BMP280 SENSOR",
        terminal: "VCC",
        description: "3V3 → BMP280 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "BMP280 SENSOR",
        terminal: "SCL",
        description: "GPIO 22 → BMP280 (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "BMP280 SENSOR",
        terminal: "SDA",
        description: "GPIO 21 → BMP280 (SDA)",
      ),
    ],
    reward: 1800,
  ),
  // ── LEVEL 14 ─ Fall Detection Warning ───────────────────────────────────
  LevelModel(
    level: 14,
    title: "Fall Detection Warning",
    description:
        "Build a fall detection system using an MPU6050 accelerometer sensor and a buzzer warning indicator.\n\n"
        "MPU6050 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "Buzzer connections:\n"
        "• (+)  →  GPIO 15\n"
        "• (−)  →  GND\n\n"
        "Logic: Initialise the I2C interface and MPU6050. Read acceleration variables. If total acceleration is outside normal ranges, trigger the buzzer warning.",
    requiredComponents: ["MPU6050 SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. WIRE BEGIN 21 22 — set I2C pins for Wire library\n"
        "3. PIN 15 OUTPUT — set GPIO 15 as output (Buzzer)\n"
        "4. MPU INITIALIZE — initialises the MPU6050 sensor\n"
        "5. LOOP — starts the repeating section\n"
        "6. READ ACCELERATION — read raw X, Y, Z acceleration data\n"
        "7. CALCULATE ACCELERATION — calculate vector magnitude\n"
        "8. IF FALL DETECTED — check if value is inside fall range\n"
        "9. GPIO 15 HIGH — turn buzzer ON\n"
        "10. DELAY — wait 1 second (1000 ms)\n"
        "11. GPIO 15 LOW — turn buzzer OFF\n"
        "12. END IF — closes the if block\n"
        "13. DELAY 200 — wait 200 ms before next reading",
    requiredBlocks: [
      "SETUP",
      "WIRE BEGIN 21 22",
      "PIN 15 OUTPUT",
      "MPU INITIALIZE",
      "LOOP",
      "READ ACCELERATION",
      "CALCULATE ACCELERATION",
      "IF FALL DETECTED",
      "GPIO 15 HIGH",
      "DELAY",
      "GPIO 15 LOW",
      "END IF",
      "DELAY 200",
    ],
    requiredConnections: [
      // ── MPU6050 ───────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "MPU6050 SENSOR",
        terminal: "GND",
        description: "GND → MPU6050 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "MPU6050 SENSOR",
        terminal: "VCC",
        description: "3V3 → MPU6050 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "MPU6050 SENSOR",
        terminal: "SCL",
        description: "GPIO 22 → MPU6050 (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "MPU6050 SENSOR",
        terminal: "SDA",
        description: "GPIO 21 → MPU6050 (SDA)",
      ),
      // ── Buzzer ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "15",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 15 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 2000,
  ),
  // ── LEVEL 15 ─ Bicycle Speedometer ────────────────────────────────────
  LevelModel(
    level: 15,
    title: "Bicycle Speedometer",
    description:
        "Build a bicycle speedometer using a Hall Effect magnetic sensor and an OLED display.\n\n"
        "OLED Display connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "Hall Effect Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• OUT  →  GPIO 26\n\n"
        "Logic: Initialise the I2C interface, setup pin 26 as INPUT_PULLUP, and attach an interrupt for falling edge pulses. Reset the pulse counter, measure pulses over 1 second, calculate the wheel RPM, and print the speed readout to the OLED display.",
    requiredComponents: ["OLED 0.96 DISPLAY", "HALL EFFECT SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 26 INPUT_PULLUP — configure sensor pin with pullup resistor\n"
        "3. ATTACH INTERRUPT 26 — attach interrupt handler to pin 26\n"
        "4. OLED BEGIN — initialises the OLED screen\n"
        "5. LOOP — starts the repeating section\n"
        "6. RESET COUNT — reset interrupt pulse counter\n"
        "7. DELAY — wait 1 second (1000 ms)\n"
        "8. CALCULATE RPM — compute wheel speed RPM\n"
        "9. OLED CLEAR — clear display buffer\n"
        "10. OLED PRINT RPM — display calculated speed on screen",
    requiredBlocks: [
      "SETUP",
      "PIN 26 INPUT_PULLUP",
      "ATTACH INTERRUPT 26",
      "OLED BEGIN",
      "LOOP",
      "RESET COUNT",
      "DELAY",
      "CALCULATE RPM",
      "OLED CLEAR",
      "OLED PRINT RPM",
    ],
    requiredConnections: [
      // ── OLED ───────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED (SDA)",
      ),
      // ── Hall Effect Sensor ─────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HALL EFFECT SENSOR",
        terminal: "GND",
        description: "GND → Hall Effect (GND)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HALL EFFECT SENSOR",
        terminal: "VCC",
        description: "3V3 → Hall Effect (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "HALL EFFECT SENSOR",
        terminal: "OUT",
        description: "GPIO 26 → Hall Effect (OUT)",
      ),
    ],
    reward: 2200,
  ),
  // ── LEVEL 16 ─ Smart Door ────────────────────────────────────────────
  LevelModel(
    level: 16,
    title: "Smart Door",
    description:
        "Build an automated smart door system using an IR sensor, a servo motor, and an external power supply.\n\n"
        "IR Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• OUT  →  GPIO 25\n\n"
        "Servo Motor connections:\n"
        "• VCC  →  Power Supply (+)\n"
        "• GND  →  GND\n"
        "• SIG  →  GPIO 18\n\n"
        "Power Supply connections:\n"
        "• Power Supply (−)  →  GND (Common Ground)\n\n"
        "Logic: Initialise the servo, write 0 (door closed). In the loop, check if the IR sensor OUT is LOW (human detected). If so, write 90 to open the door, wait 5 seconds (5000 ms), write 0 to close the door, and wait 1 second (1000 ms) before checking again.",
    requiredComponents: ["IR SENSOR", "SERVO MOTOR", "POWER SUPPLY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 25 INPUT — configure IR pin as input\n"
        "3. SERVO ATTACH 18 — attach servo to pin 18\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF HUMAN DETECTED — check if someone is near\n"
        "6. SERVO WRITE 90 — rotate servo to open door\n"
        "7. DELAY 5000 — wait 5 seconds\n"
        "8. SERVO WRITE 0 — rotate servo to close door\n"
        "9. DELAY 1000 — wait 1 second\n"
        "10. END IF — end control condition",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT",
      "SERVO ATTACH 18",
      "LOOP",
      "IF HUMAN DETECTED",
      "SERVO WRITE 90",
      "DELAY 5000",
      "SERVO WRITE 0",
      "DELAY 1000",
      "END IF",
    ],
    requiredConnections: [
      // ── IR Sensor ──────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 25 → IR Sensor (OUT)",
      ),
      // ── Servo Motor ────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "18",
        componentName: "SERVO MOTOR",
        terminal: "SIG",
        description: "GPIO 18 → Servo (SIG)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "SERVO MOTOR",
        terminal: "GND",
        description: "GND → Servo (GND)",
      ),
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "SERVO MOTOR",
        terminal: "VCC",
        description: "Power Supply (+) → Servo (VCC)",
      ),
      // ── Power Supply ───────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "GND → Power Supply (−)",
      ),
    ],
    reward: 2400,
  ),
  // ── LEVEL 17 ─ Speed Controlled Table Fan ──────────────────────────────────
  LevelModel(
    level: 17,
    title: "Speed Controlled Table Fan",
    description:
        "Control a BO motor's speed using a rotary encoder, an L298N motor driver, and an external power supply.\n\n"
        "Rotary Encoder connections:\n"
        "• CLK  →  GPIO 32\n"
        "• DT   →  GPIO 33\n"
        "• SW   →  GPIO 25\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n\n"
        "L298N Motor Driver connections:\n"
        "• ENA  →  GPIO 14\n"
        "• IN1  →  GPIO 26\n"
        "• IN2  →  GPIO 27\n"
        "• GND  →  GND\n"
        "• 12V  →  Power Supply (+)\n\n"
        "Power Supply connections:\n"
        "• Power Supply (−)  →  GND (Common Ground)\n\n"
        "Motor connections:\n"
        "• OUT1  →  BO Motor (+)\n"
        "• OUT2  →  BO Motor (−)\n\n"
        "Logic: Read rotary encoder rotation pulses. Update speedValue (0-255 PWM) and output to L298N ENA (GPIO 14) to control the BO motor speed.",
    requiredComponents: ["ROTARY ENCODER", "L298N MOTOR DRIVER", "BO MOTOR", "POWER SUPPLY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 14 OUTPUT — configure ENA pin as output\n"
        "3. PIN 26 OUTPUT — configure IN1 pin as output\n"
        "4. PIN 27 OUTPUT — configure IN2 pin as output\n"
        "5. PIN 32 INPUT — configure CLK pin as input\n"
        "6. PIN 33 INPUT — configure DT pin as input\n"
        "7. LOOP — starts the repeating section\n"
        "8. IF CLK PIN HIGH — checks if encoder rotated\n"
        "9. IF DT PIN LOW — checks direction\n"
        "10. SPEED VALUE INCREASE — speed += 10\n"
        "11. ELSE — reverse direction\n"
        "12. SPEED VALUE DECREASE — speed -= 10\n"
        "13. END IF — end direction check\n"
        "14. CONSTRAIN SPEED — constrains speed (0–255)\n"
        "15. ANALOG WRITE ENA — sends PWM to motor driver\n"
        "16. DELAY 200 — debounce wait\n"
        "17. END IF — end rotation check",
    requiredBlocks: [
      "SETUP",
      "PIN 14 OUTPUT",
      "PIN 26 OUTPUT",
      "PIN 27 OUTPUT",
      "PIN 32 INPUT",
      "PIN 33 INPUT",
      "LOOP",
      "IF CLK PIN HIGH",
      "IF DT PIN LOW",
      "SPEED VALUE INCREASE",
      "ELSE",
      "SPEED VALUE DECREASE",
      "END IF",
      "CONSTRAIN SPEED",
      "ANALOG WRITE ENA",
      "DELAY 200",
      "END IF",
    ],
    requiredConnections: [
      // ── Rotary Encoder ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "32",
        componentName: "ROTARY ENCODER",
        terminal: "CLK",
        description: "GPIO 32 → Encoder (CLK)",
      ),
      RequiredConnection(
        esp32Pin: "33",
        componentName: "ROTARY ENCODER",
        terminal: "DT",
        description: "GPIO 33 → Encoder (DT)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "ROTARY ENCODER",
        terminal: "SW",
        description: "GPIO 25 → Encoder (SW)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "ROTARY ENCODER",
        terminal: "VCC",
        description: "3V3 → Encoder (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "ROTARY ENCODER",
        terminal: "GND",
        description: "GND → Encoder (GND)",
      ),
      // ── L298N Motor Driver ──────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "14",
        componentName: "L298N MOTOR DRIVER",
        terminal: "ENA",
        description: "GPIO 14 → L298N (ENA)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "L298N MOTOR DRIVER",
        terminal: "IN1",
        description: "GPIO 26 → L298N (IN1)",
      ),
      RequiredConnection(
        esp32Pin: "27",
        componentName: "L298N MOTOR DRIVER",
        terminal: "IN2",
        description: "GPIO 27 → L298N (IN2)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "L298N MOTOR DRIVER",
        terminal: "GND",
        description: "GND → L298N (GND)",
      ),
      RequiredConnection(
        fromComponentName: "POWER SUPPLY",
        fromTerminal: "PLUS",
        componentName: "L298N MOTOR DRIVER",
        terminal: "12V",
        description: "Power Supply (+) → L298N (12V)",
      ),
      // ── Power Supply ───────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "POWER SUPPLY",
        terminal: "MINUS",
        description: "GND → Power Supply (−)",
      ),
      // ── BO Motor ───────────────────────────────────────────────────
      RequiredConnection(
        fromComponentName: "L298N MOTOR DRIVER",
        fromTerminal: "OUT1",
        componentName: "BO MOTOR",
        terminal: "PLUS",
        description: "L298N (OUT1) → BO Motor (+)",
      ),
      RequiredConnection(
        fromComponentName: "L298N MOTOR DRIVER",
        fromTerminal: "OUT2",
        componentName: "BO MOTOR",
        terminal: "MINUS",
        description: "L298N (OUT2) → BO Motor (−)",
      ),
    ],
    reward: 2600,
  ),
  // ── LEVEL 18 ─ Gas Leakage Detection ──────────────────────────────────
  LevelModel(
    level: 18,
    title: "Gas Leakage Detection",
    description:
        "Build a gas leakage detection warning system using an MQ-2 gas sensor and a buzzer.\n\n"
        "MQ-2 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• DO   →  GPIO 34\n\n"
        "Buzzer connections:\n"
        "• (+)  →  GPIO 25\n"
        "• (−)  →  GND\n\n"
        "Logic: Read the digital status of the gas sensor DO pin. If gas is detected (GPIO 34 reads LOW), trigger the buzzer to sound the alarm.",
    requiredComponents: ["MQ-2 SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 34 INPUT — configure MQ-2 sensor pin as input\n"
        "3. PIN 25 OUTPUT — configure Buzzer pin as output\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF GAS DETECTED — check if gas leak is detected (GPIO 34 LOW)\n"
        "6. GPIO 25 HIGH — turn Buzzer ON\n"
        "7. ELSE — otherwise…\n"
        "8. GPIO 25 LOW — turn Buzzer OFF\n"
        "9. END IF — closes the if block\n"
        "10. DELAY 100 — delay for stability",
    requiredBlocks: [
      "SETUP",
      "PIN 34 INPUT",
      "PIN 25 OUTPUT",
      "LOOP",
      "IF GAS DETECTED",
      "GPIO 25 HIGH",
      "ELSE",
      "GPIO 25 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── MQ-2 Sensor ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "MQ-2 SENSOR",
        terminal: "VCC",
        description: "3V3 → MQ-2 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "MQ-2 SENSOR",
        terminal: "GND",
        description: "GND → MQ-2 GND",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "MQ-2 SENSOR",
        terminal: "DO",
        description: "GPIO 34 → MQ-2 DO",
      ),
      // ── Buzzer ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "25",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 25 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 2800,
  ),
  LevelModel(
    level: 19,
    title: "Joystick Controlled Panel",
    description:
        "Build a multi-function sensor panel controlled via a Joystick module. Display options on the OLED screen, read sensor values, and activate the torch light.\n\n"
        "Joystick connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• VRX  →  GPIO 34\n"
        "• VRY  →  GPIO 35\n"
        "• SW   →  GPIO 32\n\n"
        "LED Module connections:\n"
        "• VCC  →  GPIO 2\n"
        "• GND  →  GND\n\n"
        "DHT11 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• DATA →  GPIO 4\n\n"
        "BMP280 Sensor connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "OLED Display connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21\n\n"
        "Logic: Initialize joystick SW pin 32 as INPUT_PULLUP and LED pin 2 as OUTPUT. Read Joystick X/Y axes and SW button. Move Joystick Up/Down (Y-axis) to navigate menu options (Temperature, Pressure, Flash ON) on OLED. Press SW button to select an option. Move Joystick Left (X-axis) to return to the main menu.",
    requiredComponents: [
      "JOYSTICK MODULE", "DHT11 MODULE", "LED", "BMP280 SENSOR", "OLED 0.96 DISPLAY"
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 32 INPUT_PULLUP — configure Joystick switch pin with pullup\n"
        "3. PIN 2 OUTPUT — configure LED pin as output\n"
        "4. OLED BEGIN — initialises OLED display\n"
        "5. BMP BEGIN — initialises BMP sensor\n"
        "6. LOOP — starts the repeating section\n"
        "7. READ JOYSTICK — read x, y, and press values\n"
        "8. IF NOT OPEN PAGE — if menu selection is active\n"
        "9. NAVIGATE MENU — update selection pointer using Y-axis\n"
        "10. IF SW CLICKED — check if Joystick is pressed down\n"
        "11. OPEN MENU PAGE — show page and pause menu navigation\n"
        "12. END IF — end switch check\n"
        "13. END IF — end menu check\n"
        "14. IF OPEN PAGE — if inside display page\n"
        "15. IF JOYSTICK BACK — if pushed left on X-axis\n"
        "16. RETURN TO MENU — close page and show menu list\n"
        "17. END IF — end back check\n"
        "18. SHOW SELECTED OPTION — show active option (Temp/Press/Flash)\n"
        "19. END IF — end page check",
    requiredBlocks: [
      "SETUP",
      "PIN 32 INPUT_PULLUP",
      "PIN 2 OUTPUT",
      "OLED BEGIN",
      "BMP BEGIN",
      "LOOP",
      "READ JOYSTICK",
      "IF NOT OPEN PAGE",
      "NAVIGATE MENU",
      "IF SW CLICKED",
      "OPEN MENU PAGE",
      "END IF",
      "END IF",
      "IF OPEN PAGE",
      "IF JOYSTICK BACK",
      "RETURN TO MENU",
      "END IF",
      "SHOW SELECTED OPTION",
      "END IF",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "JOYSTICK MODULE",
        terminal: "GND",
        description: "GND → Joystick GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "JOYSTICK MODULE",
        terminal: "VCC",
        description: "3V3 → Joystick VCC",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "JOYSTICK MODULE",
        terminal: "VRX",
        description: "GPIO 34 → Joystick VRX",
      ),
      RequiredConnection(
        esp32Pin: "35",
        componentName: "JOYSTICK MODULE",
        terminal: "VRY",
        description: "GPIO 35 → Joystick VRY",
      ),
      RequiredConnection(
        esp32Pin: "32",
        componentName: "JOYSTICK MODULE",
        terminal: "SW",
        description: "GPIO 32 → Joystick SW",
      ),
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "GPIO 2 → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 GND",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "GPIO 4 → DHT11 DATA",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BMP280 SENSOR",
        terminal: "GND",
        description: "GND → BMP280 GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "BMP280 SENSOR",
        terminal: "VCC",
        description: "3V3 → BMP280 VCC",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "BMP280 SENSOR",
        terminal: "SCL",
        description: "GPIO 22 → BMP280 SCL",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "BMP280 SENSOR",
        terminal: "SDA",
        description: "GPIO 21 → BMP280 SDA",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
    ],
    reward: 3000,
  ),
  // ── LEVEL 20 ─ Reaction Time Game ──────────────────────────────────────────
  LevelModel(
    level: 20,
    title: "Reaction Time Game",
    description:
        "Test your reflexes! Wait for the LED to turn on, then press the button as fast as you can.\n\n"
        "• GPIO 2  →  Resistor (either end)\n"
        "• Resistor (other end)  →  LED (+) — terminal A (anode)\n"
        "• GND  →  LED (−) — terminal B (cathode)\n"
        "• GPIO 25  →  Push Button A (terminal A)\n"
        "• GND  →  Push Button B (terminal B)\n"
        "• OLED Standard I2C: VCC → 3V3, GND → GND, SCL → GPIO 22, SDA → GPIO 21",
    requiredComponents: ["LED", "RESISTOR", "PUSH BUTTON", "OLED 0.96 DISPLAY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 25 INPUT_PULLUP — configure button switch pin\n"
        "3. OLED BEGIN — initialises OLED display\n"
        "4. LOOP — starts the repeating section\n"
        "5. DELAY RANDOM — wait random delay (1000 - 5000 ms)\n"
        "6. GPIO 2 HIGH — turn LED ON\n"
        "7. START TIMER — start reaction timer\n"
        "8. WAIT BUTTON PRESS — wait for button to be pressed\n"
        "9. STOP TIMER — stop reaction timer\n"
        "10. GPIO 2 LOW — turn LED OFF\n"
        "11. OLED PRINT TIME — print reaction time on OLED\n"
        "12. DELAY 2000 — wait 2 seconds before next round",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT_PULLUP",
      "OLED BEGIN",
      "LOOP",
      "DELAY RANDOM",
      "GPIO 2 HIGH",
      "START TIMER",
      "WAIT BUTTON PRESS",
      "STOP TIMER",
      "GPIO 2 LOW",
      "OLED PRINT TIME",
      "DELAY 2000",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "2",
        componentName: "RESISTOR",
        terminal: "A",
        description: "GPIO 2 → Resistor",
      ),
      RequiredConnection(
        fromComponentName: "RESISTOR",
        fromTerminal: "B",
        componentName: "LED",
        terminal: "A",
        description: "Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "PUSH BUTTON",
        terminal: "A",
        description: "GPIO 25 → Button A",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "PUSH BUTTON",
        terminal: "B",
        description: "GND → Button B",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
    ],
    reward: 3500,
  ),
  // ── LEVEL 21 ─ Electronic Dice Game ────────────────────────────────────────
  LevelModel(
    level: 21,
    title: "Electronic Dice Roller",
    description:
        "Roll a digital dice! Press the push button to roll a random number from 1 to 6. The result is printed on the OLED display, and the Buzzer sounds a beep for each roll.\n\n"
        "• GPIO 25  →  Push Button A (terminal A)\n"
        "• GND  →  Push Button B (terminal B)\n"
        "• GPIO 13  →  Buzzer (+) (terminal A)\n"
        "• GND  →  Buzzer (−) (terminal B)\n"
        "• OLED Standard I2C: VCC → 3V3, GND → GND, SCL → GPIO 22, SDA → GPIO 21",
    requiredComponents: ["PUSH BUTTON", "OLED 0.96 DISPLAY", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 25 INPUT_PULLUP — configure button switch pin\n"
        "3. OLED BEGIN — initialises OLED display\n"
        "4. LOOP — starts the repeating section\n"
        "5. IF BUTTON CLICKED — check if Button 25 is pressed\n"
        "6. RANDOM 1 TO 6 — pick random roll number\n"
        "7. PLAY BEEP — play short roll beep on Buzzer\n"
        "8. OLED PRINT ROLL — print rolled number on OLED\n"
        "9. END IF — end button clicked check\n"
        "10. DELAY 100 — roll debounce wait",
    requiredBlocks: [
      "SETUP",
      "PIN 25 INPUT_PULLUP",
      "OLED BEGIN",
      "LOOP",
      "IF BUTTON CLICKED",
      "RANDOM 1 TO 6",
      "PLAY BEEP",
      "OLED PRINT ROLL",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "25",
        componentName: "PUSH BUTTON",
        terminal: "A",
        description: "GPIO 25 → Button A",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "PUSH BUTTON",
        terminal: "B",
        description: "GND → Button B",
      ),
      RequiredConnection(
        esp32Pin: "13",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 13 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
    ],
    reward: 4000,
  ),
  // ── LEVEL 22 ─ Smart Building — Automatic Light Monitoring ────────────
  LevelModel(
    level: 22,
    title: "Smart Building",
    description:
        "Connect four room light sensors to a 4:1 MUX and allow the ESP32 to monitor all four rooms using one ADC input.\n\n"
        "LDR Sensor connections:\n"
        "• VCC  →  3V3 (for all LDRs)\n"
        "• GND  →  GND (for all LDRs)\n"
        "• LDR1 AO  →  MUX Y0\n"
        "• LDR2 AO  →  MUX Y1\n"
        "• LDR3 AO  →  MUX Y2\n"
        "• LDR4 AO  →  MUX Y3\n\n"
        "MUX connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• S0   →  GPIO 25\n"
        "• S1   →  GPIO 26\n"
        "• S2   →  GPIO 27\n"
        "• Z    →  GPIO 34\n\n"
        "OLED Display connections:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SCL  →  GPIO 22\n"
        "• SDA  →  GPIO 21",
    requiredComponents: [
      "CD4051 8-CHANNEL ANALOG MUX MODULE",
      "LDR SENSOR 1",
      "LDR SENSOR 2",
      "LDR SENSOR 3",
      "LDR SENSOR 4",
      "OLED 0.96 DISPLAY"
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 25 OUTPUT — configure MUX S0 pin as output\n"
        "3. PIN 26 OUTPUT — configure MUX S1 pin as output\n"
        "4. PIN 27 OUTPUT — configure MUX S2 pin as output\n"
        "5. OLED BEGIN — initialises OLED display\n"
        "6. LOOP — starts the repeating section\n"
        "7. FOR ROOM 1 TO 4 — loop through rooms 1 to 4\n"
        "8. SET MUX CHANNEL — select active MUX channel based on loop index\n"
        "9. DELAY 100 — delay for MUX switching stability\n"
        "10. READ MUX VALUE — read analog value from MUX Z pin (GPIO 34)\n"
        "11. OLED CLEAR — clear display buffer\n"
        "12. OLED PRINT MUX READOUT — display room and sensor value on OLED\n"
        "13. DELAY 1000 — wait 1 second before next channel\n"
        "14. END FOR — end of the room loop",
    requiredBlocks: [
      "SETUP",
      "PIN 25 OUTPUT",
      "PIN 26 OUTPUT",
      "PIN 27 OUTPUT",
      "OLED BEGIN",
      "LOOP",
      "FOR ROOM 1 TO 4",
      "SET MUX CHANNEL",
      "DELAY 100",
      "READ MUX VALUE",
      "OLED CLEAR",
      "OLED PRINT MUX READOUT",
      "DELAY 1000",
      "END FOR",
    ],
    requiredConnections: [
      // ── OLED ───────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED 0.96 DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
      // ── MUX ────────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "VCC",
        description: "3V3 → MUX VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "GND",
        description: "GND → MUX GND",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "S0",
        description: "GPIO 25 → MUX S0",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "S1",
        description: "GPIO 26 → MUX S1",
      ),
      RequiredConnection(
        esp32Pin: "27",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "S2",
        description: "GPIO 27 → MUX S2",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "Z",
        description: "GPIO 34 → MUX Z",
      ),
      // ── LDRs VCC/GND ───────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 1",
        terminal: "VCC",
        description: "3V3 → LDR 1 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 1",
        terminal: "GND",
        description: "GND → LDR 1 GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 2",
        terminal: "VCC",
        description: "3V3 → LDR 2 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 2",
        terminal: "GND",
        description: "GND → LDR 2 GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 3",
        terminal: "VCC",
        description: "3V3 → LDR 3 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 3",
        terminal: "GND",
        description: "GND → LDR 3 GND",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 4",
        terminal: "VCC",
        description: "3V3 → LDR 4 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 4",
        terminal: "GND",
        description: "GND → LDR 4 GND",
      ),
      // ── LDR to MUX connections ─────────────────────────────────────
      RequiredConnection(
        fromComponentName: "LDR SENSOR 1",
        fromTerminal: "AO",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "Y0",
        description: "LDR 1 AO → MUX Y0",
      ),
      RequiredConnection(
        fromComponentName: "LDR SENSOR 2",
        fromTerminal: "AO",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "Y1",
        description: "LDR 2 AO → MUX Y1",
      ),
      RequiredConnection(
        fromComponentName: "LDR SENSOR 3",
        fromTerminal: "AO",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "Y2",
        description: "LDR 3 AO → MUX Y2",
      ),
      RequiredConnection(
        fromComponentName: "LDR SENSOR 4",
        fromTerminal: "AO",
        componentName: "CD4051 8-CHANNEL ANALOG MUX MODULE",
        terminal: "Y3",
        description: "LDR 4 AO → MUX Y3",
      ),
    ],
    reward: 4500,
  ),

  // ── LEVEL 23 ─ LED Connection (LED module · Stage 1 · Level 1) ─────────
  // Wiring logic is identical to Level 1 (Blinking LED); the resistor is
  // named "1K RESISTOR" and the code simply turns the GPIO HIGH so the
  // LED stays ON (steady). No blink blocks.
  LevelModel(
    level: 23,
    title: "LED Connection",
    description:
        "Connect an LED with a 1k resistor to a digital GPIO and turn it ON.\n\n"
        "• Any digital GPIO  →  1K Resistor (either end)\n"
        "• 1K Resistor (other end)  →  LED (+) — terminal A (anode)\n"
        "• GND  →  LED (−) — terminal B (cathode)\n\n"
        "⚠ LED is polarised — (+) faces resistor, (−) faces GND.\n"
        "Then arrange the blocks to set the GPIO HIGH so the LED stays ON.",
    requiredComponents: ["LED", "1K RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set your digital GPIO as output\n"
        "3. LOOP — starts the repeating section\n"
        "4. GPIO 2 HIGH — turn the LED ON\n\n"
        "Setting the GPIO HIGH in the loop keeps the LED steadily ON.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "Digital GPIO → 1K Resistor → LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "1K RESISTOR",
        fromTerminal: "B",
        componentName: "LED",
        terminal: "A",
        description: "1K Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 150,
  ),

  // ── LEVEL 24 ─ Blink LED (LED module · Stage 1 · Level 2) ──────────────
  // Same wiring as Level 1 (with a 1k resistor) plus the full blink block
  // sequence. Reuses the existing blink simulation.
  LevelModel(
    level: 24,
    title: "Blink LED",
    description:
        "Connect an LED with a 1k resistor to a digital GPIO and make it blink.\n\n"
        "• Any digital GPIO  →  1K Resistor (either end)\n"
        "• 1K Resistor (other end)  →  LED (+) — terminal A (anode)\n"
        "• GND  →  LED (−) — terminal B (cathode)\n\n"
        "⚠ LED is polarised — (+) faces resistor, (−) faces GND.\n"
        "Then arrange the blocks to turn the LED ON and OFF in a loop.",
    requiredComponents: ["LED", "1K RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set your digital GPIO as output\n"
        "3. LOOP — starts the repeating section\n"
        "4. GPIO 2 HIGH — turn LED ON\n"
        "5. DELAY — wait 1 second (1000 ms)\n"
        "6. GPIO 2 LOW — turn LED OFF\n"
        "7. DELAY — wait 1 second again\n\n"
        "The loop repeats steps 4–7 forever, making the LED blink.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "DELAY",
      "GPIO 2 LOW",
      "DELAY",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "Digital GPIO → 1K Resistor → LED (+)",
      ),
      RequiredConnection(
        fromComponentName: "1K RESISTOR",
        fromTerminal: "B",
        componentName: "LED",
        terminal: "A",
        description: "1K Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 200,
  ),

  // ── LEVEL 25 ─ Blink 2 LEDs Simultaneously (LED module · Stage 2 · Level 1)
  // Two independent LED+resistor chains on two different digital GPIOs.
  // Both GPIOs are set HIGH and LOW together in the same loop so both LEDs
  // blink in sync.
  LevelModel(
    level: 25,
    title: "Blink 2 LEDs Simultaneously",
    description:
        "Connect two LEDs each with its own resistor to two different digital GPIOs "
        "and make them blink together in sync.\n\n"
        "LED 1 chain:\n"
        "• GPIO 2  →  any Resistor (either end)\n"
        "• Resistor (other end)  →  LED 1 (+) — terminal A\n"
        "• GND  →  LED 1 (−) — terminal B\n\n"
        "LED 2 chain:\n"
        "• GPIO 4  →  any Resistor (either end)\n"
        "• Resistor (other end)  →  LED 2 (+) — terminal A\n"
        "• GND  →  LED 2 (−) — terminal B\n\n"
        "⚠ Use GPIO 2 for LED 1 and GPIO 4 for LED 2.\n"
        "Any resistor can be used in any chain.\n"
        "Both GPIOs switch HIGH and LOW at the same time so both LEDs blink in sync.",
    requiredComponents: ["LED 1", "LED 2", "RESISTOR 1", "RESISTOR 2"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set GPIO 2 as output (LED 1)\n"
        "3. PIN 4 OUTPUT — set GPIO 4 as output (LED 2)\n"
        "4. LOOP — starts the repeating section\n"
        "5. GPIO 2 HIGH — turn LED 1 ON\n"
        "6. GPIO 4 HIGH — turn LED 2 ON\n"
        "7. DELAY — wait 1 second\n"
        "8. GPIO 2 LOW — turn LED 1 OFF\n"
        "9. GPIO 4 LOW — turn LED 2 OFF\n"
        "10. DELAY — wait 1 second\n\n"
        "Both LEDs switch ON and OFF together every second.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "PIN 4 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "GPIO 4 HIGH",
      "DELAY",
      "GPIO 2 LOW",
      "GPIO 4 LOW",
      "DELAY",
    ],
    requiredConnections: [
      // ── LED 1 chain ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED 1",
        terminal: "A",
        description: "GPIO 2 → Resistor → LED 1 (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED 1",
        terminal: "B",
        description: "GND → LED 1 (−)",
      ),
      // ── LED 2 chain ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "4",
        componentName: "LED 2",
        terminal: "A",
        description: "GPIO 4 → Resistor → LED 2 (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED 2",
        terminal: "B",
        description: "GND → LED 2 (−)",
      ),
    ],
    reward: 250,
  ),

  // ── LEVEL 26 ─ Traffic Light (LED module · Stage 2 · Level 2) ────────────
  // Identical wiring and block code to the main Traffic Light (Level 2 / index 1).
  // Three LEDs each with its own resistor on three separate digital GPIOs.
  // They cycle Red → Yellow → Green repeatedly.
  LevelModel(
    level: 26,
    title: "Traffic Light",
    description:
        "Connect three LEDs each with its own resistor to three specific digital GPIOs "
        "and cycle them Red → Yellow → Green.\n\n"
        "Red LED chain:\n"
        "• GPIO 2  →  any Resistor (either end)\n"
        "• Resistor (other end)  →  RED LED (+) — terminal A\n"
        "• GND  →  RED LED (−) — terminal B\n\n"
        "Yellow LED chain:\n"
        "• GPIO 18  →  any Resistor (either end)\n"
        "• Resistor (other end)  →  YELLOW LED (+) — terminal A\n"
        "• GND  →  YELLOW LED (−) — terminal B\n\n"
        "Green LED chain:\n"
        "• GPIO 22  →  any Resistor (either end)\n"
        "• Resistor (other end)  →  GREEN LED (+) — terminal A\n"
        "• GND  →  GREEN LED (−) — terminal B\n\n"
        "⚠ Use GPIO 2, GPIO 18 and GPIO 22 — one pin per LED.\n"
        "Any resistor can be used in any chain.",
    requiredComponents: [
      "RED LED", "YELLOW LED", "GREEN LED",
      "RESISTOR 1", "RESISTOR 2", "RESISTOR 3",
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialises the program\n"
        "2. PIN 2 OUTPUT — set GPIO 2 as output (Red LED)\n"
        "3. PIN 18 OUTPUT — set GPIO 18 as output (Yellow LED)\n"
        "4. PIN 22 OUTPUT — set GPIO 22 as output (Green LED)\n"
        "5. LOOP — starts the repeating section\n\n"
        "Red light phase:\n"
        "6. GPIO 2 HIGH — RED LED ON\n"
        "7. DELAY 3000 — wait 3 seconds\n"
        "8. GPIO 2 LOW — RED LED OFF\n\n"
        "Yellow light phase:\n"
        "9. GPIO 18 HIGH — YELLOW LED ON\n"
        "10. DELAY 3000 — wait 3 seconds\n"
        "11. GPIO 18 LOW — YELLOW LED OFF\n\n"
        "Green light phase:\n"
        "12. GPIO 22 HIGH — GREEN LED ON\n"
        "13. DELAY 3000 — wait 3 seconds\n"
        "14. GPIO 22 LOW — GREEN LED OFF\n\n"
        "⚠ All three PIN OUTPUT blocks (GPIO 2, 18, 22) must be in SETUP.\n"
        "The loop cycles Red → Yellow → Green continuously.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "PIN 18 OUTPUT",
      "PIN 22 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "DELAY 3000",
      "GPIO 2 LOW",
      "GPIO 18 HIGH",
      "DELAY 3000",
      "GPIO 18 LOW",
      "GPIO 22 HIGH",
      "DELAY 3000",
      "GPIO 22 LOW",
    ],
    requiredConnections: [
      // ── Red LED chain ─────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "RED LED",
        terminal: "A",
        description: "GPIO 2 → Resistor → RED LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RED LED",
        terminal: "B",
        description: "GND → RED LED (−)",
      ),
      // ── Yellow LED chain ──────────────────────────────────────
      RequiredConnection(
        esp32Pin: "18",
        componentName: "YELLOW LED",
        terminal: "A",
        description: "GPIO 18 → Resistor → YELLOW LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "YELLOW LED",
        terminal: "B",
        description: "GND → YELLOW LED (−)",
      ),
      // ── Green LED chain ───────────────────────────────────────
      RequiredConnection(
        esp32Pin: "22",
        componentName: "GREEN LED",
        terminal: "A",
        description: "GPIO 22 → Resistor → GREEN LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "GREEN LED",
        terminal: "B",
        description: "GND → GREEN LED (−)",
      ),
    ],
    reward: 400,
  ),

  // ── LEVEL 27 ─ Debugging the Circuit (LED module · Stage 3 · Level 1) ─────
  // Three LEDs each with a resistor, but the circuit has three intentional bugs:
  //   • RED LED   – polarity reversed (anode wired to GND, cathode to GPIO)
  //   • YELLOW LED – connected to GPIO 34 which is an input-only ADC pin
  //   • GREEN LED  – connected to GND on both terminals, no GPIO connection
  //
  // Components and buggy wires are pre-seeded into SharedPreferences so the
  // workspace opens with the faults already placed. The user must fix all three
  // bugs. No block-code step (skipBlockCode: true).
  LevelModel(
    level: 27,
    title: "Debugging the Circuit",
    skipBlockCode: true,
    description:
        "This circuit has three bugs — find and fix them all!\n\n"
        "🔴 RED LED: its polarity is reversed. The (+) anode must face the resistor, "
        "the (−) cathode must face GND.\n\n"
        "🟡 YELLOW LED: it is wired to GPIO 34, which is an input-only ADC pin and "
        "cannot drive an LED. Move it to a digital output GPIO.\n\n"
        "🟢 GREEN LED: it is not connected to any GPIO at all. Wire it to a digital "
        "output GPIO through a resistor.\n\n"
        "Tip: delete the wrong wires, drag components if needed, then draw correct ones.",
    requiredComponents: [
      "RED LED", "YELLOW LED", "GREEN LED",
      "RESISTOR 1", "RESISTOR 2", "RESISTOR 3",
    ],
    requiredBlocks: [],
    requiredConnections: [
      // RED LED — correct polarity: anode (+/A) from GPIO, cathode (−/B) to GND
      RequiredConnection(
        esp32Pin: "2",
        componentName: "RED LED",
        terminal: "A",
        description: "GPIO → Resistor → RED LED anode (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RED LED",
        terminal: "B",
        description: "GND → RED LED cathode (−)",
      ),
      // YELLOW LED — must be on a digital output GPIO (not 34/35/36/39)
      RequiredConnection(
        esp32Pin: "4",
        componentName: "YELLOW LED",
        terminal: "A",
        description: "Digital output GPIO → Resistor → YELLOW LED anode (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "YELLOW LED",
        terminal: "B",
        description: "GND → YELLOW LED cathode (−)",
      ),
      // GREEN LED — must be connected to a digital output GPIO
      RequiredConnection(
        esp32Pin: "5",
        componentName: "GREEN LED",
        terminal: "A",
        description: "Digital output GPIO → Resistor → GREEN LED anode (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "GREEN LED",
        terminal: "B",
        description: "GND → GREEN LED cathode (−)",
      ),
    ],
    reward: 300,
  ),

  // ── LEVEL 28 ─ Opposite Blink (LED module · Stage 3 · Level 2) ────────────
  // LED 1 and LED 2 blink in sync on GPIO 2 and GPIO 4.
  // LED 3 is always the OPPOSITE: ON when the pair is OFF, OFF when the pair is ON.
  LevelModel(
    level: 28,
    title: "Opposite Blink",
    description:
        "Wire three LEDs each through a resistor to three separate digital GPIOs.\n\n"
        "LED 1 (GPIO 2) and LED 2 (GPIO 4) blink together.\n"
        "LED 3 (GPIO 5) does the OPPOSITE — it turns ON when the other two turn OFF "
        "and turns OFF when the other two turn ON.\n\n"
        "LED 1 chain:\n"
        "• GPIO 2  →  RESISTOR 1 → LED 1 (+) — terminal A\n"
        "• GND     →  LED 1 (−) — terminal B\n\n"
        "LED 2 chain:\n"
        "• GPIO 4  →  RESISTOR 2 → LED 2 (+) — terminal A\n"
        "• GND     →  LED 2 (−) — terminal B\n\n"
        "LED 3 chain:\n"
        "• GPIO 5  →  RESISTOR 3 → LED 3 (+) — terminal A\n"
        "• GND     →  LED 3 (−) — terminal B\n\n"
        "⚠ Use GPIO 2, GPIO 4 and GPIO 5 — one per LED.",
    requiredComponents: [
      "LED 1", "LED 2", "LED 3",
      "RESISTOR 1", "RESISTOR 2", "RESISTOR 3",
    ],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1.  SETUP          — initialises the program\n"
        "2.  PIN 2 OUTPUT   — GPIO 2 as output (LED 1)\n"
        "3.  PIN 4 OUTPUT   — GPIO 4 as output (LED 2)\n"
        "4.  PIN 5 OUTPUT   — GPIO 5 as output (LED 3)\n"
        "5.  LOOP           — starts the repeating section\n\n"
        "Phase A — LED 1 & 2 ON, LED 3 OFF:\n"
        "6.  GPIO 2 HIGH    — LED 1 ON\n"
        "7.  GPIO 4 HIGH    — LED 2 ON\n"
        "8.  GPIO 5 LOW     — LED 3 OFF\n"
        "9.  DELAY          — wait 1 second\n\n"
        "Phase B — LED 1 & 2 OFF, LED 3 ON:\n"
        "10. GPIO 2 LOW     — LED 1 OFF\n"
        "11. GPIO 4 LOW     — LED 2 OFF\n"
        "12. GPIO 5 HIGH    — LED 3 ON\n"
        "13. DELAY          — wait 1 second\n\n"
        "The loop alternates: both ON + LED3 OFF → both OFF + LED3 ON.",
    requiredBlocks: [
      "SETUP",
      "PIN 2 OUTPUT",
      "PIN 4 OUTPUT",
      "PIN 5 OUTPUT",
      "LOOP",
      "GPIO 2 HIGH",
      "GPIO 4 HIGH",
      "GPIO 5 LOW",
      "DELAY",
      "GPIO 2 LOW",
      "GPIO 4 LOW",
      "GPIO 5 HIGH",
      "DELAY",
    ],
    requiredConnections: [
      // ── LED 1 chain ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED 1",
        terminal: "A",
        description: "GPIO 2 → Resistor → LED 1 (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED 1",
        terminal: "B",
        description: "GND → LED 1 (−)",
      ),
      // ── LED 2 chain ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "4",
        componentName: "LED 2",
        terminal: "A",
        description: "GPIO 4 → Resistor → LED 2 (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED 2",
        terminal: "B",
        description: "GND → LED 2 (−)",
      ),
      // ── LED 3 chain ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "5",
        componentName: "LED 3",
        terminal: "A",
        description: "GPIO 5 → Resistor → LED 3 (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED 3",
        terminal: "B",
        description: "GND → LED 3 (−)",
      ),
    ],
    reward: 350,
  ),

  // ── LEVEL 29 ─ Reading LDR Sensor Values (LDR module · Stage 1 · Level 2) ─
  // Wire one LDR SENSOR module to the ESP32. Read its digital output (DO)
  // on a digital GPIO and its analog output (AO) on an ADC pin.
  // Print both values to the Serial Monitor each second.
  LevelModel(
    level: 29,
    title: "Reading LDR Sensor Values",
    description:
        "Connect an LDR sensor module to the ESP32 and read BOTH its "
        "digital (DO) and analog (AO) outputs.\n\n"
        "LDR Sensor pins (left side of module): VCC, GND, DO, AO\n"
        "• 3V3  →  LDR Sensor (VCC)\n"
        "• GND  →  LDR Sensor (GND)\n"
        "• Any digital GPIO    →  LDR Sensor (DO)\n"
        "• Any ADC input GPIO  →  LDR Sensor (AO)\n\n"
        "DO gives a HIGH/LOW threshold signal (light or dark).\n"
        "AO gives a continuous 0–4095 value proportional to light intensity.\n\n"
        "⚠ Connect DO to a digital input GPIO (e.g. 18).\n"
        "⚠ Connect AO to an ADC-capable GPIO (e.g. 34, 35, 32, 33).",
    requiredComponents: ["LDR SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP         — initialise the program\n"
        "2. PIN 18 INPUT  — set digital GPIO 18 as input (reads DO)\n"
        "3. PIN 34 INPUT  — set ADC GPIO 34 as input (reads AO)\n"
        "4. LOOP          — repeat forever\n"
        "5. READ DO VALUE — digitalRead(18) → stores DO state\n"
        "6. READ AO VALUE — analogRead(34)  → stores AO raw value\n"
        "7. SERIAL PRINT DO  — print digital result (HIGH/LOW)\n"
        "8. SERIAL PRINT AO  — print analog value (0–4095)\n"
        "9. DELAY 1000    — wait 1 second between readings",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 34 INPUT",
      "LOOP",
      "READ DO VALUE",
      "READ AO VALUE",
      "SERIAL PRINT DO",
      "SERIAL PRINT AO",
      "DELAY 1000",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR",
        terminal: "DO",
        description: "Digital GPIO → LDR Sensor (DO)",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "LDR SENSOR",
        terminal: "AO",
        description: "ADC GPIO → LDR Sensor (AO)",
      ),
    ],
    reward: 250,
  ),

  // ── LEVEL 30 ─ Night Lamp (LDR module · Stage 2 · Level 1) ───────────────
  // When it is dark the LDR DO pin goes HIGH → the LED turns ON.
  // When it is bright the LDR DO pin goes LOW  → the LED turns OFF.
  LevelModel(
    level: 30,
    title: "Night Lamp",
    description:
        "Build an automatic night lamp: the LED turns ON when it is dark "
        "and turns OFF when it is bright.\n\n"
        "LDR Sensor connections:\n"
        "• 3V3  →  LDR Sensor (VCC)\n"
        "• GND  →  LDR Sensor (GND)\n"
        "• Any digital GPIO  →  LDR Sensor (DO)\n\n"
        "LED connections:\n"
        "• Any digital GPIO  →  RESISTOR → LED (+) — terminal A\n"
        "• GND  →  LED (−) — terminal B\n\n"
        "Logic: Dark → DO pin HIGH → LED ON.\n"
        "Bright → DO pin LOW → LED OFF.",
    requiredComponents: ["LDR SENSOR", "LED", "RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP           — initialises the program\n"
        "2. PIN 18 INPUT    — set GPIO 18 as input (reads LDR DO)\n"
        "3. PIN 2 OUTPUT    — set GPIO 2 as output (drives LED)\n"
        "4. LOOP            — starts the repeating section\n"
        "5. IF DIGITAL READ 18 — check if LDR detects darkness (DO = HIGH)\n"
        "6. GPIO 2 HIGH     — turn LED ON (dark detected)\n"
        "7. ELSE            — otherwise (bright light)\n"
        "8. GPIO 2 LOW      — turn LED OFF\n"
        "9. END IF          — close the if/else block\n"
        "10. DELAY 100      — short delay for stability\n\n"
        "Logic: Dark → DO HIGH → LED ON. Bright → DO LOW → LED OFF.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 2 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 18",
      "GPIO 2 HIGH",
      "ELSE",
      "GPIO 2 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── LDR Sensor ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR",
        terminal: "DO",
        description: "Digital GPIO → LDR Sensor (DO)",
      ),
      // ── LED chain ───────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "Digital GPIO → Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 300,
  ),

  // ── LEVEL 31 ─ Light Sensitive LED (LDR module · Stage 2 · Level 2) ──────
  // Read the LDR analog value (AO) and write it as PWM brightness to the LED.
  // Brighter light → higher AO value → brighter LED.
  // ESP32 block equivalent of:
  //   int value = analogRead(ldr);   // 0–4095
  //   analogWrite(led, value / 16);  // map 12-bit to 8-bit PWM (0–255)
  LevelModel(
    level: 31,
    title: "Light Sensitive LED",
    description:
        "Make an LED whose brightness follows the ambient light level.\n\n"
        "LDR Sensor connections:\n"
        "• 3V3  →  LDR Sensor (VCC)\n"
        "• GND  →  LDR Sensor (GND)\n"
        "• Any ADC GPIO  →  LDR Sensor (AO)\n\n"
        "LED connections:\n"
        "• Any digital GPIO  →  RESISTOR → LED (+) — terminal A\n"
        "• GND  →  LED (−) — terminal B\n\n"
        "Logic: Read the raw AO value (0–4095), divide by 16 to get a\n"
        "PWM value (0–255), then write that as analog brightness to the LED.\n"
        "More light → higher AO value → brighter LED.",
    requiredComponents: ["LDR SENSOR", "LED", "RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP            — initialise the program\n"
        "2. PIN 34 INPUT     — set ADC GPIO 34 as input (reads LDR AO)\n"
        "3. PIN 2 OUTPUT     — set GPIO 2 as output (drives LED)\n"
        "4. LOOP             — starts the repeating section\n"
        "5. READ LDR AO      — ldrValue = analogRead(34)  → 0–4095\n"
        "6. MAP LDR TO PWM   — pwmValue = ldrValue / 16   → 0–255\n"
        "7. ANALOG WRITE LED — analogWrite(2, pwmValue)   → LED brightness\n"
        "8. DELAY 10         — short delay for stability\n\n"
        "Bright light → high ldrValue → bright LED.\n"
        "Dark → low ldrValue → dim / off LED.",
    requiredBlocks: [
      "SETUP",
      "PIN 34 INPUT",
      "PIN 2 OUTPUT",
      "LOOP",
      "READ LDR AO",
      "MAP LDR TO PWM",
      "ANALOG WRITE LED",
      "DELAY 10",
    ],
    requiredConnections: [
      // ── LDR Sensor ──────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "LDR SENSOR",
        terminal: "AO",
        description: "ADC GPIO → LDR Sensor (AO)",
      ),
      // ── LED chain ───────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "Digital GPIO → Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 350,
  ),

  // ── LEVEL 32 ─ Debug: Light Sensitive LED (LDR module · Stage 3 · Level 1)
  // Pre-seeded buggy circuit of a Light Sensitive LED with two faults:
  //   Bug 1: VCC wired to a GPIO (should be 3V3)
  //   Bug 2: AO wired to GPIO 22 which has no ADC capability
  // skipBlockCode: true — validation passes → SimulationScreen directly.
  // lockCircuit: false — user can delete/redraw wires and drag components.
  LevelModel(
    level: 32,
    title: "Debug: Light Sensitive LED",
    skipBlockCode: true,
    description:
        "This Light Sensitive LED circuit has two wiring bugs — find and fix them!\n\n"
        "🔴 Bug 1: The LDR Sensor VCC pin is wired to a GPIO instead of 3V3.\n"
        "   Fix: rewire VCC → 3V3.\n\n"
        "🟡 Bug 2: The AO (analog output) pin is wired to GPIO 22 which is NOT\n"
        "   an ADC-capable pin. Fix: rewire AO → any ADC GPIO (e.g. 34, 32, 2).\n\n"
        "Tip: delete the wrong wires and draw the correct ones.\n"
        "The LED and RESISTOR connections are already correct — don't change them.",
    requiredComponents: ["LDR SENSOR", "LED", "RESISTOR"],
    requiredBlocks: [],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "LDR SENSOR",
        terminal: "AO",
        description: "ADC GPIO → LDR Sensor (AO)",
      ),
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "Digital GPIO → Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 300,
  ),

  // ── LEVEL 33 ─ Dual LDR Block Code (LDR module · Stage 3 · Level 2) ──────
  // Circuit is pre-seeded and locked — two LDR sensors already wired correctly.
  //   LDR SENSOR 1: VCC→3V3, GND→GND, AO→GPIO 34 (ADC)
  //   LDR SENSOR 2: VCC→3V3, GND→GND, DO→GPIO 18 (digital)
  // Users only need to build the block code to read both outputs.
  LevelModel(
    level: 33,
    title: "Dual LDR Block Code",
    lockCircuit: true,
    description:
        "Two LDR sensors are already wired for you — your job is to write "
        "the block code that reads both outputs.\n\n"
        "LDR Sensor 1 (AO → GPIO 34):\n"
        "• Reads an analog light value (0–4095) from its AO pin.\n\n"
        "LDR Sensor 2 (DO → GPIO 18):\n"
        "• Reads a digital HIGH/LOW dark-detection signal from its DO pin.\n\n"
        "Build the blocks to read and print both values every 100 ms.",
    requiredComponents: ["LDR SENSOR 1", "LDR SENSOR 2"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP             — initialise the program\n"
        "2. PIN 34 INPUT      — set GPIO 34 as input (LDR1 AO)\n"
        "3. PIN 18 INPUT      — set GPIO 18 as input (LDR2 DO)\n"
        "4. LOOP              — repeat forever\n"
        "5. READ LDR1 AO      — aoVal = analogRead(34)   → 0–4095\n"
        "6. READ LDR2 DO      — doVal = digitalRead(18)  → HIGH/LOW\n"
        "7. SERIAL PRINT AO   — Serial.println(aoVal)\n"
        "8. SERIAL PRINT DO   — Serial.println(doVal)\n"
        "9. DELAY 100         — wait 100 ms\n\n"
        "LDR1 gives a smooth analog light reading.\n"
        "LDR2 gives a simple dark/bright digital signal.",
    requiredBlocks: [
      "SETUP",
      "PIN 34 INPUT",
      "PIN 18 INPUT",
      "LOOP",
      "READ LDR1 AO",
      "READ LDR2 DO",
      "SERIAL PRINT AO",
      "SERIAL PRINT DO",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── LDR Sensor 1 (AO) ───────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 1",
        terminal: "VCC",
        description: "3V3 → LDR Sensor 1 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 1",
        terminal: "GND",
        description: "GND → LDR Sensor 1 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "LDR SENSOR 1",
        terminal: "AO",
        description: "ADC GPIO 34 → LDR Sensor 1 (AO)",
      ),
      // ── LDR Sensor 2 (DO) ───────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR 2",
        terminal: "VCC",
        description: "3V3 → LDR Sensor 2 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR 2",
        terminal: "GND",
        description: "GND → LDR Sensor 2 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR 2",
        terminal: "DO",
        description: "Digital GPIO 18 → LDR Sensor 2 (DO)",
      ),
    ],
    reward: 400,
  ),

  // ── LEVEL 34 ─ Reading IR Sensor Values (IR Sensor module · Stage 1 · Level 2)
  // Wire one IR SENSOR: VCC→3V3, GND→GND, OUT→digital GPIO.
  // Read the OUT pin: LOW when object detected, HIGH when clear.
  LevelModel(
    level: 34,
    title: "Reading IR Sensor Values",
    description:
        "Connect an IR Obstacle Sensor to the ESP32 and read its digital output.\n\n"
        "IR Sensor pins (right side of module): VCC, GND, OUT\n"
        "• 3V3  →  IR Sensor (VCC)\n"
        "• GND  →  IR Sensor (GND)\n"
        "• Any digital GPIO  →  IR Sensor (OUT)\n\n"
        "Logic: When an object is in range, the OUT pin goes LOW.\n"
        "When no object is detected, OUT stays HIGH.",
    requiredComponents: ["IR SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP          — initialise the program\n"
        "2. PIN 18 INPUT   — set GPIO 18 as input (reads IR OUT)\n"
        "3. LOOP           — repeat forever\n"
        "4. READ IR VALUE  — irVal = digitalRead(18)\n"
        "5. SERIAL PRINT IR — Serial.println(irVal)\n"
        "6. DELAY 100      — wait 100 ms\n\n"
        "OUT = LOW  → object detected.\n"
        "OUT = HIGH → no object in range.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "LOOP",
      "READ IR VALUE",
      "SERIAL PRINT IR",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "Digital GPIO → IR Sensor (OUT)",
      ),
    ],
    reward: 250,
  ),

  // ── LEVEL 35 ─ IR LED Threshold (IR Sensor module · Stage 2 · Level 1) ───
  // LED turns ON when IR sensor detects an object (OUT = LOW).
  LevelModel(
    level: 35,
    title: "Object Detection LED",
    description:
        "Turn an LED ON when the IR sensor detects an object.\n\n"
        "IR Sensor connections:\n"
        "• 3V3  →  IR Sensor (VCC)\n"
        "• GND  →  IR Sensor (GND)\n"
        "• GPIO 18  →  IR Sensor (OUT)\n\n"
        "LED connections:\n"
        "• GPIO 2  →  RESISTOR → LED (+) — terminal A\n"
        "• GND  →  LED (−) — terminal B\n\n"
        "Logic: IR OUT goes LOW when an object is detected.\n"
        "Read OUT → if LOW (detected) turn LED ON, else turn LED OFF.",
    requiredComponents: ["IR SENSOR", "LED", "RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP              — initialise the program\n"
        "2. PIN 18 INPUT       — set GPIO 18 as input (IR OUT)\n"
        "3. PIN 2 OUTPUT       — set GPIO 2 as output (LED)\n"
        "4. LOOP               — repeat forever\n"
        "5. IF DIGITAL READ 18 — check if object detected (OUT = LOW)\n"
        "6. GPIO 2 HIGH        — LED ON (object detected)\n"
        "7. ELSE               — no object\n"
        "8. GPIO 2 LOW         — LED OFF\n"
        "9. END IF             — close if/else\n"
        "10. DELAY 100         — short delay for stability\n\n"
        "OUT = LOW → detected → LED ON.\n"
        "OUT = HIGH → clear → LED OFF.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 2 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 18",
      "GPIO 2 HIGH",
      "ELSE",
      "GPIO 2 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 18 → IR Sensor (OUT)",
      ),
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "GPIO 2 → Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 300,
  ),

  // ── LEVEL 36 ─ Parking Alarm (IR Sensor module · Stage 2 · Level 2) ──────
  // Buzzer sounds when IR sensor detects a car / obstacle (OUT = LOW).
  LevelModel(
    level: 36,
    title: "Car Parking Alarm",
    description:
        "Build a car parking distance alarm: the buzzer sounds when an "
        "obstacle is detected by the IR sensor.\n\n"
        "IR Sensor connections:\n"
        "• 3V3  →  IR Sensor (VCC)\n"
        "• GND  →  IR Sensor (GND)\n"
        "• GPIO 18  →  IR Sensor (OUT)\n\n"
        "Buzzer connections:\n"
        "• GPIO 26  →  BUZZER (+)\n"
        "• GND  →  BUZZER (−)\n\n"
        "Logic: IR OUT = LOW (obstacle detected) → Buzzer ON.\n"
        "IR OUT = HIGH (clear) → Buzzer OFF.",
    requiredComponents: ["IR SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP              — initialise the program\n"
        "2. PIN 18 INPUT       — set GPIO 18 as input (IR OUT)\n"
        "3. PIN 26 OUTPUT      — set GPIO 26 as output (BUZZER)\n"
        "4. LOOP               — repeat forever\n"
        "5. IF DIGITAL READ 18 — check if obstacle detected (OUT = LOW)\n"
        "6. GPIO 26 HIGH       — BUZZER ON (obstacle!)\n"
        "7. ELSE               — path clear\n"
        "8. GPIO 26 LOW        — BUZZER OFF\n"
        "9. END IF             — close if/else\n"
        "10. DELAY 100         — short delay for stability\n\n"
        "OUT = LOW → obstacle → BUZZER beeps.\n"
        "OUT = HIGH → clear → BUZZER silent.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 26 OUTPUT",
      "LOOP",
      "IF DIGITAL READ 18",
      "GPIO 26 HIGH",
      "ELSE",
      "GPIO 26 LOW",
      "END IF",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 18 → IR Sensor (OUT)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → BUZZER (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → BUZZER (−)",
      ),
    ],
    reward: 350,
  ),

  // ── LEVEL 37 ─ Hand-Activated Toggle Lamp (IR Sensor module · Stage 3 · Level 1)
  // Toggle LED ON/OFF each time hand is detected (rising edge detection).
  LevelModel(
    level: 37,
    title: "Hand-Activated Toggle Lamp",
    description:
        "Build a touchless lamp that toggles ON and OFF each time you wave "
        "your hand in front of the IR sensor.\n\n"
        "IR Sensor connections:\n"
        "• 3V3  →  IR Sensor (VCC)\n"
        "• GND  →  IR Sensor (GND)\n"
        "• GPIO 18  →  IR Sensor (OUT)\n\n"
        "LED connections:\n"
        "• GPIO 2  →  RESISTOR → LED (+) — terminal A\n"
        "• GND  →  LED (−) — terminal B\n\n"
        "Logic: Detect each new hand wave (rising edge from HIGH→LOW) and "
        "toggle the LED state. First wave → LED ON, second wave → LED OFF, "
        "third wave → LED ON again, and so on.\n\n"
        "Implementation:\n"
        "• Store previous IR state to detect changes\n"
        "• When OUT changes from HIGH to LOW → toggle LED\n"
        "• LED state persists until next toggle",
    requiredComponents: ["IR SENSOR", "LED", "RESISTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP                — initialise the program\n"
        "2. PIN 18 INPUT         — set GPIO 18 as input (IR OUT)\n"
        "3. PIN 2 OUTPUT         — set GPIO 2 as output (LED)\n"
        "4. DECLARE PREV STATE   — int prevState = HIGH (track previous IR)\n"
        "5. DECLARE LED STATE    — int ledState = LOW (track LED on/off)\n"
        "6. LOOP                 — repeat forever\n"
        "7. READ IR CURRENT      — currentState = digitalRead(18)\n"
        "8. IF EDGE DETECTED     — if (prevState == HIGH && currentState == LOW)\n"
        "9. TOGGLE LED           — ledState = !ledState (flip LED state)\n"
        "10. WRITE LED           — digitalWrite(2, ledState)\n"
        "11. DELAY 50            — debounce delay\n"
        "12. END IF              — close edge detection\n"
        "13. UPDATE PREV         — prevState = currentState\n"
        "14. DELAY 10            — short loop delay\n\n"
        "Rising edge = hand enters sensor range (HIGH→LOW transition).",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 2 OUTPUT",
      "DECLARE PREV STATE",
      "DECLARE LED STATE",
      "LOOP",
      "READ IR CURRENT",
      "IF EDGE DETECTED",
      "TOGGLE LED",
      "WRITE LED",
      "DELAY 50",
      "END IF",
      "UPDATE PREV",
      "DELAY 10",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 18 → IR Sensor (OUT)",
      ),
      RequiredConnection(
        esp32Pin: "2",
        componentName: "LED",
        terminal: "A",
        description: "GPIO 2 → Resistor → LED (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LED",
        terminal: "B",
        description: "GND → LED (−)",
      ),
    ],
    reward: 400,
  ),

  // ── LEVEL 38 ─ OLED Hello World (OLED Display module · Stage 1 · Level 2)
  LevelModel(
    level: 38,
    title: "OLED Hello World",
    description:
        "Display your first message on an OLED screen!\n\n"
        "OLED Display connections (I2C):\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SDA  →  GPIO 21 (I2C Data)\n"
        "• SCL  →  GPIO 22 (I2C Clock)\n\n"
        "The OLED uses I2C communication protocol to receive commands and data "
        "from the ESP32. I2C only needs 2 wires (SDA and SCL) plus power.\n\n"
        "In this level, you'll:\n"
        "• Wire the OLED display to the ESP32\n"
        "• Initialize the display in setup\n"
        "• Clear the screen\n"
        "• Set cursor position\n"
        "• Print 'Hello World' text\n"
        "• Display the result on screen",
    requiredComponents: ["OLED DISPLAY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP                — initialize the program\n"
        "2. BEGIN OLED           — initialize I2C and OLED at address 0x3C\n"
        "3. CLEAR DISPLAY        — clear the screen buffer\n"
        "4. SET CURSOR 0 0       — set cursor to top-left (column 0, row 0)\n"
        "5. SET TEXT SIZE 2      — make text larger (2x size)\n"
        "6. PRINT HELLO          — print 'Hello World' to buffer\n"
        "7. DISPLAY              — show the buffer on screen\n"
        "8. LOOP                 — repeat forever\n"
        "9. END LOOP             — close the loop\n\n"
        "The OLED uses a buffer system: you write to memory first, then call "
        "display() to show everything on screen at once.",
    requiredBlocks: [
      "SETUP",
      "BEGIN OLED",
      "CLEAR DISPLAY",
      "SET CURSOR 0 0",
      "SET TEXT SIZE 2",
      "PRINT HELLO",
      "DISPLAY",
      "LOOP",
      "END LOOP",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED Display (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED Display (GND)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED Display (SDA)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED Display (SCL)",
      ),
    ],
    reward: 450,
  ),

  // ── LEVEL 39 ─ Day/Night Display (OLED Display module · Stage 2 · Level 1)
  LevelModel(
    level: 39,
    title: "Day/Night Display",
    description:
        "Display 'DAY' or 'NIGHT' on the OLED based on LDR sensor readings.\n\n"
        "Component connections:\n\n"
        "OLED Display (I2C):\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SDA  →  GPIO 21\n"
        "• SCL  →  GPIO 22\n\n"
        "LDR Sensor:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• DO   →  GPIO 18 (Digital Output)\n\n"
        "Logic:\n"
        "When light is detected (DO = LOW), display 'DAY' on OLED.\n"
        "When darkness is detected (DO = HIGH), display 'NIGHT' on OLED.\n\n"
        "The display updates continuously in the loop to show real-time status.",
    requiredComponents: ["OLED DISPLAY", "LDR SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP                — initialize the program\n"
        "2. PIN 18 INPUT         — set GPIO 18 as input (LDR DO)\n"
        "3. BEGIN OLED           — initialize OLED display\n"
        "4. LOOP                 — repeat forever\n"
        "5. READ LDR DO          — read digital state from LDR sensor\n"
        "6. CLEAR DISPLAY        — clear the screen buffer\n"
        "7. IF DO LOW            — check if light detected (day)\n"
        "8. PRINT DAY            — show 'DAY' on screen\n"
        "9. ELSE                 — otherwise (darkness)\n"
        "10. PRINT NIGHT         — show 'NIGHT' on screen\n"
        "11. END IF              — close the if statement\n"
        "12. DISPLAY             — update the OLED screen\n"
        "13. DELAY 500           — wait half second before next reading\n\n"
        "The display continuously updates to show current light conditions.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "BEGIN OLED",
      "LOOP",
      "READ LDR DO",
      "CLEAR DISPLAY",
      "IF DO LOW",
      "PRINT DAY",
      "ELSE",
      "PRINT NIGHT",
      "END IF",
      "DISPLAY",
      "DELAY 500",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED Display (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED Display (GND)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED Display (SDA)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED Display (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR",
        terminal: "DO",
        description: "GPIO 18 → LDR Sensor (DO)",
      ),
    ],
    reward: 500,
  ),

  // ── LEVEL 40 ─ Car Parking Warning Display (OLED Display module · Stage 2 · Level 2)
  LevelModel(
    level: 40,
    title: "Car Parking Warning Display",
    description:
        "Create a parking assistant that shows 'STOP' on OLED and sounds buzzer when car is too close!\n\n"
        "Component connections:\n\n"
        "OLED Display (I2C):\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• SDA  →  GPIO 21\n"
        "• SCL  →  GPIO 22\n\n"
        "IR Sensor:\n"
        "• VCC  →  3V3\n"
        "• GND  →  GND\n"
        "• OUT  →  GPIO 18\n\n"
        "Buzzer:\n"
        "• (+)  →  GPIO 26\n"
        "• (−)  →  GND\n\n"
        "Logic:\n"
        "When IR detects object close (OUT = LOW, distance < 30cm):\n"
        "• Display 'STOP' in large text on OLED\n"
        "• Turn buzzer ON\n"
        "When path is clear (OUT = HIGH):\n"
        "• Display 'SAFE' on OLED\n"
        "• Turn buzzer OFF",
    requiredComponents: ["OLED DISPLAY", "IR SENSOR", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP                — initialize the program\n"
        "2. PIN 18 INPUT         — set GPIO 18 as input (IR OUT)\n"
        "3. PIN 26 OUTPUT        — set GPIO 26 as output (Buzzer)\n"
        "4. BEGIN OLED           — initialize OLED display\n"
        "5. LOOP                 — repeat forever\n"
        "6. READ IR OUT          — read IR sensor state\n"
        "7. CLEAR DISPLAY        — clear screen buffer\n"
        "8. IF IR LOW            — check if object detected (too close)\n"
        "9. PRINT STOP           — show 'STOP' warning\n"
        "10. BUZZER ON           — sound the alarm\n"
        "11. ELSE                — path is clear\n"
        "12. PRINT SAFE          — show 'SAFE' message\n"
        "13. BUZZER OFF          — silence the buzzer\n"
        "14. END IF              — close the if statement\n"
        "15. DISPLAY             — update OLED screen\n"
        "16. DELAY 200           — short delay for responsiveness\n\n"
        "This creates a visual and audio warning system for parking safety.",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 26 OUTPUT",
      "BEGIN OLED",
      "LOOP",
      "READ IR OUT",
      "CLEAR DISPLAY",
      "IF IR LOW",
      "PRINT STOP",
      "BUZZER ON",
      "ELSE",
      "PRINT SAFE",
      "BUZZER OFF",
      "END IF",
      "DISPLAY",
      "DELAY 200",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED Display (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED Display (GND)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED Display (SDA)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED Display (SCL)",
      ),
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR Sensor (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR Sensor (GND)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 18 → IR Sensor (OUT)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 550,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 41 (Index 40) — OLED Stage 3 Level 1: Debug the Circuit
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 41,
    title: "Debug the Circuit",
    description:
        "⚠️ DEBUGGING CHALLENGE ⚠️\n\n"
        "This circuit has 3 common wiring mistakes. Find and fix them:\n\n"
        "❌ MISTAKE 1: OLED SDA and SCL pins are swapped\n"
        "❌ MISTAKE 2: LDR DO connected to wrong GPIO pin\n"
        "❌ MISTAKE 3: IR OUT connected to wrong GPIO pin\n\n"
        "🔧 CORRECT CONNECTIONS SHOULD BE:\n"
        "• OLED: SDA → GPIO 21, SCL → GPIO 22\n"
        "• LDR: DO → GPIO 18 (for digital reading)\n"
        "• IR: OUT → GPIO 25 (for distance detection)\n\n"
        "Wire all components correctly to complete this debugging challenge!",
    requiredComponents: ["LDR SENSOR", "IR SENSOR", "BUZZER", "OLED DISPLAY"],
    blockCodeDescription:
        "The block code is correct. Focus on fixing the circuit wiring only.\n\n"
        "Common I2C mistakes:\n"
        "• Swapping SDA and SCL will prevent I2C communication\n"
        "• Wrong sensor GPIO pins will read incorrect values",
    requiredBlocks: [
      "SETUP",
      "PIN 18 INPUT",
      "PIN 25 INPUT",
      "PIN 26 OUTPUT",
      "BEGIN OLED",
      "LOOP",
      "READ LDR DO",
      "READ IR OUT",
      "CLEAR DISPLAY",
      "IF DO LOW",
      "PRINT DAY",
      "ELSE",
      "PRINT NIGHT",
      "END IF",
      "IF IR LOW",
      "PRINT STOP",
      "BUZZER ON",
      "DELAY 200",
      "BUZZER OFF",
      "ELSE",
      "PRINT SAFE",
      "END IF",
      "DISPLAY",
      "DELAY 500",
      "END LOOP",
    ],
    requiredConnections: [
      // LDR Sensor connections
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "LDR SENSOR",
        terminal: "VCC",
        description: "3V3 → LDR VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "LDR SENSOR",
        terminal: "GND",
        description: "GND → LDR GND",
      ),
      RequiredConnection(
        esp32Pin: "34",
        componentName: "LDR SENSOR",
        terminal: "OUT",
        description: "GPIO 34 → LDR OUT",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "LDR SENSOR",
        terminal: "DO",
        description: "GPIO 18 → LDR DO (commonly mistaken with IR pin)",
      ),
      // IR Sensor connections
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "IR SENSOR",
        terminal: "VCC",
        description: "3V3 → IR VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "IR SENSOR",
        terminal: "GND",
        description: "GND → IR GND",
      ),
      RequiredConnection(
        esp32Pin: "25",
        componentName: "IR SENSOR",
        terminal: "OUT",
        description: "GPIO 25 → IR OUT (commonly mistaken with LDR DO pin)",
      ),
      // Buzzer connections
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
      // OLED Display connections (SDA and SCL commonly swapped!)
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA (commonly swapped with SCL)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL (commonly swapped with SDA)",
      ),
    ],
    reward: 700,
    skipBlockCode: true, // Skip block code screen, circuit-only challenge
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 42 (Index 41) — Ultrasonic Sensor Stage 1 Level 2: Reading Ultrasonic Sensor
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 42,
    title: "Reading Ultrasonic Sensor",
    description:
        "Connect the HC-SR04 ultrasonic sensor to the ESP32 and measure distance using high-frequency sound waves.\n\n"
        "HC-SR04 Sensor connections:\n"
        "• VCC   →  3V3  (power supply)\n"
        "• GND   →  GND  (ground reference)\n"
        "• TRIG  →  GPIO 5  (trigger pulse output from ESP32)\n"
        "• ECHO  →  GPIO 18 (echo pulse input to ESP32)\n\n"
        "How it works:\n"
        "1. Send a 10 µs HIGH pulse on TRIG to emit eight 40 kHz ultrasonic bursts.\n"
        "2. The sensor sets ECHO pin HIGH while waiting for the sound echo to return.\n"
        "3. Read the ECHO duration using pulseIn(18, HIGH).\n"
        "4. Calculate distance: distance (cm) = duration (µs) ÷ 58.",
    requiredComponents: ["HC-SR04 SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialise the program\n"
        "2. PIN 5 OUTPUT — set GPIO 5 as trigger output\n"
        "3. PIN 18 INPUT — set GPIO 18 as echo input\n"
        "4. LOOP — starts repeating section\n"
        "5. TRIGGER ULTRASONIC — send 10 µs trigger pulse on GPIO 5\n"
        "6. READ DISTANCE — measure echo pulse duration on GPIO 18\n"
        "7. SERIAL PRINT DISTANCE — print distance in cm\n"
        "8. DELAY 100 — sensor recovery delay",
    requiredBlocks: [
      "SETUP",
      "PIN 5 OUTPUT",
      "PIN 18 INPUT",
      "LOOP",
      "TRIGGER ULTRASONIC",
      "READ DISTANCE",
      "SERIAL PRINT DISTANCE",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HC-SR04 SENSOR",
        terminal: "VCC",
        description: "3V3 → HC-SR04 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HC-SR04 SENSOR",
        terminal: "GND",
        description: "GND → HC-SR04 GND",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "HC-SR04 SENSOR",
        terminal: "TRIG",
        description: "GPIO 5 → HC-SR04 TRIG",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "HC-SR04 SENSOR",
        terminal: "ECHO",
        description: "GPIO 18 → HC-SR04 ECHO",
      ),
    ],
    reward: 500,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 43 (Index 42) — Ultrasonic Sensor Stage 2 Level 1: Parking Distance Alarm
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 43,
    title: "Parking Distance Alarm",
    description:
        "Build an intelligent car reverse parking distance alarm system using an HC-SR04 ultrasonic sensor, a 128×64 OLED display, and a buzzer.\n\n"
        "HC-SR04 Sensor connections:\n"
        "• VCC   →  3V3  (power supply)\n"
        "• GND   →  GND  (ground reference)\n"
        "• TRIG  →  GPIO 5  (trigger pulse output from ESP32)\n"
        "• ECHO  →  GPIO 18 (echo pulse input to ESP32)\n\n"
        "OLED Display connections (I2C):\n"
        "• VCC   →  3V3  (power supply)\n"
        "• GND   →  GND  (ground reference)\n"
        "• SDA   →  GPIO 21 (I2C data line)\n"
        "• SCL   →  GPIO 22 (I2C clock line)\n\n"
        "Buzzer connections:\n"
        "• (+)   →  GPIO 26 (alarm output pin)\n"
        "• (−)   →  GND  (ground reference)\n\n"
        "How it works:\n"
        "1. Send a 10 µs pulse on TRIG to measure distance with HC-SR04.\n"
        "2. Display the live distance in cm on the OLED display screen.\n"
        "3. When the car reaches 30 cm or closer (distance <= 30 cm):\n"
        "   • Display 'STOP' in large warning text on the OLED screen\n"
        "   • Sound the buzzer alarm (GPIO 26 HIGH)\n"
        "4. Otherwise (distance > 30 cm):\n"
        "   • Display 'SAFE' on the OLED screen and silence the buzzer (GPIO 26 LOW).",
    requiredComponents: ["HC-SR04 SENSOR", "OLED DISPLAY", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialise the program\n"
        "2. PIN 5 OUTPUT — set GPIO 5 as trigger output\n"
        "3. PIN 18 INPUT — set GPIO 18 as echo input\n"
        "4. PIN 26 OUTPUT — set GPIO 26 as buzzer output\n"
        "5. BEGIN OLED — initialise I2C OLED display\n"
        "6. LOOP — starts repeating section\n"
        "7. TRIGGER ULTRASONIC — emit 10 µs ultrasonic burst\n"
        "8. READ DISTANCE — measure echo time and compute distance\n"
        "9. CLEAR DISPLAY — clear screen buffer\n"
        "10. OLED PRINT DISTANCE — display current distance in cm\n"
        "11. IF DISTANCE <= 30 — check if car is within 30 cm of obstacle\n"
        "12. PRINT STOP — show 'STOP' warning on OLED\n"
        "13. BUZZER ON — sound the alarm buzzer\n"
        "14. ELSE — otherwise distance is safe\n"
        "15. PRINT SAFE — show 'SAFE' status on OLED\n"
        "16. BUZZER OFF — silence the buzzer\n"
        "17. END IF — closes the if/else block\n"
        "18. DISPLAY — update OLED screen\n"
        "19. DELAY 100 — delay for sensor stability",
    requiredBlocks: [
      "SETUP",
      "PIN 5 OUTPUT",
      "PIN 18 INPUT",
      "PIN 26 OUTPUT",
      "BEGIN OLED",
      "LOOP",
      "TRIGGER ULTRASONIC",
      "READ DISTANCE",
      "CLEAR DISPLAY",
      "OLED PRINT DISTANCE",
      "IF DISTANCE <= 30",
      "PRINT STOP",
      "BUZZER ON",
      "ELSE",
      "PRINT SAFE",
      "BUZZER OFF",
      "END IF",
      "DISPLAY",
      "DELAY 100",
    ],
    requiredConnections: [
      // ── HC-SR04 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HC-SR04 SENSOR",
        terminal: "VCC",
        description: "3V3 → HC-SR04 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HC-SR04 SENSOR",
        terminal: "GND",
        description: "GND → HC-SR04 GND",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "HC-SR04 SENSOR",
        terminal: "TRIG",
        description: "GPIO 5 → HC-SR04 TRIG",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "HC-SR04 SENSOR",
        terminal: "ECHO",
        description: "GPIO 18 → HC-SR04 ECHO",
      ),
      // ── OLED Display (I2C) ─────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
      // ── Buzzer ────────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 600,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 44 (Index 43) — Ultrasonic Sensor Stage 2 Level 2: Conveyor Belt Object Counter
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 44,
    title: "Conveyor Belt Object Counter",
    description:
        "Build an automated industrial conveyor belt object counter using an HC-SR04 ultrasonic sensor and an I2C OLED display (128×64).\n\n"
        "HC-SR04 Sensor connections:\n"
        "• VCC   →  3V3  (power supply)\n"
        "• GND   →  GND  (ground reference)\n"
        "• TRIG  →  GPIO 5  (trigger pulse output from ESP32)\n"
        "• ECHO  →  GPIO 18 (echo pulse input to ESP32)\n\n"
        "OLED Display connections (I2C SSD1306):\n"
        "• VCC   →  3V3  (power supply)\n"
        "• GND   →  GND  (ground reference)\n"
        "• SDA   →  GPIO 21 (I2C data line)\n"
        "• SCL   →  GPIO 22 (I2C clock line)\n\n"
        "How it works:\n"
        "1. The HC-SR04 sensor is mounted overhead facing downwards onto the conveyor belt.\n"
        "2. When no parcel is passing, the sensor measures the empty belt distance (~35 cm).\n"
        "3. When a parcel moves along the conveyor belt under the sensor, the measured distance drops below 20 cm (distance < 20).\n"
        "4. The ESP32 detects the object, increments the tally count, and displays the live total count and distance on the 128×64 OLED screen buffer.",
    requiredComponents: ["HC-SR04 SENSOR", "OLED DISPLAY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP — initialise the program\n"
        "2. PIN 5 OUTPUT — configure GPIO 5 as ultrasonic trigger output\n"
        "3. PIN 18 INPUT — configure GPIO 18 as ultrasonic echo input\n"
        "4. BEGIN OLED — initialise I2C OLED display at 0x3C\n"
        "5. LOOP — starts repeating section\n"
        "6. TRIGGER ULTRASONIC — emit 10 µs ultrasonic burst\n"
        "7. READ DISTANCE — measure echo pulse and compute distance in cm\n"
        "8. CLEAR DISPLAY — clear OLED screen buffer\n"
        "9. IF DISTANCE < 20 — check if object passes under sensor\n"
        "10. INCREMENT COUNT — increment objectCount tally\n"
        "11. END IF — closes the if block\n"
        "12. OLED PRINT COUNT — display current object count\n"
        "13. DISPLAY — update OLED screen\n"
        "14. DELAY 200 — debounce delay between readings",
    requiredBlocks: [
      "SETUP",
      "PIN 5 OUTPUT",
      "PIN 18 INPUT",
      "BEGIN OLED",
      "LOOP",
      "TRIGGER ULTRASONIC",
      "READ DISTANCE",
      "CLEAR DISPLAY",
      "IF DISTANCE < 20",
      "INCREMENT COUNT",
      "END IF",
      "OLED PRINT COUNT",
      "DISPLAY",
      "DELAY 200",
    ],
    requiredConnections: [
      // ── HC-SR04 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HC-SR04 SENSOR",
        terminal: "VCC",
        description: "3V3 → HC-SR04 VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HC-SR04 SENSOR",
        terminal: "GND",
        description: "GND → HC-SR04 GND",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "HC-SR04 SENSOR",
        terminal: "TRIG",
        description: "GPIO 5 → HC-SR04 TRIG",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "HC-SR04 SENSOR",
        terminal: "ECHO",
        description: "GPIO 18 → HC-SR04 ECHO",
      ),
      // ── OLED Display (I2C) ─────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL",
      ),
    ],
    reward: 650,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 45 (Index 44) — Ultrasonic Sensor Stage 3 Level 1: Debug: Object Counter
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 45,
    title: "Debug: Object Counter",
    skipBlockCode: true, // Circuit-only debugging challenge: skips block code
    description:
        "⚠️ DEBUGGING CHALLENGE ⚠️\n\n"
        "The automated factory object counter is failing to count parcels passing on the conveyor belt due to multiple incorrect wire connections!\n\n"
        "Find and fix the 3 wiring bugs in the circuit:\n\n"
        "❌ MISTAKE 1: HC-SR04 TRIG & ECHO pins are swapped!\n"
        "• TRIG is currently on GPIO 18, and ECHO is on GPIO 5.\n"
        "• FIX: Swap them! Connect TRIG to GPIO 5 (trigger output) and ECHO to GPIO 18 (echo pulse input).\n\n"
        "❌ MISTAKE 2: OLED I2C SDA & SCL lines are crossed!\n"
        "• OLED SDA is connected to GPIO 22 and SCL is on GPIO 21.\n"
        "• FIX: Connect SDA to GPIO 21 and SCL to GPIO 22.\n\n"
        "❌ MISTAKE 3: HC-SR04 VCC is wired to GPIO 34!\n"
        "• GPIO 34 is an input-only ADC pin — it cannot supply 3.3V power to the ultrasonic sensor!\n"
        "• FIX: Move HC-SR04 VCC to the 3V3 power rail.\n\n"
        "🔧 How to fix:\n"
        "1. Tap each red/wrong wire and delete it.\n"
        "2. Wire the correct connections between ESP32, HC-SR04 sensor, and OLED display.\n"
        "3. Tap 'Run Simulation' to test your debugged object counter live on the conveyor belt!",
    requiredComponents: ["HC-SR04 SENSOR", "OLED DISPLAY"],
    requiredBlocks: [],
    requiredConnections: [
      // ── HC-SR04 Sensor (Corrected) ──────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HC-SR04 SENSOR",
        terminal: "VCC",
        description: "3V3 → HC-SR04 VCC (power supply)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HC-SR04 SENSOR",
        terminal: "GND",
        description: "GND → HC-SR04 GND (ground reference)",
      ),
      RequiredConnection(
        esp32Pin: "5",
        componentName: "HC-SR04 SENSOR",
        terminal: "TRIG",
        description: "GPIO 5 → HC-SR04 TRIG (10 µs trigger pulse output)",
      ),
      RequiredConnection(
        esp32Pin: "18",
        componentName: "HC-SR04 SENSOR",
        terminal: "ECHO",
        description: "GPIO 18 → HC-SR04 ECHO (echo return duration input)",
      ),
      // ── OLED Display (Corrected I2C) ────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "OLED DISPLAY",
        terminal: "VCC",
        description: "3V3 → OLED VCC (power supply)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "OLED DISPLAY",
        terminal: "GND",
        description: "GND → OLED GND (ground reference)",
      ),
      RequiredConnection(
        esp32Pin: "21",
        componentName: "OLED DISPLAY",
        terminal: "SDA",
        description: "GPIO 21 → OLED SDA (I2C serial data line)",
      ),
      RequiredConnection(
        esp32Pin: "22",
        componentName: "OLED DISPLAY",
        terminal: "SCL",
        description: "GPIO 22 → OLED SCL (I2C serial clock line)",
      ),
    ],
    reward: 700,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 46 (Index 45) — Actuators Stage 1 Level 2: Relay Controlled DC Motor
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 46,
    title: "Relay Controlled DC Motor",
    description:
        "Control a high-current DC motor using an electromagnetic relay module.\n\n"
        "Component connections:\n\n"
        "Relay Module (Control side):\n"
        "• VCC  →  3V3 (logic supply)\n"
        "• GND  →  GND (logic ground)\n"
        "• IN   →  GPIO 26 (relay control signal)\n\n"
        "Relay & Motor Power Loop (Switched side):\n"
        "• COM  →  Battery (+)\n"
        "• NO   →  BO Motor (+)\n"
        "• Battery (−)  →  BO Motor (−)\n"
        "• Battery (−)  →  GND (Common Ground)\n\n"
        "Logic:\n"
        "When GPIO 26 is HIGH, the relay coil energizes, pulling the armature to NO. "
        "This closes the battery circuit and spins the DC motor. "
        "When GPIO 26 is LOW, the relay opens, turning the motor OFF.",
    requiredComponents: ["RELAY", "BO MOTOR", "BATTERY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP           — initialize the program\n"
        "2. PIN 26 OUTPUT   — configure GPIO 26 as output (Relay IN)\n"
        "3. LOOP            — repeat forever\n"
        "4. GPIO 26 HIGH    — energize relay (turns DC motor ON)\n"
        "5. DELAY 3000      — keep motor spinning for 3 seconds\n"
        "6. GPIO 26 LOW     — de-energize relay (turns DC motor OFF)\n"
        "7. DELAY 3000      — keep motor stopped for 3 seconds",
    requiredBlocks: [
      "SETUP",
      "PIN 26 OUTPUT",
      "LOOP",
      "GPIO 26 HIGH",
      "DELAY 3000",
      "GPIO 26 LOW",
      "DELAY 3000",
    ],
    requiredConnections: [
      // ── Relay Control ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "RELAY",
        terminal: "IN",
        description: "GPIO 26 → Relay (IN)",
      ),
      // ── Battery to Relay COM ──────────────────────────────────────
      RequiredConnection(
        fromComponentName: "BATTERY",
        fromTerminal: "+",
        componentName: "RELAY",
        terminal: "COM",
        description: "Battery (+) → Relay (COM)",
      ),
      // ── Relay NO to BO Motor (+) ──────────────────────────────────
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "BO MOTOR",
        terminal: "PLUS",
        description: "Relay (NO) → BO Motor (+)",
      ),
      // ── BO Motor (−) to Battery (−) ───────────────────────────────
      RequiredConnection(
        fromComponentName: "BO MOTOR",
        fromTerminal: "MINUS",
        componentName: "BATTERY",
        terminal: "-",
        description: "BO Motor (−) → Battery (−)",
      ),
      // ── Common Ground ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BATTERY",
        terminal: "-",
        description: "GND → Battery (−) (Common Ground)",
      ),
    ],
    reward: 500,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 47 (Index 46) — Actuators Stage 2 Level 2: Servo Motor 0° to 90° Sweep
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 47,
    title: "Servo Motor 0° to 90° Sweep",
    description:
        "Connect an SG90 servo motor to the ESP32 and command its horn to sweep from 0° to 90°.\n\n"
        "Component connections:\n\n"
        "Servo Motor:\n"
        "• VCC  →  3V3 (or VIN/5V)\n"
        "• GND  →  GND\n"
        "• SIG  →  GPIO 13 (PWM signal line)\n\n"
        "Logic:\n"
        "The ESP32 outputs 50 Hz PWM pulses on GPIO 13. "
        "A 1.0 ms pulse rotates the horn to 0°. "
        "After waiting 1 second, a 1.5 ms pulse rotates the horn to 90°. "
        "The cycle repeats continuously.",
    requiredComponents: ["SERVO"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP             — initialize the program\n"
        "2. SERVO ATTACH 13   — attach servo control to GPIO 13\n"
        "3. LOOP              — repeat forever\n"
        "4. SERVO WRITE 0     — command servo shaft to 0°\n"
        "5. DELAY             — wait 1 second (1000 ms)\n"
        "6. SERVO WRITE 90    — command servo shaft to 90°\n"
        "7. DELAY             — wait 1 second (1000 ms)",
    requiredBlocks: [
      "SETUP",
      "SERVO ATTACH 13",
      "LOOP",
      "SERVO WRITE 0",
      "DELAY",
      "SERVO WRITE 90",
      "DELAY",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "SERVO",
        terminal: "VCC",
        description: "3V3 → Servo (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "SERVO",
        terminal: "GND",
        description: "GND → Servo (GND)",
      ),
      RequiredConnection(
        esp32Pin: "13",
        componentName: "SERVO",
        terminal: "SIG",
        description: "GPIO 13 → Servo (SIG)",
      ),
    ],
    reward: 500,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 48 (Index 47) — Actuators Stage 3 Level 2: L298N Bidirectional Motor Control
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 48,
    title: "L298N Bidirectional Motor Control",
    description:
        "Wire an L298N dual H-bridge motor driver to the ESP32 and spin a DC motor in clockwise "
        "and anti-clockwise directions for 5 seconds each.\n\n"
        "Component connections:\n\n"
        "L298N Logic Connections:\n"
        "• IN1  →  GPIO 26 (Direction bit 1)\n"
        "• IN2  →  GPIO 27 (Direction bit 2)\n"
        "• ENA  →  GPIO 14 (Speed enable pin)\n"
        "• GND  →  GND (Shared ground reference)\n\n"
        "L298N Power & Motor Connections:\n"
        "• 12V  →  Battery (+)\n"
        "• GND  →  Battery (−)\n"
        "• OUT1 →  BO Motor (+)\n"
        "• OUT2 →  BO Motor (−)\n"
        "• Battery (−) → GND (Common Ground)\n\n"
        "Logic:\n"
        "• Clockwise for 5s: ENA = HIGH, IN1 = HIGH, IN2 = LOW, delay 5000 ms\n"
        "• Anti-clockwise for 5s: ENA = HIGH, IN1 = LOW, IN2 = HIGH, delay 5000 ms\n"
        "• Stop: IN1 = LOW, IN2 = LOW, delay 1000 ms",
    requiredComponents: ["L298N MOTOR DRIVER", "BO MOTOR", "BATTERY"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP           — initialize the program\n"
        "2. PIN 14 OUTPUT   — configure ENA as output\n"
        "3. PIN 26 OUTPUT   — configure IN1 as output\n"
        "4. PIN 27 OUTPUT   — configure IN2 as output\n"
        "5. LOOP            — repeat forever\n"
        "6. GPIO 14 HIGH    — enable motor driver (ENA HIGH)\n"
        "7. GPIO 26 HIGH    — IN1 HIGH (forward direction)\n"
        "8. GPIO 27 LOW     — IN2 LOW\n"
        "9. DELAY 5000      — spin clockwise for 5 seconds\n"
        "10. GPIO 26 LOW    — IN1 LOW (reverse direction)\n"
        "11. GPIO 27 HIGH   — IN2 HIGH\n"
        "12. DELAY 5000     — spin anti-clockwise for 5 seconds\n"
        "13. GPIO 27 LOW    — IN2 LOW (brake/stop motor)\n"
        "14. DELAY          — wait 1 second before restarting cycle",
    requiredBlocks: [
      "SETUP",
      "PIN 14 OUTPUT",
      "PIN 26 OUTPUT",
      "PIN 27 OUTPUT",
      "LOOP",
      "GPIO 14 HIGH",
      "GPIO 26 HIGH",
      "GPIO 27 LOW",
      "DELAY 5000",
      "GPIO 26 LOW",
      "GPIO 27 HIGH",
      "DELAY 5000",
      "GPIO 27 LOW",
      "DELAY",
    ],
    requiredConnections: [
      // ── L298N Control Signals ─────────────────────────────────────
      RequiredConnection(
        esp32Pin: "14",
        componentName: "L298N MOTOR DRIVER",
        terminal: "ENA",
        description: "GPIO 14 → L298N (ENA)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "L298N MOTOR DRIVER",
        terminal: "IN1",
        description: "GPIO 26 → L298N (IN1)",
      ),
      RequiredConnection(
        esp32Pin: "27",
        componentName: "L298N MOTOR DRIVER",
        terminal: "IN2",
        description: "GPIO 27 → L298N (IN2)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "L298N MOTOR DRIVER",
        terminal: "GND",
        description: "GND → L298N (GND)",
      ),
      // ── Battery to L298N Power ────────────────────────────────────
      RequiredConnection(
        fromComponentName: "BATTERY",
        fromTerminal: "+",
        componentName: "L298N MOTOR DRIVER",
        terminal: "12V",
        description: "Battery (+) → L298N (12V)",
      ),
      RequiredConnection(
        fromComponentName: "BATTERY",
        fromTerminal: "-",
        componentName: "L298N MOTOR DRIVER",
        terminal: "GND",
        description: "Battery (−) → L298N (GND)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BATTERY",
        terminal: "-",
        description: "GND → Battery (−) (Common Ground)",
      ),
      // ── L298N to BO Motor ─────────────────────────────────────────
      RequiredConnection(
        fromComponentName: "L298N MOTOR DRIVER",
        fromTerminal: "OUT1",
        componentName: "BO MOTOR",
        terminal: "PLUS",
        description: "L298N (OUT1) → BO Motor (+)",
      ),
      RequiredConnection(
        fromComponentName: "L298N MOTOR DRIVER",
        fromTerminal: "OUT2",
        componentName: "BO MOTOR",
        terminal: "MINUS",
        description: "L298N (OUT2) → BO Motor (−)",
      ),
    ],
    reward: 500,
  ),

  // ── LEVEL 49 ─ Reading Temperature Sensor ─────────────────────────────────
  LevelModel(
    level: 49,
    title: "Reading Temperature Sensor",
    description:
        "Connect the DHT11 digital temperature sensor to the ESP32 and read real-time ambient temperature values.\n\n"
        "Component connections:\n\n"
        "DHT11 Sensor:\n"
        "• VCC   →  3V3 (3.3V logic supply)\n"
        "• GND   →  GND (system ground)\n"
        "• DATA  →  GPIO 4 (single-bus bidirectional data signal)\n\n"
        "Logic:\n"
        "The ESP32 queries the DHT11 sensor via the 1-Wire communication protocol. "
        "The sensor returns a 40-bit frame containing temperature and humidity values. "
        "The ESP32 reads the packet, validates the checksum, and prints the temperature in °C.",
    requiredComponents: ["DHT11 MODULE"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP             — initialize the program\n"
        "2. PIN 4 INPUT       — configure GPIO 4 for 1-Wire sensor bus\n"
        "3. LOOP              — repeat forever\n"
        "4. READ TEMPERATURE  — request and decode 40-bit frame from DHT11\n"
        "5. SERIAL PRINT TEMP — output ambient temperature value to serial monitor\n"
        "6. DELAY 1000        — wait 1 second between consecutive readings",
    requiredBlocks: [
      "SETUP",
      "PIN 4 INPUT",
      "LOOP",
      "READ TEMPERATURE",
      "SERIAL PRINT TEMP",
      "DELAY 1000",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "GPIO 4 → DHT11 (DATA)",
      ),
    ],
    reward: 300,
  ),

  // ── LEVEL 50 ─ Overheating Alarm ──────────────────────────────────────────
  LevelModel(
    level: 50,
    title: "Overheating Alarm",
    description:
        "Build an automated thermal early warning alarm. When ambient temperature exceeds the 35 °C safety threshold, trigger the buzzer alert!\n\n"
        "Component connections:\n\n"
        "DHT11 Temperature Sensor:\n"
        "• VCC   →  3V3\n"
        "• GND   →  GND\n"
        "• DATA  →  GPIO 4\n\n"
        "Piezo Buzzer:\n"
        "• (+)   →  GPIO 26 (buzzer signal)\n"
        "• (−)   →  GND\n\n"
        "Logic:\n"
        "The ESP32 continuously reads the temperature from the DHT11 sensor. "
        "If the temperature rises above 35 °C, the buzzer is turned ON (GPIO 26 HIGH). "
        "Otherwise, when temperature is 35 °C or below, the buzzer remains OFF (GPIO 26 LOW).",
    requiredComponents: ["DHT11 MODULE", "BUZZER"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP             — initialize the program\n"
        "2. PIN 4 INPUT       — configure GPIO 4 as DHT11 sensor input\n"
        "3. PIN 26 OUTPUT     — configure GPIO 26 as buzzer output\n"
        "4. LOOP              — repeat forever\n"
        "5. READ TEMPERATURE  — fetch current temperature value\n"
        "6. IF TEMP > 35      — check if temperature exceeds safety threshold\n"
        "7. GPIO 26 HIGH      — sound buzzer alarm\n"
        "8. ELSE              — otherwise (safe temperature)\n"
        "9. GPIO 26 LOW       — silence buzzer\n"
        "10. END IF           — close conditional block\n"
        "11. DELAY 500        — delay 500ms for stable sampling",
    requiredBlocks: [
      "SETUP",
      "PIN 4 INPUT",
      "PIN 26 OUTPUT",
      "LOOP",
      "READ TEMPERATURE",
      "IF TEMP > 35",
      "GPIO 26 HIGH",
      "ELSE",
      "GPIO 26 LOW",
      "END IF",
      "DELAY 500",
    ],
    requiredConnections: [
      // ── DHT11 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "GPIO 4 → DHT11 (DATA)",
      ),
      // ── Buzzer ───────────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 400,
  ),

  // ── LEVEL 51 ─ Automatic Cooling Fan ──────────────────────────────────────
  LevelModel(
    level: 51,
    title: "Automatic Cooling Fan",
    description:
        "Build an intelligent climate control system that turns on a cooling fan when temperature rises above 30 °C, and turns it off when temperature cools down.\n\n"
        "Component connections:\n\n"
        "DHT11 Sensor:\n"
        "• VCC   →  3V3\n"
        "• GND   →  GND\n"
        "• DATA  →  GPIO 4\n\n"
        "Relay Module (Control side):\n"
        "• VCC   →  3V3\n"
        "• GND   →  GND\n"
        "• IN    →  GPIO 23\n\n"
        "Cooling Fan & Battery Power Loop:\n"
        "• Battery (+)  →  Relay (COM)\n"
        "• Relay (NO)   →  BO Motor (+)\n"
        "• Battery (−)  →  BO Motor (−)\n"
        "• Battery (−)  →  GND (Common Ground)\n\n"
        "Logic:\n"
        "When temperature rises above 30 °C, GPIO 23 goes HIGH to energize the relay, closing the battery circuit and turning on the cooling fan. "
        "When the fan cools the system to ≤ 30 °C, GPIO 23 goes LOW to turn the fan OFF.",
    requiredComponents: ["DHT11 MODULE", "RELAY", "BATTERY", "BO MOTOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP             — initialize the program\n"
        "2. PIN 4 INPUT       — configure GPIO 4 as DHT11 input\n"
        "3. PIN 23 OUTPUT     — configure GPIO 23 as relay output\n"
        "4. LOOP              — repeat forever\n"
        "5. READ TEMPERATURE  — read current temperature\n"
        "6. IF TEMP > 30      — check if cooling is required\n"
        "7. GPIO 23 HIGH      — turn relay ON → fan spins\n"
        "8. ELSE              — otherwise (safe temperature)\n"
        "9. GPIO 23 LOW       — turn relay OFF → fan stops\n"
        "10. END IF           — close conditional block\n"
        "11. DELAY 1000       — wait 1 second for temperature stabilization",
    requiredBlocks: [
      "SETUP",
      "PIN 4 INPUT",
      "PIN 23 OUTPUT",
      "LOOP",
      "READ TEMPERATURE",
      "IF TEMP > 30",
      "GPIO 23 HIGH",
      "ELSE",
      "GPIO 23 LOW",
      "END IF",
      "DELAY 1000",
    ],
    requiredConnections: [
      // ── DHT11 Sensor ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "GPIO 4 → DHT11 (DATA)",
      ),
      // ── Relay Control ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "RELAY",
        terminal: "VCC",
        description: "3V3 → Relay (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "RELAY",
        terminal: "GND",
        description: "GND → Relay (GND)",
      ),
      RequiredConnection(
        esp32Pin: "23",
        componentName: "RELAY",
        terminal: "IN",
        description: "GPIO 23 → Relay (IN)",
      ),
      // ── Battery to Relay COM ──────────────────────────────────────
      RequiredConnection(
        fromComponentName: "BATTERY",
        fromTerminal: "+",
        componentName: "RELAY",
        terminal: "COM",
        description: "Battery (+) → Relay (COM)",
      ),
      // ── Relay NO to BO Motor (+) ──────────────────────────────────
      RequiredConnection(
        fromComponentName: "RELAY",
        fromTerminal: "NO",
        componentName: "BO MOTOR",
        terminal: "PLUS",
        description: "Relay (NO) → BO Motor (+)",
      ),
      // ── Motor (−) to Battery (−) ──────────────────────────────────
      RequiredConnection(
        fromComponentName: "BATTERY",
        fromTerminal: "-",
        componentName: "BO MOTOR",
        terminal: "MINUS",
        description: "Battery (−) → BO Motor (−)",
      ),
      // ── Common Ground ─────────────────────────────────────────────
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BATTERY",
        terminal: "-",
        description: "GND → Battery (−) (Common Ground)",
      ),
    ],
    reward: 500,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 52 (Index 51) — Temperature Sensor Stage 3 Level 1: Debug: Temperature Alarm
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 52,
    title: "Debug: Temperature Alarm",
    skipBlockCode: true, // Circuit-only debugging challenge: skips block code
    description:
        "⚠️ DEBUGGING CHALLENGE ⚠️\n\n"
        "An overheating alarm monitoring a factory equipment rack failed to trigger during high thermal load! "
        "The circuit has two critical wiring bugs preventing the sensor from powering up and the buzzer from sounding.\n\n"
        "Find and fix the 2 wiring bugs:\n\n"
        "❌ MISTAKE 1: DHT11 VCC is wired to GPIO 15!\n"
        "• GPIO 15 is a standard digital logic pin, not a steady 3.3V power source.\n"
        "• FIX: Disconnect VCC from GPIO 15 and wire it directly to 3V3 power.\n\n"
        "❌ MISTAKE 2: Buzzer polarity is reversed!\n"
        "• Buzzer (+) is connected to GND and (−) is connected to GPIO 26.\n"
        "• FIX: Reverse the connections! Wire Buzzer (+) to GPIO 26 and Buzzer (−) to GND.\n\n"
        "🔧 How to fix:\n"
        "1. Tap each red/wrong wire to delete it.\n"
        "2. Wire DHT11 VCC to ESP32 3V3.\n"
        "3. Wire Buzzer (+) to GPIO 26 and Buzzer (−) to GND.\n"
        "4. Tap 'Run Simulation' to test your debugged overheating alarm live!",
    requiredComponents: ["DHT11 MODULE", "BUZZER"],
    requiredBlocks: [],
    requiredConnections: [
      // ── DHT11 Sensor (Corrected) ──────────────────────────────────
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "DHT11 MODULE",
        terminal: "VCC",
        description: "3V3 → DHT11 (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "DHT11 MODULE",
        terminal: "GND",
        description: "GND → DHT11 (GND)",
      ),
      RequiredConnection(
        esp32Pin: "4",
        componentName: "DHT11 MODULE",
        terminal: "DATA",
        description: "GPIO 4 → DHT11 (DATA)",
      ),
      // ── Buzzer (Corrected) ───────────────────────────────────────
      RequiredConnection(
        esp32Pin: "26",
        componentName: "BUZZER",
        terminal: "+",
        description: "GPIO 26 → Buzzer (+)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "BUZZER",
        terminal: "-",
        description: "GND → Buzzer (−)",
      ),
    ],
    reward: 600,
  ),

  // ═══════════════════════════════════════════════════════════════════════════
  // Level 53 (Index 52) — Hall Effect Sensor Stage 1 Level 2: Connection of Hall Effect Sensor
  // ═══════════════════════════════════════════════════════════════════════════
  LevelModel(
    level: 53,
    title: "Connection of Hall Effect Sensor",
    description:
        "Connect an A3144 digital Hall Effect switch sensor to the ESP32 to detect magnetic field presence.\n\n"
        "Hall Effect Sensor connections:\n"
        "• VCC  →  3V3  (power supply)\n"
        "• GND  →  GND  (ground reference)\n"
        "• OUT  →  GPIO 26 (digital signal output)\n\n"
        "Digital Switch Operation:\n"
        "1. The A3144 is a DIGITAL switch (not an analog sensor) containing an internal Schmitt trigger comparator.\n"
        "2. When no magnet is near, the open-collector OUT pin remains HIGH (3.3V / Logic 1) via the pull-up resistor.\n"
        "3. When a South magnetic pole approaches, the digital switch trips: internal NPN transistor conducts, pulling OUT to LOW (0V / Logic 0).\n"
        "4. The ESP32 reads GPIO 26 using digitalRead() to sense magnet proximity.",
    requiredComponents: ["HALL EFFECT SENSOR"],
    blockCodeDescription:
        "Arrange the blocks in this order:\n\n"
        "1. SETUP               — initialize the program\n"
        "2. PIN 26 INPUT_PULLUP — configure GPIO 26 with internal pullup resistor\n"
        "3. LOOP                — repeat forever\n"
        "4. READ HALL SENSOR    — read digital state of GPIO 26\n"
        "5. SERIAL PRINT MAGNET — output detection status to serial monitor\n"
        "6. DELAY 100           — delay for stable sampling",
    requiredBlocks: [
      "SETUP",
      "PIN 26 INPUT_PULLUP",
      "LOOP",
      "READ HALL SENSOR",
      "SERIAL PRINT MAGNET",
      "DELAY 100",
    ],
    requiredConnections: [
      RequiredConnection(
        esp32Pin: "3V3",
        componentName: "HALL EFFECT SENSOR",
        terminal: "VCC",
        description: "3V3 → Hall Effect (VCC)",
      ),
      RequiredConnection(
        esp32Pin: "GND",
        componentName: "HALL EFFECT SENSOR",
        terminal: "GND",
        description: "GND → Hall Effect (GND)",
      ),
      RequiredConnection(
        esp32Pin: "26",
        componentName: "HALL EFFECT SENSOR",
        terminal: "OUT",
        description: "GPIO 26 → Hall Effect (OUT)",
      ),
    ],
    reward: 300,
  ),
];




