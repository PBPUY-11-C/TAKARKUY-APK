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
      error = 'Ketik nama kota/kabupaten dulu, ya.';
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
    lastQueryLabel = 'Lokasiku';
    _notify();
    try {
      // Longgar karena mencakup waktu pengguna membaca dialog izin; tiap langkah GPS punya batas sendiri.
      final coords = await _locateDevice().timeout(
        const Duration(seconds: 90),
        onTimeout: () => throw const LocationAccessException(
          'Lokasimu belum terdeteksi. Pastikan izin lokasi & GPS aktif, atau cari pakai nama kota.',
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
          'Lokasimu belum terdeteksi. Pastikan izin lokasi & GPS aktif, atau cari pakai nama kota.';
    } on ApiException catch (e) {
      error = e.message;
      retryAfter = e.retryAfter;
    } on Object {
      error =
          'Lokasimu belum bisa dibaca. Coba cari pakai nama kota/kabupaten.';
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
        'GPS belum aktif. Nyalakan GPS atau cari pakai nama kota.',
      );
    }
    var permission = await Geolocator.checkPermission().timeout(
      const Duration(seconds: 4),
      onTimeout: () => LocationPermission.denied,
    );
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission().timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw const LocationAccessException(
          'Izin lokasi belum diberikan. Izinkan akses lokasi atau ketik nama kota.',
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
        'Akses lokasi diblokir di pengaturan HP. Cari pakai nama kota, ya.',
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
        'Sinyal GPS belum ketemu. Pastikan GPS aktif atau cari pakai nama kota (contoh: Depok).',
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
