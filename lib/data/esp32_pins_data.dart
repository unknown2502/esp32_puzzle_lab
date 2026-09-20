import '../models/esp32_pin_model.dart';

const List<ESP32Pin> esp32Pins = [
  // ── Left Side Pins ────────────────────────────────────────────────────────
  ESP32Pin(
    name: '3V3',
    gpioNumber: null,
    capabilities: {},
  ),
  ESP32Pin(
    name: 'GND',
    gpioNumber: null,
    capabilities: {},
  ),
  ESP32Pin(
    name: '15',
    gpioNumber: 15,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '2',
    gpioNumber: 2,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '4',
    gpioNumber: 4,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: 'RX2',
    gpioNumber: 16,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: 'TX2',
    gpioNumber: 17,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '5',
    gpioNumber: 5,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '18',
    gpioNumber: 18,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '19',
    gpioNumber: 19,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '21',
    gpioNumber: 21,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: 'RX0',
    gpioNumber: 3,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: 'TX0',
    gpioNumber: 1,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '22',
    gpioNumber: 22,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),
  ESP32Pin(
    name: '23',
    gpioNumber: 23,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
    },
  ),

  // ── Right Side Pins ───────────────────────────────────────────────────────
  ESP32Pin(
    name: 'VIN',
    gpioNumber: null,
    capabilities: {},
  ),
  ESP32Pin(
    name: 'GND',
    gpioNumber: null,
    capabilities: {},
  ),
  ESP32Pin(
    name: '13',
    gpioNumber: 13,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '12',
    gpioNumber: 12,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '14',
    gpioNumber: 14,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '27',
    gpioNumber: 27,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '26',
    gpioNumber: 26,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: '25',
    gpioNumber: 25,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: '33',
    gpioNumber: 33,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '32',
    gpioNumber: 32,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.digitalOutput,
      PinCapability.pwm,
      PinCapability.adc,
      PinCapability.touch,
    },
  ),
  ESP32Pin(
    name: '35',
    gpioNumber: 35,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: '34',
    gpioNumber: 34,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: 'VN',
    gpioNumber: 39,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: 'VP',
    gpioNumber: 36,
    capabilities: {
      PinCapability.digitalInput,
      PinCapability.adc,
    },
  ),
  ESP32Pin(
    name: 'EN',
    gpioNumber: null,
    capabilities: {},
  ),
];
