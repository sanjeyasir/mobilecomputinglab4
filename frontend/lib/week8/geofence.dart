import 'package:geolocator/geolocator.dart';

import 'config.dart';
import 'geo_event.dart';

/// App-level geofence: a distance check on every fix (lecture slide 25).
/// YOU COMPLETE onFix (TODO 2).
class GeofenceMonitor {
  /// Current state: true = inside, false = outside, null = not known yet.
  bool? inside;

  /// Distance from the last fix to the centre, as the app saw it (metres).
  double? lastDistanceM;

  void reset() {
    inside = null;
    lastDistanceM = null;
  }

  /// Called for every fix. Returns 'enter' or 'exit' when the state changes,
  /// otherwise null.
    
  String? onFix(Fix fix) {
    final d = Geolocator.distanceBetween(
      fix.lat,
      fix.lng,
      kFenceLat,
      kFenceLng,
    );

    lastDistanceM = d;

    final currentInside = d < kFenceRadiusM;

    // First fix establishes the initial state.
    if (inside == null) {
      inside = currentInside;
      return null;
    }

    // No state change: no event.
    if (inside == currentInside) {
      return null;
    }

    // State changed: generate an event.
    inside = currentInside;
    return currentInside ? 'enter' : 'exit';
  }

}
