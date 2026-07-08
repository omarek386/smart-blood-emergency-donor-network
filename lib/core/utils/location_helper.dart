import 'dart:math';

class LocationHelper {
  /// Calculates the distance in kilometers between two points using the Haversine formula
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // In kilometers
    
    double dLat = _toRadians(lat2 - lat1);
    double dLon = _toRadians(lon2 - lon1);
    
    double a = sin(dLat / 2) * sin(dLat / 2) +
               cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
               sin(dLon / 2) * sin(dLon / 2);
               
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degree) {
    return degree * (pi / 180);
  }

  // City and hospital coordinates mapping
  static const Map<String, List<double>> _coordinatesMap = {
    // Cities
    'amman': [31.9539, 35.9106],
    'zarqa': [32.0608, 36.0942],
    'irbid': [32.5514, 35.8514],
    'aqaba': [29.5319, 35.0061],
    'salt': [32.0392, 35.7272],
    'madaba': [31.7167, 35.7833],
    'jerash': [32.2723, 35.8914],
    'karak': [31.1853, 35.7048],
    'mafraq': [32.3400, 36.2089],
    'tafilah': [30.8384, 35.6034],
    'ma\'an': [30.1949, 35.7342],
    'maan': [30.1949, 35.7342],
    'ajloun': [32.3326, 35.7517],

    // Common hospitals/keywords
    'jordan university hospital': [32.0152, 35.8741],
    'al-khalidi medical center': [31.9610, 35.9080],
    'khalidi': [31.9610, 35.9080],
    'zarqa specialty hospital': [32.0620, 36.1010],
  };

  /// Resolves coordinates for a given search query (city name or hospital)
  /// Falls back to Amman coordinates if no match is found.
  static List<double> getCoordinates(String query) {
    final cleanQuery = query.toLowerCase().trim();
    
    // Exact or contains match
    for (final entry in _coordinatesMap.entries) {
      if (cleanQuery.contains(entry.key) || entry.key.contains(cleanQuery)) {
        return entry.value;
      }
    }

    // Default to Amman coordinates
    return [31.9539, 35.9106];
  }
}
