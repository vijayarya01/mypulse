import 'package:flutter_test/flutter_test.dart';
import 'package:my_pulse/models/pulse_analytics_models.dart';
import 'package:my_pulse/services/pulse_analytics_engine.dart';

void main() {
  test('PulseAnalyticsEngine handles empty, NaN, and outlier-skewed data', () {
    final emptyPie = PulseAnalyticsEngine.buildPieModel(groupedTotals: {});
    expect(emptyPie.isEmpty, isTrue);

    final pie = PulseAnalyticsEngine.buildPieModel(
      groupedTotals: {
        'Rent': (
          amount: 90000,
          count: 1,
          target: const PulseDrillDownTarget(module: PulseDrillDownModule.tenantRent),
        ),
        'Food': (amount: 4000, count: 3, target: null),
        'Fuel': (amount: 2000, count: 2, target: null),
        'A': (amount: 1000, count: 1, target: null),
        'B': (amount: 800, count: 1, target: null),
        'C': (amount: 500, count: 1, target: null),
        'Bad': (amount: double.nan, count: 1, target: null),
      },
      maxSlices: 5,
    );
    expect(pie.isEmpty, isFalse);
    expect(pie.hasOutlierSkew, isTrue);
    expect(pie.slices.any((s) => s.isOtherGroup), isTrue);

    final flatLine = PulseAnalyticsEngine.buildLineModel(
      rawPoints: const [
        PulseLinePoint(
          index: 0,
          label: 'D1',
          fullDateLabel: 'Dec 1',
          value: 500,
          cumulativeValue: 500,
          itemCount: 1,
        ),
        PulseLinePoint(
          index: 1,
          label: 'D2',
          fullDateLabel: 'Dec 2',
          value: 500,
          cumulativeValue: 1000,
          itemCount: 1,
        ),
      ],
    );
    expect(flatLine.isFlatSeries, isTrue);
    expect(flatLine.maxY > flatLine.minY, isTrue);
  });
}
