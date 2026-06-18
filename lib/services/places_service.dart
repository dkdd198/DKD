import 'package:dio/dio.dart';
import '../core/config/app_secrets.dart';

/// One autocomplete suggestion from the Places API.
class PlaceSuggestion {
  final String placeId;

  /// Main line, e.g. "Accra Mall"
  final String primary;

  /// Secondary line, e.g. "Spintex Road, Accra, Ghana"
  final String secondary;

  const PlaceSuggestion({
    required this.placeId,
    required this.primary,
    required this.secondary,
  });

  String get full => secondary.isEmpty ? primary : '$primary, $secondary';
}

/// A resolved place with coordinates.
class ResolvedPlace {
  final String address;
  final double lat;
  final double lng;
  const ResolvedPlace(
      {required this.address, required this.lat, required this.lng});
}

/// Thin client over the Places API (New).
///
/// The API key is Android-app-restricted, so every request must carry the
/// app's package name and signing-cert SHA-1 in headers — without these
/// Google rejects the key.
class PlacesService {
  PlacesService._();
  static final instance = PlacesService._();

  static const _package = 'com.whitewolf.delivery_app';
  // Debug keystore SHA-1, colons stripped. Add the release SHA-1 to the key
  // in Cloud Console (and swap here) when shipping a release build.
  static const _certSha1 = '86D22A20991BB05018347BFDD62716F9A8053758';

  final _dio = Dio(BaseOptions(
    baseUrl: 'https://places.googleapis.com/v1',
    headers: {
      'X-Goog-Api-Key': mapsApiKey,
      'X-Android-Package': _package,
      'X-Android-Cert': _certSha1,
    },
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));

  /// Autocomplete suggestions biased to Ghana.
  Future<List<PlaceSuggestion>> autocomplete(String input) async {
    if (input.trim().length < 2) return [];
    try {
      final res = await _dio.post('/places:autocomplete', data: {
        'input': input,
        'regionCode': 'GH',
        // Bias results around Accra
        'locationBias': {
          'circle': {
            'center': {'latitude': 5.6037, 'longitude': -0.1870},
            'radius': 50000.0,
          },
        },
      });
      final suggestions =
          (res.data['suggestions'] as List? ?? []);
      return suggestions
          .map((s) => s['placePrediction'])
          .whereType<Map>()
          .map((p) {
        final structured = p['structuredFormat'] as Map? ?? {};
        return PlaceSuggestion(
          placeId: p['placeId'] as String,
          primary:
              (structured['mainText']?['text'] ?? p['text']?['text'] ?? '')
                  as String,
          secondary:
              (structured['secondaryText']?['text'] ?? '') as String,
        );
      }).toList();
    } on DioException {
      return []; // network/API failure → just no suggestions
    }
  }

  /// Reverse-geocodes coordinates to a human-readable address
  /// (Geocoding API; same Android-restricted-key headers apply).
  Future<ResolvedPlace?> reverseGeocode(double lat, double lng) async {
    try {
      final res = await _dio.get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'latlng': '$lat,$lng', 'key': mapsApiKey},
      );
      final results = res.data['results'] as List? ?? [];
      if (results.isEmpty) return null;
      return ResolvedPlace(
        address: results.first['formatted_address'] as String,
        lat: lat,
        lng: lng,
      );
    } on DioException {
      return null;
    }
  }

  /// Resolves a suggestion to its formatted address + coordinates.
  Future<ResolvedPlace?> details(String placeId) async {
    try {
      final res = await _dio.get(
        '/places/$placeId',
        options: Options(headers: {
          'X-Goog-FieldMask': 'formattedAddress,location',
        }),
      );
      final loc = res.data['location'] as Map?;
      if (loc == null) return null;
      return ResolvedPlace(
        address: (res.data['formattedAddress'] ?? '') as String,
        lat: (loc['latitude'] as num).toDouble(),
        lng: (loc['longitude'] as num).toDouble(),
      );
    } on DioException {
      return null;
    }
  }
}
