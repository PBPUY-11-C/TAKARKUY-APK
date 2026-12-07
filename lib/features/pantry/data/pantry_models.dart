/// Model dan pilihan tetap Pantry, dibaca dari JSON API `/api/pantry/`.
library;

double _double(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

int? _nullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String pantryDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

bool _sameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Validasi nama & jumlah bahan agar selaras dengan backend Django (maks 255 karakter, maks 6 desimal).
abstract final class PantryValidation {
  static const maxNameLength = 255;
  static const maxDecimalPlaces = 6;
  static const minNewQuantity = 0.000001;

  static String normalizeName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String? validateName(
    String raw, {
    String emptyMessage = 'Nama bahan wajib diisi.',
  }) {
    final name = normalizeName(raw);
    if (name.isEmpty) return emptyMessage;
    if (name.length < 2) return 'Nama bahan terlalu pendek.';
    if (name.length > maxNameLength) {
      return 'Nama bahan maksimal $maxNameLength karakter.';
    }
    return null;
  }

  static double? parseQuantity(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  static String? validateQuantity(String raw, {required bool allowZero}) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return 'Jumlah wajib diisi.';
    final value = double.tryParse(normalized);
    if (value == null || value.isNaN || value.isInfinite) {
      return allowZero
          ? 'Jumlah harus berupa angka 0 atau lebih.'
          : 'Jumlah harus berupa angka lebih dari 0.';
    }
    if (allowZero) {
      if (value < 0) return 'Jumlah harus berupa angka 0 atau lebih.';
    } else {
      if (value < minNewQuantity) {
        return 'Jumlah harus berupa angka lebih dari 0.';
      }
    }
    final dotIndex = normalized.indexOf('.');
    if (dotIndex >= 0 && normalized.length - dotIndex - 1 > maxDecimalPlaces) {
      return 'Jumlah maksimal $maxDecimalPlaces angka di belakang koma.';
    }
    return null;
  }
}

/// Satu pilihan dropdown: [label] untuk layar, [code] untuk backend Django.
class PantryOption {
  const PantryOption(this.code, this.label);
  final String label;
  final String code;
}

/// Pilihan tetap (13 satuan valid Django, kategori, lokasi). Satu-satunya tempat label dan kode dipetakan.
abstract final class PantryOptions {
  /// Seluruh 13 kode `UNIT_CHOICES` backend Django.
  static const units = [
    PantryOption('g', 'gram (g)'),
    PantryOption('kg', 'kilogram (kg)'),
    PantryOption('ml', 'milliliter (ml)'),
    PantryOption('liter', 'liter'),
    PantryOption('buah', 'buah'),
    PantryOption('butir', 'butir'),
    PantryOption('ikat', 'ikat'),
    PantryOption('pack', 'pack / bungkus'),
    PantryOption('botol', 'botol'),
    PantryOption('papan', 'papan'),
    PantryOption('kotak', 'kotak'),
    PantryOption('bungkus', 'bungkus'),
    PantryOption('pak', 'pak'),
  ];

  static const categories = [
    PantryOption('sayur_buah', 'Sayur & Buah'),
    PantryOption('daging_seafood', 'Daging & Seafood'),
    PantryOption('tahu_tempe_kacang', 'Tahu, Tempe & Kacang'),
    PantryOption('beras_karbohidrat', 'Beras & Karbohidrat'),
    PantryOption('bumbu_minyak', 'Bumbu & Minyak'),
    PantryOption('lainnya', 'Lainnya'),
  ];

  static const legacyCategories = [
    PantryOption('sayuran', 'Sayuran (kategori lama)'),
    PantryOption('buah', 'Buah (kategori lama)'),
    PantryOption('protein_hewani', 'Protein Hewani (kategori lama)'),
    PantryOption('protein_nabati', 'Protein Nabati (kategori lama)'),
    PantryOption('bahan_pokok', 'Bahan Pokok (kategori lama)'),
  ];

  static const allCategories = [...categories, ...legacyCategories];

  static const locations = [
    PantryOption('chiller', 'Kulkas'),
    PantryOption('freezer', 'Freezer'),
    PantryOption('suhu_ruang', 'Suhu Ruang'),
  ];

  /// Kode yang tidak dikenal ditampilkan apa adanya.
  static String labelOf(List<PantryOption> options, String code) {
    for (final o in options) {
      if (o.code == code) return o.label;
    }
    return code;
  }

  /// Kalau yang masuk sudah berupa kode, dikembalikan apa adanya.
  static String codeOf(List<PantryOption> options, String label) {
    for (final o in options) {
      if (o.label == label || o.code == label) return o.code;
    }
    return label;
  }
}

enum StockFilter {
  all('Semua'),
  expiringSoon('Segera Habis'),
  expired('Kedaluwarsa'),
  noDate('Belum Tahu');

  const StockFilter(this.label);
  final String label;
}

enum StockSort {
  expiry('Tanggal Kedaluwarsa'),
  name('Nama A–Z');

  const StockSort(this.label);
  final String label;

  StockSort get next => this == expiry ? name : expiry;
}

class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.category,
    required this.location,
    this.unit = 'gram (g)',
    this.expiresOn,
    this.version = 1,
    this.daysRemaining,
    this.expiryStatus,
    this.ingredientCode,
  });

  /// Membaca satu bahan dari `PantryItemSerializer` (`/api/pantry/items/`).
  /// `days_remaining` dan `expiry_status` dari server (acuan WIB) disimpan sebagai prioritas utama.
  factory PantryItem.fromJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] as String? ?? '').trim();
    final rawLocation = (json['location'] as String? ?? '').trim();
    final rawUnit = '${json['unit'] ?? ''}';
    final rawStatus = json['expiry_status'] as String?;
    return PantryItem(
      id: '${json['id']}',
      name: json['name'] as String? ?? '',
      quantity: _double(json['quantity']),
      unit: PantryOptions.labelOf(PantryOptions.units, rawUnit),
      category: rawCategory.isEmpty
          ? ''
          : PantryOptions.labelOf(PantryOptions.allCategories, rawCategory),
      location: rawLocation.isEmpty
          ? PantryOptions.labelOf(PantryOptions.locations, 'suhu_ruang')
          : PantryOptions.labelOf(PantryOptions.locations, rawLocation),
      expiresOn: json['estimated_expires_on'] == null
          ? null
          : DateTime.tryParse('${json['estimated_expires_on']}'),
      version: (json['version'] as num?)?.toInt() ?? 1,
      daysRemaining: _nullableInt(json['days_remaining']),
      expiryStatus: rawStatus,
      ingredientCode: json['ingredient_code'] as String?,
    );
  }

  final String id;
  final String name;
  final double quantity;
  final String unit;
  final String category;
  final String location;
  final DateTime? expiresOn; // null = tanggal belum diketahui

  /// Wajib dikirim ulang saat mengubah atau membuang, agar perubahan dari web tidak tertimpa.
  final int version;

  /// Hitungan sisa hari & status dari backend Django (WIB).
  final int? daysRemaining;
  final String? expiryStatus;
  final String? ingredientCode;

  /// Bentuk yang sama dengan JSON API, dipakai untuk cache offline.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'unit': PantryOptions.codeOf(PantryOptions.units, unit),
    'category': category.isEmpty
        ? ''
        : PantryOptions.codeOf(PantryOptions.allCategories, category),
    'location': PantryOptions.codeOf(PantryOptions.locations, location),
    'estimated_expires_on': expiresOn == null ? null : pantryDate(expiresOn!),
    'version': version,
    if (daysRemaining != null) 'days_remaining': daysRemaining,
    if (expiryStatus != null) 'expiry_status': expiryStatus,
    if (ingredientCode != null) 'ingredient_code': ingredientCode,
  };

  /// Body `.../update/` berisi hanya field yang berbeda dari [before]; server memakai nilai lama untuk sisanya.
  Map<String, dynamic> updateBody(PantryItem before) {
    final body = <String, dynamic>{};
    if (name != before.name) body['name'] = name;
    if (quantity != before.quantity) body['quantity'] = quantity;
    if (unit != before.unit) {
      body['unit'] = PantryOptions.codeOf(PantryOptions.units, unit);
    }
    if (category != before.category) {
      body['category'] = PantryOptions.codeOf(
        PantryOptions.allCategories,
        category,
      );
    }
    if (location != before.location) {
      body['location'] = PantryOptions.codeOf(
        PantryOptions.locations,
        location,
      );
    }
    if (!_sameDay(expiresOn, before.expiresOn)) {
      body['estimated_expires_on'] =
          expiresOn == null ? null : pantryDate(expiresOn!);
      body['expiry_mode'] = 'manual';
    }
    return body;
  }

  /// Menggabungkan balasan `.../update/` ke item ini.
  PantryItem withSaved(Map<String, dynamic> res) => PantryItem(
    id: id,
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    location: res['location'] == null
        ? location
        : PantryOptions.labelOf(PantryOptions.locations, '${res['location']}'),
    expiresOn: res.containsKey('estimated_expires_on')
        ? DateTime.tryParse('${res['estimated_expires_on'] ?? ''}')
        : expiresOn,
    version: (res['version'] as num?)?.toInt() ?? version,
    ingredientCode: ingredientCode,
  );

  /// Salinan dengan nilai baru (`expiresOn` null = tanggal dihapus). `version` ikut terbawa.
  PantryItem edited({
    required String name,
    required double quantity,
    required String unit,
    required String category,
    required String location,
    required DateTime? expiresOn,
  }) => PantryItem(
    id: id,
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    location: location,
    expiresOn: expiresOn,
    version: version,
    ingredientCode: ingredientCode,
  );

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// "620 gram (g)" tanpa awalan.
  String get shortQuantityLabel {
    final q = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toString().replaceFirst(RegExp(r'\.?0+$'), '');
    return '$q $unit';
  }

  /// "Jumlah: 620 gram (g)"
  String get quantityLabel => 'Jumlah: $shortQuantityLabel';

  /// Selisih hari kalender (null jika tanggal belum diketahui).
  int? daysLeft(DateTime today) {
    final d = expiresOn;
    if (d == null) return null;
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(d.year, d.month, d.day);
    return b.difference(a).inDays;
  }

  /// Prioritaskan `days_remaining` WIB dari server; jatuh ke hitungan lokal bila tidak dikirim.
  int? effectiveDaysLeft(DateTime today) => daysRemaining ?? daysLeft(today);

  /// Prioritaskan `expiry_status` WIB dari server (`expired|soon|ok|unknown`).
  String effectiveExpiryStatus(DateTime today) {
    if (expiryStatus == 'expired' ||
        expiryStatus == 'soon' ||
        expiryStatus == 'ok' ||
        expiryStatus == 'unknown') {
      return expiryStatus!;
    }
    final n = effectiveDaysLeft(today);
    if (n == null) return 'unknown';
    if (n < 0) return 'expired';
    return n <= 7 ? 'soon' : 'ok';
  }

  /// "1 hari lagi" / "Hari ini" / "Kedaluwarsa 2 hari lalu" / "Tanggal belum diketahui"
  String expiryLabel(DateTime today) {
    final n = effectiveDaysLeft(today);
    if (n == null) return 'Tanggal belum diketahui';
    if (n < 0) return 'Kedaluwarsa ${-n} hari lalu';
    if (n == 0) return 'Hari ini';
    return '$n hari lagi';
  }

  /// "31 Okt 2026"
  String? get expiryDateLabel {
    final d = expiresOn;
    if (d == null) return null;
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }
}

