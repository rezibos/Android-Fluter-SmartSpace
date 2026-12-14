import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../models/room_light.dart';
import '../models/user_profile.dart';
import '../services/device_activity_store.dart';
import '../services/profile_service.dart';
import '../services/profile_photo_picker.dart';
import '../services/pump_activity_store.dart';
import '../theme/space_theme.dart';
import '../widgets/space_widgets.dart';

String lightAssetForRoom(String roomId) => switch (roomId) {
  'tengah' => 'assets/devices/lamp_tengah.png',
  'kamar' => 'assets/devices/lamp_kamar.png',
  'dapur' => 'assets/devices/lamp_dapur.png',
  'depan' => 'assets/devices/lamp_depan.png',
  'art' => 'assets/devices/lamp_art.png',
  _ => 'assets/devices/lamp_tengah.png',
};

class DeviceHeroDetailScreen extends StatefulWidget {
  const DeviceHeroDetailScreen._({
    required this.title,
    required this.assetPath,
    required this.readyMessage,
    required this.activeMessage,
    required this.activateLabel,
    required this.deactivateLabel,
    required this.metricLabel,
    required this.metricValue,
    required this.metricIcon,
    required this.deviceId,
    required this.isOn,
    required this.onChanged,
    this.now,
  });

  factory DeviceHeroDetailScreen.clothesline({
    required bool isOn,
    required Future<bool> Function(bool) onChanged,
    DateTime Function()? now,
  }) => DeviceHeroDetailScreen._(
    title: 'Jemuran',
    assetPath: 'assets/devices/jemuran.png',
    readyMessage: 'SIAP MENARIK JEMURAN',
    activeMessage: 'JEMURAN SEDANG DITARIK',
    activateLabel: 'Aktifkan Jemuran',
    deactivateLabel: 'Kembalikan Jemuran',
    metricLabel: 'Mode otomatis',
    metricValue: 'Hujan aktif',
    metricIcon: Icons.water_drop_outlined,
    deviceId: 'clothesline',
    isOn: isOn,
    onChanged: onChanged,
    now: now,
  );

  factory DeviceHeroDetailScreen.tv({
    required bool isOn,
    required Future<bool> Function(bool) onChanged,
    DateTime Function()? now,
  }) => DeviceHeroDetailScreen._(
    title: 'TV',
    assetPath: 'assets/devices/tv.png',
    readyMessage: 'SIAP MENYALAKAN LAYAR',
    activeMessage: 'LAYAR SEDANG AKTIF',
    activateLabel: 'Hidupkan TV',
    deactivateLabel: 'Matikan TV',
    metricLabel: 'Koneksi layar',
    metricValue: 'Samsung',
    metricIcon: Icons.tv_rounded,
    deviceId: 'tv',
    isOn: isOn,
    onChanged: onChanged,
    now: now,
  );

  final String title;
  final String assetPath;
  final String readyMessage;
  final String activeMessage;
  final String activateLabel;
  final String deactivateLabel;
  final String metricLabel;
  final String metricValue;
  final IconData metricIcon;
  final String deviceId;
  final bool isOn;
  final Future<bool> Function(bool) onChanged;
  final DateTime Function()? now;

  @override
  State<DeviceHeroDetailScreen> createState() => _DeviceHeroDetailScreenState();
}

class _DeviceHeroDetailScreenState extends State<DeviceHeroDetailScreen> {
  late bool isOn = widget.isOn;
  late final DateTime Function() now = widget.now ?? DateTime.now;
  late final DeviceActivityStore activityStore = DeviceActivityStore(
    widget.deviceId,
  );
  bool commandInFlight = false;
  DateTime? lastActivatedAt;

