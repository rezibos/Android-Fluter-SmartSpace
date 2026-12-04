import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/services/pump_activity_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('memory store returns and replaces the last activation', () async {
    final initial = DateTime(2026, 12, 3, 21, 15);
    final replacement = DateTime(2026, 12, 4, 8, 5);
    final store = MemoryPumpActivityStore(initial);

    expect(await store.load(), initial);
    await store.save(replacement);
    expect(await store.load(), replacement);
  });

  test(
    'platform store exchanges epoch milliseconds with app settings',
    () async {
      const channel = MethodChannel('nekouse/app_settings');
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == 'loadPumpLastActivatedAt') {
              return DateTime(2026, 12, 3, 21, 15).millisecondsSinceEpoch;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final store = PlatformPumpActivityStore();
      expect(await store.load(), DateTime(2026, 12, 3, 21, 15));
      final saved = DateTime(2026, 12, 4, 8, 5);
      await store.save(saved);

      expect(calls[0].method, 'loadPumpLastActivatedAt');
      expect(calls[1].method, 'savePumpLastActivatedAt');
      expect(calls[1].arguments, {
        'millisecondsSinceEpoch': saved.millisecondsSinceEpoch,
      });
    },
  );
}
