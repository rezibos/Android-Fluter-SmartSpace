import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/sensor_snapshot.dart';
import 'package:witdget/services/sensor_data_service.dart';

void main() {
  test('memory service returns configured latest snapshot', () async {
    final expected = SensorSnapshot.fromJson({
      'suhu': 27,
      'udara': 70,
      'tanah': 2000,
      'hujan': 3000,
      'gas': 150,
      'timestamp': 1790000000000,
    });
    final service = MemorySensorDataService(latest: expected);

    expect(await service.fetchLatest(), same(expected));
  });

  test('history rejects inverted range', () async {
    final service = MemorySensorDataService();

    expect(
      () => service.fetchHistory(DateTime(2026, 1, 2), DateTime(2026, 1, 1)),
      throwsA(isA<SensorDataException>()),
    );
  });
}