  @override
  void initState() {
    super.initState();
    _loadLastActivatedAt();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('device-detail-scroll'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.maybePop(context),
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(height: 8),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 26),
            _DeviceControlHero(
              title: widget.title,
              assetPath: widget.assetPath,
              statusMessage: isOn ? widget.activeMessage : widget.readyMessage,
              activateLabel: widget.activateLabel,
              deactivateLabel: widget.deactivateLabel,
              isOn: isOn,
              enabled: !commandInFlight,
              onChanged: (_) => _toggle(),
            ),
            const SizedBox(height: 14),
            _PumpMetricRow(
              icon: widget.metricIcon,
              label: widget.metricLabel.toUpperCase(),
              value: widget.metricValue,
            ),
            const SizedBox(height: 10),
            _PumpMetricRow(
              icon: Icons.schedule_rounded,
              label: 'AKTIF TERAKHIR',
              value: _lastActivatedLabel,
            ),
          ],
        ),
      ),
    ),
  );

  String get _lastActivatedLabel {
    final value = lastActivatedAt;
    if (value == null) return '--:--';
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _toggle() async {
    final next = !isOn;
    setState(() => commandInFlight = true);
    final succeeded = await widget.onChanged(next);
    if (!mounted) return;
    setState(() {
      commandInFlight = false;
      if (!succeeded) return;
      isOn = next;
      if (next) lastActivatedAt = now();
    });
    if (succeeded && next) {
      try {
        await activityStore.save(lastActivatedAt!);
      } on Object {
        // The device command succeeded; retain the live time if saving fails.
      }
    }
  }

  Future<void> _loadLastActivatedAt() async {
    try {
      final stored = await activityStore.load();
      if (!mounted || stored == null || lastActivatedAt != null) return;
      setState(() => lastActivatedAt = stored);
    } on Object {
      // Keep the empty time when local storage is unavailable.
    }
  }
}

class _DeviceControlHero extends StatelessWidget {
  const _DeviceControlHero({
    required this.title,
    required this.assetPath,
    required this.statusMessage,
    required this.activateLabel,
    required this.deactivateLabel,
    required this.isOn,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String assetPath;
  final String statusMessage;
  final String activateLabel;
  final String deactivateLabel;
  final bool isOn;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('device-control-card'),
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
    decoration: BoxDecoration(
      color: context.space.surface,
      border: Border.all(color: context.space.border),
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      children: [
        AnimatedOpacity(
          opacity: isOn ? 1 : .76,
          duration: const Duration(milliseconds: 200),
          child: SizedBox(
            height: 210,
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              semanticLabel: 'Gambar $title',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          statusMessage,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.space.active,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '$title ${isOn ? 'Aktif' : 'Nonaktif'}',
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton.icon(
            key: const ValueKey('device-hero-action'),
            onPressed: enabled ? () => onChanged(!isOn) : null,
            style: FilledButton.styleFrom(
              backgroundColor: isOn
                  ? context.space.muted
                  : context.space.active,
              foregroundColor: isOn
                  ? context.space.ink
                  : context.space.onActive,
              disabledBackgroundColor: isOn
                  ? context.space.muted
                  : context.space.active,
              disabledForegroundColor: isOn
                  ? context.space.ink
                  : context.space.onActive,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isOn ? context.space.border : context.space.active,
                ),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: enabled
                ? Icon(
                    isOn
                        ? Icons.power_settings_new_rounded
                        : Icons.play_arrow_rounded,
                    size: 22,
                  )
                : SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: isOn ? context.space.ink : context.space.onActive,
                    ),
                  ),
            label: Text(
              enabled
                  ? (isOn ? deactivateLabel : activateLabel)
                  : 'Memproses...',
            ),
          ),
        ),
      ],
    ),
  );
}

class LightDetailScreen extends StatefulWidget {
  const LightDetailScreen({
    super.key,
    required this.room,
    required this.onToggle,
    required this.onBrightness,
  });
  final RoomLight room;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onBrightness;

  @override
  State<LightDetailScreen> createState() => _LightDetailScreenState();
}

