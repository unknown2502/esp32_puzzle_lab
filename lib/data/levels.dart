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
];
