import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/energy_chart_series.dart';
import '../models/energy_telemetry.dart';
import '../models/energy_usage.dart';
import '../models/room_light.dart';
import '../services/daily_energy_store.dart';
import '../theme/space_theme.dart';

enum EnergyPeriod {
  fiveMinutes('5 Menit'),
  day('Hari'),
  month('Bulan'),
  year('Tahun'),
  custom('Custom');

  const EnergyPeriod(this.label);
  final String label;
}

class ElectricityScreen extends StatefulWidget {
  const ElectricityScreen({
    super.key,
    required this.rooms,
    required this.relayOn,
    required this.energyUsage,
    required this.hourlyKwh,
    required this.peakWatts,
    required this.history,
    required this.onRefresh,
    this.connected = true,
    this.minuteSamples = const [],
    this.onLoadCustom,
  });

  final List<RoomLight> rooms;
  final bool relayOn;
  final EnergyUsage energyUsage;
  final List<double> hourlyKwh;
  final double peakWatts;
  final List<DailyEnergyRecord> history;
  final Future<void> Function() onRefresh;
  final bool connected;
  final List<EnergyMinuteTelemetry> minuteSamples;
  final Future<List<DailyEnergyRecord>> Function(DateTimeRange range)?
  onLoadCustom;

  @override
  State<ElectricityScreen> createState() => _ElectricityScreenState();
}

class _ElectricityScreenState extends State<ElectricityScreen> {
  EnergyPeriod _period = EnergyPeriod.day;
  DateTimeRange? _customRange;
  int _weekOffset = 0;
  int _chartDismissalToken = 0;
  List<DailyEnergyRecord>? _customRecords;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _selectPeriod(EnergyPeriod period) async {
    if (period != EnergyPeriod.custom) {
      setState(() {
        _period = period;
        _chartDismissalToken++;
      });
      return;
    }
    final range = await _showCustomRangeSheet();
    if (range != null && mounted) {
      List<DailyEnergyRecord>? loaded;
      if (widget.onLoadCustom != null) {
        try {
          loaded = await widget.onLoadCustom!(range);
        } catch (_) {
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _period = period;
        _customRange = range;
        _customRecords = loaded;
        _chartDismissalToken++;
      });
    }
  }

