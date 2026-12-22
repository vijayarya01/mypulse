import 'package:flutter/material.dart';
import '../widgets/pulse_feedback.dart';

typedef PulseRestoreCallback = void Function();

class PulseUndoSnapshot {
  const PulseUndoSnapshot({
    required this.id,
    required this.label,
    required this.restore,
    required this.createdAt,
  });

  final String id;
  final String label;
  final PulseRestoreCallback restore;
  final DateTime createdAt;
}

class PulseUndoController extends ChangeNotifier {
  PulseUndoController({this.maxSnapshots = 10});

  final int maxSnapshots;
  final List<PulseUndoSnapshot> _stack = [];

  List<PulseUndoSnapshot> get snapshots => List.unmodifiable(_stack);
  bool get canUndo => _stack.isNotEmpty;
  PulseUndoSnapshot? get latest => _stack.isNotEmpty ? _stack.last : null;

  void recordAndPrompt(
    BuildContext context, {
    required String id,
    required String message,
    required PulseRestoreCallback restore,
    Duration duration = const Duration(seconds: 5),
  }) {
    _stack.removeWhere((s) => s.id == id);
    _stack.add(
      PulseUndoSnapshot(
        id: id,
        label: message,
        restore: restore,
        createdAt: DateTime.now(),
      ),
    );
    if (_stack.length > maxSnapshots) {
      _stack.removeAt(0);
    }
    notifyListeners();

    PulseFeedback.showUndoSnackBar(
      context,
      message: message,
      duration: duration,
      onUndo: () => undoById(id),
    );
  }

  bool undoLatest() {
    if (_stack.isEmpty) return false;
    final snapshot = _stack.removeLast();
    snapshot.restore();
    notifyListeners();
    return true;
  }

  bool undoById(String id) {
    final index = _stack.indexWhere((s) => s.id == id);
    if (index == -1) return false;
    final snapshot = _stack.removeAt(index);
    snapshot.restore();
    notifyListeners();
    return true;
  }

  void discardById(String id) {
    final before = _stack.length;
    _stack.removeWhere((s) => s.id == id);
    if (_stack.length != before) {
      notifyListeners();
    }
  }

  void clearAll() {
    if (_stack.isEmpty) return;
    _stack.clear();
    notifyListeners();
  }
}
