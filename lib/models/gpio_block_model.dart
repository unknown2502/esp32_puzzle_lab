class GPIOBlockModel {
  String blockType;

  int gpio;

  String value;

  double x;
  double y;

  GPIOBlockModel({
    required this.blockType,
    required this.gpio,
    required this.value,
    required this.x,
    required this.y,
  });
}