import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/room_mapping.dart';

void main() {
  test('maps UI room names to the matching ESP32 channels', () {
    expect(esp32RoomFor('tengah'), 'dapur');
    expect(esp32RoomFor('dapur'), 'tengah');
    expect(esp32RoomFor('kamar'), 'kamar');
    expect(esp32RoomFor('depan'), 'depan');
    expect(esp32RoomFor('semua'), 'semua');
    expect(esp32RoomFor('art'), 'art');
  });

  test('maps ESP32 states back to the matching UI cards', () {
    expect(uiRoomFor('tengah'), 'dapur');
    expect(uiRoomFor('dapur'), 'tengah');
    expect(uiRoomFor('kamar'), 'kamar');
    expect(uiRoomFor('depan'), 'depan');
    expect(uiRoomFor('art'), 'art');
  });

  test(
    'keeps logical bedroom status while firmware handles active-low PWM',
    () {
      expect(esp32LightStatusFor('kamar', true), isTrue);
      expect(esp32LightStatusFor('kamar', false), isFalse);
      expect(uiLightStatusFor('kamar', false), isFalse);
      expect(uiLightStatusFor('kamar', true), isTrue);

      expect(esp32LightStatusFor('depan', true), isTrue);
      expect(uiLightStatusFor('depan', true), isTrue);
      expect(esp32LightStatusFor('art', true), isTrue);
      expect(uiLightStatusFor('art', true), isTrue);
    },
  );
}
