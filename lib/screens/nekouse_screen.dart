import 'package:flutter/material.dart';

import '../models/room_light.dart';
import '../models/sensor_snapshot.dart';

class NekouseScreen extends StatelessWidget {
  const NekouseScreen({
    super.key,
    required this.snapshot,
    required this.rooms,
    required this.connected,
    required this.gasThreshold,
    required this.onRefresh,
    required this.onOpenControl,
    required this.onOpenSensors,
  });

  final SensorSnapshot? snapshot;
  final List<RoomLight> rooms;
  final bool connected;
  final int gasThreshold;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenControl;
  final VoidCallback onOpenSensors;

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: PageStorageKey('nekouse'));
}
