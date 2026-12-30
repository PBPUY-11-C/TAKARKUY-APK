/// Model data Planner, dibaca dari JSON API `/api/planner/`.
library;

import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/features/recipe_book/data/recipe_models.dart';

int _int(Object? value) => value is num ? value.round() : int.tryParse('$value') ?? 0;

int? _nullableInt(Object? value) {
  if (value == null) return null;
  return value is num ? value.round() : int.tryParse('$value');
}

/// Satu rencana di daftar Rencana Saya.
class PlanSummary {
  const PlanSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.startsOn,
    required this.version,
    required this.budget,
    required this.total,
  });

  factory PlanSummary.fromJson(Map<String, dynamic> json) => PlanSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        status: json['status'] as String,
        startsOn: DateTime.parse(json['starts_on'] as String),
        version: _int(json['version']),
        budget: _int(json['budget']),
        total: _int(json['total']),
      );

  final String id;
  final String title;

  /// `draft` atau `saved`, sama dengan web.
  final String status;
  final DateTime startsOn;

  /// Wajib dikirim ulang saat menyimpan atau menghapus, agar perubahan dari perangkat lain tidak tertimpa.
  final int version;
  final int budget;
  final int total;

  bool get isDraft => status == 'draft';

  /// Bagian budget yang terpakai, 0 sampai 1 (bisa lebih dari 1 bila melebihi budget).
  double get budgetUsed => budget == 0 ? 0 : total / budget;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status,
        'starts_on': apiDate(startsOn),
        'version': version,
        'budget': '$budget',
        'total': total,
      };

  @override
  bool operator ==(Object other) =>
      other is PlanSummary &&
      other.id == id &&
      other.title == title &&
      other.status == status &&
      other.startsOn == startsOn &&
      other.version == version &&
      other.budget == budget &&
      other.total == total;

  @override
  int get hashCode => Object.hash(id, title, status, startsOn, version, budget, total);
}

/// Satu menu dalam jadwal harian.
class PlanMeal {
  const PlanMeal({
    this.type = '',
    required this.label,
    required this.name,
    required this.recipeCode,
    required this.cost,
    required this.calories,
    required this.servings,
    this.photo,
    this.slotId,
    this.status = 'planned',
    this.cookedAt,
    this.canCook = false,
    this.canUndo = false,
    this.expiringStock = const [],
  });

  factory PlanMeal.fromJson(Map<String, dynamic> json) => PlanMeal(
        type: json['type'] as String? ?? '',
        label: json['label'] as String? ?? json['type'] as String? ?? '',
        name: json['name'] as String,
        recipeCode: json['recipe_code'] as String,
        cost: _int(json['cost']),
        calories: _int(json['calories']),
        servings: _int(json['servings']),
        photo: json['photo'] is Map
            ? RecipePhoto.fromJson(Map<String, dynamic>.from(json['photo'] as Map))
            : null,
        slotId: _nullableInt(json['slot_id']),
        status: json['status'] as String? ?? 'planned',
        cookedAt: json['cooked_at'] is String
            ? DateTime.tryParse(json['cooked_at'] as String)
            : null,
        canCook: json['can_cook'] == true,
        canUndo: json['can_undo'] == true,
        expiringStock: [
          for (final row in (json['expiring_stock'] as List? ?? const []))
            '$row',
        ],
      );

  /// Kode slot waktu makan (`sarapan`, `makan_siang`, `makan_malam`).
  final String type;
  final String label;
  final String name;
  final String recipeCode;
  final int cost;

  /// Kalori per porsi.
  final int calories;
  final int servings;
  final RecipePhoto? photo;

  /// ID slot `PlannedMeal` di server untuk aksi "Sudah dimasak" / undo.
  final int? slotId;
  final String status;
  final DateTime? cookedAt;
  final bool canCook;
  final bool canUndo;
  final List<String> expiringStock;

  bool get isCooked => status == 'cooked';
}

/// Hasil aksi `POST /api/planner/meals/<meal_id>/cook/`.
class CookMealResult {
  const CookMealResult({
    required this.slotId,
    required this.planId,
    required this.status,
    this.usedCount = 0,
    this.shortNames = const [],
  });

