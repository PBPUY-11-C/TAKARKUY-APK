import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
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
    final opened = await launcher(uri);
    if (!opened && mounted) {
      showAppSnackBar(context, 'Tidak dapat membuka aplikasi peta.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketLocatorProvider>();
    final result = provider.result;
    final places = result?.places ?? const <MarketPlace>[];

    return Scaffold(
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
                else if (result == null && provider.error == null)
                  _InitialHintCard(
                    onQuickRegion: (city) {
                      _regionController.text = city;
                      provider.searchRegion(city);
                    },
                  )
                else if (places.isEmpty && provider.error == null)
                  TakarCard(
                    child: Column(
                      children: const [
                        Icon(
                          Icons.storefront_outlined,
                          size: 36,
                          color: AppColors.muted,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Belum ada pasar ditemukan di wilayah ini.',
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
                      const Expanded(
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
                        style: const TextStyle(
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
                const SizedBox(height: 12),
                const Text(
                  'Lokasi GPS dibulatkan sekitar ±1 km sebelum dikirim dan tidak disimpan di akun. '
                  'Data pasar bersumber dari OpenStreetMap dan daftar kurasi TAKARKUY.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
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
                  hintText: 'Ketik kota/kabupaten, mis. Depok',
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(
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
        OutlinedButton.icon(
          onPressed: loading ? null : onUseLocation,
          icon: locating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location, size: 18),
          label: Text(
            locating ? 'Mengambil lokasi...' : 'Gunakan Lokasi Saya',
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
    final caption = places.isEmpty
        ? (queryLabel == null
              ? 'Cari kota atau gunakan GPS untuk melihat pasar sekitar'
              : 'Menampilkan area $queryLabel')
        : '${places.length} pasar terdekat ditemukan';

    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [AppColors.cardShadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _MapGridPainter()),
          // Pin lokasi visual
          Positioned(
            left: 52,
            top: 34,
            child: _PinBadge(highlighted: places.isNotEmpty),
          ),
          if (places.length > 1)
            const Positioned(
              right: 78,
              top: 52,
              child: _PinBadge(highlighted: false),
            ),
          if (places.length > 2)
            const Positioned(
              left: 158,
              top: 22,
              child: _PinBadge(highlighted: false),
            ),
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
            left: 12,
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: AppColors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      loading ? 'Memuat lokasi pasar...' : caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.green : AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: highlighted ? AppColors.lime : AppColors.green,
          width: 2,
        ),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Icon(
        Icons.storefront,
        size: 16,
        color: highlighted ? AppColors.lime : AppColors.green,
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.line.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (double x = 28; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 24; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final road = Paint()
      ..color = AppColors.surface.withValues(alpha: 0.85)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(-10, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.4,
        size.height * 0.3,
        size.width + 10,
        size.height * 0.45,
      );
    canvas.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              full,
              style: const TextStyle(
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
        style: const TextStyle(fontSize: 13, color: AppColors.muted),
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
          const Text(
            'Cari pasar bahan segar di sekitarmu',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ketik nama kota/kabupaten atau gunakan GPS perangkat untuk menemukan pasar tradisional dan toko bahan pangan terdekat.',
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
                    style: const TextStyle(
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
        ? (isClosest ? 'Terdekat · ${place.distanceLabel}' : place.distanceLabel)
        : (place.region.isNotEmpty ? place.region : 'Pasar');

    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.green,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    if (place.kind.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        place.kind,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: badgeLabel,
                tone: isClosest ? StatusPillTone.safe : StatusPillTone.neutral,
              ),
            ],
          ),
          if (place.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              place.address,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ],
          if (place.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              place.note,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  place.region.isNotEmpty ? place.region : 'Indonesia',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: place.mapUri == null ? null : onOpenMap,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: const Icon(Icons.map_outlined, size: 16),
                label: const Text(
                  'Buka Peta',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
