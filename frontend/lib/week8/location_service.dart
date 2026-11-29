import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:math' as math;

import 'config.dart';

class LocationException implements Exception {
  LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Wraps geolocator: permission and the position stream.  YOU COMPLETE THIS FILE (TODO 1).
class LocationService {
  /// Make sure location is switched on and the app may use it.
  
  Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException(
        'Location is switched off. Turn it on in Settings > Location.',
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Location permission was denied. Please enable foreground location permission in Settings.',
      );
    }
  }

  Stream<Position> positions(int intervalS) {
    final settings = AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
      intervalDuration: Duration(seconds: intervalS),
    );

    return Geolocator.getPositionStream(
      locationSettings: settings,
    );
  }


  /// Replays a route downloaded from the FastAPI backend.
  ///
  /// Each emitted Position represents a simulated GPS fix.
  /// The selected interval determines how frequently fixes arrive.
  Stream<Position> simulatedPositions(
    List<Map<String, double>> points,
    int intervalS,
  ) async* {
    if (points.length < 2) {
      throw ArgumentError('The route needs at least two points.');
    }

    if (intervalS <= 0) {
      throw ArgumentError('Interval must be greater than zero.');
    }

    // Calculate the cumulative distance along the GPX route.
    final cumulative = <double>[0.0];

    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];

      final segmentDistance = Geolocator.distanceBetween(
        previous['lat']!,
        previous['lng']!,
        current['lat']!,
        current['lng']!,
      );

      cumulative.add(cumulative.last + segmentDistance);
    }

    final totalDistance = cumulative.last;

    if (totalDistance <= 0) {
      throw ArgumentError('The GPX route has no measurable length.');
    }

    final stepDistance = kWalkSpeedMps * intervalS;
    var travelled = 0.0;

    while (true) {
      final point = _pointAtDistance(
        points,
        cumulative,
        travelled,
      );

      yield Position(
        latitude: point['lat']!,
        longitude: point['lng']!,
        timestamp: DateTime.now(),
        accuracy: 5.0,
        altitude: 0.0,
        altitudeAccuracy: 0.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: kWalkSpeedMps,
        speedAccuracy: 0.0,
        isMocked: true,
      );

      if (travelled >= totalDistance) {
        break;
      }

      await Future<void>.delayed(Duration(seconds: intervalS));

      travelled = math.min(
        travelled + stepDistance,
        totalDistance,
      );
    }
  }

  /// Finds an interpolated coordinate at a specified distance along the route.
  Map<String, double> _pointAtDistance(
    List<Map<String, double>> points,
    List<double> cumulative,
    double distance,
  ) {
    for (var i = 0; i < cumulative.length - 1; i++) {
      if (distance <= cumulative[i + 1]) {
        final segmentLength = cumulative[i + 1] - cumulative[i];

        final fraction = segmentLength == 0
            ? 0.0
            : (distance - cumulative[i]) / segmentLength;

        return {
          'lat': points[i]['lat']! +
              (points[i + 1]['lat']! - points[i]['lat']!) * fraction,
          'lng': points[i]['lng']! +
              (points[i + 1]['lng']! - points[i]['lng']!) * fraction,
        };
      }
    }

    return points.last;
  }


}
