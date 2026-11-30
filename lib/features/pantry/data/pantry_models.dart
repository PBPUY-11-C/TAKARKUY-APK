/// Model dan pilihan tetap Pantry, dibaca dari JSON API `/api/pantry/items/`.
library;

double _double(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

String pantryDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

bool _sameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Satu pilihan dropdown: [label] untuk layar, [code] untuk backend Django.
class PantryOption {
  const PantryOption(this.code, this.label);
  final String label;
  final String code;
}

/// Pilihan tetap (satuan, kategori, lokasi). Satu-satunya tempat label dan kode dipetakan.
abstract final class PantryOptions {
  static const units = [
    PantryOption("g", "gram (g)"),
    PantryOption("kg", "kilogram (kg)"),
    PantryOption("ml", "milliliter (ml)"),
    PantryOption("liter", "liter"),
    PantryOption('buah', 'buah'),
    PantryOption('butir', 'butir'),
    PantryOption('ikat', 'ikat'),
    PantryOption("pack", "pack / bungkus"),
    PantryOption('botol', 'botol'),
  ];
  static const categories = [
    PantryOption("sayur_buah", "Sayur & Buah"),
    PantryOption("daging_seafood", "Daging & Seafood"),
    PantryOption("tahu_tempe_kacang", "Tahu, Tempe & Kacang"),
    PantryOption("beras_karbohidrat", "Beras & Karbohidrat"),
    PantryOption("bumbu_minyak", "Bumbu & Minyak"),
    PantryOption("lainnya", "Lainnya"),
  ];
  static const locations = [
    PantryOption("chiller", "Kulkas"),
    PantryOption("freezer", "Freezer"),
    PantryOption("suhu_ruang", "Suhu Ruang"),
  ];

  ///Kode yang tidak dikenal ditampilkan apa adanya.
  static String labelOf(List<PantryOption> options, String code) {
    for (final o in options) {
      if (o.code == code) return o.label;
    }
    return code;
  }

  ///Kalau yang masuk sudah berupa kode, dikembalikan apa adanya.
  static String codeOf(List<PantryOption> options, String label) {
    for (final o in options) {
      if (o.label == label || o.code == label) return o.code;
    }
    return label;
  }
}

enum StockFilter {
  all('Semua stok'),
  expiringSoon('Segera kedaluwarsa'),
  noDate('Tanggal belum diketahui'),
  expired('Kedaluwarsa');

  const StockFilter(this.label);
  final String label;
}

enum StockSort {
  expiry('Segera kedaluwarsa'),
  name('Nama A-Z');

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
  });

  /// Membaca satu bahan dari `PantryItemSerializer`. Field lain di JSON (source, days_remaining,
  /// expiry_status, dst.) belum dipakai: hitungan kedaluwarsa dilakukan di sini dari tanggalnya.
  factory PantryItem.fromJson(Map<String, dynamic> json) => PantryItem(
        id: '${json['id']}',
        name: json['name'] as String,
        quantity: _double(json['quantity']),
        unit: PantryOptions.labelOf(PantryOptions.units, '${json['unit']}'),
        category: PantryOptions.labelOf(PantryOptions.categories, '${json['category']}'),
        location: PantryOptions.labelOf(PantryOptions.locations, '${json['location']}'),
        expiresOn: json['estimated_expires_on'] == null
            ? null
            : DateTime.tryParse('${json['estimated_expires_on']}'),
        version: (json['version'] as num?)?.toInt() ?? 1,
      );

  final String id;
  final String name;
  final double quantity;

  final String unit;
  final String category;
  final String location;
  final DateTime? expiresOn; // null = tanggal belum diketahui

  /// Wajib dikirim ulang saat mengubah atau membuang, agar perubahan dari web tidak tertimpa.
  final int version;

  /// Bentuk yang sama dengan JSON API, dipakai untuk cache offline.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': PantryOptions.codeOf(PantryOptions.units, unit),
        'category': PantryOptions.codeOf(PantryOptions.categories, category),
        'location': PantryOptions.codeOf(PantryOptions.locations, location),
        'estimated_expires_on': expiresOn == null ? null : pantryDate(expiresOn!),
        'version': version,
      };

  /// Body `.../update/` berisi hanya field yang berbeda dari [before]; server memakai nilai lama untuk sisanya.
  /// Kosong berarti tidak ada yang berubah. Tanggal diisi tangan = mode "manual", dikosongkan = "auto".
  Map<String, dynamic> updateBody(PantryItem before) {
    final body = <String, dynamic>{};
    if (name != before.name) body['name'] = name;
    if (quantity != before.quantity) body['quantity'] = quantity;
    if (unit != before.unit) body['unit'] = PantryOptions.codeOf(PantryOptions.units, unit);
    if (category != before.category) {
      body['category'] = PantryOptions.codeOf(PantryOptions.categories, category);
    }
    if (location != before.location) {
      body['location'] = PantryOptions.codeOf(PantryOptions.locations, location);
    }
    if (!_sameDay(expiresOn, before.expiresOn)) {
      body['estimated_expires_on'] = expiresOn == null ? null : pantryDate(expiresOn!);
      body['expiry_mode'] = 'manual';
    }
    return body;
  }

  /// Menggabungkan balasan `.../update/` ({saved, version, location, estimated_expires_on, ...}) ke item ini.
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
      );

  /// Salinan dengan nilai baru (expiresOn null = tanggal dihapus). `version` ikut terbawa.
  PantryItem edited({
    required String name,
    required double quantity,
    required String unit,
    required String category,
    required String location,
    required DateTime? expiresOn,
  }) =>
      PantryItem(
        id: id,
        name: name,
        quantity: quantity,
        unit: unit,
        category: category,
        location: location,
        expiresOn: expiresOn,
        version: version,
      );

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// "Jumlah: 620 gram (g)"
  String get quantityLabel {
    final q = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toString();
    return 'Jumlah: $q $unit';
  }

  /// Selisih hari kalender (null jika tanggal belum diketahui).
  int? daysLeft(DateTime today) {
    final d = expiresOn;
    if (d == null) return null;
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(d.year, d.month, d.day);
    return b.difference(a).inDays;
  }

  /// "1 hari lagi" / "Hari ini" / "Kedaluwarsa 2 hari lalu" / "Tanggal belum diketahui"
  String expiryLabel(DateTime today) {
    final n = daysLeft(today);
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