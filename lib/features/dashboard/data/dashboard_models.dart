import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

int? _toNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.round();
  }
  return null;
}

int _toInt(Object? value, [int fallback = 0]) => _toNullableInt(value) ?? fallback;

String _toStr(Object? value, [String fallback = '']) =>
    value is String ? value : (value == null ? fallback : '$value');

Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _asMapList(Object? value) => value is List
    ? [for (final item in value) if (item is Map) Map<String, dynamic>.from(item)]
    : const [];

/// Referensi singkat rencana (id & judul), dipakai untuk draft belum disimpan.
class DashboardDraft {
  const DashboardDraft({required this.id, required this.title});

  final String id;
  final String title;

  factory DashboardDraft.fromJson(Map<String, dynamic> json) => DashboardDraft(
    id: _toStr(json['id']),
    title: _toStr(json['title'], 'Rencana sementara'),
  );
}

/// Satu menu terjadwal hari ini pada rencana aktif.
class DashboardMeal {
  const DashboardMeal({
    required this.slotId,
    required this.label,
    required this.name,
    required this.servings,
    required this.status,
  });

  final int slotId;
  final String label;
  final String name;
  final int servings;
  final String status;

  factory DashboardMeal.fromJson(Map<String, dynamic> json) => DashboardMeal(
    slotId: _toInt(json['slot_id']),
    label: _toStr(json['label']),
    name: _toStr(json['name']),
    servings: _toInt(json['servings'], 1),
    status: _toStr(json['status'], 'planned'),
  );
}

/// Rencana aktif hari ini beserta sisa budget dan menu hari ini.
class DashboardPlan {
  const DashboardPlan({
    required this.id,
    required this.title,
    required this.remaining,
    required this.overBudget,
    required this.todayMeals,
  });

  final String id;
  final String title;
  final int? remaining;
  final bool overBudget;
  final List<DashboardMeal> todayMeals;

  factory DashboardPlan.fromJson(Map<String, dynamic> json) => DashboardPlan(
    id: _toStr(json['id']),
    title: _toStr(json['title'], 'Rencana makan'),
    remaining: _toNullableInt(json['remaining']),
    overBudget: json['over_budget'] == true,
    todayMeals: [
      for (final row in _asMapList(json['today_meals']))
        DashboardMeal.fromJson(row),
    ],
  );
}

/// Menu terjadwal pada 7 hari ke depan.
class DashboardWeekMeal {
  const DashboardWeekMeal({
    required this.slotId,
    required this.planTitle,
    required this.label,
    required this.name,
    required this.status,
  });

  final int slotId;
  final String planTitle;
  final String label;
  final String name;
  final String status;

  factory DashboardWeekMeal.fromJson(Map<String, dynamic> json) =>
      DashboardWeekMeal(
        slotId: _toInt(json['slot_id']),
        planTitle: _toStr(json['plan_title']),
        label: _toStr(json['label']),
        name: _toStr(json['name']),
        status: _toStr(json['status'], 'planned'),
      );
}

class DashboardWeekDay {
  const DashboardWeekDay({required this.date, required this.meals});

  final DateTime? date;
  final List<DashboardWeekMeal> meals;

  factory DashboardWeekDay.fromJson(Map<String, dynamic> json) =>
      DashboardWeekDay(
        date: json['date'] is String
            ? DateTime.tryParse(json['date'] as String)
            : null,
        meals: [
          for (final row in _asMapList(json['meals']))
            DashboardWeekMeal.fromJson(row),
        ],
      );
}

class DashboardStockCounts {
  const DashboardStockCounts({
    this.total = 0,
    this.soon = 0,
    this.unknown = 0,
    this.expired = 0,
  });

  final int total;
  final int soon;
  final int unknown;
  final int expired;

  factory DashboardStockCounts.fromJson(Map<String, dynamic> json) =>
      DashboardStockCounts(
        total: _toInt(json['total']),
        soon: _toInt(json['soon']),
        unknown: _toInt(json['unknown']),
        expired: _toInt(json['expired']),
      );
}

/// Satu batch stok prioritas pada ringkasan dashboard.
/// `quantity` di-parse fleksibel karena DRF mengirim string Decimal (mis. `"150.000000"`).
class DashboardStockBatch {
  const DashboardStockBatch({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.expirySource,
    this.estimatedExpiresOn,
    this.daysLeft,
  });

  final int id;
  final String name;
  final double quantity;
  final String unit;
  final String expirySource;
  final DateTime? estimatedExpiresOn;
  final int? daysLeft;

  String get quantityText {
    final formatted = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toString().replaceFirst(RegExp(r'\.?0+$'), '');
    return '$formatted $unit'.trim();
  }

  factory DashboardStockBatch.fromJson(Map<String, dynamic> json) =>
      DashboardStockBatch(
        id: _toInt(json['id']),
        name: _toStr(json['name']),
        quantity: _toDouble(json['quantity']),
        unit: _toStr(json['unit']),
        expirySource: _toStr(json['expiry_source'], 'unknown'),
        estimatedExpiresOn: json['estimated_expires_on'] is String
            ? DateTime.tryParse(json['estimated_expires_on'] as String)
            : null,
        daysLeft: _toNullableInt(json['days_left']),
      );
}

class DashboardStockGroups {
  const DashboardStockGroups({
    this.soon = const [],
    this.unknown = const [],
    this.expired = const [],
  });

  final List<DashboardStockBatch> soon;
  final List<DashboardStockBatch> unknown;
  final List<DashboardStockBatch> expired;

  List<DashboardStockBatch> get urgent => [...expired, ...soon];

