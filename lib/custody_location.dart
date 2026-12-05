import 'package:geolocator/geolocator.dart';
import 'api.dart';

Future<Map<String, dynamic>> custodyLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw ApiException('Turn on device location to record custody.', 400);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw ApiException(
        'Allow location access in device settings to record custody.',
        400,
      );
    }
    final fix = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return {
      'latitude': fix.latitude,
      'longitude': fix.longitude,
      'accuracyMeters': fix.accuracy,
      'capturedAt': fix.timestamp.toUtc().toIso8601String(),
    };
  } on ApiException {
    rethrow;
  } catch (_) {
    throw ApiException(
      'Could not get a fresh GPS fix. Check location access and try again.',
      400,
    );
  }
}
