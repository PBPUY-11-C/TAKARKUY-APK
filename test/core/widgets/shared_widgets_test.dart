import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/ambient_auth_scaffold.dart';
import 'package:takarkuy_apk/core/widgets/brand_avatar.dart';
import 'package:takarkuy_apk/core/widgets/floating_pill_nav_bar.dart';
import 'package:takarkuy_apk/core/widgets/recipe_grid_card.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

Widget _host(Widget child, {double width = 360}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: width, child: child)),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('formatRupiah memakai titik ribuan seperti web', () {
    expect(formatRupiah(0), 'Rp 0');
    expect(formatRupiah(14000), 'Rp 14.000');
    expect(formatRupiah(1250000), 'Rp 1.250.000');
    expect(formatRupiah(-3500), '-Rp 3.500');
  });

  testWidgets('FloatingPillNavBar: 5 tab, tab aktif di pill sageSoft, ketuk memanggil onTap', (
    tester,
  ) async {
    final tapped = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: FloatingPillNavBar(
            currentIndex: 2,
            onTap: tapped.add,
          ),
        ),
      ),
    );

    for (final label in ['Beranda', 'Planner', 'Pantry', 'Resep', 'Akun']) {
      expect(find.text(label), findsOneWidget);
    }
    final active = tester.widget<AnimatedContainer>(
      find.ancestor(
        of: find.text('Pantry'),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((active.decoration! as BoxDecoration).color, AppColors.sageSoft);
    expect(tester.getSize(find.byType(AnimatedContainer).first).height,
        greaterThanOrEqualTo(48));

    await tester.tap(find.text('Akun'));
    await tester.tap(find.text('Beranda'));
    expect(tapped, [4, 0]);
  });

  testWidgets('StatusPill memakai warna sesuai tone dan bisa selebar induk', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Column(
          children: [
            StatusPill(label: 'Kedaluwarsa', tone: StatusPillTone.danger),
            StatusPill(
              label: 'Semua bahan tersedia',
              tone: StatusPillTone.safe,
              icon: Icons.check_circle,
              expanded: true,
            ),
          ],
        ),
      ),
    );

    final danger = tester.widget<Text>(find.text('Kedaluwarsa'));
    expect(danger.style?.color, AppColors.danger);
    expect(danger.style?.fontSize, greaterThanOrEqualTo(12));
    expect(tester.getSize(find.byType(StatusPill).last).width, 360);
    expect(tester.getSize(find.byType(StatusPill).first).width, lessThan(360));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(StatusPill.colorsFor(StatusPillTone.warn),
        (AppColors.warnSoft, AppColors.warn));
    expect(StatusPill.colorsFor(StatusPillTone.neutral),
        (AppColors.unknownSoft, AppColors.unknown));
  });

  testWidgets('RecipeGridCard: judul panjang tidak overflow dan bisa diketuk', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        RecipeGridCard(
          title: 'Nasi goreng kampung spesial dengan telur ceplok dan kerupuk',
          subtitle: 'Siang · ${formatRupiah(14000)}',
          statusLabel: 'butuh 2 bahan tambahan',
          statusTone: StatusPillTone.warn,
          statusIcon: Icons.add_circle,
          onTap: () => taps++,
        ),
        width: 170,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Siang · Rp 14.000'), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_menu), findsOneWidget);
    await tester.tap(find.byType(RecipeGridCard));
    expect(taps, 1);
  });

  testWidgets('TakarCard memakai radius 20 dan garis tepi standar', (tester) async {
    await tester.pumpWidget(_host(const TakarCard(child: Text('Isi'))));

    final material = tester.widget<Material>(
      find.ancestor(of: find.text('Isi'), matching: find.byType(Material)).first,
    );
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(20));
    expect(shape.side.color, AppColors.border);
  });

  testWidgets('BrandAvatar memakai SVG resmi atau inisial untuk kunci tak dikenal', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Row(
          children: [
            BrandAvatar(avatarKey: 'chef'),
            BrandAvatar(avatarKey: 'robot', name: 'attar'),
            BrandAvatar(),
            BrandLogo(),
          ],
        ),
      ),
    );

    expect(find.byType(SvgPicture), findsNWidgets(2));
    expect(find.text('A'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
  });

  test('aset brand terdaftar di bundle', () async {
    for (final key in BrandAvatar.keys) {
      expect(await rootBundle.loadString(BrandAvatar.assetFor(key)), contains('<svg'));
    }
    expect(await rootBundle.loadString('assets/brand/logo.svg'), contains('<svg'));
    expect(await rootBundle.loadString('assets/brand/logo-light.svg'), contains('<svg'));
  });

  testWidgets('AmbientAuthScaffold: kanvas putih dan tombol kembali opsional', (
    tester,
  ) async {
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AmbientAuthScaffold(
          showBackButton: true,
          onBack: () => back++,
          body: const Text('Masuk'),
        ),
      ),
    );

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      AppColors.surface,
    );
    await tester.tap(find.byTooltip('Kembali'));
    expect(back, 1);

    await tester.pumpWidget(
      const MaterialApp(home: AmbientAuthScaffold(body: Text('Masuk'))),
    );
    expect(find.byTooltip('Kembali'), findsNothing);
  });
}
