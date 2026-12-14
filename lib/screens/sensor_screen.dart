import 'package:flutter/material.dart';

import '../models/sensor_history.dart';
import '../models/sensor_snapshot.dart';
import '../services/sensor_data_service.dart';
import '../theme/space_theme.dart';
import '../widgets/sensor_history_card.dart';

class SensorScreen extends StatefulWidget {
  const SensorScreen({
    super.key,
    required this.sensorDataService,
    required this.latest,
    required this.connected,
    required this.gasThreshold,
    required this.onRefresh,
    this.now,
  });

  final SensorDataService sensorDataService;
  final SensorSnapshot? latest;
  final bool connected;
  final int gasThreshold;
  final Future<void> Function() onRefresh;
  final DateTime Function()? now;

  @override
  State<SensorScreen> createState() => _SensorScreenState();
}

class _SensorScreenState extends State<SensorScreen> {
  HistoryRange _range = HistoryRange.live;
  final List<SensorSnapshot> _liveSnapshots = [];
  List<SensorSeries>? _series;
  int _requestId = 0;
  bool _loading = true;
  bool _failed = false;

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    final latest = widget.latest;
    if (latest != null) _recordLive(latest);
    _load(
      widget.connected && latest != null
          ? HistoryRange.live
          : HistoryRange.day,
    );
  }

  Future<void> _load(HistoryRange range) async {
    final requestId = ++_requestId;
    final rangeChanged = range != _range;
    if (range == HistoryRange.live) {
      final to = _now;
      final from = to.subtract(range.duration);
      setState(() {
        _range = range;
        _loading = false;
        _failed = false;
        _series = _buildSeries(_liveSnapshots, range, from, to);
      });
      return;
    }
    if (mounted) {
      setState(() {
        _range = range;
        if (rangeChanged) {
          _series = null;
        }
        _loading = true;
        _failed = false;
      });
    }
    final to = _now;
    final from = to.subtract(range.duration);
    if (rangeChanged || _series == null) {
      setState(() {
        _series = _buildSeries(const [], range, from, to);
      });
    }
    try {
      final history = await widget.sensorDataService.fetchHistory(from, to);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _series = _buildSeries(history, range, from, to);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _recordLive(SensorSnapshot snapshot) {
    final time = _now;
    _liveSnapshots.add(snapshot.recordedAtTime(time));
    final cutoff = time.subtract(HistoryRange.live.duration);
    _liveSnapshots.removeWhere(
      (sample) =>
          sample.recordedAt == null || sample.recordedAt!.isBefore(cutoff),
    );
  }

  void _selectRange(HistoryRange range) {
    if (range != _range) _load(range);
  }

  Future<void> _refresh() async {
    await widget.onRefresh();
    await _load(_range);
  }

  @override
  void didUpdateWidget(covariant SensorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.connected &&
        !widget.connected &&
        _range == HistoryRange.live) {
      _load(HistoryRange.day);
    }
    final latest = widget.latest;
    if (latest != null && latest != oldWidget.latest) {
      _recordLive(latest);
      if (_range == HistoryRange.live) {
        final to = _now;
        _series = _buildSeries(
          _liveSnapshots,
          _range,
          to.subtract(_range.duration),
          to,
        );
      }
    }
  }

  List<SensorSeries> _buildSeries(
    List<SensorSnapshot> history,
    HistoryRange range,
    DateTime from,
    DateTime to,
  ) => SensorMetric.values.map((metric) {
    final historical = SensorHistory.build(
      snapshots: history,
      metric: metric,
      range: range,
      from: from,
      to: to,
      gasThreshold: widget.gasThreshold,
    );
    return historical;
  }).toList();

  @override
  Widget build(BuildContext context) {
    final series = (_series ?? const <SensorSeries>[])
        .map(
          (historical) => _range == HistoryRange.live
              ? historical
              : SensorHistory.withLiveSnapshot(
                  series: historical,
                  snapshot: widget.latest,
                  gasThreshold: widget.gasThreshold,
                  liveAt: _now,
                ),
        )
        .toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: context.space.active,
        backgroundColor: context.space.surface,
        onRefresh: _refresh,
        child: CustomScrollView(
          key: const PageStorageKey('sensor-history'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 108),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    'ANALISIS RUANG',
                    style: TextStyle(
                      color: context.space.inkMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Riwayat Sensor',
                    style: TextStyle(
                      color: context.space.ink,
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: HistoryRange.values
                        .map(
                          (range) => _RangePill(
                            range: range,
                            selected: range == _range,
                            onTap: () => _selectRange(range),
                          ),
                        )
                        .toList(),
                  ),
                  if (_failed) ...[
                    const SizedBox(height: 14),
                    _HistoryError(onRetry: () => _load(_range)),
                  ],
                  const SizedBox(height: 18),
                  if (_loading && series.isEmpty)
                    for (var index = 0; index < 5; index++) ...[
                      const SensorHistoryCard.loading(),
                      if (index < 4) const SizedBox(height: 14),
                    ]
                  else
                    for (var index = 0; index < series.length; index++) ...[
                      SensorHistoryCard(series: series[index], range: _range),
                      if (index < series.length - 1) const SizedBox(height: 14),
                    ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({
    required this.range,
    required this.selected,
    required this.onTap,
  });
  final HistoryRange range;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(99),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? context.space.active : Colors.transparent,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: selected ? context.space.active : context.space.border,
        ),
      ),
      child: Text(
        range.label,
        style: TextStyle(
          color: selected ? context.space.onActive : context.space.ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(
      color: SpacePalette.dangerBackground,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: SpacePalette.danger.withValues(alpha: .3)),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            'Riwayat sensor tidak dapat dimuat.',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
