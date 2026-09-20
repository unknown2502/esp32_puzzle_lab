class PlayerModel {
  int coins;
  int currentLevel;

  List<String> ownedComponents;

  PlayerModel({
    required this.coins,
    required this.currentLevel,
    required this.ownedComponents,
  });
}