  factory CookMealResult.fromJson(Map<String, dynamic> json) => CookMealResult(
        slotId: _int(json['slot_id']),
        planId: '${json['plan_id'] ?? ''}',
        status: json['status'] as String? ?? 'cooked',
        usedCount: (json['used'] as List? ?? const []).length,
        shortNames: [
          for (final row in (json['short'] as List? ?? const []))
            if (row is Map && row['name'] != null) '${row['name']}',
        ],
      );

  final int slotId;
  final String planId;
  final String status;
  final int usedCount;
  final List<String> shortNames;
}

/// Satu opsi resep pengganti dari `GET /api/planner/plans/<id>/alternatives/`.
class RecipeAlternative {
  const RecipeAlternative({
    required this.recipeCode,
    required this.name,
    required this.delta,
  });

  factory RecipeAlternative.fromJson(Map<String, dynamic> json) => RecipeAlternative(
        recipeCode: json['recipe_code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        delta: _int(json['delta']),
      );

  final String recipeCode;
  final String name;

  /// Perubahan total belanja dalam Rupiah (negatif = lebih hemat).
  final int delta;
}

/// Daftar resep pengganti beserta versi rencana dari server.
class PlanAlternatives {
  const PlanAlternatives({required this.version, required this.recipes});

  factory PlanAlternatives.fromJson(Map<String, dynamic> json) => PlanAlternatives(
        version: _int(json['version']),
        recipes: [
          for (final row in (json['recipes'] as List? ?? const []))
            if (row is Map) RecipeAlternative.fromJson(Map<String, dynamic>.from(row)),
        ],
      );

  final int version;
  final List<RecipeAlternative> recipes;
}

/// Pratinjau perubahan menu dari `POST /api/planner/plans/<id>/preview/`.
class PlanSwapPreview {
  const PlanSwapPreview({
    required this.id,
    required this.before,
    required this.after,
    required this.delta,
    required this.budget,
    required this.overBudget,
    required this.title,
    this.preferenceNotes = const [],
  });

  factory PlanSwapPreview.fromJson(Map<String, dynamic> json) => PlanSwapPreview(
        id: '${json['id'] ?? ''}',
        before: _int(json['before']),
        after: _int(json['after']),
        delta: _int(json['delta']),
        budget: _int(json['budget']),
        overBudget: _int(json['over_budget']),
        title: json['title'] as String? ?? '',
        preferenceNotes: [
          for (final note in (json['preference_notes'] as List? ?? const []))
            '$note',
        ],
      );

  final String id;
  final int before;
  final int after;
  final int delta;
  final int budget;
  final int overBudget;
  final String title;
  final List<String> preferenceNotes;
}

/// Satu hari dalam jadwal menu.
class PlanDay {
  const PlanDay({required this.number, required this.meals});

  factory PlanDay.fromJson(Map<String, dynamic> json) => PlanDay(
        number: _int(json['number']),
        meals: [for (final meal in json['meals'] as List) PlanMeal.fromJson(meal as Map<String, dynamic>)],
      );

  final int number;
  final List<PlanMeal> meals;
}

/// Satu bahan di daftar belanja; `netCost` sudah dikurangi stok Pantry.
class ShoppingItem {
  const ShoppingItem({
    this.ingredientCode = '',
    required this.name,
    required this.quantity,
    required this.netCost,
    this.inPantry = 0,
    this.toBuy,
    this.addedToPantry = false,
  });

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        ingredientCode: json['ingredient_code'] as String? ?? '',
        name: json['name'] as String,
        quantity: json['quantity'] as num? ?? 0,
        netCost: _int(json['net_cost'] ?? json['cost']),
        inPantry: json['in_pantry'] as num? ?? 0,
        toBuy: json['to_buy'] as num?,
        addedToPantry: json['added_to_pantry'] == true,
      );

  final String ingredientCode;
  final String name;

  /// Jumlah dalam gram.
  final num quantity;
  final int netCost;
  final num inPantry;
  final num? toBuy;
  final bool addedToPantry;

