import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:witdget/services/esp32_service.dart';

void main() {
  test(
    'turning all lights on applies the bedroom active-low mapping',
    () async {
      final requests = <Uri>[];
      final service = Esp32Service(
        host: '192.168.1.10',
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response('OK', 200);
        }),
      );

      await service.setAllLights(true, 80);

      expect(requests, hasLength(5));
      expect(_statusFor(requests, 'kamar'), '0');
      expect(_statusFor(requests, 'tengah'), '1');
      expect(_statusFor(requests, 'dapur'), '1');
      expect(_statusFor(requests, 'depan'), '1');
      expect(_statusFor(requests, 'art'), '1');
      expect(
        requests.any((uri) => uri.queryParameters['ruang'] == 'semua'),
        isFalse,
      );
    },
  );

  test(
    'turning all lights off applies the bedroom active-low mapping',
    () async {
      final requests = <Uri>[];
      final service = Esp32Service(
        host: '192.168.1.10',
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response('OK', 200);
        }),
      );

      await service.setAllLights(false, 80);

      expect(_statusFor(requests, 'kamar'), '1');
      expect(_statusFor(requests, 'tengah'), '0');
      expect(_statusFor(requests, 'dapur'), '0');
      expect(_statusFor(requests, 'depan'), '0');
      expect(_statusFor(requests, 'art'), '0');
    },
  );

  test('sends typed actuator commands to the device endpoint', () async {
    final requests = <Uri>[];
    final service = Esp32Service(
      host: '192.168.1.10',
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response('OK', 200);
      }),
    );

    await service.setPump(true);
    await service.setClothesline(false);
    await service.setTv(true);
    await service.setBuzzerEnabled(false);

    expect(requests.map((request) => request.path), everyElement('/device'));
    expect(requests[0].queryParameters, {'name': 'pompa', 'status': '1'});
    expect(requests[1].queryParameters, {'name': 'jemuran', 'status': '0'});
    expect(requests[2].queryParameters, {'name': 'tv', 'status': '1'});
    expect(requests[3].queryParameters, {'name': 'buzzer', 'status': '0'});
  });

  test('rejects an unknown actuator before sending a request', () async {
    final service = Esp32Service(
      client: MockClient((_) async => http.Response('OK', 200)),
    );

    expect(
      () => service.setDevice('unknown', true),
      throwsA(isA<Esp32Exception>()),
    );
  });

  test('sends the configured gas threshold to the ESP32', () async {
    Uri? captured;
    final service = Esp32Service(
      host: '192.168.1.10',
      client: MockClient((request) async {
        captured = request.url;
        return http.Response('OK', 200);
      }),
    );

    await service.setGasThreshold(875);

    expect(captured?.path, '/config');
    expect(captured?.queryParameters, {'gasThreshold': '875'});
  });

  test('rejects gas thresholds outside the ADC range', () async {
    final service = Esp32Service(
      client: MockClient((_) async => http.Response('OK', 200)),
    );

    expect(() => service.setGasThreshold(-1), throwsA(isA<Esp32Exception>()));
    expect(() => service.setGasThreshold(4096), throwsA(isA<Esp32Exception>()));
  });
}

String? _statusFor(List<Uri> requests, String room) => requests
    .singleWhere((uri) => uri.queryParameters['ruang'] == room)
    .queryParameters['status'];
