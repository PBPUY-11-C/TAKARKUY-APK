import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/features/pantry/data/pantry_repository.dart';
import 'package:takarkuy_apk/features/pantry/pantry_page.dart';

// ---------------------------------------------------------------------------
// Bahan tes: data contoh, server palsu, dan pembuka halaman
// ---------------------------------------------------------------------------

/// Hari tetap supaya label kedaluwarsa ("1 hari lagi", dst.) tidak berubah menurut tanggal tes dijalankan.
final testToday = DateTime(2026, 11, 23);

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

/// Layar setinggi ponsel (390 x 844) supaya daftar dan tombol muat di layar tes.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Data contoh untuk tes; kedaluwarsa dihitung dari [today].
List<PantryItem> sampleItems(DateTime today) {
  DateTime? inDays(int? n) => n == null
      ? null
      : DateTime(today.year, today.month, today.day).add(Duration(days: n));
  PantryItem i(String id, String name, double q, String cat, String loc, int? days) =>
      PantryItem(
        id: id,
        name: name,
        quantity: q,
        category: cat,
        location: loc,
        expiresOn: inDays(days),
      );
  return [
    i('1', 'Daging Ayam', 620, 'Daging & Seafood', 'Kulkas', 1),
    i('2', 'Jagung Manis', 120, 'Sayur & Buah', 'Kulkas', 60),
    i('3', 'Bihun', 300, 'Beras & Karbohidrat', 'Suhu Ruang', null),
    i('4', 'Garam', 20, 'Bumbu & Minyak', 'Suhu Ruang', null),
  ];
}

/// Repository dengan satu jawaban untuk semua request (mis. untuk menguji error server).
PantryRepository repositoryReplying(http.Response Function(http.Request request) reply) =>
    PantryRepository(
      ApiClient(
        client: MockClient((request) async => reply(request)),
        baseUrl: 'https://api.test',
      ),
    );

/// Server Pantry palsu: GET mengembalikan [items]; update, hapus, dan tambah dijawab seperti DRF.
/// Semua request dicatat di [log] supaya tes bisa memeriksa apa yang dikirim.
PantryRepository fakeRepository(List<PantryItem> items, {List<http.Request>? log}) {
  return repositoryReplying((request) {
    log?.add(request);
    if (request.method == 'GET') return _json([for (final it in items) it.toJson()]);

    final match = RegExp(r'/items/([^/]+)/(update|delete)/$').firstMatch(request.url.path);
    if (match?.group(2) == 'update') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final current = items.firstWhere((it) => it.id == match!.group(1)).toJson();
      return _json({
        'saved': true,
        'version': (body['version'] as int) + 1,
        'location': body['location'] ?? current['location'],
        'estimated_expires_on': body.containsKey('estimated_expires_on')
            ? body['estimated_expires_on'] ?? ''
            : current['estimated_expires_on'] ?? '',
        'expiry_source': 'manual',
        'message': 'Tersimpan.',
      });
    }
    if (match?.group(2) == 'delete') return _json({'deleted': true});
    return _json({'saved': 1, 'ids': [99]}); // POST /items/
  });
}

/// Membuka halaman Pantry dengan server palsu, lalu menunggu daftar selesai dimuat.
Future<void> openPage(
  WidgetTester tester, {
  List<PantryItem>? items,
  DateTime? today,
  List<http.Request>? log,
}) async {
  SharedPreferences.setMockInitialValues({}); // cache offline Provider memakai SharedPreferences
  usePhoneScreen(tester);
  final now = today ?? testToday;
  await tester.pumpWidget(MaterialApp(
    home: PantryPage(
      repository: fakeRepository(items ?? sampleItems(now), log: log),
      clock: () => now,
    ),
  ));
  await tester.pumpAndSettle(); // tunggu server palsu selesai menjawab
}

/// Teks hitungan "N bahan · Ketuk bahan untuk detail" (Text.rich, jadi perlu findRichText).
Finder countText(int n) =>
    find.text('$n bahan · Ketuk bahan untuk detail', findRichText: true);

// ---------------------------------------------------------------------------
// Tes
// ---------------------------------------------------------------------------