  /// Gram yang perlu dibeli / dimasukkan ke Pantry.
  num get gramsToAdd => toBuy ?? quantity;
}

/// Kelompok bahan belanja, mis. "Bumbu".
class ShoppingGroup {
  const ShoppingGroup({required this.name, required this.items});

  factory ShoppingGroup.fromJson(Map<String, dynamic> json) => ShoppingGroup(
        name: json['name'] as String,
        items: [for (final item in json['items'] as List) ShoppingItem.fromJson(item as Map<String, dynamic>)],
      );

  final String name;
  final List<ShoppingItem> items;

  int get total => items.fold(0, (sum, item) => sum + item.netCost);
}

/// Gizi per hari dan perbandingannya dengan acuan harian yang dipakai web.
class Nutrition {
  const Nutrition({required this.calories, required this.protein, required this.carbs, required this.fat});

  factory Nutrition.fromJson(Map<String, dynamic> json) => Nutrition(
        calories: _int(json['calories']),
        protein: _int(json['protein']),
        carbs: _int(json['carbs']),
        fat: _int(json['fat']),
      );

  /// Acuan harian yang sama dengan NUTRITION_RINGS di apps/planner/plan_views.py.
  static const targets = [2150, 60, 325, 67];

  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  List<int> get values => [calories, protein, carbs, fat];

  /// Persentase terhadap acuan harian, dibulatkan dan boleh lebih dari 100.
  List<int> get percents => [for (var i = 0; i < targets.length; i++) (values[i] * 100 / targets[i]).round()];

  /// Isi tiap cincin gizi, dibatasi 0 sampai 1.
  List<double> get ratios =>
      [for (var i = 0; i < targets.length; i++) (values[i] / targets[i]).clamp(0, 1).toDouble()];
}

/// Rencana lengkap: ringkasan, input, jadwal, belanja, dan gizi.
class PlanDetail {
  const PlanDetail({
    required this.summary,
    required this.days,
    required this.servings,
    required this.withinBudget,
    required this.schedule,
    required this.shoppingGroups,
    required this.nutrition,
  });

  factory PlanDetail.fromJson(Map<String, dynamic> json) {
    final inputs = json['inputs'] as Map<String, dynamic>;
    final result = json['result'] as Map<String, dynamic>;
    return PlanDetail(
      summary: PlanSummary.fromJson(json),
      days: _int(inputs['days']),
      servings: _int(inputs['servings']),
      withinBudget: result['within_budget'] == true,
      schedule: [for (final day in result['schedule'] as List? ?? []) PlanDay.fromJson(day as Map<String, dynamic>)],
      shoppingGroups: [
        for (final group in result['shopping_groups'] as List? ?? []) ShoppingGroup.fromJson(group as Map<String, dynamic>),
      ],
      nutrition: Nutrition.fromJson(result['nutrition'] as Map<String, dynamic>? ?? const {}),
    );
  }

  final PlanSummary summary;
  final int days;
  final int servings;
  final bool withinBudget;
  final List<PlanDay> schedule;
  final List<ShoppingGroup> shoppingGroups;
  final Nutrition nutrition;

  int get itemCount => shoppingGroups.fold(0, (sum, group) => sum + group.items.length);
}

/// Isian form "Rencana baru" yang dikirim ke `POST /api/planner/plans/`.
class PlanInput {
  const PlanInput({
    required this.budget,
    required this.days,
    required this.servings,
    required this.mealTypes,
    required this.targets,
    required this.rice,
    this.excludeIngredients = const [],
  });

  final int budget;
  final int days;
  final int servings;
  final List<String> mealTypes;
  final List<String> targets;
  final String rice;
  final List<String> excludeIngredients;

  /// Budget per orang per hari, dibulatkan ke bawah seperti kalkulator web.
  int get perPersonPerDay => days * servings == 0 ? 0 : budget ~/ (days * servings);

  Map<String, dynamic> toJson() => {
        'budget': '$budget',
        'days': days,
        'servings': servings,
        'meal_types': mealTypes,
        'targets': targets,
        'rice': rice,
        'exclude_ingredients': excludeIngredients.join(', '),
      };
}
