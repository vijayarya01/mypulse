import 'package:flutter/foundation.dart';
import '../models/pulse_analytics_models.dart';

class PulseAnalyticsController extends ChangeNotifier {
  PulseChartMetric _metric = PulseChartMetric.expenses;
  PulseTimeGranularity _granularity = PulseTimeGranularity.day;
  bool _excludeOutliers = false;
  PulseDrillDownTarget? _pendingDrillDown;

  PulseChartMetric get metric => _metric;
  PulseTimeGranularity get granularity => _granularity;
  bool get excludeOutliers => _excludeOutliers;
  PulseDrillDownTarget? get pendingDrillDown => _pendingDrillDown;

  void setMetric(PulseChartMetric value) {
    if (_metric == value) return;
    _metric = value;
    notifyListeners();
  }

  void setGranularity(PulseTimeGranularity value) {
    if (_granularity == value) return;
    _granularity = value;
    notifyListeners();
  }

  void toggleExcludeOutliers() {
    _excludeOutliers = !_excludeOutliers;
    notifyListeners();
  }

  void triggerDrillDown(PulseDrillDownTarget? target) {
    if (target == null) return;
    _pendingDrillDown = target;
    notifyListeners();
  }

  void consumeDrillDown() {
    if (_pendingDrillDown == null) return;
    _pendingDrillDown = null;
    notifyListeners();
  }
}
