class BlockModel {
  String title;
  double x;
  double y;
  bool selected;

  BlockModel({
    required this.title,
    required this.x,
    required this.y,
    this.selected = false,
  });
}