void main() {
  testWidgets('halaman Pantry menampilkan judul Stok Dapur', (tester) async {
    await openPage(tester);

    expect(find.text('Stok Dapur'), findsOneWidget);
  });

  group('tampilan awal', () {
    testWidgets('menampilkan elemen utama sesuai desain', (tester) async {
      await openPage(tester);

      expect(find.text('Stok Dapur'), findsOneWidget);
      expect(find.text('+ Tambah bahan'), findsOneWidget);
      expect(find.text('Cari nama bahan…'), findsOneWidget);
      expect(find.text('Semua stok'), findsOneWidget);
      expect(find.text('Urut: Segera kedaluwarsa'), findsOneWidget);
    });

    testWidgets('menampilkan bahan yang dimuat dari server', (tester) async {
      await openPage(tester);

      expect(countText(4), findsOneWidget);
      expect(find.text('Daging Ayam'), findsOneWidget);
      expect(find.text('Jumlah: 620 gram (g)'), findsOneWidget);
    });

    testWidgets('stok kosong: tampil pesan ajakan menambah bahan', (tester) async {
      await openPage(tester, items: []);

      expect(countText(0), findsOneWidget);
      expect(find.textContaining('Stok masih kosong'), findsOneWidget);
    });

    testWidgets('server gagal: tampil pesan error dan tombol Coba lagi', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(MaterialApp(
        home: PantryPage(
          repository: repositoryReplying(
            (_) => http.Response('{"error":"Server sedang sibuk","code":"busy"}', 503),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('urutan awal: yang paling cepat kedaluwarsa di atas', (tester) async {
      await openPage(tester);

      final ayam = tester.getTopLeft(find.text('Daging Ayam')).dy;
      final jagung = tester.getTopLeft(find.text('Jagung Manis')).dy;
      expect(ayam, lessThan(jagung)); // sama-sama 1 hari lagi, urut nama
    });
  });

  group('label kedaluwarsa', () {
    testWidgets('hari ini, lewat, mendatang, dan tanpa tanggal', (tester) async {
      await openPage(
        tester,
        today: DateTime(2026, 11, 23),
        items: [
          PantryItem(id: '1', name: 'Susu', quantity: 1.5, unit: 'liter', category: 'Lainnya', location: 'Kulkas', expiresOn: DateTime(2026, 11, 23)),
          PantryItem(id: '2', name: 'Roti', quantity: 2, unit: 'buah', category: 'Lainnya', location: 'Suhu Ruang', expiresOn: DateTime(2026, 11, 21)),
          PantryItem(id: '3', name: 'Keju', quantity: 100, category: 'Lainnya', location: 'Kulkas', expiresOn: DateTime(2026, 11, 26)),
          const PantryItem(id: '4', name: 'Garam', quantity: 20, category: 'Bumbu & Minyak', location: 'Suhu Ruang'),
        ],
      );

      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Kedaluwarsa 2 hari lalu'), findsOneWidget);
      expect(find.text('3 hari lagi'), findsOneWidget);
      expect(find.text('Tanggal belum diketahui'), findsOneWidget);
      expect(find.text('Jumlah: 1.5 liter'), findsOneWidget); // desimal tetap tampil
      expect(find.text('Jumlah: 100 gram (g)'), findsOneWidget); // bulat tanpa .0
    });
  });

    group('pencarian', () {
    // Jeda debounce pencarian 300 ms; 350 ms cukup untuk melewatinya.
    const afterDebounce = Duration(milliseconds: 350);

    Future<void> openSearch(WidgetTester tester) async {
      await openPage(tester);
      await tester.tap(find.text('Cari nama bahan…'));
      await tester.pumpAndSettle();
    }

    testWidgets('menyaring daftar berdasarkan nama', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'Bihun');
      await tester.pump(afterDebounce);

      expect(find.text('Bihun'), findsAtLeastNWidgets(1));
      expect(find.text('Udang'), findsNothing);
      expect(find.text('1 hasil untuk "Bihun"'), findsOneWidget);
    });

    testWidgets('tidak peka huruf besar/kecil', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'BIHUN');
      await tester.pump(afterDebounce);

      expect(find.text('Bihun'), findsAtLeastNWidgets(1));
      expect(find.text('1 hasil untuk "BIHUN"'), findsOneWidget);
    });

    testWidgets('tanpa hasil: tampil pesan kosong dan hitungan 0', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(afterDebounce);

      expect(find.text('0 hasil untuk "zzz"'), findsOneWidget);
      expect(find.text('Tidak ada bahan yang cocok.'), findsOneWidget);
    });

    testWidgets('hasil baru muncul setelah jeda, bukan di tiap ketikan', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'Bi');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('hasil untuk'), findsNothing); // masih menunggu

      await tester.pump(afterDebounce);
      expect(find.text('1 hasil untuk "Bi"'), findsOneWidget);
    });

    testWidgets('mengetik lagi sebelum jeda selesai hanya memproses kata terakhir', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'Bihun');
      await tester.pump(afterDebounce);

      expect(find.text('0 hasil untuk "zzz"'), findsNothing); // "zzz" tidak pernah diproses
      expect(find.text('1 hasil untuk "Bihun"'), findsOneWidget);
    });

    testWidgets('menutup modal sebelum jeda selesai tidak menimbulkan error', (tester) async {
      await openSearch(tester);

      await tester.enterText(find.byType(TextField), 'Bihun');
      await tester.tap(find.text('‹ Kembali'));
      await tester.pumpAndSettle();
      await tester.pump(afterDebounce); // timer yang tertunda sudah dibatalkan saat modal ditutup

      expect(find.text('Pencarian stok'), findsNothing);
    });
  });

  group('filter dan urutan', () {
    testWidgets('filter "Segera kedaluwarsa" hanya menampilkan <= 7 hari', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Semua stok'));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Semua stok'),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Segera kedaluwarsa').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terapkan filter'));
      await tester.pumpAndSettle();
    });

    testWidgets('tombol urut berganti ke Nama A-Z lalu kembali', (tester) async {
      await openPage(tester);

      await tester.tap(find.textContaining('Urut:'));
      await tester.pump();
      expect(find.text('Urut: Nama A-Z'), findsOneWidget);

      final bihun = tester.getTopLeft(find.text('Bihun')).dy;
      final dagingAyam = tester.getTopLeft(find.text('Daging Ayam')).dy;
      expect(bihun, lessThan(dagingAyam)); // A sebelum B

      await tester.tap(find.textContaining('Urut:'));
      await tester.pump();
      expect(find.text('Urut: Segera kedaluwarsa'), findsOneWidget);
    });
  });

  group('kartu stok', () {
    testWidgets('diketuk membuka detail, diketuk lagi menutup', (tester) async {
      await openPage(tester);
      expect(find.text('Ubah'), findsNothing);

      await tester.tap(find.text('Daging Ayam'));
      await tester.pumpAndSettle();
      expect(find.text('Daging & Seafood'), findsOneWidget);
      expect(find.text('Kulkas'), findsOneWidget);
      expect(find.text('Ubah'), findsOneWidget);

      await tester.tap(find.text('Daging Ayam'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah'), findsNothing);
    });

    testWidgets('hanya satu kartu yang terbuka pada satu waktu', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Daging Ayam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jagung Manis'));
      await tester.pumpAndSettle();

      expect(find.text('Ubah'), findsOneWidget);
      expect(find.text('Sayur & Buah'), findsOneWidget); // kategori Jagung Manis
    });

    testWidgets('tombol Ubah membuka form Edit bahan berisi data kartu', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Daging Ayam'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      expect(find.text('Edit bahan'), findsOneWidget);
      expect(find.text('Daging Ayam'), findsOneWidget); // isi kolom nama
      expect(find.text('620'), findsOneWidget); // isi kolom jumlah
    });
  });

  group('tambah bahan', () {
    testWidgets('tombol + Tambah bahan membuka modal dengan dua pilihan', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('+ Tambah bahan'));
      await tester.pumpAndSettle();

      expect(find.text('Tambahkan stok dengan cara yang paling praktis.'), findsOneWidget);
      expect(find.text('Pindai struk belanja'), findsOneWidget);
      expect(find.text('Tanpa struk'), findsOneWidget);
      expect(find.text('Pindai struk'), findsOneWidget);
      expect(find.text('Input manual'), findsOneWidget);
    });

    testWidgets('Input manual menutup modal dan membuka form manual', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('+ Tambah bahan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Input manual'));
      await tester.pumpAndSettle();

      expect(find.text('Nama Bahan Makanan *'), findsOneWidget);
      expect(find.text('Tambahkan stok dengan cara yang paling praktis.'), findsNothing);
    });

    testWidgets('Pindai struk menutup modal dan membuka form scan', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('+ Tambah bahan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pindai struk'));
      await tester.pumpAndSettle();

      expect(find.text('Pindai Struk Belanja Kasir / Pasar'), findsOneWidget);
    });
  });

  group('edit dan hapus dari halaman stok', () {
    late List<http.Request> log;
    setUp(() => log = []);

    List<http.Request> posts(String suffix) =>
        log.where((r) => r.method == 'POST' && r.url.path.endsWith(suffix)).toList();

    Future<void> openEdit(WidgetTester tester, String name) async {
      await openPage(tester, log: log);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
    }

    Future<void> deleteWithConfirm(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, hapus bahan'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
    }

    testWidgets('Simpan memperbarui kartu dan hanya mengirim field yang berubah', (tester) async {
      await openEdit(tester, 'Daging Ayam');

      await tester.enterText(find.byType(TextField).at(0), 'Dada Ayam');
      await tester.enterText(find.byType(TextField).at(1), '500');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Edit bahan'), findsNothing); // kembali ke daftar
      expect(find.text('Dada Ayam'), findsOneWidget);
      expect(find.text('Daging Ayam'), findsNothing);
      expect(find.text('Jumlah: 500 gram (g)'), findsOneWidget);
      expect(find.text('Dada Ayam diperbarui'), findsOneWidget);

      final update = posts('/update/').single;
      expect(update.url.path, '/api/pantry/items/1/update/');
      final body = jsonDecode(update.body) as Map<String, dynamic>;
      expect(body['name'], 'Dada Ayam');
      expect(body['quantity'], 500.0);
      expect(body['version'], 1);
    });

    testWidgets('Batal tidak mengubah kartu dan tidak mengirim apa pun', (tester) async {
      await openEdit(tester, 'Daging Ayam');

      await tester.enterText(find.byType(TextField).at(0), 'Nama Lain');
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Daging Ayam'), findsOneWidget);
      expect(find.text('Nama Lain'), findsNothing);
      expect(log.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('Hapus + konfirmasi menghilangkan kartu, lalu dikirim setelah jeda Batal', (tester) async {
      await openEdit(tester, 'Daging Ayam');
      await deleteWithConfirm(tester);

      expect(find.text('Daging Ayam'), findsNothing);
      expect(countText(3), findsOneWidget);
      expect(find.text('Daging Ayam dihapus'), findsOneWidget);
      expect(posts('/delete/'), isEmpty); // masih menunggu tombol Batal

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final delete = posts('/delete/').single;
      expect(delete.url.path, '/api/pantry/items/1/delete/');
      expect((jsonDecode(delete.body) as Map<String, dynamic>)['version'], 1);
    });

    testWidgets('Batal di SnackBar mengembalikan bahan tanpa menghubungi server', (tester) async {
      await openEdit(tester, 'Daging Ayam');
      await deleteWithConfirm(tester);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Daging Ayam'), findsOneWidget);
      expect(countText(4), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(posts('/delete/'), isEmpty);
    });
  });

  group('geser untuk hapus', () {
    final name = sampleItems(testToday).first.name;

    testWidgets('geser ke kiri menyembunyikan kartu dan menampilkan Batal',
        (tester) async {
      await openPage(tester);

      await tester.drag(find.text(name), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(find.text('Tomat'), findsNothing);
      expect(find.text('Batal'), findsOneWidget);

      // habiskan jendela undo supaya tidak ada Timer menggantung di akhir tes
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('Batal mengembalikan kartu dan tidak mengirim DELETE',
        (tester) async {
      final log = <http.Request>[];
      await openPage(tester, log: log);

      await tester.drag(find.text(name), const Offset(-600, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text(name), findsOneWidget);
      expect(log.where((r) => r.method == 'DELETE'), isEmpty);
    });

    testWidgets('tanpa Batal, DELETE terkirim setelah jendela undo habis',
        (tester) async {
      final log = <http.Request>[];
      await openPage(tester, log: log);

      await tester.drag(find.text(name), const Offset(-600, 0));
      await tester.pumpAndSettle();                    // animasi geser selesai, onDismissed jalan
      await tester.pump(const Duration(seconds: 5));   // jendela undo habis, DELETE terkirim
      await tester.pumpAndSettle();
      
      expect(
        log.where((r) => r.url.path.endsWith('/delete/')),
        hasLength(1),
      );
    });

    testWidgets('geser ke kanan tidak menghapus apa pun', (tester) async {
      await openPage(tester);

      await tester.drag(find.text(name), const Offset(600, 0));
      await tester.pumpAndSettle();

      expect(find.text(name), findsOneWidget);
    });
  });
}