/// Satu catatan pergerakan stok dari `GET /api/pantry/items/<id>/movements/`.
class PantryMovement {
  const PantryMovement({
    required this.kind,
    required this.before,
    required this.after,
    this.createdAt,
    this.snapshot = const {},
  });

  final String kind;
  final String before;
  final String after;
  final DateTime? createdAt;
  final Map<String, dynamic> snapshot;

  factory PantryMovement.fromJson(Map<String, dynamic> json) => PantryMovement(
    kind: '${json['kind'] ?? 'Perubahan'}',
    before: _cleanDecimal('${json['before'] ?? '0'}'),
    after: _cleanDecimal('${json['after'] ?? '0'}'),
    createdAt: json['created_at'] is String
        ? DateTime.tryParse(json['created_at'] as String)
        : null,
    snapshot: json['snapshot'] is Map
        ? Map<String, dynamic>.from(json['snapshot'] as Map)
        : const {},
  );

  static String _cleanDecimal(String raw) {
    final parsed = double.tryParse(raw.trim());
    if (parsed == null) return raw;
    if (parsed == parsed.roundToDouble()) return parsed.toStringAsFixed(0);
    return parsed.toString().replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

/// Satu ide resep cocok stok dari `GET /api/pantry/recipes/?servings=1..10`.
class PantryRecipeMatch {
  const PantryRecipeMatch({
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

  factory PantryRecipeMatch.fromJson(Map<String, dynamic> json) {
    final missingList = json['missing'];
    final fallbackMissing = missingList is List ? missingList.length : 0;
    return PantryRecipeMatch(
      recipeCode: '${json['recipe_code'] ?? ''}',
      name: '${json['name'] ?? ''}',
      complete: json['complete'] == true,
      maxServings: _nullableInt(json['max_servings']) ?? 1,
      soon: json['soon'] == true,
      coverage: _double(json['coverage']),
      available: _nullableInt(json['available']) ?? 0,
      missingIngredients:
          _nullableInt(json['missing_ingredients']) ?? fallbackMissing,
      unknownExpiry: json['unknown_expiry'] == true,
    );
  }
}

/// Satu item hasil bacaan OCR dari `POST /api/pantry/receipt/scan/`.
class ScannedReceiptItem {
  const ScannedReceiptItem({
    required this.raw,
    required this.name,
    required this.quantity,
    required this.unit,
    this.ingredientCode,
    this.method = '',
  });

  final String raw;
  final String name;
  final String quantity;
  final String unit;
  final String? ingredientCode;
  final String method;

  factory ScannedReceiptItem.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'];
    final qtyText = rawQty == null ? '1' : '$rawQty';
    final rawUnit = '${json['unit'] ?? 'g'}'.trim();
    return ScannedReceiptItem(
      raw: '${json['raw'] ?? json['name'] ?? ''}',
      name: '${json['name'] ?? ''}',
      quantity: qtyText,
      unit: rawUnit.isEmpty ? 'g' : rawUnit,
      ingredientCode: json['ingredient_code'] is String &&
              (json['ingredient_code'] as String).isNotEmpty
          ? json['ingredient_code'] as String
          : null,
      method: '${json['method'] ?? ''}',
    );
  }
}
