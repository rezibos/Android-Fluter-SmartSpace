import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/screens/detail_screens.dart';
import 'package:witdget/services/pump_activity_store.dart';
import 'package:witdget/theme/space_theme.dart';

void main() {
  testWidgets('renders the approved tank-focused pump layout', (tester) async {
    await tester.pumpWidget(_app(isOn: false, onChanged: (_) async => true));

    expect(find.text('Pompa Air'), findsOneWidget);
    expect(find.text('SIAP MENGALIRKAN AIR'), findsOneWidget);
    expect(find.text('Pompa Nonaktif'), findsOneWidget);
    expect(find.text('Nyalakan Pompa'), findsOneWidget);
    expect(find.byKey(const ValueKey('pump-action-button')), findsOneWidget);
    expect(find.text('ESTIMASI DAYA'), findsOneWidget);
    expect(find.text('0 W'), findsOneWidget);
    expect(find.text('AKTIF TERAKHIR'), findsOneWidget);
    expect(find.text('KAPASITAS TANDON'), findsNothing);
    expect(find.text('Ketinggian air'), findsNothing);
    expect(find.text('--%'), findsNothing);
    expect(find.text('Data belum tersedia'), findsNothing);
    expect(find.textContaining('Smart Space Hub'), findsNothing);
    expect(find.textContaining('Status mengikuti'), findsNothing);
    expect(
      find.byKey(const ValueKey('pump-tank-illustration')),
      findsOneWidget,
    );
    expect(
      find.image(const AssetImage('assets/devices/pompa.png')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('pump-tank-illustration')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
      ),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('pump-capacity-progress')), findsNothing);
  });

  testWidgets('action button updates pump status and forwards relay value', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (value) async {
          changes.add(value);
          return true;
        },
      ),
    );

    await tester.tap(find.text('Nyalakan Pompa'));
    await tester.pumpAndSettle();

    expect(changes, [true]);
    expect(find.text('AIR MENGALIR KE KAMAR MANDI'), findsOneWidget);
    expect(find.text('Pompa Aktif'), findsOneWidget);
    expect(find.text('Matikan Pompa'), findsOneWidget);
    expect(find.text('65 W'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Gambar pompa air tandon utama'),
      findsOneWidget,
    );
  });

  testWidgets('action button turns an active pump off', (tester) async {
    final changes = <bool>[];
    final saved = DateTime(2026, 12, 3, 21, 15);
    final activityStore = MemoryPumpActivityStore(saved);
    await tester.pumpWidget(
      _app(
        isOn: true,
        activityStore: activityStore,
        onChanged: (value) async {
          changes.add(value);
          return true;
        },
      ),
    );

    await tester.tap(find.text('Matikan Pompa'));
    await tester.pumpAndSettle();

    expect(changes, [false]);
    expect(find.text('Pompa Nonaktif'), findsOneWidget);
    expect(find.text('Nyalakan Pompa'), findsOneWidget);
    expect(find.text('0 W'), findsOneWidget);
    expect(await activityStore.load(), saved);
  });

  testWidgets('loads and formats the saved activation time', (tester) async {
    final today = DateTime.now();
    final activityStore = MemoryPumpActivityStore(
      DateTime(today.year, today.month, today.day, 9, 7),
    );

    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => true,
        activityStore: activityStore,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('09:07'), findsOneWidget);
  });

  testWidgets('shows only the time for an activation from an earlier day', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => true,
        activityStore: MemoryPumpActivityStore(DateTime(2024, 2, 3, 14, 5)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('14:05'), findsOneWidget);
    expect(find.textContaining('03/02/2024'), findsNothing);
  });

  testWidgets('active pump action keeps accessible contrast in orange theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        isOn: true,
        onChanged: (_) async => true,
        themeMode: SpaceThemeMode.orange,
      ),
    );

    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('pump-action-button')),
    );
    final foreground = button.style!.foregroundColor!.resolve({})!;
    final background = button.style!.backgroundColor!.resolve({})!;

    expect(_contrastRatio(foreground, background), greaterThanOrEqualTo(4.5));
  });

  testWidgets('keeps the previous state when the ESP32 command fails', (
    tester,
  ) async {
    final saved = DateTime(2026, 12, 3, 21, 15);
    final activityStore = MemoryPumpActivityStore(saved);
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => false,
        activityStore: activityStore,
      ),
    );

    await tester.tap(find.text('Nyalakan Pompa'));
    await tester.pumpAndSettle();

    expect(find.text('Pompa Nonaktif'), findsOneWidget);
    expect(find.text('0 W'), findsOneWidget);
    expect(find.text('AIR MENGALIR KE KAMAR MANDI'), findsNothing);
    expect(find.text('Nyalakan Pompa'), findsOneWidget);
    expect(await activityStore.load(), saved);
  });

  testWidgets('saves a successful activation and restores it after rebuild', (
    tester,
  ) async {
    final activityStore = MemoryPumpActivityStore();
    final activatedAt = DateTime(2026, 12, 4, 8, 5);
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => true,
        activityStore: activityStore,
        now: () => activatedAt,
      ),
    );

    await tester.tap(find.text('Nyalakan Pompa'));
    await tester.pumpAndSettle();
    expect(await activityStore.load(), activatedAt);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _app(
        isOn: true,
        onChanged: (_) async => true,
        activityStore: activityStore,
        now: () => activatedAt,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('08:05'), findsOneWidget);
  });

  testWidgets('keeps a successful relay state when local saving fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => true,
        activityStore: _FailingSavePumpActivityStore(),
      ),
    );

    await tester.tap(find.text('Nyalakan Pompa'));
    await tester.pumpAndSettle();

    expect(find.text('Pompa Aktif'), findsOneWidget);
    expect(find.text('65 W'), findsOneWidget);
    expect(find.text('--:--'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the empty time when local loading throws', (tester) async {
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (_) async => true,
        activityStore: _FailingLoadPumpActivityStore(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('--:--'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disables the action while the ESP32 command is pending', (
    tester,
  ) async {
    final command = Completer<bool>();
    final changes = <bool>[];
    await tester.pumpWidget(
      _app(
        isOn: false,
        onChanged: (value) {
          changes.add(value);
          return command.future;
        },
      ),
    );

    await tester.tap(find.text('Nyalakan Pompa'));
    await tester.pump();

    expect(changes, [true]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const ValueKey('pump-action-button')),
    );
    expect(button.onPressed, isNull);

    command.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Matikan Pompa'), findsOneWidget);
  });

  testWidgets('remains scrollable on a short phone viewport', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(isOn: false, onChanged: (_) async => true));
    await tester.drag(
      find.byKey(const ValueKey('pump-detail-scroll')),
      const Offset(0, -300),
    );
    await tester.pump();

    expect(find.text('AKTIF TERAKHIR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _app({
  required bool isOn,
  required Future<bool> Function(bool) onChanged,
  SpaceThemeMode themeMode = SpaceThemeMode.monochrome,
  PumpActivityStore? activityStore,
  DateTime Function()? now,
}) => MaterialApp(
  theme: SpaceTheme.build(themeMode),
  home: PumpDetailScreen(
    isOn: isOn,
    onChanged: onChanged,
    activityStore: activityStore,
    now: now,
  ),
);

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance
      ? foregroundLuminance
      : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance
      ? backgroundLuminance
      : foregroundLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

class _FailingSavePumpActivityStore implements PumpActivityStore {
  @override
  Future<DateTime?> load() async => null;

  @override
  Future<void> save(DateTime activatedAt) => throw StateError('disk failure');
}

class _FailingLoadPumpActivityStore implements PumpActivityStore {
  @override
  Future<DateTime?> load() => throw StateError('malformed platform value');

  @override
  Future<void> save(DateTime activatedAt) async {}
}
