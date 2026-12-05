import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/app_notification.dart';
import '../models/energy_usage.dart';
import '../models/energy_telemetry.dart';
import '../models/room_light.dart';
import '../models/sensor_snapshot.dart';
import '../models/user_profile.dart';
import '../services/daily_energy_store.dart';
import '../services/app_settings_store.dart';
import '../services/esp32_service.dart';
import '../services/energy_data_service.dart';
import '../services/profile_service.dart';
import '../services/sensor_data_service.dart';
import '../theme/space_theme.dart';
import 'control_screen.dart';
import 'detail_screens.dart';
import 'electricity_screen.dart';
import 'nekouse_screen.dart';
import 'sensor_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.service,
    required this.energyStore,
    required this.sensorDataService,
    required this.energyDataService,
    required this.profileService,
    required this.appSettingsStore,
    required this.themeMode,
    required this.onThemeChanged,
    required this.onLogout,
    required this.onHostChanged,
    this.disposeService = true,
  });
  final Esp32Service service;
  final DailyEnergyStore energyStore;
  final SensorDataService sensorDataService;
  final EnergyDataService energyDataService;
  final ProfileService profileService;
  final AppSettingsStore appSettingsStore;
  final bool disposeService;
  final SpaceThemeMode themeMode;
  final ValueChanged<SpaceThemeMode> onThemeChanged;
  final Future<void> Function() onLogout;
  final Future<void> Function(String host) onHostChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  int _gasThreshold = 400;
  bool _connected = false;
  bool _relayOn = false;
  bool _clotheslineOn = false;
  bool _tvOn = true;
  bool _buzzerEnabled = true;
  bool? _lastSyncedBuzzerEnabled;
  int? _lastSyncedGasThreshold;
  bool _notificationsEnabled = true;
  bool _hasUnreadNotification = false;
  bool _pollInFlight = false;
  bool _energyLoadInFlight = false;
  Set<AppNotificationType> _activeNotificationTypes = const {};
  int _nextNotificationId = 0;
  DateTime? _lastUpdated;
  DateTime? _energyUpdatedAt;
  double _dailyKwh = 0;
  final List<double> _hourlyKwh = List<double>.filled(24, 0);
  double _peakWattsToday = EnergyUsage.standbyWatts;
  List<DailyEnergyRecord> _energyHistory = [];
  List<EnergyMinuteTelemetry> _minuteEnergy = [];
  SensorSnapshot? _snapshot;
  UserProfile? _profile;
  Timer? _timer;
  Timer? _energyTimer;
  bool _firebaseEnergyAvailable = false;
  double? _firebaseCurrentWatts;
  int? _firebaseActiveDeviceCount;
  final ValueNotifier<List<AppNotification>> _notifications = ValueNotifier(
    const [],
  );
  late List<RoomLight> _rooms = const [
    RoomLight(
      id: 'tengah',
      name: 'Tengah',
      icon: Icons.weekend_outlined,
      isOn: false,
      brightness: 70,
    ),
    RoomLight(
      id: 'kamar',
      name: 'Kamar',
      icon: Icons.bed_outlined,
      isOn: false,
      brightness: 80,
    ),
    RoomLight(
      id: 'dapur',
      name: 'Dapur',
      icon: Icons.soup_kitchen_outlined,
      isOn: false,
      brightness: 90,
    ),
    RoomLight(
      id: 'depan',
      name: 'Depan',
      icon: Icons.wb_twilight_outlined,
      isOn: false,
      brightness: 100,
    ),
    RoomLight(
      id: 'art',
      name: 'ART',
      icon: Icons.palette_outlined,
      isOn: false,
      brightness: 80,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
    unawaited(_loadAppSettings());
    unawaited(_loadProfile());
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    _energyTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _loadFirebaseEnergy(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _energyTimer?.cancel();
    _notifications.dispose();
    if (widget.disposeService) widget.service.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final now = DateTime.now();
    try {
      final record = await widget.energyStore.load(now);
      final history = await widget.energyStore.loadRange(
        now.subtract(const Duration(days: 365)),
        now,
      );
      if (mounted) {
        setState(() {
          _dailyKwh = record.kwh;
          _energyHistory = history;
        });
      }
    } catch (_) {
      // Penyimpanan tidak boleh menghambat kontrol perangkat.
    }
    _energyUpdatedAt = DateTime.now();
    await _poll();
    await _loadFirebaseEnergy();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.profileService.load();
      if (mounted) setState(() => _profile = profile);
    } on ProfileException {
      // Profil tetap dapat dimuat ulang saat pengguna membuka popup.
    }
  }

  Future<void> _loadAppSettings() async {
    try {
      final settings = await widget.appSettingsStore.load();
      if (!mounted) return;
      setState(() {
        _gasThreshold = settings.gasThreshold;
        _buzzerEnabled = settings.buzzerEnabled;
        _notificationsEnabled = settings.notificationsEnabled;
      });
    } catch (_) {
      // Nilai default tetap dipakai jika penyimpanan tidak dapat dibaca.
    }
  }

  Future<void> _openProfile() async {
    final saved = await showModalBottomSheet<UserProfile>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.space.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .88,
        child: ProfileSheet(
          profileService: widget.profileService,
          onLogout: widget.onLogout,
        ),
      ),
    );
    if (saved != null && mounted) {
      setState(() => _profile = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
    }
  }

  Future<void> _loadFirebaseEnergy() async {
    if (_energyLoadInFlight) return;
    _energyLoadInFlight = true;
    final now = DateTime.now();
    try {
      final bundle = await widget.energyDataService.fetch(
        now.subtract(const Duration(days: 365)),
        now,
        now,
      );
      var minuteEnergy = _minuteEnergy;
      try {
        minuteEnergy = await widget.energyDataService.fetchMinute([
          now.subtract(const Duration(days: 1)),
          now,
        ]);
      } catch (_) {
        // Latest/hourly/daily tetap berguna saat arsip menit belum tersedia.
      }
      if (!mounted) return;
      final latestAge = now.difference(bundle.latest.timestamp);
      final latestIsFresh =
          _isSameDate(bundle.latest.date, now) &&
          latestAge >= Duration.zero &&
          latestAge <= const Duration(minutes: 3);
      if (!latestIsFresh) {
        setState(() => _firebaseEnergyAvailable = false);
        return;
      }
      final mergedByDate = <String, DailyEnergyRecord>{
        for (final record in _energyHistory)
          DailyEnergyStore.dateKey(record.date): record,
        for (final record in bundle.daily)
          DailyEnergyStore.dateKey(record.date): DailyEnergyRecord(
            date: record.date,
            kwh: record.kwh,
          ),
      };
      mergedByDate[DailyEnergyStore.dateKey(now)] = DailyEnergyRecord(
        date: now,
        kwh: bundle.latest.todayKwh,
      );
      final history = mergedByDate.values.toList()
        ..sort((first, second) => first.date.compareTo(second.date));
      setState(() {
        _firebaseEnergyAvailable = true;
        _firebaseCurrentWatts = bundle.latest.watts;
        _firebaseActiveDeviceCount = bundle.latest.activeDeviceCount;
        _dailyKwh = bundle.latest.todayKwh;
        _peakWattsToday = bundle.latest.peakWatts;
        _hourlyKwh.setAll(0, bundle.hourly);
        _energyHistory = history;
        _minuteEnergy = minuteEnergy;
      });
      unawaited(
        widget.energyStore
            .save(date: now, kwh: bundle.latest.todayKwh)
            .catchError((Object _) {}),
      );
    } catch (_) {
      if (mounted) setState(() => _firebaseEnergyAvailable = false);
    } finally {
      _energyLoadInFlight = false;
    }
  }

  Future<void> _refreshEnergy() async {
    await _poll();
    await _loadFirebaseEnergy();
  }

  Future<List<DailyEnergyRecord>> _loadCustomEnergy(DateTimeRange range) async {
    final records = await widget.energyDataService.fetchDaily(
      range.start,
      range.end,
    );
    return records
        .map((record) => DailyEnergyRecord(date: record.date, kwh: record.kwh))
        .toList(growable: false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = DateTime.now();
    if (state == AppLifecycleState.resumed) {
      _energyUpdatedAt = now;
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _accrueEnergy(now);
      _energyUpdatedAt = null;
    }
  }

  bool _isSameDate(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  void _accrueEnergy(DateTime now) {
    final previous = _energyUpdatedAt;
    _energyUpdatedAt = now;
    if (previous == null) return;
    if (_firebaseEnergyAvailable) return;

    final sameDate = _isSameDate(previous, now);
    final watts = EnergyUsage.calculate(
      rooms: _rooms,
      relayOn: _relayOn,
      dailyKwh: _dailyKwh,
    ).currentWatts;
    final elapsed = now.difference(previous);
    final addedKwh = sameDate
        ? EnergyUsage.accumulate(kwh: 0, watts: watts, elapsed: elapsed)
        : 0.0;
    final nextKwh = sameDate ? _dailyKwh + addedKwh : 0.0;
    if (mounted) {
      setState(() {
        if (!sameDate) {
          _hourlyKwh.fillRange(0, _hourlyKwh.length, 0);
          _peakWattsToday = watts;
        } else {
          _hourlyKwh[previous.hour] += addedKwh;
          _peakWattsToday = math.max(_peakWattsToday, watts);
        }
        _dailyKwh = nextKwh;
        final key = DailyEnergyStore.dateKey(now);
        _energyHistory = [
          ..._energyHistory.where(
            (record) => DailyEnergyStore.dateKey(record.date) != key,
          ),
          DailyEnergyRecord(date: now, kwh: nextKwh),
        ]..sort((first, second) => first.date.compareTo(second.date));
      });
    }
    unawaited(
      widget.energyStore
          .save(date: now, kwh: nextKwh)
          .catchError((Object _) {}),
    );
  }

  Future<void> _poll() async {
    if (_pollInFlight) return;
    _pollInFlight = true;
    _accrueEnergy(DateTime.now());
    try {
      final data = await widget.service.fetchSensor();
      if (!mounted) return;
      final recordedAt = DateTime.now();
      setState(() {
        _syncNotifications({
          if (data.isGasDanger(_gasThreshold)) AppNotificationType.gas,
          if (data.isRaining) AppNotificationType.rain,
        }, recordedAt);
        _snapshot = data;
        _connected = true;
        _relayOn = data.pumpOn;
        _clotheslineOn = data.clotheslineOn;
        _tvOn = data.tvOn;
        _lastUpdated = recordedAt;
        _rooms = _rooms
            .map(
              (room) => room.copyWith(
                isOn: data.lightStates[room.id] ?? room.isOn,
                brightness: data.lightBrightness[room.id] ?? room.brightness,
              ),
            )
            .toList();
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _syncNotifications({AppNotificationType.hubOffline}, DateTime.now());
          _connected = false;
        });
      }
    } finally {
      _pollInFlight = false;
    }
    if (_connected && _lastSyncedBuzzerEnabled != _buzzerEnabled) {
      try {
        await widget.service.setBuzzerEnabled(_buzzerEnabled);
        _lastSyncedBuzzerEnabled = _buzzerEnabled;
      } catch (_) {
        _lastSyncedBuzzerEnabled = null;
      }
    }
    if (_connected && _lastSyncedGasThreshold != _gasThreshold) {
      try {
        await widget.service.setGasThreshold(_gasThreshold);
        _lastSyncedGasThreshold = _gasThreshold;
      } catch (_) {
        _lastSyncedGasThreshold = null;
      }
    }
  }

  Future<void> _toggleLight(RoomLight room, bool value) async {
    _accrueEnergy(DateTime.now());
    final index = _rooms.indexWhere((item) => item.id == room.id);
    final previous = _rooms[index];
    setState(() => _rooms[index] = previous.copyWith(isOn: value));
    try {
      await widget.service.setLight(
        room.id,
        value,
        previous.brightness.round(),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _rooms[index] = previous);
      _showFailure();
    }
  }

  Future<void> _setAllLights(bool value) async {
    _accrueEnergy(DateTime.now());
    final previous = List<RoomLight>.from(_rooms);
    setState(
      () => _rooms = _rooms.map((room) => room.copyWith(isOn: value)).toList(),
    );
    try {
      await widget.service.setAllLights(value, 80);
    } catch (_) {
      if (!mounted) return;
      setState(() => _rooms = previous);
      _showFailure();
    }
  }

  Future<bool> _toggleRelay(bool value) async {
    _accrueEnergy(DateTime.now());
    final previous = _relayOn;
    setState(() => _relayOn = value);
    try {
      await widget.service.setRelay(value);
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _relayOn = previous);
      _showFailure();
      return false;
    }
  }

  Future<bool> _toggleClothesline(bool value) async {
    final previous = _clotheslineOn;
    setState(() => _clotheslineOn = value);
    try {
      await widget.service.setClothesline(value);
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _clotheslineOn = previous);
      _showFailure();
      return false;
    }
  }

  Future<bool> _toggleTv(bool value) async {
    final previous = _tvOn;
    setState(() => _tvOn = value);
    try {
      await widget.service.setTv(value);
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _tvOn = previous);
      _showFailure();
      return false;
    }
  }

  Future<void> _changeBuzzerEnabled(bool value) async {
    setState(() => _buzzerEnabled = value);
    unawaited(widget.appSettingsStore.saveBuzzerEnabled(value));
    try {
      await widget.service.setBuzzerEnabled(value);
      _lastSyncedBuzzerEnabled = value;
    } catch (_) {
      _lastSyncedBuzzerEnabled = null;
      if (mounted && _connected) _showFailure();
    }
  }

  Future<void> _changeGasThreshold(int value) async {
    setState(() => _gasThreshold = value);
    unawaited(widget.appSettingsStore.saveGasThreshold(value));
    try {
      await widget.service.setGasThreshold(value);
      _lastSyncedGasThreshold = value;
    } catch (_) {
      _lastSyncedGasThreshold = null;
      if (mounted && _connected) _showFailure();
    }
  }

  Future<void> _setBrightness(RoomLight room, double value) async {
    _accrueEnergy(DateTime.now());
    final index = _rooms.indexWhere((item) => item.id == room.id);
    final previous = _rooms[index];
    setState(() => _rooms[index] = previous.copyWith(brightness: value));
    try {
      await widget.service.setLight(room.id, true, value.round());
    } catch (_) {
      if (!mounted) return;
      setState(() => _rooms[index] = previous);
      _showFailure();
    }
  }

  void _showFailure() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Gagal mengirim perintah. Coba lagi.')),
  );

  void _syncNotifications(
    Set<AppNotificationType> activeTypes,
    DateTime recordedAt,
  ) {
    final newTypes = activeTypes.difference(_activeNotificationTypes);
    _activeNotificationTypes = activeTypes;
    if (!_notificationsEnabled || newTypes.isEmpty) return;
    final additions = newTypes
        .map(
          (type) => AppNotification(
            id:
                '${type.name}-${recordedAt.microsecondsSinceEpoch}-'
                '${_nextNotificationId++}',
            type: type,
            createdAt: recordedAt,
          ),
        )
        .toList(growable: false);
    _notifications.value = [
      ...additions.reversed,
      ..._notifications.value,
    ].take(20).toList(growable: false);
    _hasUnreadNotification = true;
  }

  void _dismissNotification(String id) {
    _notifications.value = _notifications.value
        .where((item) => item.id != id)
        .toList(growable: false);
  }

  void _clearUnreadNotifications() {
    if (_hasUnreadNotification) {
      setState(() => _hasUnreadNotification = false);
    }
  }

  void _openNotifications() {
    _clearUnreadNotifications();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          notificationsListenable: _notifications,
          onDismissed: _dismissNotification,
        ),
      ),
    );
  }

  void _openLight(RoomLight room) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => LightDetailScreen(
        room: room,
        onToggle: (value) => _toggleLight(room, value),
        onBrightness: (value) => _setBrightness(room, value),
      ),
    ),
  );

  void _openPump() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PumpDetailScreen(isOn: _relayOn, onChanged: _toggleRelay),
    ),
  );

  void _openClothesline() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => DeviceHeroDetailScreen.clothesline(
        isOn: _clotheslineOn,
        onChanged: _toggleClothesline,
      ),
    ),
  );

  void _openTv() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          DeviceHeroDetailScreen.tv(isOn: _tvOn, onChanged: _toggleTv),
    ),
  );

  Future<void> _editHost() async {
    final controller = TextEditingController(text: widget.service.host);
    final result = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.space.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sambungkan Hub',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text('Masukkan alamat IP yang tampil di layar OLED hub.'),
              const SizedBox(height: 18),
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'ALAMAT IP',
                  hintText: '192.168.1.10',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final value = controller.text.trim();
                        if (RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(value)) {
                          Navigator.pop(sheetContext, value);
                        }
                      },
                      child: const Text('Tes Koneksi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
    if (result == null) return;
    final previous = widget.service.host;
    widget.service.updateHost(result);
    try {
      await widget.service.fetchSensor();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Hub berhasil terhubung.')));
      await widget.onHostChanged(result);
      await _poll();
    } catch (_) {
      widget.service.updateHost(previous);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Koneksi gagal. Pastikan HP dan hub berada di Wi-Fi yang sama.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayRooms = _connected
        ? _rooms
        : _rooms.map((room) => room.copyWith(isOn: false)).toList();
    final displayRelayOn = _connected && _relayOn;
    final fallbackUsage = EnergyUsage.calculate(
      rooms: displayRooms,
      relayOn: displayRelayOn,
      dailyKwh: _dailyKwh,
    );
    final onlineEnergyUsage = _firebaseEnergyAvailable
        ? EnergyUsage(
            currentWatts: _firebaseCurrentWatts ?? fallbackUsage.currentWatts,
            dailyKwh: _dailyKwh,
            activeDeviceCount:
                _firebaseActiveDeviceCount ?? fallbackUsage.activeDeviceCount,
          )
        : fallbackUsage;
    final energyUsage = EnergyUsage.forConnection(
      connected: _connected,
      online: onlineEnergyUsage,
    );
    final screens = [
      ControlScreen(
        profileName: _profile?.username ?? 'Willy',
        rooms: displayRooms,
        energyUsage: energyUsage,
        snapshot: _snapshot,
        connected: _connected,
        lastUpdated: _lastUpdated,
        gasThreshold: _gasThreshold,
        hasUnreadNotification: _hasUnreadNotification,
        relayOn: displayRelayOn,
        clotheslineOn: _connected && _clotheslineOn,
        tvOn: _connected && _tvOn,
        onLightToggle: _toggleLight,
        onAllLights: _setAllLights,
        onRelayToggle: _toggleRelay,
        onClotheslineToggle: _toggleClothesline,
        onTvToggle: _toggleTv,
        onClotheslineTap: _openClothesline,
        onTvTap: _openTv,
        onLightTap: _openLight,
        onPumpTap: _openPump,
        onNotificationsTap: _openNotifications,
        onProfileTap: () => setState(() => _tab = 4),
        onRetry: _poll,
        onViewSensors: () => setState(() => _tab = 1),
        onViewElectricity: () => setState(() => _tab = 3),
      ),
      SensorScreen(
        sensorDataService: widget.sensorDataService,
        latest: _snapshot,
        connected: _connected,
        gasThreshold: _gasThreshold,
        onRefresh: _poll,
      ),
      NekouseScreen(
        snapshot: _snapshot,
        rooms: displayRooms,
        connected: _connected,
        gasThreshold: _gasThreshold,
        onRefresh: _poll,
        onOpenControl: () => setState(() => _tab = 0),
        onOpenSensors: () => setState(() => _tab = 1),
      ),
      ElectricityScreen(
        connected: _connected,
        rooms: displayRooms,
        relayOn: displayRelayOn,
        energyUsage: energyUsage,
        hourlyKwh: List.unmodifiable(_hourlyKwh),
        peakWatts: _peakWattsToday,
        history: List.unmodifiable(_energyHistory),
        minuteSamples: List.unmodifiable(_minuteEnergy),
        onLoadCustom: _loadCustomEnergy,
        onRefresh: _refreshEnergy,
      ),
      SettingsScreen(
        profileName: _profile?.username ?? 'Profil',
        connected: _connected,
        host: widget.service.host,
        gasThreshold: _gasThreshold,
        buzzerEnabled: _buzzerEnabled,
        notificationsEnabled: _notificationsEnabled,
        themeMode: widget.themeMode,
        onRefresh: _poll,
        onThresholdChanged: (value) => unawaited(_changeGasThreshold(value)),
        onBuzzerChanged: (value) => unawaited(_changeBuzzerEnabled(value)),
        onNotificationsChanged: (value) => setState(() {
          _notificationsEnabled = value;
          if (!value) _hasUnreadNotification = false;
          unawaited(widget.appSettingsStore.saveNotificationsEnabled(value));
        }),
        onThemeChanged: widget.onThemeChanged,
        onEditHost: _editHost,
        onProfileTap: _openProfile,
        onLogout: widget.onLogout,
      ),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: context.space.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: context.space.border),
            boxShadow: [
              BoxShadow(
                color: context.space.active.withValues(alpha: .12),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.tune_rounded, 'Kontrol'),
              _navItem(1, Icons.show_chart_rounded, 'Grafik'),
              _nekouseNavItem(),
              _navItem(3, Icons.bolt_outlined, 'Listrik'),
              _navItem(4, Icons.settings_outlined, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final selected = _tab == index;
    return InkWell(
      onTap: () => setState(() => _tab = index),
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: selected ? 108 : 48,
        height: 48,
        decoration: BoxDecoration(
          color: selected ? context.space.active : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: context.space.active.withValues(alpha: .22),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showLabel = selected && constraints.maxWidth >= 76;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected
                      ? context.space.onActive
                      : context.space.active,
                ),
                if (showLabel) ...[
                  const SizedBox(width: 7),
                  Text(
                    label,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: TextStyle(
                      color: context.space.onActive,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _nekouseNavItem() {
    final selected = _tab == 2;
    return Semantics(
      label: 'Nekouse',
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => setState(() => _tab = 2),
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 54,
          height: 54,
          transform: Matrix4.translationValues(0, selected ? -8 : -5, 0),
          decoration: BoxDecoration(
            color: context.space.active,
            shape: BoxShape.circle,
            border: Border.all(color: context.space.surface, width: 4),
            boxShadow: [
              BoxShadow(
                color: context.space.active.withValues(alpha: .28),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Icon(
            Icons.pets_rounded,
            color: context.space.onActive,
            size: 25,
          ),
        ),
      ),
    );
  }
}
