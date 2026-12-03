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
}

String? _statusFor(List<Uri> requests, String room) => requests
    .singleWhere((uri) => uri.queryParameters['ruang'] == room)
    .queryParameters['status'];
