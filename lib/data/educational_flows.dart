class ThinkQuestion {
  final String question;
  final List<String> choices;
  final int correctIndex;
  final String explanation;

  const ThinkQuestion({
    required this.question,
    required this.choices,
    required this.correctIndex,
    required this.explanation,
  });
}

class Prediction {
  final String question;
  final List<String> choices;
  final int correctIndex;
  final String explanation;

  const Prediction({
    required this.question,
    required this.choices,
    required this.correctIndex,
    required this.explanation,
  });
}

class EducationalFlow {
  final int levelIndex;
  final List<String> targetSequenceItems;
  final List<ThinkQuestion> thinkQuestions;
  final List<String> hints;
  final Prediction prediction;
  final String successExplanation;
  final String optionalChallengePrompt;
  final String optionalChallengeSuccessText;

  const EducationalFlow({
    required this.levelIndex,
    required this.targetSequenceItems,
    required this.thinkQuestions,
    required this.hints,
    required this.prediction,
    required this.successExplanation,
    required this.optionalChallengePrompt,
    required this.optionalChallengeSuccessText,
  });
}

const List<EducationalFlow> educationalFlows = [
  // --- LEVEL 1 (Blinking LED) ---
  EducationalFlow(
    levelIndex: 0,
    targetSequenceItems: ['LED ON', 'WAIT', 'LED OFF', 'WAIT', 'REPEAT'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What should happen first?',
        choices: ['A. LED ON', 'B. LED OFF', 'C. Wait'],
        correctIndex: 0,
        explanation: 'Good. The LED must turn ON first.',
      ),
      ThinkQuestion(
        question: 'The LED is ON. What should happen next?',
        choices: ['A. Turn it OFF immediately', 'B. Wait for some time', 'C. Restart'],
        correctIndex: 1,
        explanation: 'If we turn it OFF immediately, you won\'t see the blink. We need to keep it ON for some time.',
      ),
      ThinkQuestion(
        question: 'The LED has been ON for a while. What should happen now?',
        choices: ['A. Turn LED OFF', 'B. Turn LED ON again', 'C. Stop'],
        correctIndex: 0,
        explanation: 'Good. The LED must turn OFF next to complete the cycle.',
      ),
      ThinkQuestion(
        question: 'The LED is OFF. What should happen next?',
        choices: ['A. Wait', 'B. Turn it ON immediately', 'C. Stop'],
        correctIndex: 0,
        explanation: 'We wait so the LED stays OFF for a moment.',
      ),
    ],
    hints: [
      "Think about what the LED needs to do first.",
      "Remember the sequence you created: ON ➔ WAIT ➔ OFF ➔ WAIT.",
      "The LED needs to stay ON for some time before turning OFF.",
      "Which block can make the program wait?",
      "Try using the DELAY block.",
    ],
    prediction: Prediction(
      question: 'If the program is running, what will the LED do?',
      choices: [
        "A. Stay ON",
        "B. Stay OFF",
        "C. Turn ON and OFF repeatedly",
      ],
      correctIndex: 2,
      explanation: 'Correct! A blinking LED turns ON and OFF repeatedly.',
    ),
    successExplanation: 'The program repeatedly does four things:\n\n1. Turn LED ON\n2. Wait\n3. Turn LED OFF\n4. Wait\n\nThen it repeats.',
    optionalChallengePrompt: 'Can you make the LED blink more slowly?',
    optionalChallengeSuccessText: 'Great! You discovered that DELAY controls how long the LED stays ON or OFF.',
  ),

  // --- LEVEL 2 (Traffic Light) ---
  EducationalFlow(
    levelIndex: 1,
    targetSequenceItems: ['RED PHASE', 'YELLOW PHASE', 'GREEN PHASE', 'REPEAT'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What is the standard sequence of traffic lights?',
        choices: ['A. Red ➔ Yellow ➔ Green', 'B. Green ➔ Red ➔ Yellow', 'C. Yellow ➔ Green ➔ Red'],
        correctIndex: 0,
        explanation: 'Correct! The standard traffic light sequence cycles from Red to Yellow to Green.',
      ),
      ThinkQuestion(
        question: 'In the Red light phase, what should happen first?',
        choices: ['A. Turn Red LED ON', 'B. Turn Red LED OFF', 'C. Wait'],
        correctIndex: 0,
        explanation: 'Good. The Red LED must turn ON first to start its phase.',
      ),
      ThinkQuestion(
        question: 'The Red LED is ON. What must happen so drivers have time to stop?',
        choices: ['A. Turn Red LED OFF immediately', 'B. Wait for some time (delay)', 'C. Turn Yellow LED ON'],
        correctIndex: 1,
        explanation: 'Correct! Without a delay, the light would turn OFF too fast for drivers to see it.',
      ),
      ThinkQuestion(
        question: 'The Red LED has been ON for a while. What should happen before the Yellow phase starts?',
        choices: ['A. Turn Red LED OFF', 'B. Turn Yellow LED ON', 'C. Stop'],
        correctIndex: 0,
        explanation: 'Correct. We must turn the Red LED OFF before starting the next light.',
      ),
    ],
    hints: [
      "Think about the sequence of phases: Red ➔ Yellow ➔ Green.",
      "Remember to configure each pin as OUTPUT in the SETUP block.",
      "Inside the LOOP, each phase is: Turn ON ➔ Wait ➔ Turn OFF.",
      "Make sure you turn one LED OFF before turning the next one ON.",
      "Try snaps: RED HIGH ➔ DELAY ➔ RED LOW ➔ YELLOW HIGH ➔ DELAY...",
    ],
    prediction: Prediction(
      question: 'If the program runs, what will the traffic light do?',
      choices: [
        "A. Turn Red, Yellow, and Green ON all at the same time",
        "B. Cycle Red ➔ Yellow ➔ Green repeatedly in sequence",
        "C. Stay on Red forever",
      ],
      correctIndex: 1,
      explanation: 'Correct! The traffic light will cycle through Red, Yellow, and Green in sequence repeatedly.',
    ),
    successExplanation: 'The program repeatedly cycles through three phases:\n\n1. Red Light phase (ON ➔ Wait ➔ OFF)\n2. Yellow Light phase (ON ➔ Wait ➔ OFF)\n3. Green Light phase (ON ➔ Wait ➔ OFF)\n\nThen it repeats.',
    optionalChallengePrompt: 'Can you make the traffic light transition faster?',
    optionalChallengeSuccessText: 'Great! You discovered that DELAY controls how long each traffic light phase lasts.',
  ),

  // --- LEVEL 3 (Push Button LED) ---
  EducationalFlow(
    levelIndex: 2,
    targetSequenceItems: ['READ BUTTON', 'IF HIGH', 'LED ON', 'ELSE', 'LED OFF'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What does a push button do when pressed?',
        choices: ['A. Completes the circuit (HIGH/LOW)', 'B. Generates light', 'C. Delays the program'],
        correctIndex: 0,
        explanation: 'Correct! Pressing a button changes its state to HIGH or LOW by completing/breaking the circuit.',
      ),
      ThinkQuestion(
        question: 'To control an LED with a button, what should we check first?',
        choices: ['A. The state of the LED', 'B. If the button is pressed', 'C. The time'],
        correctIndex: 1,
        explanation: 'Good. We check if the button is pressed before acting on the LED.',
      ),
      ThinkQuestion(
        question: 'If the button is pressed, what action should we take?',
        choices: ['A. Turn LED ON', 'B. Turn LED OFF', 'C. Wait'],
        correctIndex: 0,
        explanation: 'Correct! The LED should turn ON while the button is pressed.',
      ),
      ThinkQuestion(
        question: 'What should happen if the button is NOT pressed (ELSE)?',
        choices: ['A. Turn LED ON', 'B. Turn LED OFF', 'C. Keep same state'],
        correctIndex: 1,
        explanation: 'Correct. When released, the LED should turn OFF.',
      ),
    ],
    hints: [
      "Use an IF block to check the button pin state.",
      "Button state HIGH means it is pressed.",
      "Put LED ON in the IF section.",
      "Put LED OFF in the ELSE section.",
      "Remember to configure both the button as INPUT and LED as OUTPUT.",
    ],
    prediction: Prediction(
      question: 'If the button is not pressed, what will the LED do?',
      choices: [
        "A. Turn ON",
        "B. Turn OFF",
        "C. Blink",
      ],
      correctIndex: 1,
      explanation: 'Correct! The else block handles released state, turning the LED OFF.',
    ),
    successExplanation: 'The program reads the button pin. If pressed (HIGH), it turns the LED ON. Otherwise (ELSE), it turns the LED OFF.',
    optionalChallengePrompt: 'Press and release the button multiple times in the simulation.',
    optionalChallengeSuccessText: 'Great! You verified that the LED reacts instantly to the button clicks.',
  ),

  // --- LEVEL 4 (Touch Controlled Lamp) ---
  EducationalFlow(
    levelIndex: 3,
    targetSequenceItems: ['READ TOUCH', 'IF TOUCHED', 'LAMP ON', 'ELSE', 'LAMP OFF'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does a touch sensor differ from a mechanical button?',
        choices: ['A. It detects touch capacitive changes', 'B. It requires physical force', 'C. It is analog only'],
        correctIndex: 0,
        explanation: 'Correct! Capacitive touch pins detect electrical changes on contact without mechanical parts.',
      ),
      ThinkQuestion(
        question: 'If touch is detected, what should the lamp do?',
        choices: ['A. Turn ON', 'B. Turn OFF', 'C. Dim'],
        correctIndex: 0,
        explanation: 'Correct! The lamp should turn ON when touched.',
      ),
      ThinkQuestion(
        question: 'If touch is released, what should the lamp do?',
        choices: ['A. Stay ON', 'B. Turn OFF', 'C. Flicker'],
        correctIndex: 1,
        explanation: 'Correct. Release should turn the lamp OFF.',
      ),
    ],
    hints: [
      "Use IF TOUCH DETECTED block to check sensor pin.",
      "Touch detected translates to touchRead() returning low capacitive values.",
      "Control lamp pin inside the IF and ELSE sections.",
      "Make sure you configure touch pin and output pin.",
    ],
    prediction: Prediction(
      question: 'What happens when you touch the capacitive sensor area?',
      choices: [
        "A. Lamp turns ON",
        "B. Lamp stays OFF",
        "C. Speaker sounds",
      ],
      correctIndex: 0,
      explanation: 'Correct! Touch detection turns the lamp output ON.',
    ),
    successExplanation: 'Capacitive touch sensors detect changes in capacitance. When touch is present, it sets the lamp to HIGH.',
    optionalChallengePrompt: 'Try touching the sensor multiple times to verify responsiveness.',
    optionalChallengeSuccessText: 'Perfect! The lamp switches ON and OFF seamlessly on touch inputs.',
  ),

  // --- LEVEL 5 (Auto Street Light) ---
  EducationalFlow(
    levelIndex: 4,
    targetSequenceItems: ['READ LDR', 'IF NIGHT', 'LIGHT ON', 'ELSE', 'LIGHT OFF'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What sensor detects light levels in a street light system?',
        choices: ['A. Thermistor', 'B. LDR (Light Dependent Resistor)', 'C. Barometer'],
        correctIndex: 1,
        explanation: 'Correct! LDR sensors change resistance based on ambient light levels.',
      ),
      ThinkQuestion(
        question: 'When the sun goes down (LDR reading drops), what should the street light do?',
        choices: ['A. Turn ON', 'B. Turn OFF', 'C. Reset'],
        correctIndex: 0,
        explanation: 'Correct! It turns ON automatically at night.',
      ),
      ThinkQuestion(
        question: 'When it is bright daylight, what should the street light do?',
        choices: ['A. Stay ON', 'B. Turn OFF', 'C. Blink'],
        correctIndex: 1,
        explanation: 'Correct. It turns OFF to conserve power.',
      ),
    ],
    hints: [
      "Use IF LIGHT LEVEL LOW block.",
      "When light is low, it simulates nighttime.",
      "Turn street light pin HIGH in the night condition.",
      "Turn street light pin LOW in daylight condition.",
    ],
    prediction: Prediction(
      question: 'If we block the light on the sensor (simulate night), what will the light do?',
      choices: [
        "A. Turn ON",
        "B. Turn OFF",
        "C. Change color",
      ],
      correctIndex: 0,
      explanation: 'Correct! Simulating night triggers the street light ON.',
    ),
    successExplanation: 'The LDR sensor measures light levels. If the light drops below the threshold, it turns the street light ON.',
    optionalChallengePrompt: 'Drag the sun slider to night mode to turn the light ON.',
    optionalChallengeSuccessText: 'Awesome! Street lights now react intelligently to night environments.',
  ),

  // --- LEVEL 6 (Temperature Monitor) ---
  EducationalFlow(
    levelIndex: 5,
    targetSequenceItems: ['READ TEMP', 'IF TEMP > 30°C', 'FAN ON', 'ELSE', 'FAN OFF'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What is the goal of a temperature-controlled fan?',
        choices: ['A. Cool down when hot', 'B. Heat up when hot', 'C. Run constantly'],
        correctIndex: 0,
        explanation: 'Correct! The cooling fan operates only when temperature exceeds safe thresholds.',
      ),
      ThinkQuestion(
        question: 'At what point should the fan turn ON?',
        choices: ['A. Below threshold', 'B. Above threshold', 'C. Always'],
        correctIndex: 1,
        explanation: 'Correct. It triggers ON when the system gets hot.',
      ),
      ThinkQuestion(
        question: 'If the temperature cools down below the threshold, what should the fan do?',
        choices: ['A. Run faster', 'B. Turn OFF', 'C. Stay ON'],
        correctIndex: 1,
        explanation: 'Correct. Fan should turn OFF to save power once cool.',
      ),
    ],
    hints: [
      "Read temperature values from the thermistor pin.",
      "Use IF TEMP > 30°C condition.",
      "Set the fan pin to HIGH inside IF block.",
      "Set the fan pin to LOW inside ELSE block.",
    ],
    prediction: Prediction(
      question: 'If the temperature sensor reads 35°C (above 30°C threshold), what will the fan do?',
      choices: [
        "A. Stay OFF",
        "B. Spin (Turn ON)",
        "C. Sound alarm",
      ],
      correctIndex: 1,
      explanation: 'Correct! Exceeding the threshold triggers fan activation.',
    ),
    successExplanation: 'The thermistor converts temperature. If the temperature exceeds 30°C, the system triggers the DC fan.',
    optionalChallengePrompt: 'Adjust the temperature slider to exceed 30°C to activate the fan.',
    optionalChallengeSuccessText: 'Great work! The cooling fan responds to high temperatures correctly.',
  ),

  // --- LEVEL 7 (Temperature Display) ---
  EducationalFlow(
    levelIndex: 6,
    targetSequenceItems: ['READ TEMP', 'OLED PRINT TEMP', 'IF TEMP > 30°C', 'FAN ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'Why do we need an OLED display in a temperature system?',
        choices: ['A. To show current readings visually', 'B. To measure temperature', 'C. To cool the system'],
        correctIndex: 0,
        explanation: 'Correct! Displaying real-time telemetry helps users track systems.',
      ),
      ThinkQuestion(
        question: 'What is the correct logical flow?',
        choices: ['A. Turn fan ON ➔ print ➔ read', 'B. Read sensor ➔ print to OLED ➔ check threshold ➔ turn fan ON/OFF'],
        correctIndex: 1,
        explanation: 'Correct! Sensor input must be read and printed before checking logic.',
      ),
    ],
    hints: [
      "Use OLED PRINT block to display temperature variables.",
      "Ensure you read temp before printing.",
      "Put the IF block after the display actions.",
    ],
    prediction: Prediction(
      question: 'When temperature rises, what will the OLED display show?',
      choices: [
        "A. Real-time temperature value",
        "B. Static text",
        "C. Errors",
      ],
      correctIndex: 0,
      explanation: 'Correct! The OLED prints real-time updates from variables.',
    ),
    successExplanation: 'Reads temperature values, displays telemetry on the screen, and turns the fan ON if the temperature is high.',
    optionalChallengePrompt: 'Raise the temperature to see the values update in real-time on the OLED.',
    optionalChallengeSuccessText: 'Fabulous! Telemetry displays the exact thermistor readings instantly.',
  ),

  // --- LEVEL 8 (Battery Voltage Detection) ---
  EducationalFlow(
    levelIndex: 7,
    targetSequenceItems: ['READ VOLTAGE', 'CALCULATE VOLTS', 'OLED CLEAR', 'OLED PRINT VOLTS'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does ESP32 read battery voltage?',
        choices: ['A. Digital pin', 'B. ADC (Analog-to-Digital Converter)', 'C. PWM pin'],
        correctIndex: 1,
        explanation: 'Correct! ADCs measure analog voltage levels and convert them to numbers.',
      ),
      ThinkQuestion(
        question: 'Why do we need to calculate voltage after reading the ADC?',
        choices: [
          'A. To convert the raw 0-4095 ADC value back to actual voltage (Volts)',
          'B. To make the ESP32 run faster',
          'C. To save power'
        ],
        correctIndex: 0,
        explanation: 'Correct! The ADC gives a raw digital reading between 0 and 4095, which we convert to volts mathematically.',
      ),
    ],
    hints: [
      "Read analog pin value.",
      "Convert the raw reading to actual voltage value.",
      "Clear the OLED screen buffer first.",
      "Display the calculated voltage on the OLED screen.",
    ],
    prediction: Prediction(
      question: 'If the battery voltage changes, how does the OLED display react?',
      choices: [
        "A. It updates to show the new voltage level",
        "B. It shows a static error message",
        "C. It turns off completely",
      ],
      correctIndex: 0,
      explanation: 'Correct! The system continuously updates and prints the latest battery voltage on the OLED display.',
    ),
    successExplanation: 'An analog pin reads battery levels, calculates the actual voltage, and prints the updated telemetry to the OLED screen.',
    optionalChallengePrompt: 'Drag the battery voltage slider to less than 3.2V to check the reading.',
    optionalChallengeSuccessText: 'Perfect! The OLED updates dynamically with the exact battery voltage.',
  ),

  // --- LEVEL 9 (Distance Detection) ---
  EducationalFlow(
    levelIndex: 8,
    targetSequenceItems: ['TRIGGER SONIC', 'READ ECHO DURATION', 'IF DIST < 20cm', 'BUZZER ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does an ultrasonic sensor measure distance?',
        choices: ['A. Sends sound pulse and measures echo delay', 'B. Uses lasers', 'C. Reads air temperature'],
        correctIndex: 0,
        explanation: 'Correct! Ultrasonic sensors emit sound waves and measure bounce-back time.',
      ),
      ThinkQuestion(
        question: 'If an object gets too close (e.g. < 20cm), what should our safety warning do?',
        choices: ['A. Turn buzzer ON', 'B. Turn buzzer OFF', 'C. Do nothing'],
        correctIndex: 0,
        explanation: 'Correct! The buzzer sounds to prevent collisions.',
      ),
    ],
    hints: [
      "Use ULTRASONIC DISTANCE block.",
      "Check condition IF DISTANCE < 20.",
      "Alarm output goes HIGH inside IF block.",
    ],
    prediction: Prediction(
      question: 'If an object is placed 10cm away from the sensor, what happens?',
      choices: [
        "A. Buzzer turns ON",
        "B. Buzzer stays OFF",
        "C. Fan spins",
      ],
      correctIndex: 0,
      explanation: 'Correct! 10cm is less than the 20cm threshold, triggering the buzzer.',
    ),
    successExplanation: 'Measures echo return durations to calculate distances. Objects closer than 20cm trigger the buzzer alert.',
    optionalChallengePrompt: 'Move the obstacle slider to less than 20cm to trigger the buzzer.',
    optionalChallengeSuccessText: 'Excellent! Collision alerts trigger perfectly at close range.',
  ),

  // --- LEVEL 10 (Object Counter) ---
  EducationalFlow(
    levelIndex: 9,
    targetSequenceItems: ['IF OBJECT PASSED', 'INCREMENT COUNT', 'OLED PRINT COUNT'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How can we count passing objects?',
        choices: ['A. Detect state transitions (beam broken)', 'B. Measure weights', 'C. Read color'],
        correctIndex: 0,
        explanation: 'Correct! IR sensors return state changes when passing objects break light beams.',
      ),
      ThinkQuestion(
        question: 'When an object passes, what should happen to our counter variable?',
        choices: ['A. Reset to 0', 'B. Increment by 1', 'C. Decrease by 1'],
        correctIndex: 1,
        explanation: 'Correct! We increment variable `objectCount` by 1 for each object detected.',
      ),
    ],
    hints: [
      "Use IF OBJECT DETECTED block.",
      "Inside the IF, call INCREMENT COUNT.",
      "Print count to OLED so values update.",
    ],
    prediction: Prediction(
      question: 'What will the counter on the OLED display do when three objects pass?',
      choices: [
        "A. Count up to 3",
        "B. Stay at 0",
        "C. Random numbers",
      ],
      correctIndex: 0,
      explanation: 'Correct! The counter increments sequentially on each pass.',
    ),
    successExplanation: 'An infrared beam tracks items. Each beam break increments the counter variable and updates the OLED.',
    optionalChallengePrompt: 'Pass multiple items in front of the IR sensor to see the count rise.',
    optionalChallengeSuccessText: 'Splendid! Telemetry counts and prints objects correctly.',
  ),

  // --- LEVEL 11 (Crop Moisture Checker) ---
  EducationalFlow(
    levelIndex: 10,
    targetSequenceItems: ['READ MOISTURE', 'IF MOISTURE < 30%', 'PUMP RELAY ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does a soil moisture checker automate irrigation?',
        choices: ['A. Reads humidity', 'B. Measures soil conductivity to trigger water pump', 'C. Predicts rain'],
        correctIndex: 1,
        explanation: 'Correct! Soil moisture probes measure conductivity, which goes down as soil dries.',
      ),
      ThinkQuestion(
        question: 'If soil moisture drops below 30%, what should the pump relay do?',
        choices: ['A. Turn ON (Irrigate)', 'B. Turn OFF', 'C. Do nothing'],
        correctIndex: 0,
        explanation: 'Correct! Turn the relay ON to start watering the crops.',
      ),
    ],
    hints: [
      "Read moisture values.",
      "Use IF MOISTURE < 30.",
      "Set pump relay pin HIGH inside the IF condition.",
    ],
    prediction: Prediction(
      question: 'If soil moisture drops to 15%, what state will the pump relay be in?',
      choices: [
        "A. ON",
        "B. OFF",
        "C. Alternating",
      ],
      correctIndex: 0,
      explanation: 'Correct! Dry soil triggers pump action.',
    ),
    successExplanation: 'Soil moisture levels are monitored. If levels drop below 30%, the relay turns the irrigation pump ON.',
    optionalChallengePrompt: 'Decrease crop moisture below 30% to activate irrigation.',
    optionalChallengeSuccessText: 'Perfect! Automated irrigation activates when moisture falls.',
  ),

  // --- LEVEL 12 (Rain Detection System) ---
  EducationalFlow(
    levelIndex: 11,
    targetSequenceItems: ['READ RAIN LEVEL', 'IF RAIN > 15', 'BUZZER WARNING ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What does the rain sensor measure?',
        choices: ['A. Wind speed', 'B. Presence/intensity of water on grid', 'C. Temperature'],
        correctIndex: 1,
        explanation: 'Correct! Rain drops complete connection grids to change sensor values.',
      ),
      ThinkQuestion(
        question: 'If heavy rain is detected, what should the buzzer alarm do?',
        choices: ['A. Sound warning (ON)', 'B. Turn OFF', 'C. Sleep'],
        correctIndex: 0,
        explanation: 'Correct! It warns people of heavy downpours.',
      ),
    ],
    hints: [
      "Read values from the rain sensor.",
      "Check condition IF RAIN > 15.",
      "Buzzer pin goes HIGH inside IF.",
    ],
    prediction: Prediction(
      question: 'If water droplets cover the rain sensor grid, what happens?',
      choices: [
        "A. Buzzer alarms",
        "B. Street light turns ON",
        "C. Fan spins",
      ],
      correctIndex: 0,
      explanation: 'Correct! Detecting water activates the warning buzzer.',
    ),
    successExplanation: 'Monitors the rain sensor. If moisture density exceeds the threshold, the buzzer sounds to alert users.',
    optionalChallengePrompt: 'Adjust the rain intensity slider to test the alarm threshold.',
    optionalChallengeSuccessText: 'Great! The rain alert warns you as soon as storm conditions hit.',
  ),

  // --- LEVEL 13 (Altitude Pressure Meter) ---
  EducationalFlow(
    levelIndex: 12,
    targetSequenceItems: ['READ PRESSURE', 'CALCULATE ALTITUDE', 'OLED PRINT DATA'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does atmospheric pressure change with altitude?',
        choices: ['A. Increases with altitude', 'B. Decreases with altitude', 'C. Stays constant'],
        correctIndex: 1,
        explanation: 'Correct! Air density decreases as you go higher, causing lower pressure readings.',
      ),
      ThinkQuestion(
        question: 'What is the role of the barometric sensor?',
        choices: ['A. Measure pressure to estimate height/altitude', 'B. Count steps', 'C. Cool components'],
        correctIndex: 0,
        explanation: 'Correct! Height calculations are derived from barometric pressure levels.',
      ),
    ],
    hints: [
      "Read pressure values first.",
      "Calculate altitude using standard formulas.",
      "Print altitude results on the OLED display.",
    ],
    prediction: Prediction(
      question: 'As you move the sensor higher, what will the altitude reading do?',
      choices: [
        "A. Increase",
        "B. Decrease",
        "C. Drop to 0",
      ],
      correctIndex: 0,
      explanation: 'Correct! Lower pressure values translate to higher altitude readings.',
    ),
    successExplanation: 'Reads air pressure and calculates real-time altitude metrics, outputting data to the OLED.',
    optionalChallengePrompt: 'Adjust the altitude/pressure slider and see readings change.',
    optionalChallengeSuccessText: 'Perfect! The pressure telemetry functions correctly.',
  ),

  // --- LEVEL 14 (Fall Detection Warning) ---
  EducationalFlow(
    levelIndex: 13,
    targetSequenceItems: ['READ ACCEL', 'IF ACCEL SPIKES', 'BUZZER WARNING ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What sensor is ideal for detecting a sudden fall?',
        choices: ['A. Accelerometer / Gyroscope', 'B. LDR', 'C. Temperature'],
        correctIndex: 0,
        explanation: 'Correct! Accelerometers measure velocity changes along X, Y, and Z axes.',
      ),
      ThinkQuestion(
        question: 'What indicates a fall?',
        choices: ['A. Sudden high acceleration spike or near weightlessness', 'B. Constant slow speed', 'C. Constant angle'],
        correctIndex: 0,
        explanation: 'Correct! Falling impacts generate extreme acceleration spikes.',
      ),
    ],
    hints: [
      "Read acceleration values.",
      "Check IF ACCEL > threshold.",
      "Set buzzer pin HIGH inside the IF block.",
    ],
    prediction: Prediction(
      question: 'If the accelerometer detects a sudden high impact spike, what happens?',
      choices: [
        "A. Buzzer turns ON",
        "B. System sleeps",
        "C. Display dims",
      ],
      correctIndex: 0,
      explanation: 'Correct! Impact acceleration exceeds safe thresholds and triggers alarms.',
    ),
    successExplanation: 'Monitors movement spikes. High acceleration readings (impacts) trigger the buzzer safety warning.',
    optionalChallengePrompt: 'Simulate a fall spike to sound the alarm.',
    optionalChallengeSuccessText: 'Awesome! Safety alarm triggered on fall detection.',
  ),

  // --- LEVEL 15 (Bicycle Speedometer) ---
  EducationalFlow(
    levelIndex: 14,
    targetSequenceItems: ['READ SPEED SENSOR', 'CALCULATE SPEED', 'OLED PRINT SPEED'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'How does a bicycle speedometer count wheel rotations?',
        choices: ['A. Using a magnetic hall sensor/reed switch on the fork', 'B. Using temperature', 'C. Using light'],
        correctIndex: 0,
        explanation: 'Correct! Every time the magnet on the wheel passes the hall sensor, it triggers a pulse.',
      ),
      ThinkQuestion(
        question: 'What is the correct logical flow to compute speed?',
        choices: ['A. Check time between sensor pulses ➔ calculate speed ➔ display on OLED', 'B. Spin fan ➔ check time'],
        correctIndex: 0,
        explanation: 'Correct! Measuring the duration between pulses gives the rotational frequency and hence speed.',
      ),
    ],
    hints: [
      "Count hall sensor triggers.",
      "Measure the time interval between pulses.",
      "Convert frequencies into km/h speed.",
      "Print final speed values on OLED.",
    ],
    prediction: Prediction(
      question: 'When the bicycle wheel spins faster, what happens to the OLED display speed?',
      choices: [
        "A. The speed value increases",
        "B. The speed value decreases",
        "C. The display turns OFF",
      ],
      correctIndex: 0,
      explanation: 'Correct! Increased rotation frequencies calculate to higher speed levels.',
    ),
    successExplanation: 'Reads wheel pass frequencies from the magnetic sensor, computing speed and writing to the OLED.',
    optionalChallengePrompt: 'Increase the wheel speed in the simulation to exceed 20 km/h.',
    optionalChallengeSuccessText: 'Great! You measured high speed rotations successfully.',
  ),

  // --- LEVEL 16 (Smart Door) ---
  EducationalFlow(
    levelIndex: 15,
    targetSequenceItems: ['IF HUMAN DETECTED', 'SERVO WRITE 90 (OPEN)', 'DELAY 5000', 'SERVO WRITE 0 (CLOSE)'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What actuator moves a smart door open and closed?',
        choices: ['A. Servo Motor', 'B. LED', 'C. Buzzer'],
        correctIndex: 0,
        explanation: 'Correct! Servo motors rotate to set angles to control mechanical doors.',
      ),
      ThinkQuestion(
        question: 'If someone is detected, what should the door do?',
        choices: ['A. Open (rotate 90 degrees)', 'B. Close', 'C. Stay closed'],
        correctIndex: 0,
        explanation: 'Correct! The door opens to let visitors in.',
      ),
      ThinkQuestion(
        question: 'How long should the door stay open before closing?',
        choices: ['A. Turn off immediately', 'B. Wait for a few seconds (e.g. delay 5000)', 'C. Never close'],
        correctIndex: 1,
        explanation: 'Correct. Delays give people time to pass through the door.',
      ),
    ],
    hints: [
      "Use IF HUMAN DETECTED check.",
      "Turn servo to 90 degrees to open.",
      "Add a DELAY block before closing.",
      "Turn servo to 0 degrees to close.",
    ],
    prediction: Prediction(
      question: 'When a person stands near the door, what will the door do?',
      choices: [
        "A. Open, wait, then close automatically",
        "B. Turn red",
        "C. Stay locked",
      ],
      correctIndex: 0,
      explanation: 'Correct! It sequences open ➔ wait ➔ close.',
    ),
    successExplanation: 'An IR sensor checks for visitors. On detection, the servo opens, pauses for entry, and closes automatically.',
    optionalChallengePrompt: 'Trigger the sensor and watch the servo cycle open and close.',
    optionalChallengeSuccessText: 'Excellent! The entrance operates correctly.',
  ),

  // --- LEVEL 17 (Speed Controlled Table Fan) ---
  EducationalFlow(
    levelIndex: 16,
    targetSequenceItems: ['READ ENCODER', 'CONSTRAIN SPEED', 'PWM WRITE FAN PIN'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What pin output type controls DC motor speed?',
        choices: ['A. Digital HIGH/LOW', 'B. PWM (Pulse Width Modulation) / Analog Write', 'C. Input'],
        correctIndex: 1,
        explanation: 'Correct! PWM cycles voltage rapidly to simulate speed control levels.',
      ),
      ThinkQuestion(
        question: 'How does a rotary encoder differ from a standard potentiometer?',
        choices: ['A. Rotates infinitely and sends relative step pulses', 'B. Has fixed rotation range', 'C. Is digital only'],
        correctIndex: 0,
        explanation: 'Correct! Encoders send relative pulses (steps) rather than absolute resistively measured positions.',
      ),
    ],
    hints: [
      "Read encoder pulse directions.",
      "Increase speed clockwise, decrease counter-clockwise.",
      "Write constraints (0 to 255) for PWM limits.",
      "Use ANALOG WRITE pin block.",
    ],
    prediction: Prediction(
      question: 'If you turn the encoder dial clockwise, what should the fan do?',
      choices: [
        "A. Spin faster",
        "B. Spin slower",
        "C. Stop",
      ],
      correctIndex: 0,
      explanation: 'Correct! Clockwise steps increment the PWM speed variable.',
    ),
    successExplanation: 'Rotary encoder ticks change the speed value, which is written via PWM to control fan speeds.',
    optionalChallengePrompt: 'Spin the encoder to change the fan speed.',
    optionalChallengeSuccessText: 'Perfect! DC fan speed updates based on encoder counts.',
  ),

  // --- LEVEL 18 (Gas Leakage Detection) ---
  EducationalFlow(
    levelIndex: 17,
    targetSequenceItems: ['READ SENSOR', 'IF GAS > 40%', 'BUZZER WARNING ON'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What does the MQ2 sensor detect?',
        choices: ['A. Flammable gases / Smoke', 'B. Ambient light', 'C. Motion'],
        correctIndex: 0,
        explanation: 'Correct! MQ2 sensors detect gases like LPG, propane, and hydrogen.',
      ),
      ThinkQuestion(
        question: 'If gas concentration exceeds safety levels (> 40%), what should the alert do?',
        choices: ['A. Sound buzzer alarm', 'B. Display congratulations', 'C. Sleep'],
        correctIndex: 0,
        explanation: 'Correct! Alarming alerts users to hazardous leaks.',
      ),
    ],
    hints: [
      "Read MQ2 sensor pin analog values.",
      "Use IF GAS > 40 condition.",
      "Set buzzer alarm pin HIGH inside IF.",
    ],
    prediction: Prediction(
      question: 'If gas concentration hits 50%, what happens?',
      choices: [
        "A. Buzzer alarms",
        "B. Fan starts heating",
        "C. Reset",
      ],
      correctIndex: 0,
      explanation: 'Correct! 50% is above the 40% safety limit, sounding the alarm.',
    ),
    successExplanation: 'Monitors gas values. Safe thresholds trigger buzzer alarms when dangerous gases are detected.',
    optionalChallengePrompt: 'Increase the gas level slider to trigger the buzzer.',
    optionalChallengeSuccessText: 'Excellent! Gas warnings trigger correctly when levels are unsafe.',
  ),

  // --- LEVEL 19 (Joystick Controlled Panel) ---
  EducationalFlow(
    levelIndex: 18,
    targetSequenceItems: ['READ JOYSTICK', 'HIGHLIGHT MENU ITEM', 'IF BUTTON PRESSED', 'SELECT ITEM'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What coordinates does a joystick output?',
        choices: ['A. X and Y axis analog values', 'B. Z axis only', 'C. Temperature'],
        correctIndex: 0,
        explanation: 'Correct! Joysticks use dual potentiometers to read analog X/Y coordinates.',
      ),
      ThinkQuestion(
        question: 'How does joystick button (SW) state work?',
        choices: ['A. Active LOW (pressed = LOW/false)', 'B. Active HIGH', 'C. Constant pulse'],
        correctIndex: 0,
        explanation: 'Correct! Pressed switches connect pin to ground, resulting in active LOW logic.',
      ),
    ],
    hints: [
      "Read X and Y pins.",
      "Move highlight based on X/Y values.",
      "Check IF SW == LOW for clicks.",
    ],
    prediction: Prediction(
      question: 'If you tilt the joystick and press SW, what happens?',
      choices: [
        "A. Highlight moves and selects menu items",
        "B. Fan spins",
        "C. Reset",
      ],
      correctIndex: 0,
      explanation: 'Correct! Coordinate changes move the selector, and switch presses activate selections.',
    ),
    successExplanation: 'Joystick axes guide menu highlights on OLED, and clicking the button toggles choices.',
    optionalChallengePrompt: 'Move coordinates and press the joystick button to change menu options.',
    optionalChallengeSuccessText: 'Fabulous! Interactive menu tracks inputs perfectly.',
  ),

  // --- LEVEL 20 (Reaction Time Game) ---
  EducationalFlow(
    levelIndex: 19,
    targetSequenceItems: ['RANDOM DELAY', 'LED ON', 'START STOPWATCH', 'WAIT FOR PRESS', 'PRINT REACTION'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What is the goal of a reaction game?',
        choices: ['A. Measure response time between trigger and press', 'B. Count presses', 'C. Keep LED ON'],
        correctIndex: 0,
        explanation: 'Correct! The game calculates the exact millisecond differences.',
      ),
      ThinkQuestion(
        question: 'Why do we use a random delay before turning the LED ON?',
        choices: ['A. Prevent players from guessing timing', 'B. Make code slower', 'C. Reset memory'],
        correctIndex: 0,
        explanation: 'Correct! Random delays ensure players respond to the visual prompt rather than counting.',
      ),
    ],
    hints: [
      "Generate random delay first.",
      "Turn LED ON and start timer.",
      "Loop until button press is detected.",
      "Calculate elapsed time and print.",
    ],
    prediction: Prediction(
      question: 'When the LED turns ON and you press the button, what will display?',
      choices: [
        "A. Your reaction time in milliseconds",
        "B. High scores",
        "C. Game over",
      ],
      correctIndex: 0,
      explanation: 'Correct! Milliseconds elapsed appear on the OLED.',
    ),
    successExplanation: 'Uses random delays before turning the LED ON, measuring milliseconds until button pressed.',
    optionalChallengePrompt: 'Test your reaction time in the game.',
    optionalChallengeSuccessText: 'Perfect! Reflex timings are measured and displayed correctly.',
  ),

  // --- LEVEL 21 (Electronic Dice Roller) ---
  EducationalFlow(
    levelIndex: 20,
    targetSequenceItems: ['IF BUTTON PRESSED', 'PLAY SOUND', 'ROLL RANDOM(1,7)', 'OLED PRINT DICE'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What does random(1, 7) produce?',
        choices: ['A. Random integers from 1 to 6', 'B. Numbers 1 and 7', 'C. Floats'],
        correctIndex: 0,
        explanation: 'Correct! Standard random limits include the lower bound but exclude the upper bound (1 to 6).',
      ),
      ThinkQuestion(
        question: 'What starts the dice roll?',
        choices: ['A. A button press', 'B. Temperature rise', 'C. Looping'],
        correctIndex: 0,
        explanation: 'Correct! Dice roll triggers on button inputs.',
      ),
    ],
    hints: [
      "Check IF BUTTON PRESSED.",
      "Inside IF, generate random number between 1 and 7.",
      "Print result to OLED.",
    ],
    prediction: Prediction(
      question: 'When you press the button, what will display on the OLED?',
      choices: [
        "A. A random dice number (1 to 6)",
        "B. The word DICE",
        "C. 7",
      ],
      correctIndex: 0,
      explanation: 'Correct! A random roll result is generated and shown.',
    ),
    successExplanation: 'Rolls a random value (1-6) on button click, sounding the buzzer and printing results.',
    optionalChallengePrompt: 'Roll the dice multiple times to see random outputs.',
    optionalChallengeSuccessText: 'Great! The digital dice behaves with standard probability values.',
  ),

  // --- LEVEL 22 (Smart Building) ---
  EducationalFlow(
    levelIndex: 21,
    targetSequenceItems: ['FOR EACH ROOM', 'SET MUX CHANNEL', 'READ LIGHT VALUE', 'TOGGLE LIGHT'],
    thinkQuestions: [
      ThinkQuestion(
        question: 'What does a multiplexer (MUX) do?',
        choices: ['A. Expands one analog pin to read multiple sensors', 'B. Amplifies signals', 'C. Delays execution'],
        correctIndex: 0,
        explanation: 'Correct! Multiplexers route multiple sensor inputs to a single ADC pin by cycling selection lines.',
      ),
      ThinkQuestion(
        question: 'Why do we use a FOR loop?',
        choices: ['A. To scan each multiplexer channel in sequence', 'B. To stop execution', 'C. To run once'],
        correctIndex: 0,
        explanation: 'Correct! Loops iterate through channels 0-3 sequentially to check all rooms.',
      ),
    ],
    hints: [
      "Write a FOR loop from room index 0 to 4.",
      "Change MUX selector lines for each room.",
      "Read analog values, check threshold, and toggle pin.",
    ],
    prediction: Prediction(
      question: 'When you run the code, how will it read the 4 rooms?',
      choices: [
        "A. Cycles room 1 to 4, reading light levels for each room",
        "B. Reads all simultaneously",
        "C. Ignores sensors",
      ],
      correctIndex: 0,
      explanation: 'Correct! The FOR loop sequentially polls each multiplexer input channel.',
    ),
    successExplanation: 'MUX address lines change sequentially. Sensor values are polled for each room to toggle matching light channels.',
    optionalChallengePrompt: 'Adjust sunlight values for different rooms to test automated switches.',
    optionalChallengeSuccessText: 'Superb! Multiplexed rooms handle automatic light switches.',
  ),
];