class _LightDetailScreenState extends State<LightDetailScreen> {
  late bool isOn = widget.room.isOn;
  late double brightness = widget.room.brightness;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentHeight = math.max(constraints.maxHeight - 40, 760.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: SizedBox(
              key: const ValueKey('light-detail-content'),
              height: contentHeight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _LightOverview(
                      room: widget.room,
                      isOn: isOn,
                      brightness: brightness,
                      onPowerChanged: _setPower,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text(
                        'Kecerahan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${brightness.round()}%',
                        style: TextStyle(
                          color: context.space.inkMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: brightness.clamp(10, 100),
                    min: 10,
                    max: 100,
                    onChanged: isOn
                        ? (value) => setState(() => brightness = value)
                        : null,
                    onChangeEnd: isOn ? widget.onBrightness : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Text(
                          'Low',
                          style: TextStyle(color: context.space.inkMuted),
                        ),
                        const Spacer(),
                        Text(
                          'High',
                          style: TextStyle(color: context.space.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  void _setPower(bool value) {
    setState(() => isOn = value);
    widget.onToggle(value);
  }
}

class _BrightnessArc extends StatelessWidget {
  const _BrightnessArc({
    required this.progress,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
  });

  final double progress;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final radiusX = constraints.maxWidth * .96;
      final radiusY = math.min(constraints.maxHeight * .49, radiusX * 1.45);
      final centerY = math.min(constraints.maxHeight / 2, radiusY + 36);
      return Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BrightnessArcPainter(
                progress: progress,
                active: active,
                activeColor: activeColor,
                inactiveColor: inactiveColor,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: math.max(0, centerY - radiusY - 26),
            child: Text(
              'High',
              style: TextStyle(
                color: context.space.inkMuted,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: math.min(constraints.maxHeight - 20, centerY + radiusY + 10),
            child: Text(
              'Low',
              style: TextStyle(
                color: context.space.inkMuted,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _LightOverview extends StatelessWidget {
  const _LightOverview({
    required this.room,
    required this.isOn,
    required this.brightness,
    required this.onPowerChanged,
  });

  final RoomLight room;
  final bool isOn;
  final double brightness;
  final ValueChanged<bool> onPowerChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      final arcTop = height * .23;
      final arcWidth = width * .48;
      final percentageTop = height * .58;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -12,
            top: 0,
            child: IconButton(
              tooltip: 'Kembali',
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          Positioned(
            left: 8,
            top: 58,
            width: width * .55,
            child: Text(
              'Lampu ${room.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                letterSpacing: -.5,
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 112,
            child: SpaceToggle(
              value: isOn,
              onChanged: onPowerChanged,
              semanticLabel: 'Lampu ${room.name} ${isOn ? 'menyala' : 'mati'}',
            ),
          ),
          Positioned(
            right: -4,
            top: 0,
            width: width * .58,
            height: height * .49,
            child: _LampVisual(
              assetPath: lightAssetForRoom(room.id),
              roomName: room.name,
              isOn: isOn,
            ),
          ),
          Positioned(
            left: 8,
            top: arcTop,
            bottom: 0,
            width: arcWidth,
            child: _BrightnessArc(
              progress: brightness / 100,
              active: isOn,
              activeColor: context.space.active,
              inactiveColor: context.space.border,
            ),
          ),
          Positioned(
            right: 0,
            top: percentageTop,
            width: width * .46,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  key: const ValueKey('brightness-percentage'),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${brightness.round()}%',
                    maxLines: 1,
                    style: TextStyle(
                      color: isOn ? context.space.ink : context.space.inkMuted,
                      fontSize: 58,
                      height: .95,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -2,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Kecerahan',
                  style: TextStyle(
                    color: context.space.inkMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _LampVisual extends StatelessWidget {
  const _LampVisual({
    required this.assetPath,
    required this.roomName,
    required this.isOn,
  });

  final String assetPath;
  final String roomName;
  final bool isOn;

  static const _grayscale = ColorFilter.matrix([
    .2126,
    .7152,
    .0722,
    0,
    0,
    .2126,
    .7152,
    .0722,
    0,
    0,
    .2126,
    .7152,
    .0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: isOn ? 1 : 0,
        child: Container(
          width: 190,
          height: 190,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                context.space.accent.withValues(alpha: .24),
                context.space.accent.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
      AnimatedOpacity(
        key: const ValueKey('light-device-image'),
        duration: const Duration(milliseconds: 220),
        opacity: isOn ? 1 : .42,
        child: ColorFiltered(
          colorFilter: isOn
              ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
              : _grayscale,
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            alignment: Alignment.topCenter,
            semanticLabel:
                'Gambar lampu $roomName ${isOn ? 'menyala' : 'mati'}',
          ),
        ),
      ),
    ],
  );
}

class _BrightnessArcPainter extends CustomPainter {
  const _BrightnessArcPainter({
    required this.progress,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
  });

  final double progress;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radiusX = size.width * .96;
    final radiusY = math.min(size.height * .49, radiusX * 1.45);
    final center = Offset(0, math.min(size.height / 2, radiusY + 36));
    final rect = Rect.fromCenter(
      center: center,
      width: radiusX * 2,
      height: radiusY * 2,
    );
    final track = Paint()
      ..color = inactiveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final value = Paint()
      ..color = active ? activeColor : inactiveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, math.pi, false, track);

    final angle = math.pi / 2 - math.pi * progress;
    canvas.drawArc(rect, angle, math.pi * progress, false, value);
    final thumb = Offset(
      center.dx + radiusX * math.cos(angle),
      center.dy + radiusY * math.sin(angle),
    );
    canvas.drawCircle(thumb, 7, Paint()..color = value.color);
  }

  @override
  bool shouldRepaint(covariant _BrightnessArcPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      active != oldDelegate.active ||
      activeColor != oldDelegate.activeColor ||
      inactiveColor != oldDelegate.inactiveColor;
}

class PumpDetailScreen extends StatefulWidget {
  const PumpDetailScreen({
    super.key,
    required this.isOn,
    required this.onChanged,
    this.activityStore,
    this.now,
  });
  final bool isOn;
  final Future<bool> Function(bool) onChanged;
  final PumpActivityStore? activityStore;
  final DateTime Function()? now;
  @override
  State<PumpDetailScreen> createState() => _PumpDetailScreenState();
}

class _PumpDetailScreenState extends State<PumpDetailScreen> {
  late bool isOn = widget.isOn;
  late final PumpActivityStore activityStore =
      widget.activityStore ?? PlatformPumpActivityStore();
  late final DateTime Function() now = widget.now ?? DateTime.now;
  DateTime? lastActivatedAt;
  bool commandInFlight = false;

  @override
  void initState() {
    super.initState();
    _loadLastActivatedAt();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('pump-detail-scroll'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pompa Air',
              style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 26),
            _PumpHero(
              isOn: isOn,
              enabled: !commandInFlight,
              onChanged: _setPump,
            ),
            const SizedBox(height: 14),
            _PumpMetricRow(
              icon: Icons.bolt_rounded,
              label: 'ESTIMASI DAYA',
              value: isOn ? '65 W' : '0 W',
            ),
            const SizedBox(height: 10),
            _PumpMetricRow(
              icon: Icons.schedule_rounded,
              label: 'AKTIF TERAKHIR',
              value: _lastActivatedLabel,
            ),
          ],
        ),
      ),
    ),
  );

  String get _lastActivatedLabel {
    final value = lastActivatedAt;
    if (value == null) return '--:--';
    return '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _loadLastActivatedAt() async {
    try {
      final stored = await activityStore.load();
      if (!mounted || stored == null || lastActivatedAt != null) return;
      setState(() => lastActivatedAt = stored);
    } on Object {
      // Keep the empty state when local storage is unavailable.
    }
  }

  Future<void> _setPump(bool value) async {
    if (commandInFlight) return;
    setState(() => commandInFlight = true);
    final succeeded = await widget.onChanged(value);
    if (!mounted) return;
    setState(() {
      commandInFlight = false;
      if (!succeeded) return;
      isOn = value;
      if (value) lastActivatedAt = now();
    });
    if (succeeded && value) {
      try {
        await activityStore.save(lastActivatedAt!);
      } on Object {
        // The relay succeeded; keep the live timestamp if persistence fails.
      }
    }
  }
}

class _PumpHero extends StatelessWidget {
  const _PumpHero({
    required this.isOn,
    required this.enabled,
    required this.onChanged,
  });

  final bool isOn;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: context.space.border),
    ),
    child: Column(
      children: [
        const _PumpTankIllustration(),
        const SizedBox(height: 8),
        Text(
          isOn ? 'AIR MENGALIR KE KAMAR MANDI' : 'SIAP MENGALIRKAN AIR',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.space.active,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          isOn ? 'Pompa Aktif' : 'Pompa Nonaktif',
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 58,
          child: FilledButton.icon(
            key: const ValueKey('pump-action-button'),
            onPressed: enabled ? () => onChanged(!isOn) : null,
            style: FilledButton.styleFrom(
              backgroundColor: isOn
                  ? context.space.muted
                  : context.space.active,
              foregroundColor: isOn
                  ? context.space.ink
                  : context.space.onActive,
              disabledBackgroundColor: isOn
                  ? context.space.muted
                  : context.space.active,
              disabledForegroundColor: isOn
                  ? context.space.ink
                  : context.space.onActive,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isOn ? context.space.border : context.space.active,
                ),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            icon: enabled
                ? Icon(
                    isOn
                        ? Icons.power_settings_new_rounded
                        : Icons.play_arrow_rounded,
                    size: 22,
                  )
                : SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: isOn ? context.space.ink : context.space.onActive,
                    ),
                  ),
            label: Text(
              enabled
                  ? (isOn ? 'Matikan Pompa' : 'Nyalakan Pompa')
                  : 'Memproses...',
            ),
          ),
        ),
      ],
    ),
  );
}

class _PumpTankIllustration extends StatelessWidget {
  const _PumpTankIllustration();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pompa air tandon utama',
    image: true,
    child: SizedBox(
      key: const ValueKey('pump-tank-illustration'),
      width: 220,
      height: 170,
      child: Image.asset(
        'assets/devices/pompa.png',
        width: 210,
        height: 160,
        fit: BoxFit.contain,
        semanticLabel: 'Gambar pompa air tandon utama',
      ),
    ),
  );
}

class _PumpMetricRow extends StatelessWidget {
  const _PumpMetricRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 68),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.space.border),
    ),
    child: Row(
      children: [
        Icon(icon, color: context.space.active, size: 25),
        const SizedBox(width: 22),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: context.space.inkMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: .3,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.notificationsListenable,
    required this.onDismissed,
  });

  final ValueListenable<List<AppNotification>> notificationsListenable;
  final ValueChanged<String> onDismissed;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Notifikasi'),
    ),
    body: ValueListenableBuilder<List<AppNotification>>(
      valueListenable: notificationsListenable,
      builder: (context, notifications, _) {
        const sectionTitle = Text(
          'HARI INI',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        );
        if (notifications.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionTitle,
                Expanded(child: Center(child: _EmptyNotifications())),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            sectionTitle,
            const SizedBox(height: 12),
            for (var index = 0; index < notifications.length; index++) ...[
              _DismissibleNotice(
                notification: notifications[index],
                onDismissed: onDismissed,
              ),
              if (index != notifications.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
      },
    ),
  );
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      key: ValueKey('empty-notifications-content'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.pets_outlined, size: 72),
        SizedBox(height: 16),
        Text('Belum ada notifikasi', textAlign: TextAlign.center),
      ],
    ),
  );
}

class _DismissibleNotice extends StatelessWidget {
  const _DismissibleNotice({
    required this.notification,
    required this.onDismissed,
  });

  final AppNotification notification;
  final ValueChanged<String> onDismissed;

  @override
  Widget build(BuildContext context) => Dismissible(
    key: ValueKey('notification-${notification.id}'),
    direction: DismissDirection.horizontal,
    onDismissed: (_) => onDismissed(notification.id),
    child: _Notice(notification: notification),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final config = switch (notification.type) {
      AppNotificationType.gas => (
        icon: Icons.warning_amber_rounded,
        title: 'Gas bocor terdeteksi',
        detail: 'Kadar gas melewati batas aman.',
        danger: true,
      ),
      AppNotificationType.rain => (
        icon: Icons.water_drop_outlined,
        title: 'Hujan terdeteksi',
        detail: 'Sensor mendeteksi air hujan di area rumah.',
        danger: false,
      ),
      AppNotificationType.hubOffline => (
        icon: Icons.wifi_off_rounded,
        title: 'ESP32 tidak terhubung',
        detail: 'Status keamanan terkini belum dapat dipastikan.',
        danger: false,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: config.danger ? SpacePalette.danger : context.space.surface,
        borderRadius: BorderRadius.circular(24),
        border: config.danger ? null : Border.all(color: context.space.border),
      ),
      child: Row(
        children: [
          Icon(
            config.icon,
            color: config.danger ? Colors.white : context.space.active,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  config.title,
                  style: TextStyle(
                    color: config.danger ? Colors.white : context.space.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  config.detail,
                  style: TextStyle(
                    color: config.danger
                        ? Colors.white
                        : context.space.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileSheet extends StatefulWidget {
  const ProfileSheet({
    super.key,
    required this.profileService,
    required this.onLogout,
    this.photoPicker,
  });

  final ProfileService profileService;
  final Future<void> Function() onLogout;
  final ProfilePhotoPicker? photoPicker;

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<ProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;
  String _displayUsername = '';
  String? _photoBase64;

  ProfilePhotoPicker get _photoPicker =>
      widget.photoPicker ?? PlatformProfilePhotoPicker();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.profileService.load();
      if (!mounted) return;
      _usernameController.text = profile.username;
      _phoneController.text = profile.phone;
      setState(() {
        _displayUsername = profile.username;
        _photoBase64 = profile.photoBase64;
        _loading = false;
      });
    } on ProfileException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final profile = UserProfile(
      username: _usernameController.text.trim(),
      phone: _phoneController.text.trim(),
      photoBase64: _photoBase64,
    );
    try {
      final saved = await widget.profileService.save(profile);
      if (mounted) Navigator.pop(context, saved);
    } on ProfileException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_uploadingPhoto) return;
    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final result = await _photoPicker.pick();
      if (!mounted) return;
      if (result.type == ProfilePhotoPickResultType.permissionDenied) {
        setState(() {
          _uploadingPhoto = false;
          _error = 'Izin galeri diperlukan untuk memilih foto profil.';
        });
        return;
      }
      final photo = result.photo;
      if (photo == null) {
        setState(() => _uploadingPhoto = false);
        return;
      }
      final saved = await widget.profileService.uploadPhoto(
        photo.bytes,
        photo.extension,
      );
      if (!mounted) return;
      setState(() {
        _photoBase64 = saved.photoBase64;
        _uploadingPhoto = false;
      });
    } on ProfileException catch (error) {
      if (!mounted) return;
      setState(() {
        _uploadingPhoto = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _uploadingPhoto = false;
        _error = 'Galeri tidak dapat dibuka. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _usernameController.text.isEmpty
        ? _loadFailure()
        : Form(
            key: _formKey,
            child: ListView(
              children: [
                const Text(
                  'Profil',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Semantics(
                    button: true,
                    label: 'Ubah foto profil',
                    child: InkWell(
                      onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                      customBorder: const CircleBorder(),
                      child: SizedBox.square(
                        dimension: 94,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: context.space.muted,
                              foregroundImage: _photoBase64 == null
                                  ? null
                                  : MemoryImage(base64Decode(_photoBase64!)),
                              onForegroundImageError: _photoBase64 == null
                                  ? null
                                  : (_, _) {},
                              child: Icon(
                                Icons.person_outline,
                                color: context.space.ink,
                                size: 40,
                              ),
                            ),
                            Positioned(
                              right: 1,
                              bottom: 1,
                              child: Container(
                                width: 31,
                                height: 31,
                                decoration: BoxDecoration(
                                  color: context.space.active,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.space.surface,
                                    width: 3,
                                  ),
                                ),
                                child: Icon(
                                  Icons.camera_alt_rounded,
                                  color: context.space.onActive,
                                  size: 16,
                                ),
                              ),
                            ),
                            if (_uploadingPhoto)
                              const SizedBox.square(
                                dimension: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Ketuk foto untuk memilih dari galeri',
                    style: TextStyle(
                      color: context.space.inkMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    _displayUsername.isEmpty ? 'Profil' : _displayUsername,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _usernameController,
                  textCapitalization: TextCapitalization.none,
                  autocorrect: false,
                  onChanged: (value) =>
                      setState(() => _displayUsername = value),
                  validator: _validateUsername,
                  decoration: const InputDecoration(
                    labelText: 'USERNAME',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  validator: _validatePhone,
                  decoration: const InputDecoration(
                    labelText: 'NOMOR TELEPON',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: SpacePalette.danger,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan Perubahan'),
                  ),
                ),
                const SizedBox(height: 12),
                _logoutButton(context),
              ],
            ),
          ),
  );

  Widget _loadFailure() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off_outlined, size: 40),
        const SizedBox(height: 12),
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.tonal(onPressed: _load, child: const Text('Coba Lagi')),
      ],
    ),
  );

  Widget _logoutButton(BuildContext context) => TextButton.icon(
    onPressed: () async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Keluar dari akun?'),
          content: const Text(
            'Kamu perlu login kembali untuk mengontrol rumah.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Keluar'),
            ),
          ],
        ),
      );
      if (confirmed == true) await widget.onLogout();
    },
    style: TextButton.styleFrom(
      foregroundColor: SpacePalette.danger,
      backgroundColor: SpacePalette.danger.withValues(alpha: .08),
      minimumSize: const Size.fromHeight(52),
      side: BorderSide(color: SpacePalette.danger.withValues(alpha: .18)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    icon: const Icon(Icons.logout_rounded),
    label: const Text('Keluar'),
  );

  String? _validateUsername(String? value) {
    final username = value?.trim() ?? '';
    if (username.length < 2 ||
        username.length > 30 ||
        !RegExp(r'^[A-Za-z0-9._-]+$').hasMatch(username)) {
      return 'Gunakan 2–30 huruf, angka, titik, garis, atau underscore.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.length < 6 ||
        phone.length > 20 ||
        !RegExp(r'^[0-9+() -]+$').hasMatch(phone)) {
      return 'Masukkan nomor HP yang valid.';
    }
    return null;
  }
}