  Future<DateTimeRange?> _showCustomRangeSheet() {
    var start = _today;
    var end = _today;
    var selectingEnd = false;
    var visibleMonth = DateTime(start.year, start.month);
    return showModalBottomSheet<DateTimeRange>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.space.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Rentang Tanggal',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  '${ElectricityScreenFormat.fullDate(start)}  —  '
                  '${ElectricityScreenFormat.fullDate(end)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _RangeCalendar(
                  visibleMonth: visibleMonth,
                  firstDate: DateTime(_today.year - 3),
                  lastDate: _today,
                  start: start,
                  end: end,
                  onMonthChanged: (value) {
                    setSheetState(() => visibleMonth = value);
                  },
                  onDateSelected: (value) {
                    setSheetState(() {
                      if (!selectingEnd) {
                        start = value;
                        end = value;
                        selectingEnd = true;
                      } else {
                        if (value.isBefore(start)) {
                          end = start;
                          start = value;
                        } else {
                          end = value;
                        }
                        selectingEnd = false;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      sheetContext,
                      DateTimeRange(start: start, end: end),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: context.space.active,
                      foregroundColor: context.space.onActive,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Terapkan Rentang',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<EnergyDailyTelemetry> get _dailyTelemetry {
    final records = _period == EnergyPeriod.custom && _customRecords != null
        ? _customRecords!
        : widget.history;
    return records
        .map(
          (record) => EnergyDailyTelemetry(
            date: record.date,
            kwh: record.kwh,
            peakWatts: 0,
            updatedAt: record.date,
          ),
        )
        .toList(growable: false);
  }

  EnergyChartSeries get _chartSeries {
    final now = DateTime.now();
    return switch (_period) {
      EnergyPeriod.fiveMinutes => EnergyChartSeries.fiveMinutes(
        widget.minuteSamples,
        now,
      ),
      EnergyPeriod.day => EnergyChartSeries.day(widget.hourlyKwh),
      EnergyPeriod.month => EnergyChartSeries.month(_dailyTelemetry, now),
      EnergyPeriod.year => EnergyChartSeries.year(_dailyTelemetry, now.year),
      EnergyPeriod.custom => EnergyChartSeries.custom(
        _dailyTelemetry,
        _customRange ?? DateTimeRange(start: _today, end: _today),
      ),
    };
  }

  List<DailyEnergyRecord> get _weekRecords {
    final end = _today.add(Duration(days: _weekOffset * 7));
    final start = end.subtract(const Duration(days: 6));
    final byDate = {
      for (final record in widget.history)
        DailyEnergyStore.dateKey(record.date): record.kwh,
    };
    return List.generate(7, (index) {
      final date = start.add(Duration(days: index));
      return DailyEnergyRecord(
        date: date,
        kwh: byDate[DailyEnergyStore.dateKey(date)] ?? 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final displayUsage = widget.connected
        ? widget.energyUsage
        : EnergyUsage(
            currentWatts: 0,
            dailyKwh: widget.energyUsage.dailyKwh,
            activeDeviceCount: 0,
          );
    final activeLampCount = widget.connected
        ? widget.rooms.where((room) => room.isOn).length
        : 0;
    final lightWatts = widget.connected
        ? widget.rooms.fold<double>(
            0,
            (sum, room) =>
                sum +
                (room.isOn
                    ? EnergyUsage.lampMaxWatts * room.brightness / 100
                    : 0),
          )
        : 0.0;
    final pumpActive = widget.connected && widget.relayOn;
    final pumpWatts = pumpActive ? EnergyUsage.pumpWatts : 0.0;
    final chartSeries = _chartSeries;
    final selectedKwh =
        _period == EnergyPeriod.day &&
            !widget.hourlyKwh.any((value) => value > 0)
        ? displayUsage.dailyKwh
        : chartSeries.totalKwh;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: context.space.active,
        backgroundColor: context.space.surface,
        onRefresh: widget.onRefresh,
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (_) {
            setState(() => _chartDismissalToken++);
            return false;
          },
          child: ListView(
            key: const PageStorageKey('electricity'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
            children: [
              Text(
                'ENERGI RUMAH',
                style: TextStyle(
                  color: context.space.inkMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Konsumsi Listrik',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              Row(
                key: const ValueKey('energy-period-row'),
                children: EnergyPeriod.values
                    .map(
                      (period) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: period == EnergyPeriod.custom ? 0 : 4,
                          ),
                          child: _PeriodBubble(
                            label: period.label,
                            selected: period == _period,
                            onTap: () => _selectPeriod(period),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 18),
              _EnergyOverview(
                kwh: selectedKwh,
                usage: displayUsage,
                hubOnline: widget.connected,
                series: chartSeries,
                peakWatts: widget.peakWatts,
                dismissalToken: _chartDismissalToken,
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'RIWAYAT TERBARU',
                  style: TextStyle(
                    color: context.space.inkMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _WeeklyHistory(
                records: _weekRecords,
                onPrevious: () => setState(() => _weekOffset--),
                onNext: _weekOffset < 0
                    ? () => setState(() => _weekOffset++)
                    : null,
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'RINCIAN PERANGKAT',
                  style: TextStyle(
                    color: context.space.inkMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.space.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.space.border),
                ),
                child: Column(
                  children: [
                    _DeviceRow(
                      icon: Icons.light_outlined,
                      label: 'Lampu Smart Space',
                      detail: '$activeLampCount perangkat aktif',
                      watts: lightWatts,
                    ),
                    Divider(height: 1, color: context.space.border),
                    _DeviceRow(
                      icon: Icons.water_drop_outlined,
                      label: 'Pompa Air Tandon',
                      detail: pumpActive ? 'Aktif' : 'Nonaktif',
                      watts: pumpWatts,
                    ),
                    Divider(height: 1, color: context.space.border),
                    _DeviceRow(
                      icon: Icons.hub_outlined,
                      label: 'Smart Hub',
                      detail: widget.connected
                          ? 'Sensor dan sistem'
                          : 'Tidak terhubung',
                      watts: widget.connected ? EnergyUsage.standbyWatts : 0,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeCalendar extends StatelessWidget {
  const _RangeCalendar({
    required this.visibleMonth,
    required this.firstDate,
    required this.lastDate,
    required this.start,
    required this.end,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final DateTime visibleMonth;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime start;
  final DateTime end;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  static const _dayLabels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstOfMonth = DateTime(visibleMonth.year, visibleMonth.month);
    final leadingEmpty = firstOfMonth.weekday - 1;
    final firstVisibleDate = firstOfMonth.subtract(
      Duration(days: leadingEmpty),
    );
    final previousMonth = DateTime(visibleMonth.year, visibleMonth.month - 1);
    final nextMonth = DateTime(visibleMonth.year, visibleMonth.month + 1);
    final canPrevious = !previousMonth.isBefore(
      DateTime(firstDate.year, firstDate.month),
    );
    final canNext = !nextMonth.isAfter(DateTime(lastDate.year, lastDate.month));

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ElectricityScreenFormat.monthYear(visibleMonth),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              onPressed: canPrevious
                  ? () => onMonthChanged(previousMonth)
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              onPressed: canNext ? () => onMonthChanged(nextMonth) : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: _dayLabels
              .map(
                (label) => Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 42,
          ),
          itemCount: 42,
          itemBuilder: (context, index) {
            final date = firstVisibleDate.add(Duration(days: index));
            final inCurrentMonth = date.month == visibleMonth.month;
            final enabled =
                !date.isBefore(firstDate) && !date.isAfter(lastDate);
            final isStart = _sameDay(date, start);
            final isEnd = _sameDay(date, end);
            final inRange = !date.isBefore(start) && !date.isAfter(end);

            return _RangeCalendarDay(
              date: date,
              columnIndex: index % 7,
              enabled: enabled,
              inCurrentMonth: inCurrentMonth,
              isToday: _sameDay(date, today),
              isStart: isStart,
              isEnd: isEnd,
              inRange: inRange,
              onTap: enabled ? () => onDateSelected(date) : null,
            );
          },
        ),
      ],
    );
  }

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class _RangeCalendarDay extends StatelessWidget {
  const _RangeCalendarDay({
    required this.date,
    required this.columnIndex,
    required this.enabled,
    required this.inCurrentMonth,
    required this.isToday,
    required this.isStart,
    required this.isEnd,
    required this.inRange,
    required this.onTap,
  });

  final DateTime date;
  final int columnIndex;
  final bool enabled;
  final bool inCurrentMonth;
  final bool isToday;
  final bool isStart;
  final bool isEnd;
  final bool inRange;
  final VoidCallback? onTap;

  String _key(String kind) => '$kind-${date.year}-${date.month}-${date.day}';

  @override
  Widget build(BuildContext context) {
    final endpoint = isStart || isEnd;
    final singleDay = isStart && isEnd;
    final showBand = inRange && !singleDay;
    final beginsSegment = isStart || columnIndex == 0;
    final endsSegment = isEnd || columnIndex == 6;

    return InkWell(
      key: ValueKey(_key('calendar-day')),
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          alignment: Alignment.center,
          children: [
            if (showBand)
              Positioned(
                key: ValueKey(_key('range-band')),
                left: isStart ? constraints.maxWidth / 2 : 0,
                right: isEnd ? constraints.maxWidth / 2 : 0,
                height: 20,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.space.active.withValues(alpha: .14),
                    borderRadius: BorderRadius.horizontal(
                      left: beginsSegment
                          ? const Radius.circular(10)
                          : Radius.zero,
                      right: endsSegment
                          ? const Radius.circular(10)
                          : Radius.zero,
                    ),
                  ),
                ),
              ),
            Container(
              key: endpoint ? ValueKey(_key('range-endpoint')) : null,
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: endpoint ? context.space.active : Colors.transparent,
                shape: BoxShape.circle,
                border: isToday && !endpoint
                    ? Border.all(color: context.space.active, width: 1.2)
                    : null,
              ),
              child: Text(
                '${date.day}',
                style: TextStyle(
                  color: !enabled
                      ? context.space.inkMuted.withValues(alpha: .4)
                      : endpoint
                      ? context.space.onActive
                      : !inCurrentMonth
                      ? context.space.inkMuted.withValues(alpha: .55)
                      : context.space.ink,
                  fontSize: 12,
                  fontWeight: endpoint ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodBubble extends StatelessWidget {
  const _PeriodBubble({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(99),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? context.space.active : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? context.space.active : context.space.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            color: selected ? context.space.onActive : context.space.ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _EnergyOverview extends StatefulWidget {
  const _EnergyOverview({
    required this.kwh,
    required this.usage,
    required this.series,
    required this.peakWatts,
    required this.dismissalToken,
    required this.hubOnline,
  });
  final double kwh;
  final EnergyUsage usage;
  final EnergyChartSeries series;
  final double peakWatts;
  final int dismissalToken;
  final bool hubOnline;

  @override
  State<_EnergyOverview> createState() => _EnergyOverviewState();
}

class _EnergyOverviewState extends State<_EnergyOverview> {
  int? _selectedPoint;

  @override
  void didUpdateWidget(covariant _EnergyOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dismissalToken != oldWidget.dismissalToken) {
      _selectedPoint = null;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    decoration: BoxDecoration(
      color: context.space.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: context.space.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total penggunaan',
          style: TextStyle(
            color: context.space.inkMuted,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: widget.kwh.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const TextSpan(
                      text: ' kWh',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    ElectricityScreenFormat.rupiah(
                      widget.kwh * EnergyUsage.tariffPerKwh,
                    ),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'estimasi biaya',
                    style: TextStyle(
                      color: context.space.inkMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 165,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              key: const ValueKey('energy-chart'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                if (widget.series.points.isEmpty) return;
                final ratio = (details.localPosition.dx / constraints.maxWidth)
                    .clamp(0.0, 1.0);
                setState(() {
                  _selectedPoint = (ratio * (widget.series.points.length - 1))
                      .round();
                });
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: EnergyLinePainter(
                        points: widget.series.points,
                        active: context.space.active,
                        muted: context.space.muted,
                        grid: context.space.border,
                        labelColor: context.space.inkMuted,
                        selectedIndex: _selectedPoint,
                      ),
                    ),
                  ),
                  if (_selectedPoint case final index?)
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        key: const ValueKey('energy-chart-tooltip'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.space.ink,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.series.points[index].tooltip,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _CenteredFact(
              label: 'DAYA SEKARANG',
              value: '${widget.usage.currentWatts.toStringAsFixed(1)} W',
            ),
            _CenteredFact(
              label: 'PUNCAK HARI INI',
              value: '${widget.peakWatts.toStringAsFixed(0)} W',
            ),
            _CenteredFact(
              label: 'AKTIF',
              value: !widget.hubOnline
                  ? '0 perangkat'
                  : widget.usage.activeDeviceCount == 0
                  ? 'Hub'
                  : '${widget.usage.activeDeviceCount + 1} perangkat',
            ),
          ],
        ),
      ],
    ),
  );
}

class _CenteredFact extends StatelessWidget {
  const _CenteredFact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.space.inkMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}

class _WeeklyHistory extends StatefulWidget {
  const _WeeklyHistory({
    required this.records,
    required this.onPrevious,
    required this.onNext,
  });
  final List<DailyEnergyRecord> records;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  State<_WeeklyHistory> createState() => _WeeklyHistoryState();
}

class _WeeklyHistoryState extends State<_WeeklyHistory> {
  late int _selectedIndex = widget.records.length - 1;

  @override
  void didUpdateWidget(covariant _WeeklyHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.records.first.date != widget.records.first.date) {
      _selectedIndex = widget.records.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.records[_selectedIndex];
    final maximum = math.max(
      0.000001,
      widget.records.fold<double>(
        0,
        (value, record) => math.max(value, record.kwh),
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 15),
      decoration: BoxDecoration(
        color: context.space.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.space.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ElectricityScreenFormat.date(selected.date).toUpperCase(),
                      style: TextStyle(
                        color: context.space.inkMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${selected.kwh.toStringAsFixed(2)} kWh',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    ElectricityScreenFormat.rupiah(
                      selected.kwh * EnergyUsage.tariffPerKwh,
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'estimasi biaya',
                    style: TextStyle(
                      color: context.space.inkMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 165,
            child: Stack(
              children: [
                Positioned.fill(
                  left: 22,
                  right: 22,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: widget.records.asMap().entries.map((entry) {
                      final index = entry.key;
                      final record = entry.value;
                      final selectedBar = index == _selectedIndex;
                      final height = record.kwh == 0
                          ? 4.0
                          : math.max(10.0, 125 * record.kwh / maximum);
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedIndex = index),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 24,
                                height: height,
                                decoration: BoxDecoration(
                                  color: selectedBar
                                      ? context.space.active
                                      : context.space.muted,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                ElectricityScreenFormat.weekday(record.date),
                                style: TextStyle(
                                  color: selectedBar
                                      ? context.space.active
                                      : context.space.inkMuted,
                                  fontSize: 11,
                                  fontWeight: selectedBar
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _WeekArrow(
                    icon: Icons.chevron_left_rounded,
                    onTap: widget.onPrevious,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _WeekArrow(
                    icon: Icons.chevron_right_rounded,
                    onTap: widget.onNext,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekArrow extends StatelessWidget {
  const _WeekArrow({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    visualDensity: VisualDensity.compact,
    icon: Icon(
      icon,
      color: onTap == null ? context.space.border : context.space.active,
    ),
  );
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.icon,
    required this.label,
    required this.detail,
    required this.watts,
  });
  final IconData icon;
  final String label;
  final String detail;
  final double watts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 13),
    child: Row(
      children: [
        Icon(icon, color: context.space.ink, size: 23),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                detail,
                style: TextStyle(color: context.space.inkMuted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          '${watts.toStringAsFixed(1)} W',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class EnergyLinePainter extends CustomPainter {
  const EnergyLinePainter({
    required this.points,
    required this.active,
    required this.muted,
    required this.grid,
    required this.labelColor,
    this.selectedIndex,
  });
  final List<EnergyChartPoint> points;
  final Color active;
  final Color muted;
  final Color grid;
  final Color labelColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    const labelHeight = 22.0;
    final chartHeight = size.height - labelHeight;
    for (var index = 1; index <= 3; index++) {
      final y = chartHeight * index / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = grid.withValues(alpha: .55),
      );
    }
    final values = points.isEmpty
        ? const <double>[0]
        : points.map((point) => point.value).toList(growable: false);
    final maximum = math.max(0.000001, values.fold<double>(0, math.max));
    final line = Path();
    final fill = Path();
    final chartOffsets = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? 0.0
          : size.width * index / (values.length - 1);
      final y = chartHeight - (values[index] / maximum * (chartHeight - 12));
      chartOffsets.add(Offset(x, y));
      if (index == 0) {
        line.moveTo(x, y);
        fill.moveTo(x, chartHeight);
        fill.lineTo(x, y);
      } else {
        line.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(size.width, chartHeight);
    fill.close();
    canvas.drawPath(fill, Paint()..color = muted.withValues(alpha: .55));
    canvas.drawPath(
      line,
      Paint()
        ..color = active
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var index = 0; index < chartOffsets.length; index++) {
      if (values[index] <= 0) continue;
      final selected = index == selectedIndex;
      canvas.drawCircle(
        chartOffsets[index],
        selected ? 7 : 5,
        Paint()..color = active,
      );
      canvas.drawCircle(
        chartOffsets[index],
        selected ? 3.5 : 2.5,
        Paint()..color = Colors.white,
      );
    }
    final labels = <(double, String)>[];
    final source = points.isEmpty
        ? const [EnergyChartPoint(value: 0, label: '-', tooltip: '-')]
        : points;
    final labelCount = math.min(5, source.length);
    for (var index = 0; index < labelCount; index++) {
      final ratio = labelCount == 1 ? 0.0 : index / (labelCount - 1);
      final pointIndex = (ratio * (source.length - 1)).round();
      labels.add((ratio, source[pointIndex].label));
    }
    for (final entry in labels) {
      final painter = TextPainter(
        text: TextSpan(
          text: entry.$2,
          style: TextStyle(color: labelColor, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = entry.$1 == 1
          ? size.width - painter.width
          : size.width * entry.$1 - painter.width / 2;
      painter.paint(canvas, Offset(math.max(0, x), chartHeight + 7));
    }
  }

  @override
  bool shouldRepaint(covariant EnergyLinePainter oldDelegate) =>
      points != oldDelegate.points ||
      active != oldDelegate.active ||
      muted != oldDelegate.muted ||
      grid != oldDelegate.grid ||
      labelColor != oldDelegate.labelColor ||
      selectedIndex != oldDelegate.selectedIndex;
}

abstract final class ElectricityScreenFormat {
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  static String rupiah(double value) {
    final digits = value.round().toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp $grouped';
  }

  static String weekday(DateTime date) => _weekdays[date.weekday - 1];

  static String date(DateTime date) =>
      '${weekday(date)}, ${date.day} ${_months[date.month - 1]}';

  static String fullDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  static String monthYear(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';
}
