import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:takarkuy_apk/core/widgets/motion.dart';

Widget _app(Widget child, {bool reduced = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduced),
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets('TakarTapScale mengecil saat ditekan, memanggil onTap, dan bergetar ringan', (
    tester,
  ) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
        return null;
      },
    );
    var taps = 0;
    await tester.pumpWidget(
      _app(Center(child: TakarTapScale(onTap: () => taps++, child: const Text('Kartu')))),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.text('Kartu')));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.97);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(taps, 1);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('TakarTapScale tanpa onTap tidak menambah animasi', (tester) async {
    await tester.pumpWidget(
      _app(const TakarTapScale(onTap: null, child: Text('Diam'))),
    );
    expect(find.byType(AnimatedScale), findsNothing);
  });

  testWidgets('StaggeredFadeSlide menganimasikan 6 item pertama saja', (tester) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            for (var i = 0; i < 8; i++)
              StaggeredFadeSlide(index: i, child: Text('item $i')),
          ],
        ),
      ),
    );

    Opacity? opacityOf(String text) {
      final found = find.ancestor(of: find.text(text), matching: find.byType(Opacity));
      return found.evaluate().isEmpty ? null : tester.widget<Opacity>(found.first);
    }

    expect(opacityOf('item 0')!.opacity, lessThan(1));
    expect(opacityOf('item 7'), isNull);
    await tester.pumpAndSettle();
    expect(opacityOf('item 5')!.opacity, 1);
  });

  testWidgets('StaggeredFadeSlide langsung tampil saat gerakan dikurangi', (tester) async {
    await tester.pumpWidget(
      _app(const StaggeredFadeSlide(index: 0, child: Text('langsung')), reduced: true),
    );
    expect(
      find.ancestor(of: find.text('langsung'), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('TakarAnimatedSwitcher memudarkan isi lama ke isi baru', (tester) async {
    Widget build(String text) => _app(
      TakarAnimatedSwitcher(child: Text(text, key: ValueKey(text))),
    );
    await tester.pumpWidget(build('Bahan'));
    await tester.pumpWidget(build('Langkah'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Bahan'), findsOneWidget);
    expect(find.text('Langkah'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Bahan'), findsNothing);
    expect(find.text('Langkah'), findsOneWidget);
  });

  testWidgets('TakarShimmer berhenti sendiri sehingga pumpAndSettle selesai', (tester) async {
    await tester.pumpWidget(_app(const TakarShimmer(child: TakarSkeletonCard())));
    await tester.pumpAndSettle();
    expect(find.byType(TakarSkeletonCard), findsOneWidget);
  });

  testWidgets('TakarShimmer statis saat gerakan dikurangi', (tester) async {
    await tester.pumpWidget(
      _app(const TakarShimmer(child: TakarSkeletonCard()), reduced: true),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