  factory DashboardStockGroups.fromJson(Map<String, dynamic> json) =>
      DashboardStockGroups(
        soon: [
          for (final row in _asMapList(json['soon']))
            DashboardStockBatch.fromJson(row),
        ],
        unknown: [
          for (final row in _asMapList(json['unknown']))
            DashboardStockBatch.fromJson(row),
        ],
        expired: [
          for (final row in _asMapList(json['expired']))
            DashboardStockBatch.fromJson(row),
        ],
      );
}

/// Satu riwayat masak terbaru dari `/api/dashboard/summary/`.
class DashboardCookingEntry {
  const DashboardCookingEntry({
    required this.id,
    required this.recipeName,
    required this.servings,
    this.recipeCode,
    this.cookedAt,
  });

  final int id;
  final String? recipeCode;
  final String recipeName;
  final int servings;
  final DateTime? cookedAt;

  factory DashboardCookingEntry.fromJson(Map<String, dynamic> json) {
    final code = json['recipe'] ?? json['recipe_code'];
    return DashboardCookingEntry(
      id: _toInt(json['id']),
      recipeCode: code is String && code.isNotEmpty ? code : null,
      recipeName: _toStr(json['recipe_name'], 'Masakan'),
      servings: _toInt(json['servings'], 1),
      cookedAt: json['cooked_at'] is String
          ? DateTime.tryParse(json['cooked_at'] as String)
          : null,
    );
  }
}

/// Ringkasan lengkap beranda dari `GET /api/dashboard/summary/`.
class DashboardSummary {
  const DashboardSummary({
    this.today,
    this.plans = const [],
    this.week = const [],
    this.weekHasMeals = false,
    this.unsavedDraft,
    this.stockCounts = const DashboardStockCounts(),
    this.stockGroups = const DashboardStockGroups(),
    this.cookingCount = 0,
    this.recentCooking = const [],
    this.myRecipeCount = 0,
  });

  final DateTime? today;
  final List<DashboardPlan> plans;
  final List<DashboardWeekDay> week;
  final bool weekHasMeals;
  final DashboardDraft? unsavedDraft;
  final DashboardStockCounts stockCounts;
  final DashboardStockGroups stockGroups;
  final int cookingCount;
  final List<DashboardCookingEntry> recentCooking;
  final int myRecipeCount;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final draftMap = json['unsaved_draft'];
    return DashboardSummary(
      today: json['today'] is String
          ? DateTime.tryParse(json['today'] as String)
          : null,
      plans: [
        for (final row in _asMapList(json['plans']))
          DashboardPlan.fromJson(row),
      ],
      week: [
        for (final row in _asMapList(json['week']))
          DashboardWeekDay.fromJson(row),
      ],
      weekHasMeals: json['week_has_meals'] == true,
      unsavedDraft: draftMap is Map
          ? DashboardDraft.fromJson(Map<String, dynamic>.from(draftMap))
          : null,
      stockCounts: DashboardStockCounts.fromJson(_asMap(json['stock_counts'])),
      stockGroups: DashboardStockGroups.fromJson(_asMap(json['stock_groups'])),
      cookingCount: _toInt(json['cooking_count']),
      recentCooking: [
        for (final row in _asMapList(json['recent_cooking']))
          DashboardCookingEntry.fromJson(row),
      ],
      myRecipeCount: _toInt(json['my_recipe_count']),
    );
  }
}

/// Saran resep dari bahan pantry (`GET /api/pantry/recipes/?servings=2`).
class DashboardRecipeSuggestion {
  const DashboardRecipeSuggestion({
    required this.recipeCode,
    required this.name,
    required this.complete,
    required this.maxServings,
    required this.soon,
    required this.coverage,
    required this.available,
    required this.missingIngredients,
    this.unknownExpiry = false,
  });

  final String recipeCode;
  final String name;
  final bool complete;
  final int maxServings;
  final bool soon;
  final double coverage;
  final int available;
  final int missingIngredients;
  final bool unknownExpiry;

  int get coveragePercent => (coverage * 100).round().clamp(0, 100);

  factory DashboardRecipeSuggestion.fromJson(Map<String, dynamic> json) {
    final missingList = json['missing'];
    final fallbackMissing = missingList is List ? missingList.length : 0;
    return DashboardRecipeSuggestion(
      recipeCode: _toStr(json['recipe_code']),
      name: _toStr(json['name']),
      complete: json['complete'] == true,
      maxServings: _toInt(json['max_servings'], 1),
      soon: json['soon'] == true,
      coverage: _toDouble(json['coverage']),
      available: _toInt(json['available']),
      missingIngredients:
          _toNullableInt(json['missing_ingredients']) ?? fallbackMissing,
      unknownExpiry: json['unknown_expiry'] == true,
    );
  }
}

/// Pintu data Dashboard ke API Django.
class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardSummary> fetchSummary() async {
    final data = await _api.get('/api/dashboard/summary/');
    return DashboardSummary.fromJson(_asMap(data));
  }

  Future<List<DashboardRecipeSuggestion>> fetchRecipeSuggestions({
    int servings = 2,
  }) async {
    final data = await _api.get('/api/pantry/recipes/?servings=$servings');
    final map = _asMap(data);
    return [
      for (final row in _asMapList(map['recipes']))
        DashboardRecipeSuggestion.fromJson(row),
    ];
  }

  Future<List<RecipeSummary>> fetchRecommendedRecipes({
    int servings = 2,
  }) async {
    final data = await _api.get('/api/recipes/?servings=$servings');
    return RecipePage.fromJson(_asMap(data)).results;
  }
}
