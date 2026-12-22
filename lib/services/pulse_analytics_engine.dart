import 'dart:math' as math;
import '../models/pulse_analytics_models.dart';

class PulseExpenseRecord {
  const PulseExpenseRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isCredit,
    required this.category,
    this.eventHead,
  });

  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final bool isCredit;
  final String category;
  final String? eventHead;
}

class PulseObligationRecord {
  const PulseObligationRecord({
    required this.id,
    required this.title,
    required this.dueAmount,
    required this.paidAmount,
    required this.dueDate,
    required this.isPaid,
    required this.isTenantRent,
  });

  final String id;
  final String title;
  final double dueAmount;
  final double paidAmount;
  final DateTime dueDate;
  final bool isPaid;
  final bool isTenantRent;
}

class PulseAnalyticsEngine {
  const PulseAnalyticsEngine._();

  static double sanitizeAmount(double? raw, {bool allowNegative = false}) {
    if (raw == null || raw.isNaN || raw.isInfinite) return 0.0;
    if (!allowNegative && raw < 0) return 0.0;
    return raw;
  }

  static bool detectOutlierSkew(List<double> positiveValues) {
    if (positiveValues.length < 2) return false;
    final sorted = [...positiveValues]..sort((a, b) => b.compareTo(a));
    final top = sorted[0];
    final second = sorted[1];
    final sum = sorted.fold<double>(0.0, (acc, v) => acc + v);
    if (sum <= 0 || second <= 0) return false;
    return (top / sum) >= 0.65 && (top / second) >= 4.0;
  }

  static PulsePieChartModel buildPieModel({
    required Map<String, ({double amount, int count, PulseDrillDownTarget? target})>
        groupedTotals,
    int maxSlices = 5,
    bool excludeOther = false,
  }) {
    final sanitizedEntries = <({
      String label,
      double amount,
      int count,
      PulseDrillDownTarget? target,
    })>[];

    for (final entry in groupedTotals.entries) {
      final cleanAmt = sanitizeAmount(entry.value.amount);
      if (cleanAmt > 0) {
        sanitizedEntries.add((
          label: entry.key.trim().isEmpty ? 'Uncategorized' : entry.key.trim(),
          amount: cleanAmt,
          count: math.max(0, entry.value.count),
          target: entry.value.target,
        ));
      }
    }

    if (sanitizedEntries.isEmpty) {
      return const PulsePieChartModel(
        slices: [],
        totalAmount: 0,
        isEmpty: true,
        hasOutlierSkew: false,
      );
    }

    sanitizedEntries.sort((a, b) => b.amount.compareTo(a.amount));
    final hasSkew =
        detectOutlierSkew(sanitizedEntries.map((e) => e.amount).toList());

    final working = excludeOther && sanitizedEntries.length > 1
        ? sanitizedEntries.skip(1).toList()
        : sanitizedEntries;

    if (working.isEmpty) {
      return const PulsePieChartModel(
        slices: [],
        totalAmount: 0,
        isEmpty: true,
        hasOutlierSkew: true,
      );
    }

    final List<PulseChartSlice> built = [];
    double otherAmount = 0.0;
    int otherCount = 0;

    if (working.length > maxSlices) {
      final head = working.take(maxSlices - 1);
      final tail = working.skip(maxSlices - 1);
      for (final item in tail) {
        otherAmount += item.amount;
        otherCount += item.count;
      }
      final rawTotal =
          head.fold<double>(0.0, (s, e) => s + e.amount) + otherAmount;
      final safeTotal = rawTotal <= 0 ? 1.0 : rawTotal;

      for (var i = 0; i < head.length; i++) {
        final item = head.elementAt(i);
        built.add(PulseChartSlice(
          id: 'slice_$i',
          label: item.label,
          amount: item.amount,
          sharePercent: (item.amount / safeTotal) * 100,
          itemCount: item.count,
          drillDown: item.target,
        ));
      }

      if (otherAmount > 0) {
        built.add(PulseChartSlice(
          id: 'slice_other',
          label: 'Other',
          amount: otherAmount,
          sharePercent: (otherAmount / safeTotal) * 100,
          itemCount: otherCount,
          isOtherGroup: true,
        ));
      }

      return PulsePieChartModel(
        slices: built,
        totalAmount: rawTotal,
        isEmpty: false,
        hasOutlierSkew: hasSkew,
      );
    }

    final total = working.fold<double>(0.0, (s, e) => s + e.amount);
    final safeTotal = total <= 0 ? 1.0 : total;

    for (var i = 0; i < working.length; i++) {
      final item = working[i];
      built.add(PulseChartSlice(
        id: 'slice_$i',
        label: item.label,
        amount: item.amount,
        sharePercent: (item.amount / safeTotal) * 100,
        itemCount: item.count,
        drillDown: item.target,
      ));
    }

    return PulsePieChartModel(
      slices: built,
      totalAmount: total,
      isEmpty: false,
      hasOutlierSkew: hasSkew,
    );
  }

