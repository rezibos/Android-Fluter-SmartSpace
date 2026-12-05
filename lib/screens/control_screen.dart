import 'package:flutter/material.dart';

import '../models/energy_usage.dart';
import '../models/room_light.dart';
import '../models/sensor_snapshot.dart';
import '../theme/space_theme.dart';
import '../widgets/space_widgets.dart';

String greetingForHour(int hour) {
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 19) return 'Selamat sore';
  return 'Selamat malam';
}

class ControlScreen extends StatefulWidget {
  const ControlScreen({
    super.key,
    required this.profileName,
    required this.rooms,
    required this.energyUsage,
    required this.snapshot,
    required this.connected,
    required this.lastUpdated,
    required this.gasThreshold,
    required this.hasUnreadNotification,
    required this.relayOn,
    required this.clotheslineOn,
    required this.tvOn,
    required this.onLightToggle,
    required this.onAllLights,
    required this.onRelayToggle,
    required this.onClotheslineToggle,
    required this.onTvToggle,
    required this.onClotheslineTap,
    required this.onTvTap,
    required this.onLightTap,
    required this.onPumpTap,
    required this.onNotificationsTap,
    required this.onProfileTap,
    required this.onRetry,
    required this.onViewSensors,
    required this.onViewElectricity,
  });

  final String profileName;
  final List<RoomLight> rooms;
  final EnergyUsage energyUsage;
  final SensorSnapshot? snapshot;
  final bool connected;
  final DateTime? lastUpdated;
  final int gasThreshold;
  final bool hasUnreadNotification;
  final bool relayOn;
  final bool clotheslineOn;
  final bool tvOn;
  final void Function(RoomLight, bool) onLightToggle;
  final ValueChanged<bool> onAllLights;
  final ValueChanged<bool> onRelayToggle;
  final ValueChanged<bool> onClotheslineToggle;
  final ValueChanged<bool> onTvToggle;
  final VoidCallback onClotheslineTap;
  final VoidCallback onTvTap;
  final ValueChanged<RoomLight> onLightTap;
  final VoidCallback onPumpTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProfileTap;
  final Future<void> Function() onRetry;
  final VoidCallback onViewSensors;
  final VoidCallback onViewElectricity;

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  String _selectedRoom = 'semua';
  BuildContext? _deviceActionsSheetContext;

  List<RoomLight> get rooms => _selectedRoom == 'semua'
      ? widget.rooms
      : widget.rooms.where((room) => room.id == _selectedRoom).toList();
  bool get _showPump => _selectedRoom == 'semua';
  EnergyUsage get energyUsage => widget.energyUsage;
  SensorSnapshot? get snapshot => widget.snapshot;
  bool get connected => widget.connected;
  DateTime? get lastUpdated => widget.lastUpdated;
  int get gasThreshold => widget.gasThreshold;
  bool get relayOn => widget.relayOn;
  bool get clotheslineOn => widget.clotheslineOn;
  bool get tvOn => widget.tvOn;
  void Function(RoomLight, bool) get onLightToggle => widget.onLightToggle;
  ValueChanged<bool> get onAllLights => widget.onAllLights;
  ValueChanged<bool> get onRelayToggle => widget.onRelayToggle;
  ValueChanged<bool> get onClotheslineToggle => widget.onClotheslineToggle;
  ValueChanged<bool> get onTvToggle => widget.onTvToggle;
  VoidCallback get onClotheslineTap => widget.onClotheslineTap;
  VoidCallback get onTvTap => widget.onTvTap;
  ValueChanged<RoomLight> get onLightTap => widget.onLightTap;
  VoidCallback get onPumpTap => widget.onPumpTap;
  VoidCallback get onNotificationsTap => widget.onNotificationsTap;
  VoidCallback get onProfileTap => widget.onProfileTap;
  Future<void> Function() get onRetry => widget.onRetry;
  VoidCallback get onViewSensors => widget.onViewSensors;
  VoidCallback get onViewElectricity => widget.onViewElectricity;

