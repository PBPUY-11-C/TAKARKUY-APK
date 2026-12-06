import 'package:takarkuy_apk/core/api/api_client.dart';

double? _toNullableDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

String _toStr(Object? value, [String fallback = '']) =>
    value is String ? value : (value == null ? fallback : '$value');

/// Satu tempat pasar/belanja bahan dari `GET /api/dashboard/markets/`.
class MarketPlace {
  const MarketPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.region,
    required this.address,
    this.lat,
    this.lon,
    this.sourceUrl = '',
    this.note = '',
    this.distanceKm,
  });

  final String id;
  final String name;
  final String kind;
  final String region;
  final String address;
  final double? lat;
  final double? lon;
  final String sourceUrl;
  final String note;
  final double? distanceKm;

  /// URL peta yang aman dibuka di browser/aplikasi peta.
  Uri? get mapUri {
    final raw = sourceUrl.trim();
    if (raw.startsWith('https://') || raw.startsWith('http://')) {
      return Uri.tryParse(raw);
    }
    if (lat != null && lon != null) {
      return Uri.parse(
        'https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=16/$lat/$lon',
      );
    }
    return null;
  }

  String get distanceLabel {
    final km = distanceKm;
    if (km == null) return '';
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  factory MarketPlace.fromJson(Map<String, dynamic> json) => MarketPlace(
    id: _toStr(json['id']),
    name: _toStr(json['name'], 'Pasar'),
    kind: _toStr(json['kind']),
    region: _toStr(json['region']),
    address: _toStr(json['address']),
    lat: _toNullableDouble(json['lat']),
    lon: _toNullableDouble(json['lon']),
    sourceUrl: _toStr(json['source_url']),
    note: _toStr(json['note']),
    distanceKm: _toNullableDouble(json['distance_km']),
  );
}

/// Respons utuh dari `GET /api/dashboard/markets/`.
class MarketSearchResult {
  const MarketSearchResult({
    required this.places,
    required this.source,
    required this.message,
    this.reviewedOn,
    this.cached = false,
  });

  final List<MarketPlace> places;
  final String source;
  final String message;
  final String? reviewedOn;
  final bool cached;

  bool get isOsm => source == 'osm';

  factory MarketSearchResult.fromJson(Map<String, dynamic> json) {
    final rawPlaces = json['places'];
    final places = rawPlaces is List
        ? [
            for (final item in rawPlaces)
              if (item is Map)
                MarketPlace.fromJson(Map<String, dynamic>.from(item)),
          ]
        : const <MarketPlace>[];
    return MarketSearchResult(
      places: places,
      source: _toStr(json['source'], 'curated'),
      message: _toStr(json['message']),
      reviewedOn: json['reviewed_on'] is String
          ? json['reviewed_on'] as String
          : null,
      cached: json['cached'] == true,
    );
  }
}

/// Pintu Market Locator ke API Django `/api/dashboard/markets/`.
/// Mendukung hanya 2 mode valid: `?region=...` ATAU `?lat=...&lon=...`.
class MarketRepository {
  MarketRepository(this._api);

  final ApiClient _api;

  Future<MarketSearchResult> searchByRegion(String region) async {
    final encoded = Uri.encodeQueryComponent(region.trim());
    final data = await _api.get('/api/dashboard/markets/?region=$encoded');
    return MarketSearchResult.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
    );
  }

  Future<MarketSearchResult> searchByCoordinates({
    required double lat,
    required double lon,
  }) async {
    final data = await _api.get('/api/dashboard/markets/?lat=$lat&lon=$lon');
    return MarketSearchResult.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
    );
  }
}
