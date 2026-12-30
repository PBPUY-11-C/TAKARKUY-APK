import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/features/planner/data/plan_models.dart';
import 'package:takarkuy_apk/features/planner/data/planner_repository.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_repository.dart';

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
    required this.label,
    required this.name,
    this.slotId,
    this.recipeCode = '',
    this.cost,
    this.servings = 1,
    this.status = 'planned',
    this.canCook = false,
    this.canUndo = false,
    this.photo,
  });

  final String label;
  final String name;
  final int? slotId;
  final String recipeCode;
  final int? cost;
  final int servings;
  final String status;
  final bool canCook;
  final bool canUndo;
  final RecipePhoto? photo;

  bool get isCooked => status == 'cooked';

  factory DashboardMeal.fromJson(Map<String, dynamic> json) => DashboardMeal(
    label: _toStr(json['label']),
    name: _toStr(json['name']),
    slotId: _toNullableInt(json['slot_id']),
    recipeCode: _toStr(json['recipe_code']),
    cost: _toNullableInt(json['cost']),
    servings: _toNullableInt(json['servings']) ?? 1,
    status: _toStr(json['status'], 'planned'),
    canCook: json['can_cook'] == true,
    canUndo: json['can_undo'] == true,
    photo: json['photo'] is Map
        ? RecipePhoto.fromJson(Map<String, dynamic>.from(json['photo'] as Map))
        : null,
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
    required this.planTitle,
    required this.label,
    required this.name,
  });

  final String planTitle;
  final String label;
  final String name;

  factory DashboardWeekMeal.fromJson(Map<String, dynamic> json) =>
      DashboardWeekMeal(
        planTitle: _toStr(json['plan_title']),
        label: _toStr(json['label']),
        name: _toStr(json['name']),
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

/// Satu batch stok prioritas pada ringkasan dashboard.
/// `quantity` di-parse fleksibel karena DRF mengirim string Decimal (mis. `"150.000000"`).
class DashboardStockBatch {
  const DashboardStockBatch({
    required this.name,
    required this.quantity,
    required this.unit,
    this.daysLeft,
  });

  final String name;
  final double quantity;
  final String unit;
  final int? daysLeft;

  String get quantityText => '${formatQuantity(quantity)} $unit'.trim();

  factory DashboardStockBatch.fromJson(Map<String, dynamic> json) =>
      DashboardStockBatch(
        name: _toStr(json['name']),
        quantity: _toDouble(json['quantity']),
        unit: _toStr(json['unit']),
        daysLeft: _toNullableInt(json['days_left']),
      );
}

class DashboardStockGroups {
  const DashboardStockGroups({
    this.soon = const [],
    this.expired = const [],
  });

  final List<DashboardStockBatch> soon;
  final List<DashboardStockBatch> expired;

  List<DashboardStockBatch> get urgent => [...expired, ...soon];

  factory DashboardStockGroups.fromJson(Map<String, dynamic> json) =>
      DashboardStockGroups(
        soon: [
          for (final row in _asMapList(json['soon']))
            DashboardStockBatch.fromJson(row),
        ],
        expired: [
          for (final row in _asMapList(json['expired']))
            DashboardStockBatch.fromJson(row),
        ],
      );
}

/// Ringkasan lengkap beranda dari `GET /api/dashboard/summary/`.
class DashboardSummary {
  const DashboardSummary({
    this.today,
    this.plans = const [],
    this.week = const [],
    this.weekHasMeals = false,
    this.unsavedDraft,
    this.stockGroups = const DashboardStockGroups(),
  });

  final DateTime? today;
  final List<DashboardPlan> plans;
  final List<DashboardWeekDay> week;
  final bool weekHasMeals;
  final DashboardDraft? unsavedDraft;
  final DashboardStockGroups stockGroups;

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
      stockGroups: DashboardStockGroups.fromJson(_asMap(json['stock_groups'])),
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

  /// Resep yang bahannya paling banyak tersedia di Pantry; kosong bila stok kosong.
  Future<List<RecipeSummary>> fetchPantryMatches() =>
      _recipes(const RecipeQuery(stock: 'best', guidanceOnly: true, limit: 6));

  Future<List<RecipeSummary>> fetchCatalogRecipes() =>
      _recipes(const RecipeQuery());

  Future<CookMealResult> cookMeal(int mealId, {required String recipeCode}) =>
      PlannerRepository(_api).cookMeal(mealId, recipeCode: recipeCode);

  Future<void> undoCookMeal(int mealId) =>
      PlannerRepository(_api).undoCookMeal(mealId);

  Future<List<RecipeSummary>> _recipes(RecipeQuery query) async =>
      (await RecipeRepository(_api).list(query)).results;
}
