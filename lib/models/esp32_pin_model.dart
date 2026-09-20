enum PinCapability {
  digitalInput,
  digitalOutput,
  pwm,
  adc,
  touch,
}

class ESP32Pin {
  final String name;
  final int? gpioNumber;
  final Set<PinCapability> capabilities;

  const ESP32Pin({
    required this.name,
    this.gpioNumber,
    required this.capabilities,
  });

  bool get isGpio => gpioNumber != null;
  bool hasCapability(PinCapability capability) => capabilities.contains(capability);
}
