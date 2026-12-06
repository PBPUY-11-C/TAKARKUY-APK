/// Model data Modul 4 (Recipe Book & Cooking Tracker), disamakan langsung dengan kontrak
/// JSON `/api/recipes/...` pada backend Django TAKARKUY.
library;

int _int(Object? value, [int fallback = 0]) =>
    value is num ? value.round() : int.tryParse('$value') ?? fallback;

int? _nullableInt(Object? value) {
  if (value == null) return null;
  return value is num ? value.round() : int.tryParse('$value');
}

double _double(Object? value, [double fallback = 0]) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? fallback;

double? _nullableDouble(Object? value) {
  if (value == null) return null;
  return value is num ? value.toDouble() : double.tryParse('$value');
}

/// Format angka gram tanpa nol berlebih di belakang koma (mis. `500.0` -> `'500'`, `6.75` -> `'6.75'`).
String formatGrams(double grams) {
  final rounded = (grams * 1000).round() / 1000;
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// Label ramah pengguna untuk kode waktu makan dari server.
String mealTypeLabel(String mealType) => switch (mealType) {
  'sarapan' => 'Sarapan',
  'makan_siang' => 'Makan Siang',
  'makan_malam' => 'Makan Malam',
  'semua' || '' => 'Semua Waktu',
  _ =>
    mealType
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' '),
};

/// Metadata foto resep beserta atribusi lisensi.
class RecipePhoto {
  const RecipePhoto({
    required this.imageUrl,
    this.creator,
    this.licenseName,
    this.licenseUrl,
  });

  factory RecipePhoto.fromJson(Map<String, dynamic> json) => RecipePhoto(
    imageUrl: json['image_url'] as String? ?? '',
    creator: json['creator'] as String?,
    licenseName: json['license_name'] as String?,
    licenseUrl: json['license_url'] as String?,
  );

  final String imageUrl;
  final String? creator;
  final String? licenseName;
  final String? licenseUrl;

  Map<String, dynamic> toJson() => {
    'image_url': imageUrl,
    if (creator != null) 'creator': creator,
    if (licenseName != null) 'license_name': licenseName,
    if (licenseUrl != null) 'license_url': licenseUrl,
  };
}

/// Ringkasan jumlah gram satu bahan (dipakai pada kecocokan stok, kekurangan stok, dan riwayat masak).
class StockIngredientAmount {
  const StockIngredientAmount({
    required this.ingredientCode,
    required this.grams,
    this.rawGrams,
    this.name,
    this.requiredGrams,
  });

  factory StockIngredientAmount.fromJson(Map<String, dynamic> json) =>
      StockIngredientAmount(
        ingredientCode: json['ingredient_code'] as String? ?? '',
        name: json['name'] as String?,
        grams: _double(json['grams']),
        rawGrams: json['grams']?.toString(),
        requiredGrams: _nullableDouble(json['required_grams']),
      );

  final String ingredientCode;
  final String? name;
  final double grams;

  /// String desimal mentah dari server. Server membandingkan Decimal persis, jadi nilai
  /// ini dikirim balik apa adanya (dibulatkan sedikit saja memicu HTTP 409).
  final String? rawGrams;
  final double? requiredGrams;

  String get _gramsPayload => rawGrams ?? formatGrams(grams);

  /// Payload yang dikirim ke `external_ingredients` pada `/api/recipes/cook/preview/` dan `/api/recipes/cook/`.
  Map<String, dynamic> toExternalPayload() => {
    'ingredient_code': ingredientCode,
    'grams': _gramsPayload,
  };

  Map<String, dynamic> toJson() => {
    'ingredient_code': ingredientCode,
    if (name != null) 'name': name,
    'grams': _gramsPayload,
    if (requiredGrams != null) 'required_grams': formatGrams(requiredGrams!),
  };
}

/// Informasi kecocokan resep terhadap stok Pantry pengguna (`stock_match`).
class StockMatch {
  const StockMatch({
    required this.complete,
    required this.maxServings,
    required this.soon,
    required this.coverage,
    required this.unknownExpiry,
    this.available = const [],
    this.missingIngredients = const [],
  });

