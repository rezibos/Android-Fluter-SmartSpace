import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/screens/settings_screen.dart';
import 'package:witdget/theme/space_theme.dart';
import 'package:witdget/widgets/space_widgets.dart';

void main() {
  testWidgets('native settings keeps existing controls interactive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var profileTapped = false;
    var hostTapped = false;
    var buzzerEnabled = true;
    var selectedTheme = SpaceThemeMode.monochrome;

    await tester.pumpWidget(
      MaterialApp(
        theme: SpaceTheme.build(SpaceThemeMode.monochrome),
        home: Scaffold(
          body: SettingsScreen(
            profileName: 'Willy',
            connected: false,
            host: '192.168.249.60',
            gasThreshold: 400,
            buzzerEnabled: buzzerEnabled,
            notificationsEnabled: true,
            themeMode: selectedTheme,
            onRefresh: () async {},
            onThresholdChanged: (_) {},
            onBuzzerChanged: (value) => buzzerEnabled = value,
            onNotificationsChanged: (_) {},
            onThemeChanged: (value) => selectedTheme = value,
            onEditHost: () => hostTapped = true,
            onProfileTap: () => profileTapped = true,
            onLogout: () async {},
          ),
        ),
      ),
    );

    expect(find.text('PERANGKAT'), findsOneWidget);
    expect(find.text('KEAMANAN SENSOR'), findsOneWidget);
    expect(find.text('TAMPILAN'), findsOneWidget);
    expect(find.text('Terputus'), findsOneWidget);
    expect(find.text('Profil Kamu'), findsOneWidget);
    expect(find.text('Profil Firebase'), findsNothing);

    final gasSlider = tester.widget<Slider>(find.byType(Slider));
    expect(gasSlider.min, 100);
    expect(gasSlider.max, 1000);
    expect(gasSlider.divisions, 90);

    await tester.tap(find.text('Willy'));
    await tester.tap(find.text('Ubah & tes'));
    expect(profileTapped, isTrue);
    expect(hostTapped, isTrue);

    await tester.ensureVisible(find.byType(SpaceToggle).first);
    await tester.tap(find.byType(SpaceToggle).first);
    expect(buzzerEnabled, isFalse);

    await tester.ensureVisible(find.text('Oranye'));
    await tester.tap(find.text('Oranye'));
    expect(selectedTheme, SpaceThemeMode.orange);
  });
}
