import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/takar_aurora_background.dart';
import 'package:takarkuy_apk/core/theme/app_theme.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/market_models.dart';
import '../providers/market_locator_provider.dart';

typedef MarketUrlLauncher = Future<bool> Function(Uri uri);

/// Halaman Pasar Terdekat (Modul 5): pencarian berdasarkan wilayah (`?region=`)
/// atau GPS perangkat (`?lat=&lon=`) ke `/api/dashboard/markets/`.
class MarketLocatorPage extends StatelessWidget {
  const MarketLocatorPage({
    super.key,
    this.repository,
    this.locateDevice,
    this.launchExternalUrl,
  });

  final MarketRepository? repository;
  final DeviceLocationResolver? locateDevice;
  final MarketUrlLauncher? launchExternalUrl;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MarketLocatorProvider(
        repository ?? MarketRepository(context.read<ApiClient?>() ?? ApiClient()),
        locateDevice: locateDevice,
      ),
      child: _MarketLocatorView(launchExternalUrl: launchExternalUrl),
    );
  }
}

class _MarketLocatorView extends StatefulWidget {
  const _MarketLocatorView({this.launchExternalUrl});

  final MarketUrlLauncher? launchExternalUrl;

  @override
  State<_MarketLocatorView> createState() => _MarketLocatorViewState();
}

class _MarketLocatorViewState extends State<_MarketLocatorView> {
  final _regionController = TextEditingController();

  @override
  void dispose() {
    _regionController.dispose();
    super.dispose();
  }

