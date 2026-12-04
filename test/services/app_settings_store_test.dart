import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/services/app_settings_store.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  test('saved settings are restored by the next app session', () async {
    final store = MemoryAppSettingsStore();

    await store.saveGasThreshold(875);
    await store.saveBuzzerEnabled(false);
    await store.saveNotificationsEnabled(false);
    await store.saveThemeMode(SpaceThemeMode.orange);

    final restored = await store.load();
    expect(restored.gasThreshold, 875);
    expect(restored.buzzerEnabled, isFalse);
    expect(restored.notificationsEnabled, isFalse);
    expect(restored.themeMode, SpaceThemeMode.orange);
  });
}
