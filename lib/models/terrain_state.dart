import 'dart:math';

enum Terrain { road, air, water }

class TerrainState {
  Terrain current           = Terrain.road;
  double  distanceTravelled = 0.0;
  final   double switchInterval;

  TerrainState({this.switchInterval = 400});

  final _rand = Random();

  void update(double delta) {
    distanceTravelled += delta;
    if (distanceTravelled >= switchInterval) {
      distanceTravelled = 0;
      _switchRandom();
    }
  }

  void _switchRandom() {
    final values = Terrain.values.where((t) => t != current).toList();
    current = values[_rand.nextInt(values.length)];
  }
}
