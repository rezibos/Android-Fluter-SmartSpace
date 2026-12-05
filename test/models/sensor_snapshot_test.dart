import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/sensor_snapshot.dart';

void main() {
  test('parses ESP32 payload and classifies thresholds', () {
    final snapshot = SensorSnapshot.fromJson({
      'suhu': 28.5,
      'udara': 65,
      'tanah': 3100,
      'hujan': 2400,
      'gas': 480,
      'kamar': 1,
      'tengah': 0,
      'dapur': 1,
      'depan': 0,
      'art': 1,
      'brightKamar': 10,
      'brightTengah': 35,
      'brightDapur': 60,
      'brightDepan': 85,
      'brightArt': 100,
      'relay': 1,
      'pompa': 1,
      'jemuran': 1,
      'tv': 0,
      'buzzerEnabled': 0,
    });

    expect(snapshot.temperature, 28.5);
    expect(snapshot.isRaining, isTrue);
    expect(snapshot.isGasDanger(400), isTrue);
    expect(snapshot.soilState, SoilState.dry);
    expect(snapshot.lightStates['kamar'], isFalse);
    expect(snapshot.lightStates['tengah'], isTrue);
    expect(snapshot.lightStates['dapur'], isFalse);
    expect(snapshot.lightStates['art'], isTrue);
    expect(snapshot.lightBrightness['kamar'], 10);
    expect(snapshot.lightBrightness['tengah'], 60);
    expect(snapshot.lightBrightness['dapur'], 35);
    expect(snapshot.lightBrightness['depan'], 85);
    expect(snapshot.lightBrightness['art'], 100);
    expect(snapshot.relayOn, isTrue);
    expect(snapshot.pumpOn, isTrue);
    expect(snapshot.clotheslineOn, isTrue);
    expect(snapshot.tvOn, isFalse);
    expect(snapshot.buzzerEnabled, isFalse);
  });

  test('missing values use safe defaults', () {
    final snapshot = SensorSnapshot.fromJson(const {});

    expect(snapshot.temperature, 0);
    expect(snapshot.humidity, 0);
    expect(snapshot.lightStates.values.every((value) => !value), isTrue);
    expect(snapshot.lightBrightness, isEmpty);
    expect(snapshot.pumpOn, isFalse);
    expect(snapshot.clotheslineOn, isFalse);
    expect(snapshot.tvOn, isTrue);
    expect(snapshot.buzzerEnabled, isTrue);
  });

  test('legacy relay state remains the pump fallback', () {
    final snapshot = SensorSnapshot.fromJson(const {'relay': 1});

    expect(snapshot.pumpOn, isTrue);
  });

  test('parses Firebase booleans and timestamp', () {
    final snapshot = SensorSnapshot.fromJson({
      'suhu': 28.5,
      'udara': 65,
      'tanah': 3100,
      'hujan': 2400,
      'gas': 480,
      'kamar': true,
      'tengah': false,
      'dapur': true,
      'depan': false,
      'art': true,
      'relay': true,
      'timestamp': 1790000000000,
    });

    expect(
      snapshot.recordedAt,
      DateTime.fromMillisecondsSinceEpoch(1790000000000),
    );
    expect(snapshot.lightStates['kamar'], isFalse);
    expect(snapshot.lightStates['tengah'], isTrue);
    expect(snapshot.relayOn, isTrue);
  });
}
