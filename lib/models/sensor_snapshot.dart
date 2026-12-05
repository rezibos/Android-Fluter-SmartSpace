import 'room_mapping.dart';

/// Klasifikasi nilai analog sensor kelembapan tanah.
enum SoilState { wet, normal, dry }

/// Salinan kondisi ESP32 pada satu waktu polling.
///
/// Model ini menjadi batas antara format JSON firmware dan tampilan Flutter.
/// Nilai yang hilang memakai nilai aman nol atau `false` agar respons firmware
/// lama tidak menyebabkan aplikasi berhenti.
class SensorSnapshot {
  const SensorSnapshot({
    required this.temperature,
    required this.humidity,
    required this.soil,
    required this.rain,
    required this.gas,
    required this.lightStates,
    this.lightBrightness = const {},
    required this.relayOn,
    this.pumpOn = false,
    this.clotheslineOn = false,
    this.tvOn = true,
    this.buzzerEnabled = true,
    this.recordedAt,
    this.availableSensorKeys = const {'suhu', 'udara', 'tanah', 'hujan', 'gas'},
  });

  /// Mengubah respons `GET /sensor` menjadi data bertipe yang dipakai UI.
  factory SensorSnapshot.fromJson(Map<String, dynamic> json) {
    double number(String key) => (json[key] as num?)?.toDouble() ?? 0;
    bool state(String key) => switch (json[key]) {
      final bool value => value,
      final num value => value == 1,
      _ => false,
    };
    final timestamp = (json['timestamp'] as num?)?.toInt();

    return SensorSnapshot(
      temperature: number('suhu'),
      humidity: number('udara'),
      soil: number('tanah').round(),
      rain: number('hujan').round(),
      gas: number('gas').round(),
      lightStates: {
        // ID kanal dan status listrik Kamar diterjemahkan untuk tampilan UI.
        for (final room in const ['kamar', 'tengah', 'dapur', 'depan', 'art'])
          uiRoomFor(room): json.containsKey(room)
              ? uiLightStatusFor(uiRoomFor(room), state(room))
              : false,
      },
      lightBrightness: {
        for (final entry in const {
          'kamar': 'brightKamar',
          'tengah': 'brightTengah',
          'dapur': 'brightDapur',
          'depan': 'brightDepan',
          'art': 'brightArt',
        }.entries)
          if (json[entry.value] is num)
            uiRoomFor(entry.key): (json[entry.value] as num).toDouble().clamp(
              10,
              100,
            ),
      },
      relayOn: state('relay'),
      pumpOn: json.containsKey('pompa') ? state('pompa') : state('relay'),
      clotheslineOn: state('jemuran'),
      tvOn: json.containsKey('tv') ? state('tv') : true,
      buzzerEnabled: json.containsKey('buzzerEnabled')
          ? state('buzzerEnabled')
          : true,
      recordedAt: timestamp == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(timestamp),
      availableSensorKeys: {
        for (final key in const ['suhu', 'udara', 'tanah', 'hujan', 'gas'])
          if (json[key] is num) key,
      },
    );
  }

  final double temperature;
  final double humidity;
  final int soil;
  final int rain;
  final int gas;
  final Map<String, bool> lightStates;
  final Map<String, double> lightBrightness;
  final bool relayOn;
  final bool pumpOn;
  final bool clotheslineOn;
  final bool tvOn;
  final bool buzzerEnabled;
  final DateTime? recordedAt;
  final Set<String> availableSensorKeys;

  SensorSnapshot recordedAtTime(DateTime value) => SensorSnapshot(
    temperature: temperature,
    humidity: humidity,
    soil: soil,
    rain: rain,
    gas: gas,
    lightStates: lightStates,
    lightBrightness: lightBrightness,
    relayOn: relayOn,
    pumpOn: pumpOn,
    clotheslineOn: clotheslineOn,
    tvOn: tvOn,
    buzzerEnabled: buzzerEnabled,
    recordedAt: value,
    availableSensorKeys: availableSensorKeys,
  );

  /// Firmware mengirim nilai kecil ketika permukaan sensor terkena air.
  bool get isRaining => rain < 2500;

  /// Ambang gas dapat diatur dari pengaturan aplikasi.
  bool isGasDanger(int threshold) => gas > threshold;

  /// Mengubah nilai ADC tanah menjadi status yang lebih mudah dibaca UI.
  SoilState get soilState => soil >= 2800
      ? SoilState.dry
      : soil <= 1600
      ? SoilState.wet
      : SoilState.normal;
}
