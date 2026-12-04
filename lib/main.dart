import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/app_settings_store.dart';
import 'services/daily_energy_store.dart';
import 'services/esp32_service.dart';
import 'services/energy_data_service.dart';
import 'services/host_store.dart';
import 'services/profile_service.dart';
import 'services/sensor_data_service.dart';
import 'theme/space_theme.dart';

void main() => runApp(const NekouseApp());

class NekouseApp extends StatefulWidget {
  const NekouseApp({
    super.key,
    this.service,
    this.energyStore,
    this.authService,
    this.hostStore,
    this.sensorDataService,
    this.energyDataService,
    this.profileService,
    this.appSettingsStore,
  });
  final Esp32Service? service;
  final DailyEnergyStore? energyStore;
  final AuthService? authService;
  final HostStore? hostStore;
  final SensorDataService? sensorDataService;
  final EnergyDataService? energyDataService;
  final ProfileService? profileService;
  final AppSettingsStore? appSettingsStore;

  @override
  State<NekouseApp> createState() => _NekouseAppState();
}

class _NekouseAppState extends State<NekouseApp> {
  SpaceThemeMode _themeMode = SpaceThemeMode.monochrome;
  late final AppSettingsStore _appSettingsStore;

  @override
  void initState() {
    super.initState();
    _appSettingsStore = widget.appSettingsStore ?? PlatformAppSettingsStore();
    unawaited(_loadTheme());
  }

  Future<void> _loadTheme() async {
    try {
      final settings = await _appSettingsStore.load();
      if (mounted) setState(() => _themeMode = settings.themeMode);
    } catch (_) {
      // Tema default tetap dapat digunakan jika penyimpanan gagal dibaca.
    }
  }

  void _changeTheme(SpaceThemeMode value) {
    setState(() => _themeMode = value);
    unawaited(_appSettingsStore.saveThemeMode(value));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nekouse Smart Space',
    debugShowCheckedModeBanner: false,
    theme: SpaceTheme.build(_themeMode),
    home: AuthGate(
      esp32Service: widget.service,
      authService: widget.authService ?? PlatformAuthService(),
      hostStore: widget.hostStore ?? PlatformHostStore(),
      energyStore: widget.energyStore ?? PlatformDailyEnergyStore(),
      sensorDataService:
          widget.sensorDataService ?? PlatformSensorDataService(),
      energyDataService:
          widget.energyDataService ?? PlatformEnergyDataService(),
      profileService: widget.profileService ?? PlatformProfileService(),
      appSettingsStore: _appSettingsStore,
      themeMode: _themeMode,
      onThemeChanged: _changeTheme,
    ),
  );
}