  Future<void> _openMap(MarketPlace place) async {
    final uri = place.mapUri;
    if (uri == null) {
      showAppSnackBar(context, 'Tautan peta belum tersedia untuk lokasi ini.', error: true);
      return;
    }
    final launcher =
        widget.launchExternalUrl ??
        ((u) => launchUrl(u, mode: LaunchMode.externalApplication));
    var opened = false;
    try {
      opened = await launcher(uri);
    } on PlatformException {
      // Android melempar ACTIVITY_NOT_FOUND bila tidak ada aplikasi yang bisa membuka tautan.
    }
    if (!opened && mounted) {
      showAppSnackBar(context, 'Aplikasi peta gagal dibuka.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketLocatorProvider>();
    final result = provider.result;
    final places = result?.places ?? const <MarketPlace>[];

    return TakarAuroraBackground(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Pasar Terdekat')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _SearchControls(
                  controller: _regionController,
                  loading: provider.loading,
                  locating: provider.locating,
                  onSearchRegion: () =>
                      provider.searchRegion(_regionController.text),
                  onUseLocation: provider.searchNearby,
                ),
                const SizedBox(height: 16),
                _MapPreviewCard(
                  places: places,
                  source: result?.source,
                  queryLabel: provider.lastQueryLabel,
                  loading: provider.loading,
                ),
                if (provider.error != null) ...[
                  const SizedBox(height: 14),
                  _ErrorNotice(
                    message: provider.error!,
                    retryAfter: provider.retryAfter,
                  ),
                ],
                if (result != null && result.message.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _SourceBanner(result: result),
                ],
                const SizedBox(height: 16),
                if (provider.loading && result == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Mencari pasar terdekat',
                      ),
                    ),
                  )
                else if (result == null)
                  _InitialHintCard(
                    onQuickRegion: (city) {
                      _regionController.text = city;
                      provider.searchRegion(city);
                    },
                  )
                else if (places.isEmpty && provider.error == null)
                  TakarCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 36,
                          color: AppColors.muted,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Belum ada pasar yang ketemu di area ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Coba masukkan nama kota atau kabupaten lain di Indonesia.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Daftar Pasar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '${places.length} lokasi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < places.length; i++) ...[
                    _MarketPlaceCard(
                      place: places[i],
                      isClosest: i == 0 && places[i].distanceKm != null,
                      onOpenMap: () => _openMap(places[i]),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _SearchControls extends StatelessWidget {
  const _SearchControls({
    required this.controller,
    required this.loading,
    required this.locating,
    required this.onSearchRegion,
    required this.onUseLocation,
  });

  final TextEditingController controller;
  final bool loading;
  final bool locating;
  final VoidCallback onSearchRegion;
  final VoidCallback onUseLocation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !loading,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSearchRegion(),
                decoration: InputDecoration(
                  hintText: 'Cari kota, contoh: Depok',
                  prefixIcon: Icon(Icons.search, color: AppColors.muted),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: BorderSide(
                      color: AppColors.green,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              onPressed: loading ? null : onSearchRegion,
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 52),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: const Text(
                'Cari',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: loading ? null : onUseLocation,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          icon: locating
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.surface,
                  ),
                )
              : const Icon(Icons.my_location, size: 18),
          label: Text(
            locating ? 'Mencari lokasimu…' : 'Pakai Lokasiku',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MapPreviewCard extends StatelessWidget {
  const _MapPreviewCard({
    required this.places,
    required this.source,
    required this.queryLabel,
    required this.loading,
  });

  final List<MarketPlace> places;
  final String? source;
  final String? queryLabel;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final caption = places.isEmpty
        ? (queryLabel == null
              ? 'Cari kota atau pakai GPS'
              : 'Menampilkan area $queryLabel')
        : '${places.length} pasar tradisional terdekat';

    return Container(
      height: 204,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF152920) : const Color(0xFFE6F5EC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [AppColors.cardShadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _StylizedMapPainter(isDark: isDark)),
          // Titik pusat pengguna (pulse lime + dot hijau tua).
          const Align(
            alignment: Alignment(-0.14, -0.06),
            child: _UserCenterDot(),
          ),
          if (places.isNotEmpty) ...[
            // Pin lokasi pasar hanya tampil untuk hasil pencarian nyata.
            Positioned(
              left: 56,
              top: 38,
              child: _PinBadge(highlighted: true),
            ),
            if (places.length > 1)
              Positioned(
                right: 68,
                top: 48,
                child: _PinBadge(highlighted: true),
              ),
            if (places.length > 2)
              Positioned(
                right: 112,
                bottom: 58,
                child: _PinBadge(highlighted: true),
              ),
          ],
          if (source != null)
            Positioned(
              top: 12,
              right: 12,
              child: StatusPill(
                label: source == 'osm' ? 'OpenStreetMap' : 'Daftar Kurasi',
                tone: source == 'osm'
                    ? StatusPillTone.safe
                    : StatusPillTone.neutral,
                icon: source == 'osm' ? Icons.public : Icons.verified_outlined,
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xD910251C),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: Color(0xFFD4F45A),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        loading ? 'Memuat lokasi pasar…' : caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCenterDot extends StatelessWidget {
  const _UserCenterDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFD4F45A).withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: const Color(0xFF0F3D2E),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
      ),
    );
  }
}

class _PinBadge extends StatelessWidget {
  const _PinBadge({required this.highlighted});

  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: highlighted ? 30 : 24,
      height: highlighted ? 30 : 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF0F3D2E),
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted
              ? const Color(0xFFD4F45A)
              : Colors.white.withValues(alpha: 0.85),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        width: highlighted ? 10 : 8,
        height: highlighted ? 10 : 8,
        decoration: const BoxDecoration(
          color: Color(0xFFD4F45A),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Peta jalan vektor bergaya pastel (Light) & forest-slate (Dark) sesuai Stitch 13d.
class _StylizedMapPainter extends CustomPainter {
  const _StylizedMapPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final landColor = isDark
        ? const Color(0xFF152920)
        : const Color(0xFFE6F5EC);
    final parkColor = isDark
        ? const Color(0xFF1D392C)
        : const Color(0xFFD5E6D0);
    final waterColor = isDark
        ? const Color(0xFF16353D)
        : const Color(0xFFCDE9EE);
    final blockColor = isDark
        ? const Color(0xFF1A3126)
        : const Color(0xFFDDF0E4);
    final mainRoadColor = isDark
        ? const Color(0xFF2D4E3F)
        : Colors.white;
    final subRoadColor = isDark
        ? const Color(0xFF233E32)
        : Colors.white.withValues(alpha: 0.88);

    // Latar tanah.
    canvas.drawRect(Offset.zero & size, Paint()..color = landColor);

    // Blok pemukiman halus.
    final blockPaint = Paint()..color = blockColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.44,
          size.height * 0.08,
          size.width * 0.22,
          size.height * 0.28,
        ),
        const Radius.circular(10),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.56,
          size.width * 0.28,
          size.height * 0.28,
        ),
        const Radius.circular(10),
      ),
      blockPaint,
    );

    // Taman kota.
    final parkPaint = Paint()..color = parkColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.09,
          size.width * 0.26,
          size.height * 0.30,
        ),
        const Radius.circular(12),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.68,
          size.height * 0.54,
          size.width * 0.26,
          size.height * 0.34,
        ),
        const Radius.circular(12),
      ),
      parkPaint,
    );

    // Aliran sungai organik tipis.
    final waterPaint = Paint()
      ..color = waterColor
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final river = Path()
      ..moveTo(size.width * 0.78, -12)
      ..quadraticBezierTo(
        size.width * 0.66,
        size.height * 0.45,
        size.width * 0.84,
        size.height + 12,
      );
    canvas.drawPath(river, waterPaint);

    // Jalan kolektor sekunder.
    final subRoad = Paint()
      ..color = subRoadColor
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height * 0.8),
      Offset(size.width, size.height * 0.22),
      subRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.68, 0),
      Offset(size.width * 0.58, size.height),
      subRoad,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.24),
      Offset(size.width * 0.42, size.height * 0.24),
      subRoad..strokeWidth = 4.5,
    );

    // Jalan arteri utama (horizontal + vertikal).
    final mainRoad = Paint()
      ..color = mainRoadColor
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height * 0.46),
      Offset(size.width, size.height * 0.46),
      mainRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.40, 0),
      Offset(size.width * 0.40, size.height),
      mainRoad,
    );
  }

  @override
  bool shouldRepaint(_StylizedMapPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({required this.message, this.retryAfter});

  final String message;
  final int? retryAfter;

  @override
  Widget build(BuildContext context) {
    final full = retryAfter != null && retryAfter! > 0
        ? '$message Coba lagi dalam $retryAfter detik.'
        : message;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              full,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceBanner extends StatelessWidget {
  const _SourceBanner({required this.result});

  final MarketSearchResult result;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        result.message,
        style: TextStyle(fontSize: 13, color: AppColors.muted),
      ),
    );
  }
}

