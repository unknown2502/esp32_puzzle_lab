import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_engine.dart';
import '../models/terrain_state.dart';

class VehicleWidget extends StatelessWidget {
  const VehicleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameEngine>(
      builder: (_, engine, __) {
        switch (engine.currentTerrain) {
          case Terrain.road:
            return const _CarWidget();
          case Terrain.air:
            return const _PlaneWidget();
          case Terrain.water:
            return const _ShipWidget();
        }
      },
    );
  }
}

class _CarWidget extends StatelessWidget {
  const _CarWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return Icon(Icons.directions_car, size: 80, color: Colors.redAccent);
  }
}

class _PlaneWidget extends StatelessWidget {
  const _PlaneWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return Icon(Icons.airplanemode_active, size: 80, color: Colors.lightBlueAccent);
  }
}

class _ShipWidget extends StatelessWidget {
  const _ShipWidget({super.key});
  @override
  Widget build(BuildContext context) {
    return Icon(Icons.directions_boat, size: 80, color: Colors.indigoAccent);
  }
}
