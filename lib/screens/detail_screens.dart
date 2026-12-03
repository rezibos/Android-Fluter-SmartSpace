import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/room_light.dart';
import '../models/sensor_snapshot.dart';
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
  });
  final bool isOn;
  final ValueChanged<bool> onChanged;
  @override
  State<PumpDetailScreen> createState() => _PumpDetailScreenState();
}

class _PumpDetailScreenState extends State<PumpDetailScreen> {
  late bool isOn = widget.isOn;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Pompa Air'),
    ),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.space.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: context.space.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: isOn ? context.space.active : context.space.muted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.water_drop_outlined,
                    color: isOn ? context.space.onActive : context.space.ink,
                    size: 46,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  isOn ? 'Pompa Aktif' : 'Pompa Nonaktif',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tandon Utama • Status mengikuti Smart Space Hub',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.space.inkMuted),
                ),
                const SizedBox(height: 24),
                SpaceToggle(
                  value: isOn,
                  onChanged: (value) {
                    setState(() => isOn = value);
                    widget.onChanged(value);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.snapshotListenable,
    required this.connectedListenable,
    required this.gasThreshold,
  });
  final ValueListenable<SensorSnapshot?> snapshotListenable;
  final ValueListenable<bool> connectedListenable;
  final int gasThreshold;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Notifikasi'),
    ),
    body: ValueListenableBuilder<SensorSnapshot?>(
      valueListenable: snapshotListenable,
      builder: (context, snapshot, _) => ValueListenableBuilder<bool>(
        valueListenable: connectedListenable,
        builder: (context, connected, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'HARI INI',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            if (!connected || snapshot == null)
              const _Notice(
                icon: Icons.wifi_off_rounded,
                title: 'ESP32 tidak terhubung',
                detail: 'Status keamanan terkini belum dapat dipastikan.',
              )
            else if (snapshot.isGasDanger(gasThreshold))
              const _Notice(
                icon: Icons.warning_amber_rounded,
                title: 'Gas bocor terdeteksi',
                detail: 'Kadar gas melewati batas aman.',
                danger: true,
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Column(
                    children: [
                      Icon(Icons.pets_outlined, size: 72),
                      SizedBox(height: 16),
                      Text(
                        'Belum ada peringatan. Rumahmu aman.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.detail,
    this.danger = false,
  });
  final IconData icon;
  final String title;
  final String detail;
  final bool danger;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: danger ? SpacePalette.danger : context.space.surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Icon(icon, color: danger ? Colors.white : context.space.ink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: danger ? Colors.white : context.space.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: TextStyle(
                  color: danger ? Colors.white : context.space.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onLogout});
  final Future<void> Function() onLogout;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Profil'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: context.space.muted,
          child: Icon(Icons.person_outline, color: context.space.ink, size: 44),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Text(
            'Willy',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 28),
        const TextField(
          decoration: InputDecoration(
            labelText: 'NAMA LENGKAP',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const TextField(
          decoration: InputDecoration(
            labelText: 'EMAIL',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const TextField(
          decoration: InputDecoration(
            labelText: 'NOMOR HP',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profil lokal disimpan.')),
            ),
            child: const Text('Simpan Perubahan'),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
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
            if (confirmed == true) await onLogout();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: SpacePalette.danger,
            minimumSize: const Size.fromHeight(52),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar'),
        ),
      ],
    ),
  );
}
