import 'dart:convert';

import 'package:flutter/material.dart';

import '../theme/space_theme.dart';
import '../widgets/space_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.profileName,
    this.profilePhotoBase64,
    required this.connected,
    required this.host,
    required this.gasThreshold,
    required this.buzzerEnabled,
    required this.notificationsEnabled,
    required this.themeMode,
    required this.onRefresh,
    required this.onThresholdChanged,
    required this.onBuzzerChanged,
    required this.onNotificationsChanged,
    required this.onThemeChanged,
    required this.onEditHost,
    required this.onProfileTap,
    required this.onLogout,
  });

  final String profileName;
  final String? profilePhotoBase64;
  final bool connected;
  final String host;
  final int gasThreshold;
  final bool buzzerEnabled;
  final bool notificationsEnabled;
  final SpaceThemeMode themeMode;
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onThresholdChanged;
  final ValueChanged<bool> onBuzzerChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final ValueChanged<SpaceThemeMode> onThemeChanged;
  final VoidCallback onEditHost;
  final VoidCallback onProfileTap;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: RefreshIndicator(
      color: context.space.active,
      backgroundColor: context.space.surface,
      onRefresh: onRefresh,
      child: ListView(
        key: const PageStorageKey('settings'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: [
          Text(
            'NEKOUSE',
            style: TextStyle(
              color: context.space.inkMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pengaturan',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          Material(
            color: context.space.active,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onProfileTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: context.space.onActive,
                      foregroundImage: profilePhotoBase64 == null
                          ? null
                          : MemoryImage(base64Decode(profilePhotoBase64!)),
                      onForegroundImageError: profilePhotoBase64 == null
                          ? null
                          : (_, _) {},
                      child: Text(
                        profileName.trim().isEmpty
                            ? '?'
                            : profileName.trim()[0].toUpperCase(),
                        style: TextStyle(
                          color: context.space.active,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profileName,
                            style: TextStyle(
                              color: context.space.onActive,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Profil Kamu',
                            style: TextStyle(
                              color: context.space.onActive.withValues(
                                alpha: .72,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.space.onActive,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _sectionLabel(context, 'PERANGKAT'),
          _settingsGroup(
            context,
            children: [
              _settingsRow(
                context,
                icon: Icons.hub_outlined,
                title: 'Smart Space Hub',
                subtitle: host,
                trailing: Text(
                  connected ? 'Terhubung' : 'Terputus',
                  style: TextStyle(
                    color: connected ? SpacePalette.safe : SpacePalette.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _divider(context),
              _settingsRow(
                context,
                icon: Icons.wifi_rounded,
                title: 'Alamat IP',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ubah & tes',
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.space.inkMuted,
                    ),
                  ],
                ),
                onTap: onEditHost,
              ),
            ],
          ),
          _sectionLabel(context, 'KEAMANAN SENSOR'),
          _settingsGroup(
            context,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _leadingIcon(context, Icons.speed_rounded),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Batas Gas',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Ambang peringatan',
                                style: TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '$gasThreshold',
                          style: TextStyle(
                            color: context.space.active,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Slider(
                      value: gasThreshold.clamp(100, 1000).toDouble(),
                      min: 100,
                      max: 1000,
                      divisions: 90,
                      onChanged: (value) => onThresholdChanged(value.round()),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _rangeLabel(context, 'Aman'),
                          _rangeLabel(context, 'Waspada'),
                          _rangeLabel(context, 'Bahaya'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _divider(context),
              _switchRow(
                context,
                Icons.volume_up_outlined,
                'Alarm Buzzer',
                buzzerEnabled,
                onBuzzerChanged,
              ),
              _divider(context),
              _switchRow(
                context,
                Icons.notifications_none_rounded,
                'Notifikasi Peringatan',
                notificationsEnabled,
                onNotificationsChanged,
              ),
            ],
          ),
          _sectionLabel(context, 'TAMPILAN'),
          _settingsGroup(
            context,
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Warna tema',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _themeSelector(context),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => _confirmLogout(context),
            style: TextButton.styleFrom(
              foregroundColor: SpacePalette.danger,
              backgroundColor: SpacePalette.danger.withValues(alpha: .08),
              minimumSize: const Size.fromHeight(48),
              side: BorderSide(
                color: SpacePalette.danger.withValues(alpha: .18),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar dari akun'),
          ),
        ],
      ),
    ),
  );

  Widget _sectionLabel(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 24, 6, 8),
    child: Text(
      label,
      style: TextStyle(
        color: context.space.inkMuted,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    ),
  );

  Widget _settingsGroup(
    BuildContext context, {
    required List<Widget> children,
  }) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: context.space.border),
    ),
    child: Column(children: children),
  );

  Widget _settingsRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            _leadingIcon(context, icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing,
          ],
        ),
      ),
    ),
  );

  Widget _leadingIcon(BuildContext context, IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: context.space.muted,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: context.space.active, size: 19),
  );

  Widget _divider(BuildContext context) =>
      Divider(height: 1, thickness: 1, indent: 62, color: context.space.border);

  Widget _switchRow(
    BuildContext context,
    IconData icon,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Padding(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        _leadingIcon(context, icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        SpaceToggle(value: value, onChanged: onChanged),
      ],
    ),
  );

  Widget _rangeLabel(BuildContext context, String label) => Text(
    label,
    style: TextStyle(
      color: context.space.inkMuted,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );

  Widget _themeSelector(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.space.muted,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Expanded(
          child: _themeChoice(
            context,
            'Maroon',
            SpaceThemeMode.monochrome,
            const Color(0xFF7A1F35),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _themeChoice(
            context,
            'Oranye',
            SpaceThemeMode.orange,
            const Color(0xFFFF6A1A),
          ),
        ),
      ],
    ),
  );

  Widget _themeChoice(
    BuildContext context,
    String label,
    SpaceThemeMode value,
    Color swatch,
  ) {
    final selected = themeMode == value;
    return Material(
      color: selected ? context.space.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => onThemeChanged(value),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: swatch,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.space.surface, width: 1.5),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: selected ? context.space.ink : context.space.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu login kembali untuk mengontrol rumah.'),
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
  }
}