  @override
  void didUpdateWidget(covariant ControlScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.connected && !connected) {
      final sheetContext = _deviceActionsSheetContext;
      _deviceActionsSheetContext = null;
      if (sheetContext != null && sheetContext.mounted) {
        Navigator.of(sheetContext).maybePop();
      }
    }
  }

  String get _greeting {
    return greetingForHour(DateTime.now().hour);
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: context.space.active,
    backgroundColor: context.space.surface,
    onRefresh: onRetry,
    child: CustomScrollView(
      key: const PageStorageKey('control-reference'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 118),
            sliver: SliverList.list(
              children: [
                _header(context),
                const SizedBox(height: 24),
                _conditionPanel(context),
                const SizedBox(height: 18),
                _electricityPanel(context),
                const SizedBox(height: 18),
                _roomFilter(context),
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_selectedRoom),
                    child: _devicesPanel(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _header(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_greeting.toUpperCase()}, '
              '${widget.profileName.trim().isEmpty ? 'PENGGUNA' : widget.profileName.trim().toUpperCase()}',
              style: TextStyle(
                color: context.space.inkMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Rumah Smart Space',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: -.5,
              ),
            ),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.space.surface,
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [
            BoxShadow(
              color: Color(0x102B1820),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: onNotificationsTap,
                  icon: Icon(
                    Icons.notifications_none_rounded,
                    color: context.space.active,
                  ),
                ),
                if (widget.hasUnreadNotification)
                  Positioned(
                    right: -2,
                    top: -3,
                    child: Semantics(
                      label: '1 notifikasi belum dibaca',
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: context.space.active,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: context.space.surface,
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '+1',
                          style: TextStyle(
                            color: context.space.onActive,
                            fontSize: 9,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            IconButton(
              tooltip: 'Profil',
              onPressed: onProfileTap,
              icon: Icon(Icons.person_outline, color: context.space.active),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _roomFilter(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        _filterButton(
          context,
          icon: connected ? Icons.link_rounded : Icons.add_rounded,
          active: true,
          onTap: onRetry,
          tooltip: connected ? 'Sinkronkan hub' : 'Sambungkan hub',
        ),
        const SizedBox(width: 9),
        InkWell(
          onTap: () => setState(() => _selectedRoom = 'semua'),
          borderRadius: BorderRadius.circular(99),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _selectedRoom == 'semua'
                  ? context.space.active
                  : context.space.muted,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'Semua',
              style: TextStyle(
                color: _selectedRoom == 'semua'
                    ? context.space.onActive
                    : context.space.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        _filterButton(
          context,
          icon: Icons.weekend_outlined,
          active: _selectedRoom == 'tengah',
          onTap: () => setState(() => _selectedRoom = 'tengah'),
          tooltip: 'Ruang Tengah',
        ),
        _filterButton(
          context,
          icon: Icons.bed_outlined,
          active: _selectedRoom == 'kamar',
          onTap: () => setState(() => _selectedRoom = 'kamar'),
          tooltip: 'Kamar',
        ),
        _filterButton(
          context,
          icon: Icons.soup_kitchen_outlined,
          active: _selectedRoom == 'dapur',
          onTap: () => setState(() => _selectedRoom = 'dapur'),
          tooltip: 'Dapur',
        ),
        _filterButton(
          context,
          icon: Icons.wb_twilight_outlined,
          active: _selectedRoom == 'depan',
          onTap: () => setState(() => _selectedRoom = 'depan'),
          tooltip: 'Depan',
        ),
        _filterButton(
          context,
          icon: Icons.palette_outlined,
          active: _selectedRoom == 'art',
          onTap: () => setState(() => _selectedRoom = 'art'),
          tooltip: 'Ruang ART',
        ),
      ],
    ),
  );

  Widget _filterButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    bool active = false,
    VoidCallback? onTap,
  }) => Padding(
    padding: const EdgeInsets.only(right: 5),
    child: Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: active ? context.space.active : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 21,
            color: active ? context.space.onActive : context.space.inkMuted,
          ),
        ),
      ),
    ),
  );

  Widget _conditionPanel(BuildContext context) {
    final temperature = snapshot?.temperature;
    final humidity = snapshot?.humidity.round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.space.muted,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kondisi Rumah',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Smart Space',
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.water_drop_rounded,
                size: 16,
                color: context.space.ink,
              ),
              const SizedBox(width: 4),
              Text(
                humidity == null ? '—' : '$humidity%',
                style: TextStyle(
                  color: context.space.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                temperature?.toStringAsFixed(1) ?? '—',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w500,
                  height: 1,
                  letterSpacing: -3,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 3),
                child: Text(
                  '°',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: _sensorAction(context, Icons.water_outlined, 'Udara'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sensorAction(
                  context,
                  Icons.warning_amber_rounded,
                  'Gas',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sensorAction(
                  context,
                  Icons.water_drop_outlined,
                  'Hujan',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sensorAction(context, Icons.grass_outlined, 'Tanah'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _electricityPanel(BuildContext context) => Semantics(
    label:
        'Penggunaan listrik saat ini ${energyUsage.currentKilowatts.toStringAsFixed(3)} kilowatt',
    button: true,
    child: Material(
      color: context.space.muted,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onViewElectricity,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Penggunaan Listrik',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Pemakaian rumah hari ini',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.electric_bolt_rounded,
                    color: context.space.active,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    energyUsage.currentKilowatts.toStringAsFixed(3),
                    style: const TextStyle(
                      fontSize: 52,
                      height: .95,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -2,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 5, top: 7),
                    child: Text(
                      'kW',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _energyMetric(
                      context,
                      value: energyUsage.dailyKwh.toStringAsFixed(3),
                      label: 'kWh hari ini',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _energyMetric(
                      context,
                      value: '${energyUsage.activeDeviceCount}',
                      label: 'Perangkat aktif',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _energyMetric(
                      context,
                      value: _formatRupiah(energyUsage.estimatedCost),
                      label: 'Estimasi biaya',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _energyMetric(
    BuildContext context, {
    required String value,
    required String label,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 84),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: context.space.active,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.space.inkMuted,
            fontSize: 12,
            height: 1.2,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  String _formatRupiah(double value) {
    final digits = value.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp $grouped';
  }

  Widget _sensorAction(
    BuildContext context,
    IconData icon,
    String label, {
    bool danger = false,
  }) => InkWell(
    onTap: onViewSensors,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
      decoration: BoxDecoration(
        color: context.space.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 25,
            color: danger ? SpacePalette.danger : context.space.active,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _devicesPanel(BuildContext context) {
    final itemCount = rooms.length + (_showPump ? 3 : 0);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.space.muted,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Row(
              children: [
                const Text(
                  'Perangkat',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  key: const ValueKey('device-actions-button'),
                  tooltip: 'Opsi perangkat',
                  onPressed: connected
                      ? () => _showDeviceActions(context)
                      : null,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: context.space.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          GridView.builder(
            primary: false,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: itemCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: .82,
            ),
            itemBuilder: (context, index) {
              if (_showPump && index >= rooms.length) {
                final actuatorIndex = index - rooms.length;
                if (actuatorIndex == 0) {
                  return _PanelActuatorCard(
                    label: 'Pompa',
                    assetPath: 'assets/devices/pompa.png',
                    isOn: relayOn,
                    enabled: connected,
                    toggleKey: const ValueKey('pump-toggle'),
                    onTap: onPumpTap,
                    onToggle: onRelayToggle,
                  );
                }
                if (actuatorIndex == 1) {
                  return _PanelActuatorCard(
                    label: 'Jemuran',
                    assetPath: 'assets/devices/jemuran.png',
                    isOn: clotheslineOn,
                    enabled: connected,
                    toggleKey: const ValueKey('clothesline-toggle'),
                    onTap: onClotheslineTap,
                    onToggle: onClotheslineToggle,
                  );
                }
                return _PanelActuatorCard(
                  label: 'TV',
                  assetPath: 'assets/devices/tv.png',
                  isOn: tvOn,
                  enabled: connected,
                  toggleKey: const ValueKey('tv-toggle'),
                  onTap: onTvTap,
                  onToggle: onTvToggle,
                );
              }
              final room = rooms[index];
              return _PanelDeviceCard(
                room: room,
                assetPath: _assetForRoom(room.id),
                enabled: connected,
                onTap: () => onLightTap(room),
                onToggle: (value) => onLightToggle(room, value),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showDeviceActions(BuildContext context) async {
    final turnOn = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.space.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        _deviceActionsSheetContext = sheetContext;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Aksi Lampu',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _DeviceActionTile(
                icon: Icons.lightbulb_rounded,
                label: 'Hidupkan Semua Lampu',
                onTap: () => Navigator.pop(sheetContext, true),
              ),
              const SizedBox(height: 10),
              _DeviceActionTile(
                icon: Icons.lightbulb_outline_rounded,
                label: 'Matikan Semua Lampu',
                onTap: () => Navigator.pop(sheetContext, false),
              ),
            ],
          ),
        );
      },
    );
    _deviceActionsSheetContext = null;
    if (!mounted || !connected || turnOn == null) return;
    onAllLights(turnOn);
  }

  String _assetForRoom(String id) => switch (id) {
    'tengah' => 'assets/devices/lamp_tengah.png',
    'kamar' => 'assets/devices/lamp_kamar.png',
    'dapur' => 'assets/devices/lamp_dapur.png',
    'depan' => 'assets/devices/lamp_depan.png',
    'art' => 'assets/devices/lamp_art.png',
    _ => 'assets/devices/lamp_tengah.png',
  };
}

class _DeviceActionTile extends StatelessWidget {
  const _DeviceActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.space.muted,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 25, color: context.space.active),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.space.inkMuted),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PanelDeviceCard extends StatelessWidget {
  const _PanelDeviceCard({
    required this.room,
    required this.assetPath,
    required this.enabled,
    required this.onTap,
    required this.onToggle,
  });

  final RoomLight room;
  final String assetPath;
  final bool enabled;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Lampu ${room.name}, ${room.isOn ? 'aktif' : 'mati'}',
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: context.space.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              room.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              room.isOn ? 'Menyala' : 'Mati',
              style: TextStyle(color: context.space.inkMuted, fontSize: 11),
            ),
            Expanded(
              child: Center(
                child: Opacity(
                  opacity: room.isOn ? 1 : .72,
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Gambar lampu ${room.name}',
                  ),
                ),
              ),
            ),
            Row(
              children: [
                SpaceToggle(
                  value: room.isOn,
                  onChanged: enabled ? onToggle : null,
                ),
                const Spacer(),
                Text(
                  '${room.brightness.round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _PanelActuatorCard extends StatelessWidget {
  const _PanelActuatorCard({
    required this.label,
    required this.assetPath,
    required this.isOn,
    required this.enabled,
    required this.toggleKey,
    required this.onToggle,
    this.onTap,
  });

  final String label;
  final String assetPath;
  final bool isOn;
  final bool enabled;
  final Key toggleKey;
  final VoidCallback? onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label, ${isOn ? 'aktif' : 'nonaktif'}',
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: context.space.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 2,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            Text(
              isOn ? 'Aktif' : 'Nonaktif',
              style: TextStyle(color: context.space.inkMuted, fontSize: 11),
            ),
            Expanded(
              child: Center(
                child: Opacity(
                  opacity: isOn ? 1 : .72,
                  child: Image.asset(
                    assetPath,
                    key: ValueKey('$label-image'),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Gambar $label',
                  ),
                ),
              ),
            ),
            SpaceToggle(
              key: toggleKey,
              value: isOn,
              onChanged: enabled ? onToggle : null,
            ),
          ],
        ),
      ),
    ),
  );
}
