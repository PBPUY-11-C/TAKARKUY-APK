import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/utils/operation_key.dart';

import 'plan_models.dart';

/// Pintu Planner ke API Django `/api/planner/`; semua kegagalan dilempar sebagai ApiException.
class PlannerRepository {
  PlannerRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/planner/plans/';

  Future<List<PlanSummary>> list() async {
    final rows = await _api.get(_base) as List;
    return [for (final row in rows) PlanSummary.fromJson(row as Map<String, dynamic>)];
  }

  Future<PlanDetail> detail(String id) async =>
      PlanDetail.fromJson(await _api.get('$_base$id/') as Map<String, dynamic>);

  /// Menyusun rencana baru sebagai draft. Bila sudah ada draft, server menolak (409) kecuali
  /// `replaceDraftId` dan `replaceDraftVersion` draft lama dikirim sebagai persetujuan mengganti.
  Future<PlanDetail> create(PlanInput input, {String? replaceDraftId, int? replaceDraftVersion}) async {
    final body = {
      ...input.toJson(),
      if (replaceDraftId != null) ...{
        'replace_draft': true,
        'replace_draft_id': replaceDraftId,
        'replace_draft_version': replaceDraftVersion,
      },
    };
    return PlanDetail.fromJson(await _api.post(_base, body) as Map<String, dynamic>);
  }

  /// Menyimpan draft menjadi rencana, atau mengubah judul dan tanggal rencana tersimpan.
  Future<PlanDetail> save(String id, {required int version, required String title, DateTime? startsOn}) async {
    final body = {'version': version, 'title': title, if (startsOn != null) 'starts_on': apiDate(startsOn)};
    return PlanDetail.fromJson(await _api.post('$_base$id/save/', body) as Map<String, dynamic>);
  }

  Future<void> delete(String id, {required int version}) =>
      _api.delete('$_base$id/', {'version': version});

  /// Menandai menu rencana tersimpan sebagai sudah dimasak (`POST /api/planner/meals/<id>/cook/`).
  Future<CookMealResult> cookMeal(
    int mealId, {
    required String recipeCode,
    String? operationKey,
  }) async {
    final data = await _api.post('/api/planner/meals/$mealId/cook/', {
      'operation_key': operationKey ?? newOperationKey(),
      'recipe_code': recipeCode,
    });
    return CookMealResult.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Membatalkan status sudah dimasak di hari yang sama (`DELETE /api/planner/meals/<id>/cook/`).
  Future<void> undoCookMeal(int mealId) =>
      _api.delete('/api/planner/meals/$mealId/cook/');

  /// Mengambil pilihan resep pengganti untuk satu slot (`GET /api/planner/plans/<id>/alternatives/`).
  Future<PlanAlternatives> alternatives(
    String planId, {
    required int day,
    required String meal,
  }) async {
    final query = Uri(queryParameters: {'day': '$day', 'meal': meal}).query;
    final data = await _api.get('$_base$planId/alternatives/?$query');
    return PlanAlternatives.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Menghitung pratinjau penggantian satu menu (`POST /api/planner/plans/<id>/preview/`).
  Future<PlanSwapPreview> previewReplace(
    String planId, {
    required int version,
    required int day,
    required String meal,
    required String recipeCode,
  }) async {
    final data = await _api.post('$_base$planId/preview/', {
      'version': version,
      'action': 'replace',
      'day': day,
      'meal': meal,
      'recipe': recipeCode,
    });
    return PlanSwapPreview.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Menerapkan pratinjau menjadi draft (`POST /api/planner/previews/<preview_id>/apply/`).
  Future<PlanDetail> applyPreview(String previewId, {int? newBudget}) async {
    final data = await _api.post('/api/planner/previews/$previewId/apply/', {
      'new_budget': ?newBudget,
    });
    return PlanDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Memasukkan item belanjaan yang sudah dibeli ke Pantry (`POST /api/planner/plans/<id>/pantry/`).
  Future<int> addPurchasesToPantry(
    String planId, {
    required int version,
    required List<({String ingredientCode, num grams})> items,
  }) async {
    final data = await _api.post('$_base$planId/pantry/', {
      'version': version,
      'items': [
        for (final item in items)
          {'ingredient_code': item.ingredientCode, 'grams': item.grams.toDouble()},
      ],
    });
    if (data is Map && data['items'] is List) {
      return (data['items'] as List).length;
    }
    return items.length;
  }
}