  factory StockMatch.fromJson(Map<String, dynamic> json) {
    final rawMissing =
        (json['missing_ingredients'] ?? json['missing']) as List?;
    final rawAvailable = json['available'] as List?;
    return StockMatch(
      complete: json['complete'] as bool? ?? false,
      maxServings: _int(json['max_servings']),
      soon: json['soon'] as bool? ?? false,
      coverage: _double(json['coverage']),
      unknownExpiry: json['unknown_expiry'] as bool? ?? false,
      available: [
        if (rawAvailable != null)
          for (final row in rawAvailable)
            StockIngredientAmount.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
      ],
      missingIngredients: [
        if (rawMissing != null)
          for (final row in rawMissing)
            StockIngredientAmount.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
      ],
    );
  }

  final bool complete;
  final int maxServings;

  /// True bila salah satu bahan memakai stok yang segera kedaluwarsa (<= 2 hari).
  final bool soon;

  /// Rasio cakupan stok Pantry terhadap kebutuhan resep (`0.0` sampai `1.0`).
  final double coverage;
  final bool unknownExpiry;
  final List<StockIngredientAmount> available;
  final List<StockIngredientAmount> missingIngredients;

  Map<String, dynamic> toJson() => {
    'complete': complete,
    'max_servings': maxServings,
    'soon': soon,
    'coverage': coverage,
    'unknown_expiry': unknownExpiry,
    'available': [for (final item in available) item.toJson()],
    'missing_ingredients': [
      for (final item in missingIngredients) item.toJson(),
    ],
  };
}

/// Satu kartu resep pada daftar hasil pencarian `/api/recipes/`.
class RecipeSummary {
  const RecipeSummary({
    required this.recipeCode,
    required this.name,
    required this.mealType,
    required this.guidance,
    this.cost,
    this.photo,
    this.stockMatch,
  });

  factory RecipeSummary.fromJson(Map<String, dynamic> json) => RecipeSummary(
    recipeCode: json['recipe_code'] as String? ?? '',
    name: json['name'] as String? ?? 'Resep Tanpa Nama',
    mealType: json['meal_type'] as String? ?? '',
    guidance: json['guidance'] as bool? ?? false,
    // Sesuai aturan domain Modul 4: harga yang tidak tersedia dibiarkan null, bukan 0.
    cost: _nullableInt(json['cost']),
    photo: json['photo'] is Map
        ? RecipePhoto.fromJson(Map<String, dynamic>.from(json['photo'] as Map))
        : null,
    stockMatch: json['stock_match'] is Map
        ? StockMatch.fromJson(
            Map<String, dynamic>.from(json['stock_match'] as Map),
          )
        : null,
  );

  final String recipeCode;
  final String name;
  final String mealType;
  final bool guidance;

  /// Estimasi biaya belanja dalam Rupiah; `null` bila data harga belum lengkap.
  final int? cost;
  final RecipePhoto? photo;
  final StockMatch? stockMatch;

  String get mealLabel => mealTypeLabel(mealType);

  Map<String, dynamic> toJson() => {
    'recipe_code': recipeCode,
    'name': name,
    'meal_type': mealType,
    'guidance': guidance,
    'cost': cost,
    'photo': photo?.toJson(),
    'stock_match': stockMatch?.toJson(),
  };
}

/// Satu halaman hasil pencarian resep dari `GET /api/recipes/`.
class RecipePage {
  const RecipePage({
    required this.count,
    required this.page,
    required this.hasNext,
    required this.servings,
    required this.results,
  });

  factory RecipePage.fromJson(Map<String, dynamic> json) => RecipePage(
    count: _int(json['count']),
    page: _int(json['page'], 1),
    hasNext: json['has_next'] as bool? ?? false,
    servings: _int(json['servings'], 1),
    results: [
      for (final row in (json['results'] as List? ?? const []))
        RecipeSummary.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
  );

  final int count;
  final int page;
  final bool hasNext;
  final int servings;
  final List<RecipeSummary> results;

  Map<String, dynamic> toJson() => {
    'count': count,
    'page': page,
    'has_next': hasNext,
    'servings': servings,
    'results': [for (final item in results) item.toJson()],
  };
}

/// Filter pencarian katalog resep pada `GET /api/recipes/`.
class RecipeQuery {
  const RecipeQuery({
    this.query = '',
    this.meal,
    this.favoritesOnly = false,
    this.guidanceOnly = false,
    this.maxPrice,
    this.stock,
    this.servings,
    this.page = 1,
    this.limit,
  });