  static PulseLineChartModel buildLineModel({
    required List<PulseLinePoint> rawPoints,
    bool allowNegative = false,
  }) {
    if (rawPoints.isEmpty) {
      return const PulseLineChartModel(
        points: [],
        minY: 0,
        maxY: 100,
        totalValue: 0,
        isEmpty: true,
        isSinglePoint: false,
        isFlatSeries: false,
      );
    }

    double runningTotal = 0.0;
    final cleanPoints = <PulseLinePoint>[];
    for (var i = 0; i < rawPoints.length; i++) {
      final p = rawPoints[i];
      final val = sanitizeAmount(p.value, allowNegative: allowNegative);
      runningTotal += val;
      cleanPoints.add(PulseLinePoint(
        index: i,
        label: p.label,
        fullDateLabel: p.fullDateLabel,
        value: val,
        cumulativeValue: runningTotal,
        itemCount: math.max(0, p.itemCount),
        drillDown: p.drillDown,
      ));
    }

    final values = cleanPoints.map((e) => e.value).toList();
    final minVal = values.reduce((double a, double b) => a < b ? a : b);
    final maxVal = values.reduce((double a, double b) => a > b ? a : b);
    final isFlat = (maxVal - minVal).abs() < 0.0001;

    double minY;
    double maxY;
    if (isFlat) {
      final anchor = maxVal.abs() < 1 ? 100.0 : maxVal.abs();
      minY = allowNegative ? math.min(0.0, minVal - anchor * 0.2) : 0.0;
      maxY = allowNegative
          ? math.max(anchor * 0.2, maxVal + anchor * 0.2)
          : anchor * 1.25;
    } else {
      final pad = (maxVal - minVal) * 0.15;
      minY = allowNegative ? minVal - pad : math.max(0.0, minVal - pad);
      maxY = maxVal + pad;
    }

    if ((maxY - minY).abs() < 0.0001) {
      maxY = minY + 100.0;
    }

    return PulseLineChartModel(
      points: cleanPoints,
      minY: minY,
      maxY: maxY,
      totalValue: runningTotal,
      isEmpty: false,
      isSinglePoint: cleanPoints.length == 1,
      isFlatSeries: isFlat,
    );
  }

  static PulseBarChartModel buildBarModel({
    required List<PulseBarItem> items,
    bool allowNegative = false,
  }) {
    final cleanItems = items
        .map((b) => PulseBarItem(
              id: b.id,
              label: b.label,
              primaryValue:
                  sanitizeAmount(b.primaryValue, allowNegative: allowNegative),
              secondaryValue: sanitizeAmount(b.secondaryValue,
                  allowNegative: allowNegative),
              itemCount: math.max(0, b.itemCount),
              drillDown: b.drillDown,
            ))
        .where((b) => b.primaryValue.abs() > 0 || b.secondaryValue.abs() > 0)
        .toList();

    if (cleanItems.isEmpty) {
      return const PulseBarChartModel(
        bars: [],
        minY: 0,
        maxY: 100,
        isEmpty: true,
        hasOutlierSkew: false,
      );
    }

    final allVals = <double>[
      ...cleanItems.map((e) => e.primaryValue),
      ...cleanItems.map((e) => e.secondaryValue),
    ];
    final double minRaw = allVals.map((v) => v.toDouble()).reduce((a, b) => a < b ? a : b);
    final double maxRaw = allVals.map((v) => v.toDouble()).reduce((a, b) => a > b ? a : b);
    final hasSkew = detectOutlierSkew(
        cleanItems.map((e) => e.primaryValue.abs()).toList());

    final double minY = allowNegative ? math.min(0.0, minRaw * 1.15) : 0.0;
    final double topBase = maxRaw <= 0 ? 100.0 : maxRaw * 1.18;
    final double maxY = topBase <= minY ? minY + 100.0 : topBase;

    return PulseBarChartModel(
      bars: cleanItems,
      minY: minY,
      maxY: maxY,
      isEmpty: false,
      hasOutlierSkew: hasSkew,
    );
  }
}
