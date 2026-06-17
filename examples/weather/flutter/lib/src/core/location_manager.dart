import 'package:geolocator/geolocator.dart';

import 'types.dart';

/// Handles [EffectLocation] using the `geolocator` package.
class CruxLocationManager {
  Future<LocationResult> handle(LocationOperation op) async {
    return switch (op) {
      LocationOperationIsEnabled() => _isEnabled(),
      LocationOperationGetLocation() => _getLocation(),
    };
  }

  Future<LocationResult> _isEnabled() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationResultEnabled(false);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    final granted = permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
    return LocationResultEnabled(granted);
  }

  Future<LocationResult> _getLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LocationResultLocation(Location(pos.latitude, pos.longitude));
    } catch (_) {
      return LocationResultLocation(null);
    }
  }
}