  final String query;

  /// `'sarapan'`, `'makan_siang'`, `'makan_malam'`, atau `null`/`'semua'`.
  final String? meal;
  final bool favoritesOnly;
  final bool guidanceOnly;
  final int? maxPrice;

  /// `'complete'`, `'soon'`, `'best'`, atau `null`.
  final String? stock;
  final int? servings;
  final int page;
  final int? limit;

  RecipeQuery copyWith({
    String? query,
    String? meal,
    bool clearMeal = false,
    bool? favoritesOnly,
    bool? guidanceOnly,
    int? maxPrice,
    bool clearMaxPrice = false,
    String? stock,
    bool clearStock = false,
    int? servings,
    bool clearServings = false,
    int? page,
    int? limit,
  }) => RecipeQuery(
    query: query ?? this.query,
    meal: clearMeal ? null : (meal ?? this.meal),
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    guidanceOnly: guidanceOnly ?? this.guidanceOnly,
    maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
    stock: clearStock ? null : (stock ?? this.stock),
    servings: clearServings ? null : (servings ?? this.servings),
    page: page ?? this.page,
    limit: limit ?? this.limit,
  );

  Map<String, String> toQueryParameters() {
    final params = <String, String>{};
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) params['q'] = trimmed;
    if (meal != null && meal!.isNotEmpty && meal != 'semua') {
      params['meal'] = meal!;
    }
    if (favoritesOnly) params['favorites'] = '1';
    if (guidanceOnly) params['guidance'] = '1';
    if (maxPrice != null && maxPrice! > 0) params['max_price'] = '$maxPrice';
    if (stock != null && stock!.isNotEmpty) params['stock'] = stock!;
    if (servings != null && servings! >= 1) params['servings'] = '$servings';
    if (page > 1) params['page'] = '$page';
    if (limit != null && limit! > 0) params['limit'] = '$limit';
    return params;
  }

  /// Path lengkap termasuk query string untuk dikirim ke `ApiClient.get`.
  String toPath([String basePath = '/api/recipes/']) {
    final params = toQueryParameters();
    if (params.isEmpty) return basePath;
    return '$basePath?${Uri(queryParameters: params).query}';
  }
}

/// Satu baris bahan dalam detail resep atau pratinjau memasak.
class RecipeIngredient {
  const RecipeIngredient({
    required this.ingredientCode,
    required this.name,
    required this.grams,
    required this.tracked,
    this.commonStaple = false,
    this.optional = false,
    this.estimated = false,
    this.missingGrams = 0,
  });

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        ingredientCode: json['ingredient_code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        grams: _double(json['grams']),
        tracked: json['tracked'] as bool? ?? false,
        commonStaple: json['common_staple'] as bool? ?? false,
        optional: json['optional'] as bool? ?? false,
        estimated: json['estimated'] as bool? ?? false,
        missingGrams: _double(json['missing']),
      );

  final String ingredientCode;
  final String name;
  final double grams;
  final bool tracked;
  final bool commonStaple;
  final bool optional;
  final bool estimated;
  final double missingGrams;

  bool get hasShortage => tracked && missingGrams > 0;

  double get coveredGrams => (grams - missingGrams).clamp(0, grams);

  Map<String, dynamic> toJson() => {
    'ingredient_code': ingredientCode,
    'name': name,
    'grams': formatGrams(grams),
    'tracked': tracked,
    'common_staple': commonStaple,
    'optional': optional,
    'estimated': estimated,
    'missing': formatGrams(missingGrams),
  };
}

/// Estimasi kandungan gizi total untuk porsi yang dipilih (`null` bila data bahan belum lengkap).
class RecipeNutrition {
  const RecipeNutrition({this.calories, this.protein, this.carbs, this.fat});

  factory RecipeNutrition.fromJson(Map<String, dynamic> json) =>
      RecipeNutrition(
        calories: _nullableDouble(json['calories']),
        protein: _nullableDouble(json['protein']),
        carbs: _nullableDouble(json['carbs']),
        fat: _nullableDouble(json['fat']),
      );

  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;

  bool get hasAnyData =>
      calories != null || protein != null || carbs != null || fat != null;

