import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/market_models.dart';

typedef DeviceLocationResolver =
    Future<({double lat, double lon})> Function();

/// Pesan ramah saat GPS atau izin lokasi belum aktif.
class LocationAccessException implements Exception {
  const LocationAccessException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// State Market Locator: pencarian wilayah (`?region=`) dan GPS perangkat (`?lat=&lon=`).
class MarketLocatorProvider extends ChangeNotifier {
  MarketLocatorProvider(this._repo, {DeviceLocationResolver? locateDevice})
    : _locateDevice = locateDevice ?? _defaultLocateDevice;

  final MarketRepository _repo;
  final DeviceLocationResolver _locateDevice;

  MarketSearchResult? result;
  bool loading = false;
  bool locating = false;
  String? error;
  int? retryAfter;
  String? lastQueryLabel;
  bool _disposed = false;

  Future<void> searchRegion(String rawRegion) async {
    final region = rawRegion.trim();
    if (region.isEmpty) {
      error = 'Ketik nama kota atau kabupaten terlebih dahulu.';
      retryAfter = null;
      _notify();
      return;
    }
    loading = true;
    error = null;
    retryAfter = null;
    lastQueryLabel = region;
    _notify();
    try {
      result = await _repo.searchByRegion(region);
    } on ApiException catch (e) {
      error = e.message;
      retryAfter = e.retryAfter;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> searchNearby() async {
    loading = true;
    locating = true;
    error = null;
    retryAfter = null;
    lastQueryLabel = 'Lokasi saya';
    _notify();
    try {
      final coords = await _locateDevice().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw const LocationAccessException(
          'Lokasi perangkat terlalu lama merespons. Pastikan izin lokasi browser/GPS aktif, atau cari berdasarkan nama kota.',
        ),
      );
      locating = false;
      _notify();
      result = await _repo.searchByCoordinates(
        lat: coords.lat,
        lon: coords.lon,
      );
    } on LocationAccessException catch (e) {
      error = e.message;
    } on TimeoutException {
      error =
          'Lokasi perangkat terlalu lama merespons. Pastikan izin lokasi browser/GPS aktif, atau cari berdasarkan nama kota.';
    } on ApiException catch (e) {
      error = e.message;
      retryAfter = e.retryAfter;
    } on Object {
      error =
          'Tidak dapat membaca lokasi perangkat. Coba cari berdasarkan nama kota/kabupaten.';
    } finally {
      loading = false;
      locating = false;
      _notify();
    }
  }

  static Future<({double lat, double lon})> _defaultLocateDevice() async {
    final enabled = await Geolocator.isLocationServiceEnabled().timeout(
      const Duration(seconds: 4),
      onTimeout: () => true,
    );
    if (!enabled) {
      throw const LocationAccessException(
        'Layanan lokasi (GPS) belum aktif. Nyalakan GPS atau cari berdasarkan nama kota.',
      );
    }
    var permission = await Geolocator.checkPermission().timeout(
      const Duration(seconds: 4),
      onTimeout: () => LocationPermission.denied,
    );
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission().timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw const LocationAccessException(
          'Permintaan izin lokasi belum dijawab. Izinkan akses lokasi di browser/HP atau ketik nama kota.',
        ),
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationAccessException(
        'Izin lokasi ditolak. Izinkan akses lokasi atau ketik nama kota/kabupaten.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException(
        'Izin lokasi diblokir permanen di pengaturan perangkat. Gunakan pencarian nama kota.',
      );
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      ).timeout(const Duration(seconds: 9));
      return (lat: pos.latitude, lon: pos.longitude);
    } on TimeoutException {
      if (!kIsWeb) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return (lat: last.latitude, lon: last.longitude);
        }
      }
      throw const LocationAccessException(
        'Sinyal lokasi belum ditemukan. Pastikan GPS aktif atau cari berdasarkan nama kota (mis. Depok).',
      );
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
