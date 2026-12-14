import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/room_mapping.dart';
import '../models/sensor_snapshot.dart';

/// Kesalahan yang aman ditampilkan kepada pengguna ketika komunikasi dengan
/// ESP32 gagal atau respons hub tidak sesuai kontrak aplikasi.
class Esp32Exception implements Exception {
  const Esp32Exception(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Backend HTTP lokal untuk berkomunikasi dengan web server ESP32.
///
/// HP dan ESP32 harus berada pada jaringan yang sama. ESP32 menyediakan:
/// - `GET /sensor` untuk membaca sensor dan status perangkat.
/// - `GET /lampu` untuk mengontrol lampu setiap ruangan.
/// - `GET /relay` untuk mengontrol pompa air.
class Esp32Service {
  Esp32Service({
    this.host = '10.202.121.60',
    http.Client? client,
    this.timeout = const Duration(milliseconds: 1500),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  Future<void> _commandTail = Future<void>.value();

  /// Alamat ESP32 tanpa protokol dan path, misalnya `192.168.43.120`.
  String host;

  /// Mengganti IP hub setelah pengguna berhasil menguji koneksi baru.
  void updateHost(String value) => host = value.trim();

  /// Menyusun URL HTTP lokal dari IP, endpoint, dan query parameter.
  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.http(host, path, query);

  /// Mengambil kondisi rumah terbaru dari endpoint `/sensor`.
  ///
  /// JSON mentah tidak diberikan langsung kepada UI. Data selalu diubah
  /// menjadi [SensorSnapshot] agar seluruh layar memakai struktur yang sama.
  Future<SensorSnapshot> fetchSensor() async {
    try {
      final response = await _client.get(_uri('/sensor')).timeout(timeout);
      if (response.statusCode != 200) {
        throw Esp32Exception('Hub merespons ${response.statusCode}.');
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) {
        throw const Esp32Exception('Data sensor tidak valid.');
      }
      return SensorSnapshot.fromJson(json);
    } on Esp32Exception {
      rethrow;
    } catch (_) {
      throw const Esp32Exception('Tidak bisa terhubung ke Smart Space Hub.');
    }
  }

  /// Mengirim perintah hidup/mati dan brightness ke endpoint `/lampu`.
  ///
  /// [room] berasal dari ID ruangan Flutter. Mapping kanal diselesaikan sebelum
  /// request dikirim; semua lampu memakai status 1 hidup dan 0 mati.
  Future<void> setLight(String room, bool isOn, int brightness) async {
    const rooms = {'kamar', 'tengah', 'dapur', 'depan', 'art'};
    if (!rooms.contains(room)) {
      throw const Esp32Exception('Ruangan tidak valid.');
    }
    final esp32Status = esp32LightStatusFor(room, isOn);
    await _command('/lampu', {
      'ruang': esp32RoomFor(room),
      'status': esp32Status ? '1' : '0',
      'bright': brightness.clamp(10, 100).toString(),
    });
  }

  /// Mengontrol seluruh lampu dengan satu request bulk yang didukung firmware.
  Future<void> setAllLights(bool isOn, int brightness) async {
    await _command('/lampu', {
      'ruang': 'semua',
      'status': isOn ? '1' : '0',
      'bright': brightness.clamp(10, 100).toString(),
    });
  }

  /// Mengontrol relay pompa. Nilai active-low ditangani oleh firmware ESP32,
  /// sehingga Flutter tetap memakai `true` untuk hidup dan `false` untuk mati.
  Future<void> setRelay(bool isOn) => setPump(isOn);

  Future<void> setDevice(String name, bool isOn) {
    const names = {'pompa', 'jemuran', 'tv', 'buzzer'};
    if (!names.contains(name)) {
      throw const Esp32Exception('Perangkat tidak valid.');
    }
    return _command('/device', {'name': name, 'status': isOn ? '1' : '0'});
  }

  Future<void> setPump(bool value) => setDevice('pompa', value);
  Future<void> setClothesline(bool value) => setDevice('jemuran', value);
  Future<void> setTv(bool value) => setDevice('tv', value);
  Future<void> setBuzzerEnabled(bool value) => setDevice('buzzer', value);

  Future<void> setGasThreshold(int value) {
    if (value < 0 || value > 4095) {
      throw const Esp32Exception('Ambang gas tidak valid.');
    }
    return _command('/config', {'gasThreshold': value.toString()});
  }

  /// Mengantrekan perintah agar perubahan brightness dan tombol daya selalu
  /// diterima ESP32 sesuai urutan tindakan pengguna.
  Future<void> _command(String path, Map<String, String> query) {
    final result = Completer<void>();
    _commandTail = _commandTail.then((_) async {
      try {
        await _sendCommand(path, query);
        result.complete();
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }

  /// Pengirim request bersama untuk endpoint kontrol ESP32.
  /// Semua request dibatasi oleh [timeout] supaya UI tidak menunggu selamanya.
  Future<void> _sendCommand(String path, Map<String, String> query) async {
    try {
      final response = await _client.get(_uri(path, query)).timeout(timeout);
      if (response.statusCode != 200) {
        throw Esp32Exception('Perintah ditolak (${response.statusCode}).');
      }
    } on Esp32Exception {
      rethrow;
    } catch (_) {
      throw const Esp32Exception('Gagal mengirim perintah. Coba lagi.');
    }
  }

  /// Menutup HTTP client ketika HomeShell tidak lagi digunakan.
  void dispose() => _client.close();
}
