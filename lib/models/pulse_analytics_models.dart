import 'package:flutter/foundation.dart';

enum PulseChartType { pie, line, bar }

enum PulseChartMetric {
  expenses,
  income,
  obligationsDue,
  collectedAndSettled,
}

enum PulseTimeGranularity { day, week, month }

enum PulseDrillDownModule {
  ledgerDebits,
  ledgerCredits,
  eventTag,
  categoryTag,
  billsReminders,
  tenantRent,
}

@immutable
class PulseDrillDownTarget {
  const PulseDrillDownTarget({
    required this.module,
    this.filterKey,
    this.label,
  });

  final PulseDrillDownModule module;
  final String? filterKey;
  final String? label;
}

@immutable
class PulseChartSlice {
  const PulseChartSlice({
    required this.id,
    required this.label,
    required this.amount,
    required this.sharePercent,
    required this.itemCount,
    this.isOtherGroup = false,
    this.drillDown,
  });

  final String id;
  final String label;
  final double amount;
  final double sharePercent;
  final int itemCount;
  final bool isOtherGroup;
  final PulseDrillDownTarget? drillDown;
}

@immutable
class PulsePieChartModel {
  const PulsePieChartModel({
    required this.slices,
    required this.totalAmount,
    required this.isEmpty,
    required this.hasOutlierSkew,
    this.emptyTitle = 'No chart data yet',
    this.emptySubtitle = 'Add or parse an entry to see share breakdown.',
  });

  final List<PulseChartSlice> slices;
  final double totalAmount;
  final bool isEmpty;
  final bool hasOutlierSkew;
  final String emptyTitle;
  final String emptySubtitle;
}

@immutable
class PulseLinePoint {
  const PulseLinePoint({
    required this.index,
    required this.label,
    required this.fullDateLabel,
    required this.value,
    required this.cumulativeValue,
    required this.itemCount,
    this.drillDown,
  });

  final int index;
  final String label;
  final String fullDateLabel;
  final double value;
  final double cumulativeValue;
  final int itemCount;
  final PulseDrillDownTarget? drillDown;
}

@immutable
class PulseLineChartModel {
  const PulseLineChartModel({
    required this.points,
    required this.minY,
    required this.maxY,
    required this.totalValue,
    required this.isEmpty,
    required this.isSinglePoint,
    required this.isFlatSeries,
    this.emptyTitle = 'Not enough trend points yet',
    this.emptySubtitle = 'Trend lines appear as entries are recorded.',
  });

  final List<PulseLinePoint> points;
  final double minY;
  final double maxY;
  final double totalValue;
  final bool isEmpty;
  final bool isSinglePoint;
  final bool isFlatSeries;
  final String emptyTitle;
  final String emptySubtitle;
}

@immutable
class PulseBarItem {
  const PulseBarItem({
    required this.id,
    required this.label,
    required this.primaryValue,
    required this.secondaryValue,
    required this.itemCount,
    this.drillDown,
  });

  final String id;
  final String label;
  final double primaryValue;
  final double secondaryValue;
  final int itemCount;
  final PulseDrillDownTarget? drillDown;
}

@immutable
class PulseBarChartModel {
  const PulseBarChartModel({
    required this.bars,
    required this.maxY,
    required this.minY,
    required this.isEmpty,
    required this.hasOutlierSkew,
    this.emptyTitle = 'No comparison data available',
    this.emptySubtitle = 'Recorded items will appear as bars here.',
  });

  final List<PulseBarItem> bars;
  final double maxY;
  final double minY;
  final bool isEmpty;
  final bool hasOutlierSkew;
  final String emptyTitle;
  final String emptySubtitle;
}
