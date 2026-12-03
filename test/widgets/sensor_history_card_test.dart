import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witdget/models/sensor_history.dart';
import 'package:witdget/theme/space_theme.dart';
import 'package:witdget/widgets/sensor_history_card.dart';

void main() {
  test('threshold label position is safe before chart receives a height', () {
    expect(thresholdLabelTop((0, 4095), 2500, 0), 0);
    expect(thresholdLabelTop((0, 4095), 2500, 8), 0);
  });

  Widget app(Widget child) => MaterialApp(
    theme: SpaceTheme.build(SpaceThemeMode.monochrome),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('gas card shows value threshold status and statistics', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 4, 12);
    final series = SensorSeries(
      metric: SensorMetric.gas,
      points: [
        SensorPoint(now.subtract(const Duration(hours: 2)), 148),
        SensorPoint(now.subtract(const Duration(hours: 1)), 284),
        SensorPoint(now, 551),
      ],
      latest: 551,
      minimum: 148,
      average: 284,
      maximum: 612,
      status: 'BAHAYA',
      threshold: 400,
    );

    await tester.pumpWidget(
      app(SensorHistoryCard(series: series, range: HistoryRange.day)),
    );

    expect(find.text('GAS'), findsOneWidget);
    expect(find.text('551 ADC'), findsOneWidget);
    expect(find.text('BAHAYA'), findsOneWidget);
    expect(find.text('Nilai sensor saat ini'), findsNothing);
    expect(find.text('Ambang 400'), findsOneWidget);
    expect(find.text('Terendah'), findsOneWidget);
    expect(find.text('Rata-rata'), findsOneWidget);
    expect(find.text('Tertinggi'), findsOneWidget);

    final card = tester.widget<Container>(
      find.byKey(const Key('sensor-history-card-gas')),
    );
    final decoration = card.decoration! as BoxDecoration;
    expect(
      (decoration.border! as Border).top.color,
      SpaceTheme.monochromePalette.border,
    );
    expect(
      tester.widget(find.byKey(const Key('sensor-history-status-gas'))),
      isA<Text>(),
    );
    final yAxisLabels = List.generate(
      3,
      (index) => tester.widget<Text>(
        find.byKey(Key('sensor-history-y-label-gas-$index')),
      ),
    );
    expect(yAxisLabels, hasLength(3));
    expect(yAxisLabels.every((label) => label.style!.fontSize! >= 10), isTrue);
    final xAxisLabels = List.generate(
      5,
      (index) => tester.widget<Text>(
        find.byKey(Key('sensor-history-x-label-gas-$index')),
      ),
    );
    expect(xAxisLabels.every((label) => label.style!.fontSize! >= 10), isTrue);
  });

  testWidgets('empty card keeps its structure without fabricated values', (
    tester,
  ) async {
    const series = SensorSeries(
      metric: SensorMetric.temperature,
      points: [],
      latest: null,
      minimum: null,
      average: null,
      maximum: null,
      status: '—',
    );

    await tester.pumpWidget(
      app(const SensorHistoryCard(series: series, range: HistoryRange.day)),
    );

    expect(find.text('Belum ada data pada periode ini.'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('loading card uses a skeleton without a spinner', (tester) async {
    await tester.pumpWidget(app(const SensorHistoryCard.loading()));

    expect(find.byType(Container), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
