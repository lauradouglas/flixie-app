import 'package:flutter/foundation.dart';

/// Emitted once when leaving a tuning session; only recommendation readers reload.
class TasteInterestChanges extends ChangeNotifier {
  static final instance = TasteInterestChanges();
  String? viewerId;
  int revision = 0, forYouRequest = 0;
  void saved(String viewer, {bool showPicks = false}) {
    viewerId = viewer;
    revision++;
    if (showPicks) forYouRequest++;
    notifyListeners();
  }
}
