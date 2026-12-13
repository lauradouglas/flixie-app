import 'package:flutter/foundation.dart';

/// Local friendship mutations invalidate visible and queued endorsement evidence.
class EndorsementChanges extends ChangeNotifier {
  static final instance = EndorsementChanges();
  String? viewerId;
  void friendshipChanged(String viewer) {
    viewerId = viewer;
    notifyListeners();
  }
}