class _InitialHintCard extends StatelessWidget {
  const _InitialHintCard({required this.onQuickRegion});

  final ValueChanged<String> onQuickRegion;

  @override
  Widget build(BuildContext context) {
    const cities = ['Depok', 'Garut', 'Bandung', 'Jakarta Selatan'];
    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cari pasar bahan segar di sekitarmu',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ketik nama kota/kabupaten atau pakai GPS untuk cari pasar tradisional & toko bahan makanan terdekat.',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final city in cities)
                ActionChip(
                  label: Text(
                    city,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.green,
                    ),
                  ),
                  onPressed: () => onQuickRegion(city),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketPlaceCard extends StatelessWidget {
  const _MarketPlaceCard({
    required this.place,
    required this.isClosest,
    required this.onOpenMap,
  });

  final MarketPlace place;
  final bool isClosest;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = place.distanceLabel.isNotEmpty
        ? (isClosest ? 'Terdekat - ${place.distanceLabel}' : place.distanceLabel)
        : (place.region.isNotEmpty ? place.region : 'Pasar');

    final subtitle = place.address.isNotEmpty
        ? place.address
        : (place.region.isNotEmpty ? place.region : 'Indonesia');

    return TakarCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.location_on_outlined,
              color: AppColors.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  place.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                StatusPill(
                  label: badgeLabel,
                  tone: isClosest
                      ? StatusPillTone.safe
                      : StatusPillTone.neutral,
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: place.mapUri == null ? null : onOpenMap,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
              side: BorderSide(color: AppColors.border),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontFamily: AppTheme.fontFamily, 
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Buka Peta'),
          ),
        ],
      ),
    );
  }
}