  Map<String, dynamic> toJson() => {
    'calories': calories?.toStringAsFixed(1),
    'protein': protein?.toStringAsFixed(1),
    'carbs': carbs?.toStringAsFixed(1),
    'fat': fat?.toStringAsFixed(1),
  };
}

/// Catatan pribadi pengguna pada sebuah resep (maksimal 2000 karakter).
class RecipeNote {
  const RecipeNote({required this.content, this.updatedAt});

  factory RecipeNote.fromJson(Map<String, dynamic> json) => RecipeNote(
    content: json['content'] as String? ?? '',
    updatedAt: json['updated_at'] is String
        ? DateTime.tryParse(json['updated_at'] as String)
        : null,
  );

  final String content;
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'content': content,
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };
}

/// Detail lengkap satu resep dari `GET /api/recipes/{code}/`.
class RecipeDetail {
  const RecipeDetail({
    required this.recipeCode,
    required this.name,
    required this.mealType,
    required this.servings,
    required this.ingredients,
    required this.nutrition,
    required this.complete,
    required this.unknownExpiry,
    required this.guidance,
    required this.steps,
    required this.favorite,
    this.photo,
    this.cost,
    this.sourceUrl,
    this.note,
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) => RecipeDetail(
    recipeCode: json['recipe_code'] as String? ?? '',
    name: json['name'] as String? ?? 'Resep Tanpa Nama',
    mealType: json['meal_type'] as String? ?? '',
    photo: json['photo'] is Map
        ? RecipePhoto.fromJson(Map<String, dynamic>.from(json['photo'] as Map))
        : null,
    servings: _int(json['servings'], 1),
    cost: _nullableInt(json['cost']),
    ingredients: [
      for (final row in (json['ingredients'] as List? ?? const []))
        RecipeIngredient.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
    nutrition: json['nutrition'] is Map
        ? RecipeNutrition.fromJson(
            Map<String, dynamic>.from(json['nutrition'] as Map),
          )
        : const RecipeNutrition(),
    complete: json['complete'] as bool? ?? false,
    unknownExpiry: json['unknown_expiry'] as bool? ?? false,
    guidance: json['guidance'] as bool? ?? false,
    steps: [
      for (final step in (json['steps'] as List? ?? const []))
        step.toString().trim(),
    ].where((step) => step.isNotEmpty).toList(),
    sourceUrl: json['source_url'] as String?,
    favorite: json['favorite'] as bool? ?? false,
    note: json['note'] is Map
        ? RecipeNote.fromJson(Map<String, dynamic>.from(json['note'] as Map))
        : null,
  );

  final String recipeCode;
  final String name;
  final String mealType;
  final RecipePhoto? photo;
  final int servings;
  final int? cost;
  final List<RecipeIngredient> ingredients;
  final RecipeNutrition nutrition;
  final bool complete;
  final bool unknownExpiry;
  final bool guidance;
  final List<String> steps;
  final String? sourceUrl;
  final bool favorite;
  final RecipeNote? note;

  String get mealLabel => mealTypeLabel(mealType);

  /// Jumlah bahan terpantau yang stoknya masih kurang di Pantry.
  int get missingIngredientCount =>
      ingredients.where((item) => item.hasShortage).length;

  RecipeDetail copyWith({
    bool? favorite,
    RecipeNote? note,
    bool clearNote = false,
  }) => RecipeDetail(
    recipeCode: recipeCode,
    name: name,
    mealType: mealType,
    photo: photo,
    servings: servings,
    cost: cost,
    ingredients: ingredients,
    nutrition: nutrition,
    complete: complete,
    unknownExpiry: unknownExpiry,
    guidance: guidance,
    steps: steps,
    sourceUrl: sourceUrl,
    favorite: favorite ?? this.favorite,
    note: clearNote ? null : (note ?? this.note),
  );

  Map<String, dynamic> toJson() => {
    'recipe_code': recipeCode,
    'name': name,
    'meal_type': mealType,
    'photo': photo?.toJson(),
    'servings': servings,
    'cost': cost,
    'ingredients': [for (final item in ingredients) item.toJson()],
    'nutrition': nutrition.toJson(),
    'complete': complete,
    'unknown_expiry': unknownExpiry,
    'guidance': guidance,
    'steps': steps,
    'source_url': sourceUrl,
    'favorite': favorite,
    'note': note?.toJson(),
  };
}

/// Satu entri pada daftar resep favorit `GET /api/recipes/favorites/`.
class FavoriteRecipeItem {
  const FavoriteRecipeItem({
    required this.recipeCode,
    required this.name,
    required this.available,
    this.createdAt,
  });

  factory FavoriteRecipeItem.fromJson(Map<String, dynamic> json) =>
      FavoriteRecipeItem(
        recipeCode: json['recipe_code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        available: json['available'] as bool? ?? true,
        createdAt: json['created_at'] is String
            ? DateTime.tryParse(json['created_at'] as String)
            : null,
      );

  final String recipeCode;
  final String name;
  final bool available;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
    'recipe_code': recipeCode,
    'name': name,
    'available': available,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };
}

/// Batch stok Pantry yang akan dipakai saat memasak.
class CookAllocatedBatch {
  const CookAllocatedBatch({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.grams,
    this.manual = false,
  });

  factory CookAllocatedBatch.fromJson(Map<String, dynamic> json) =>
      CookAllocatedBatch(
        id: _int(json['id']),
        name: json['name'] as String? ?? '',
        quantity: _double(json['quantity']),
        unit: json['unit'] as String? ?? '',
        grams: _double(json['grams']),
        manual: json['manual'] as bool? ?? false,
      );

  final int id;
  final String name;
  final double quantity;
  final String unit;
  final double grams;
  final bool manual;
}

/// Batch Pantry yang satuannya belum punya konversi gram otomatis sehingga perlu input manual.
class CookManualBatch {
  const CookManualBatch({
    required this.batchId,
    required this.version,
    required this.name,
    required this.quantity,
    required this.unit,
  });

  factory CookManualBatch.fromJson(Map<String, dynamic> json) =>
      CookManualBatch(
        batchId: _int(json['batch_id']),
        version: _int(json['version']),
        name: json['name'] as String? ?? '',
        quantity: _double(json['quantity']),
        unit: json['unit'] as String? ?? '',
      );

  final int batchId;
  final int version;
  final String name;
  final double quantity;
  final String unit;
}

/// Hasil pratinjau pemakaian stok Pantry dari `POST /api/recipes/cook/preview/`.
class CookPreview {
  const CookPreview({
    required this.name,
    required this.ingredients,
    required this.nutrition,
    required this.complete,
    this.externalIngredients = const [],
    this.missing = const [],
    this.batches = const [],
    this.manualBatches = const [],
  });

  factory CookPreview.fromJson(Map<String, dynamic> json) {
    final ingredientNames = <String, String>{};
    final ingredients = [
      for (final row in (json['ingredients'] as List? ?? const []))
        RecipeIngredient.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
    for (final item in ingredients) {
      ingredientNames[item.ingredientCode] = item.name;
    }
    return CookPreview(
      name: json['name'] as String? ?? '',
      ingredients: ingredients,
      nutrition: json['nutrition'] is Map
          ? RecipeNutrition.fromJson(
              Map<String, dynamic>.from(json['nutrition'] as Map),
            )
          : const RecipeNutrition(),
      complete: json['complete'] as bool? ?? false,
      externalIngredients: [
        for (final row in (json['external_ingredients'] as List? ?? const []))
          StockIngredientAmount.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      missing: [
        for (final row in (json['missing'] as List? ?? const []))
          () {
            final parsed = StockIngredientAmount.fromJson(
              Map<String, dynamic>.from(row as Map),
            );
            return StockIngredientAmount(
              ingredientCode: parsed.ingredientCode,
              name: parsed.name ?? ingredientNames[parsed.ingredientCode],
              grams: parsed.grams,
              rawGrams: parsed.rawGrams,
              requiredGrams: parsed.requiredGrams,
            );
          }(),
      ],
      batches: [
        for (final row in (json['batches'] as List? ?? const []))
          CookAllocatedBatch.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      manualBatches: [
        for (final row in (json['manual_batches'] as List? ?? const []))
          CookManualBatch.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
    );
  }

  final String name;
  final List<RecipeIngredient> ingredients;
  final RecipeNutrition nutrition;
  final bool complete;
  final List<StockIngredientAmount> externalIngredients;
  final List<StockIngredientAmount> missing;
  final List<CookAllocatedBatch> batches;
  final List<CookManualBatch> manualBatches;
}

/// Hasil pencatatan "Sudah Masak" dari `POST /api/recipes/cook/`.
class CookResult {
  const CookResult({
    required this.historyId,
    required this.name,
    this.consumedCount = 0,
    this.externalIngredients = const [],
  });

  factory CookResult.fromJson(Map<String, dynamic> json) => CookResult(
    historyId: _int(json['history_id']),
    name: json['name'] as String? ?? '',
    consumedCount: (json['consumed'] as List?)?.length ?? 0,
    externalIngredients: [
      for (final row in (json['external_ingredients'] as List? ?? const []))
        StockIngredientAmount.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
  );

  final int historyId;
  final String name;
  final int consumedCount;
  final List<StockIngredientAmount> externalIngredients;
}

/// Satu batch Pantry yang terpotong saat masak (`used_ingredients` di CookingHistorySerializer).
class UsedIngredientRecord {
  const UsedIngredientRecord({
    required this.name,
    required this.unit,
    required this.grams,
    required this.quantityBefore,
    required this.quantityAfter,
  });

  factory UsedIngredientRecord.fromJson(Map<String, dynamic> json) =>
      UsedIngredientRecord(
        name: json['name'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        grams: _double(json['grams']),
        quantityBefore: _double(json['quantity_before']),
        quantityAfter: _double(json['quantity_after']),
      );

  final String name;
  final String unit;
  final double grams;
  final double quantityBefore;
  final double quantityAfter;

  Map<String, dynamic> toJson() => {
    'name': name,
    'unit': unit,
    'grams': grams,
    'quantity_before': quantityBefore,
    'quantity_after': quantityAfter,
  };
}

/// Satu catatan riwayat memasak pada `GET /api/recipes/history/`.
class CookingHistoryItem {
  const CookingHistoryItem({
    required this.id,
    required this.recipeName,
    required this.servings,
    required this.cookedAt,
    this.recipeCode,
    this.plannedMeal,
    this.usedIngredients = const [],
    this.externalIngredients = const [],
  });

  factory CookingHistoryItem.fromJson(
    Map<String, dynamic> json,
  ) => CookingHistoryItem(
    id: _int(json['id']),
    recipeCode: json['recipe_code'] as String?,
    recipeName: json['recipe_name'] as String? ?? '',
    servings: _int(json['servings'], 1),
    plannedMeal: _nullableInt(json['planned_meal']),
    cookedAt:
        DateTime.tryParse(json['cooked_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    usedIngredients: [
      for (final row in (json['used_ingredients'] as List? ?? const []))
        UsedIngredientRecord.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
    externalIngredients: [
      for (final row in (json['external_ingredients'] as List? ?? const []))
        StockIngredientAmount.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
  );

  final int id;
  final String? recipeCode;
  final String recipeName;
  final int servings;
  final int? plannedMeal;
  final DateTime cookedAt;
  final List<UsedIngredientRecord> usedIngredients;
  final List<StockIngredientAmount> externalIngredients;

  Map<String, dynamic> toJson() => {
    'id': id,
    'recipe_code': recipeCode,
    'recipe_name': recipeName,
    'servings': servings,
    'planned_meal': plannedMeal,
    'cooked_at': cookedAt.toIso8601String(),
    'used_ingredients': [for (final item in usedIngredients) item.toJson()],
    'external_ingredients': [
      for (final item in externalIngredients) item.toJson(),
    ],
  };
}

/// Halaman daftar riwayat memasak dari `GET /api/recipes/history/`.
class CookingHistoryPage {
  const CookingHistoryPage({
    required this.count,
    required this.page,
    required this.hasNext,
    required this.weekCount,
    required this.results,
  });

  factory CookingHistoryPage.fromJson(Map<String, dynamic> json) =>
      CookingHistoryPage(
        count: _int(json['count']),
        page: _int(json['page'], 1),
        hasNext: json['has_next'] as bool? ?? false,
        weekCount: _int(json['week_count']),
        results: [
          for (final row in (json['results'] as List? ?? const []))
            CookingHistoryItem.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
      );

  final int count;
  final int page;
  final bool hasNext;
  final int weekCount;
  final List<CookingHistoryItem> results;

  Map<String, dynamic> toJson() => {
    'count': count,
    'page': page,
    'has_next': hasNext,
    'week_count': weekCount,
    'results': [for (final item in results) item.toJson()],
  };
}
