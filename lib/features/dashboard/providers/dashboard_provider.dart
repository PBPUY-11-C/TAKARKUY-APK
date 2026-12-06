import 'package:flutter/foundation.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';

import '../data/dashboard_models.dart';

/// State beranda: memuat `/api/dashboard/summary/` dan saran resep dari stok pantry.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repo);

  final DashboardRepository _repo;

  DashboardSummary? summary;
  List<DashboardRecipeSuggestion> suggestions = const [];
  bool loading = false;
  String? error;
  bool _disposed = false;

  bool get hasData => summary != null;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final fetchedSummary = await _repo.fetchSummary();
      summary = fetchedSummary;
      try {
        suggestions = await _repo.fetchRecipeSuggestions(servings: 2);
      } on ApiException {
        // Fallback lembut: bagian "Resep dari bahanmu" boleh kosong tanpa menggagalkan beranda.
        suggestions = const [];
      }
    } on ApiException catch (e) {
      error = e.message;
    } finally {
      loading = false;
      _notify();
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
