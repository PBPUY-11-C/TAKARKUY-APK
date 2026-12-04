import 'package:takarkuy_apk/core/api/api_client.dart';

/// Pilihan waktu makan Resep Saya: kode yang dikirim ke API dan label yang tampil.
const myRecipeMealTimes = {
  'pagi': 'Sarapan',
  'siang': 'Makan siang',
  'malam': 'Makan malam',
};

/// Satu resep pribadi, dibaca dari JSON `/api/dashboard/recipes/`.
class MyRecipe {
  const MyRecipe({
    required this.id,
    required this.nama,
    required this.waktuMakan,
    required this.porsi,
    required this.bahan,
    required this.langkah,
    required this.daftarBahan,
    required this.daftarLangkah,
    this.estimasiHarga,
  });

  final int id;
  final String nama;

  /// Kode waktu makan: `pagi`, `siang`, atau `malam`.
  final String waktuMakan;
  final int porsi;

  /// Teks mentah, satu bahan atau langkah per baris (dipakai saat form diubah).
  final String bahan;
  final String langkah;
  final List<String> daftarBahan;
  final List<String> daftarLangkah;
  final int? estimasiHarga;

  String get waktuMakanLabel => myRecipeMealTimes[waktuMakan] ?? waktuMakan;

  factory MyRecipe.fromJson(Map<String, dynamic> json) {
    final bahan = json['bahan'] as String? ?? '';
    final langkah = json['langkah'] as String? ?? '';
    return MyRecipe(
      id: (json['id'] as num).toInt(),
      nama: json['nama'] as String? ?? '',
      waktuMakan: json['waktu_makan'] as String? ?? 'siang',
      porsi: (json['porsi'] as num?)?.toInt() ?? 1,
      bahan: bahan,
      langkah: langkah,
      estimasiHarga: (json['estimasi_harga'] as num?)?.toInt(),
      daftarBahan: _lines(json['daftar_bahan'], bahan),
      daftarLangkah: _lines(json['daftar_langkah'], langkah),
    );
  }

  /// Memakai daftar dari server; bila tidak ada, teks mentah dipecah per baris.
  static List<String> _lines(Object? fromServer, String raw) {
    if (fromServer is List) return [for (final item in fromServer) item.toString()];
    return [
      for (final line in raw.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
  }
}

/// Isian form "Tambah resep" atau "Ubah resep" yang dikirim ke API.
class MyRecipeInput {
  const MyRecipeInput({
    required this.nama,
    required this.waktuMakan,
    required this.porsi,
    required this.bahan,
    required this.langkah,
    this.estimasiHarga,
  });

  final String nama;
  final String waktuMakan;
  final int porsi;
  final String bahan;
  final String langkah;
  final int? estimasiHarga;

  Map<String, dynamic> toJson() => {
    'nama': nama,
    'waktu_makan': waktuMakan,
    'porsi': porsi,
    'bahan': bahan,
    'langkah': langkah,
    'estimasi_harga': estimasiHarga,
  };
}

/// Pintu Resep Saya ke API Django `/api/dashboard/recipes/`; semua kegagalan dilempar sebagai ApiException.
class MyRecipeRepository {
  MyRecipeRepository(this._api);

  final ApiClient _api;

  static const _base = '/api/dashboard/recipes/';

  Future<List<MyRecipe>> list() async {
    final rows = await _api.get(_base) as List;
    return [for (final row in rows) MyRecipe.fromJson(row as Map<String, dynamic>)];
  }

  Future<MyRecipe> create(MyRecipeInput input) async =>
      MyRecipe.fromJson(await _api.post(_base, input.toJson()) as Map<String, dynamic>);

  Future<MyRecipe> update(int id, MyRecipeInput input) async => MyRecipe.fromJson(
    await _api.post('$_base$id/update/', input.toJson()) as Map<String, dynamic>,
  );

  Future<void> delete(int id) => _api.post('$_base$id/delete/', <String, dynamic>{});
}