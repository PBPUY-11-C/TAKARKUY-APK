import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:takarkuy_apk/core/api/api_client.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/utils/format_utils.dart';
import 'package:takarkuy_apk/core/widgets/app_snackbar.dart';
import 'package:takarkuy_apk/core/widgets/motion.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

import '../data/pantry_models.dart';
import '../data/pantry_repository.dart';
import 'receipt_guide.dart';

/// Hasil pemilihan atau pengambilan foto struk untuk dipindai OCR.
typedef PickedReceiptPhoto = ({
  List<int> bytes,
  String filename,
  String contentType,
});

typedef ReceiptPhotoPicker = Future<PickedReceiptPhoto?> Function(
  ImageSource source,
);

/// Layar "Pindai Struk" 2-tahap sesuai `DESIGN_SYSTEM.md`:
/// - Tahap 1: Kamera viewfinder sudut atas membulat `28px`, 4 bracket putih portrait,
///   tips mengambang, dan 3 tombol bulat bawah (`Galeri` · `Shutter` · `Flash`).
/// - Tahap 2: Upload multipart `POST /api/pantry/receipt/scan/` + Review & Edit hasil OCR
///   sebelum disimpan ke `POST /api/pantry/items/` (`source: 'ocr'`).
class ScanReceiptPage extends StatefulWidget {
  const ScanReceiptPage({
    super.key,
    this.repository,
    this.pickPhoto,
    this.enableCamera = true,
    this.returnPayloadOnly = false,
  });

  final PantryRepository? repository;
  final ReceiptPhotoPicker? pickPhoto;
  final bool enableCamera;
  final bool returnPayloadOnly;

  @override
  State<ScanReceiptPage> createState() => _ScanReceiptPageState();
}

class _ReceiptRow {
  _ReceiptRow({
    String name = '',
    String quantity = '',
    String unitCode = 'g',
    this.originalName = '',
    this.ingredientCode,
  }) : initialName = name,
       nameController = TextEditingController(text: name),
       quantityController = TextEditingController(text: quantity),
       unit = _optionForUnit(unitCode);

  final String originalName;
  final String initialName;
  final String? ingredientCode;
  final TextEditingController nameController;
  final TextEditingController quantityController;
  PantryOption? unit;
  String? error;

  static PantryOption? _optionForUnit(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final option in PantryOptions.units) {
      if (option.code == normalized ||
          option.label.toLowerCase() == normalized) {
        return option;
      }
    }
    return null;
  }

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
  }
}

class _ScanReceiptPageState extends State<ScanReceiptPage>
    with WidgetsBindingObserver {
  static const _maxItems = 30;
  static const _maxImageBytes = 10 * 1024 * 1024;

  final _imagePicker = ImagePicker();
  CameraController? _cameraController;
  bool _cameraReady = false;
  bool _cameraUnavailable = false;
  bool _cameraDenied = false;
  bool _flashOn = false;

  /// Kamera dilepas karena aplikasi ditinggal, bukan karena gagal dibuka.
  bool _cameraReleased = false;

  bool _reviewStage = false;
  bool _scanning = false;
  bool _saving = false;
  String? _receiptName;
  DateTime? _purchasedOn;
  final List<_ReceiptRow> _rows = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enableCamera) {
      _initCamera();
    } else {
      _cameraUnavailable = true;
    }
  }

  Future<void> _initCamera() async {
    if (kIsWeb) {
      if (mounted) setState(() => _cameraUnavailable = true);
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _cameraUnavailable = true);
        return;
      }
      final preferred = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        preferred,
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraUnavailable = true;
        _cameraDenied =
            error is CameraException && error.code.contains('AccessDenied');
      });
    }
  }

  /// Plugin camera tidak mengurus siklus hidup: kamera wajib dilepas saat aplikasi ditinggal
  /// (termasuk membuka Galeri) dan dinyalakan lagi saat kembali, kalau tidak pratinjaunya beku.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (state == AppLifecycleState.inactive && controller != null) {
      setState(() {
        _cameraController = null;
        _cameraReady = false;
        _flashOn = false;
      });
      controller.dispose();
      _cameraReleased = true;
    } else if (state == AppLifecycleState.resumed && _cameraReleased) {
      _cameraReleased = false;
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  PantryRepository _repository() =>
      widget.repository ??
      PantryRepository(context.read<ApiClient?>() ?? ApiClient());

  String _mimeForBytes(List<int> bytes, String filename) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  String _safeFilename(String rawName, String mime) {
    final trimmed = rawName.trim();
    if (trimmed.isNotEmpty && trimmed.contains('.')) return trimmed;
    final ext = switch (mime) {
      'image/png' => '.png',
      'image/webp' => '.webp',
      _ => '.jpg',
    };
    return trimmed.isEmpty ? 'struk$ext' : '$trimmed$ext';
  }

  Future<PickedReceiptPhoto?> _defaultPickPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (picked == null) return null;
      final bytes = await picked.readAsBytes();
      final rawMime = picked.mimeType?.trim();
      final mime =
          (rawMime != null &&
              (rawMime == 'image/jpeg' ||
                  rawMime == 'image/png' ||
                  rawMime == 'image/webp'))
          ? rawMime
          : _mimeForBytes(bytes, picked.name);
      return (
        bytes: bytes,
        filename: _safeFilename(picked.name, mime),
        contentType: mime,
      );
    } on PlatformException catch (e) {
      // 'already_active': pemilih foto sudah terbuka (ketuk ganda).
      if (mounted && e.code != 'already_active') {
        showAppSnackBar(
          context,
          e.code.contains('access_denied')
              ? 'Izin kamera/foto ditolak. Izinkan lewat pengaturan HP, ya.'
              : 'Kamera atau galeri gagal dibuka. Coba lagi, ya.',
          error: true,
        );
      }
      return null;
    } on Object {
      if (mounted) {
        showAppSnackBar(context, 'Fotonya nggak bisa dibaca. Coba pilih foto lain, ya.', error: true);
      }
      return null;
    }
  }

  Future<void> _toggleFlash() async {
    final controller = _cameraController;
    if (controller == null || !_cameraReady) {
      showAppSnackBar(context, 'Flash hanya bisa dipakai saat kamera aktif.');
      return;
    }
    try {
      final next = !_flashOn;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } on Object {
      if (mounted) {
        showAppSnackBar(context, 'HP-mu belum mendukung flash.');
      }
    }
  }

  Future<void> _captureOrPickCamera() async {
    if (_scanning) return;
    final controller = _cameraController;
    if (controller != null && _cameraReady) {
      if (controller.value.isTakingPicture) return;
      try {
        final file = await controller.takePicture();
        final bytes = await file.readAsBytes();
        final mime = _mimeForBytes(bytes, file.name);
        await _processPhoto((
          bytes: bytes,
          filename: _safeFilename(file.name, mime),
          contentType: mime,
        ));
        return;
      } on Object {
        // Jatuh ke ImagePicker bila tangkap langsung gagal.
      }
    }
    await _pickFrom(ImageSource.camera);
  }

  Future<void> _pickFrom(ImageSource source) async {
    // Pindai ulang saat menyimpan akan mengganti baris yang sedang dikirim.
    if (_scanning || _saving) return;
    final picker = widget.pickPhoto ?? _defaultPickPhoto;
    final photo = await picker(source);
    if (photo == null || !mounted) return;
    await _processPhoto(photo);
  }

  Future<void> _processPhoto(PickedReceiptPhoto photo) async {
    if (photo.bytes.isEmpty) {
      showAppSnackBar(context, 'Fotonya nggak bisa dibaca. Coba pilih foto lain, ya.', error: true);
      return;
    }
    if (photo.bytes.length > _maxImageBytes) {
      showAppSnackBar(context, 'Ukuran foto maksimal 10 MB.', error: true);
      return;
    }
    setState(() => _scanning = true);
    try {
      final items = await _repository().scanReceipt(
        bytes: photo.bytes,
        filename: photo.filename,
        contentType: photo.contentType,
      );
      if (!mounted) return;
      for (final old in _rows) {
        old.dispose();
      }
      _rows
        ..clear()
        ..addAll([
          for (final item in items.take(_maxItems))
            _ReceiptRow(
              name: item.name,
              quantity: item.quantity,
              unitCode: item.unit,
              originalName: item.raw,
              ingredientCode: item.ingredientCode,
            ),
        ]);
      setState(() {
        _receiptName = photo.filename;
        _reviewStage = true;
      });
      if (_rows.isEmpty) {
        showAppSnackBar(
          context,
          'Belum ada bahan yang terdeteksi. Kamu bisa tambah baris secara manual.',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Gagal memindai struk. Pastikan fotonya JPG, PNG, atau WebP, lalu coba lagi.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchasedOn ?? now,
      firstDate: DateTime(2000, 1, 1),
      lastDate: now,
    );
    if (picked != null) setState(() => _purchasedOn = picked);
  }

  void _openGuide() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const ReceiptGuidePage()),
    );
  }

  void _addRow() {
    if (_rows.length >= _maxItems) {
      showAppSnackBar(
        context,
        'Maksimal $_maxItems bahan dalam satu kali simpan.',
        error: true,
      );
      return;
    }
    setState(() => _rows.add(_ReceiptRow()));
  }

  Future<void> _save() async {
    if (_saving || _rows.isEmpty) return;
    var ok = true;
    final items = <Map<String, dynamic>>[];

    for (final r in _rows) {
      final nameError = PantryValidation.validateName(r.nameController.text);
      final qtyError = PantryValidation.validateQuantity(
        r.quantityController.text,
        allowZero: false,
      );
      final name = PantryValidation.normalizeName(r.nameController.text);
      final qty = PantryValidation.parseQuantity(r.quantityController.text);
      final unitError = r.unit == null ? 'Pilih satuan' : null;
      if (nameError != null || qtyError != null || qty == null || unitError != null) {
        r.error = nameError ?? qtyError ?? unitError;
        ok = false;
      } else {
        r.error = null;
        final edited =
            r.originalName.isNotEmpty &&
            name.toLowerCase() != r.initialName.trim().toLowerCase();
        items.add({
          'name': name,
          'quantity': qty,
          'unit': r.unit!.code,
          'starting_on':
              _purchasedOn == null ? null : apiDate(_purchasedOn!),
          if (r.originalName.isNotEmpty) 'original_name': r.originalName,
          if (!edited && r.ingredientCode != null)
            'ingredient_code': r.ingredientCode,
          if (edited) 'user_edited': true,
        });
      }
    }
    setState(() {});
    if (!ok) {
      // Baris yang salah bisa berada di luar layar.
      showAppSnackBar(context, 'Cek lagi bahan yang ditandai merah, ya.', error: true);
      return;
    }

    final payload = <String, dynamic>{'source': 'ocr', 'items': items};
    final api = context.read<ApiClient?>();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final shouldSaveDirectly =
        !widget.returnPayloadOnly &&
        (widget.repository != null || (hasRouter && api != null));

    if (!shouldSaveDirectly) {
      Navigator.pop(context, payload);
      return;
    }

    setState(() => _saving = true);
    try {
      await _repository().create(payload);
      if (!mounted) return;
      showAppSnackBar(
        context,
        '${items.length} bahan disimpan ke Pantry',
        success: true,
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _reviewStage ? _buildReviewStage(context) : _buildCameraStage(context),
        if (_scanning)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black54,
              child: Center(
                child: const _ScanProgressCard(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCameraStage(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                    bottom: Radius.circular(28),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_cameraReady && _cameraController != null)
                        CameraPreview(_cameraController!)
                      else
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.ink, AppColors.green],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 48,
                                color: AppColors.lime,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _cameraDenied
                                    ? 'Izin kamera belum diberikan. Izinkan lewat pengaturan HP lalu buka lagi halaman ini,\natau pilih foto struk dari Galeri di bawah, ya.'
                                    : _cameraUnavailable
                                    ? 'Kamera nggak tersedia di HP ini.\nPilih foto struk dari Galeri di bawah, ya.'
                                    : 'Menyiapkan kamera…',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.surface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      // 4 bracket putih portrait
                      IgnorePointer(
                        child: CustomPaint(painter: _ReceiptBracketPainter()),
                      ),
                      // Garis pindai lime di dalam bracket, hanya selama OCR berjalan.
                      if (_scanning)
                        const Positioned(
                          left: 44,
                          right: 44,
                          top: 86,
                          bottom: 130,
                          child: IgnorePointer(
                            child: _ScanGlow(key: ValueKey('scan-glow')),
                          ),
                        ),
                      // Floating header atas: tombol < · judul "Pindai Struk" · tombol ?
                      Positioned(
                        top: 14,
                        left: 14,
                        right: 14,
                        child: Row(
                          children: [
                            _DarkCircleButton(
                              tooltip: 'Kembali',
                              icon: Icons.chevron_left,
                              onTap: () => Navigator.pop(context),
                            ),
                            Expanded(
                              child: Text(
                                'Pindai Struk',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                            _DarkCircleButton(
                              tooltip: 'Panduan foto struk',
                              icon: Icons.help_outline,
                              onTap: _openGuide,
                            ),
                          ],
                        ),
                      ),
                      // Kartu tips putih mengambang di bagian bawah viewfinder
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: TakarCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.soft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.document_scanner_outlined,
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
                                      'Yuk, pindai struk belanjamu!',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Pastikan teks nama & jumlah bahan terlihat jelas.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _reviewStage = true),
                                child: Text(
                                  'Isi Manual',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 3 tombol bulat bawah: Galeri · Shutter · Flash
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CameraActionButton(
                    tooltip: 'Galeri',
                    label: 'Galeri',
                    icon: Icons.photo_library_outlined,
                    onTap: () => _pickFrom(ImageSource.gallery),
                  ),
                  Semantics(
                    button: true,
                    label: 'Ambil Foto',
                    // Membal saat ditekan (AnimatedScale di dalam TakarTapScale).
                    child: TakarTapScale(
                      key: const ValueKey('shutter'),
                      scale: 0.9,
                      onTap: _captureOrPickCamera,
                      child: Container(
                        width: 74,
                        height: 74,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.green,
                            width: 3.5,
                          ),
                          color: AppColors.surface,
                          boxShadow: [AppColors.cardShadow],
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            color: AppColors.green,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _CameraActionButton(
                    tooltip: !_cameraReady
                        ? 'Flash tidak tersedia'
                        : _flashOn
                        ? 'Matikan flash'
                        : 'Nyalakan flash',
                    label: 'Flash',
                    icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                    onTap: _cameraReady ? _toggleFlash : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewStage(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cek Hasil Pindai'),
        actions: [
          IconButton(
            tooltip: 'Panduan foto struk',
            onPressed: _openGuide,
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    children: [
                      TakarCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _receiptName ?? 'Daftar bahan dari struk',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusPill(
                                  label: '${_rows.length} bahan',
                                  tone: _rows.isEmpty
                                      ? StatusPillTone.neutral
                                      : StatusPillTone.safe,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        setState(() => _reviewStage = false),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                    ),
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Pindai Ulang'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        _pickFrom(ImageSource.gallery),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                    ),
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Pilih dari Galeri'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Tanggal belanja / mulai simpan (opsional)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(
                                AppRadius.input,
                              ),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.input,
                                  ),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.event_outlined,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _purchasedOn == null
                                            ? 'Pilih tanggal belanja'
                                            : formatShortDate(_purchasedOn!),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: _purchasedOn == null
                                              ? AppColors.muted
                                              : AppColors.ink,
                                        ),
                                      ),
                                    ),
                                    if (_purchasedOn != null)
                                      IconButton(
                                        tooltip: 'Hapus tanggal',
                                        onPressed: () => setState(
                                          () => _purchasedOn = null,
                                        ),
                                        icon: Icon(
                                          Icons.close,
                                          size: 18,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_rows.isEmpty)
                        TakarCard(
                          child: Text(
                            'Belum ada baris bahan. Tekan "+ Tambah Baris" atau pindai struk lagi.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.muted,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < _rows.length; i++) ...[
                          _buildRowCard(i),
                          const SizedBox(height: 12),
                        ],
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: _rows.length >= _maxItems ? null : _addRow,
                        icon: const Icon(Icons.add),
                        label: const Text(
                          '+ Tambah Baris',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_rows.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.surface,
                                ),
                              )
                            : const Text(
                                'Simpan ke Pantry',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRowCard(int index) {
    final row = _rows[index];
    return StaggeredFadeSlide(
      index: index,
      child: TakarCard(
        borderColor: row.error != null ? AppColors.danger : AppColors.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Row(
            children: [
              Text(
                'Bahan #${index + 1}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() => _rows.removeAt(index).dispose()),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Hapus'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: row.nameController,
            inputFormatters: [
              LengthLimitingTextInputFormatter(PantryValidation.maxNameLength),
            ],
            onChanged: (_) {
              if (row.error != null) setState(() => row.error = null);
            },
            decoration: const InputDecoration(
              labelText: 'Nama bahan',
              hintText: 'Contoh: Bayam',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: row.quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (row.error != null) setState(() => row.error = null);
                  },
                  decoration: const InputDecoration(
                    labelText: 'Jumlah',
                    hintText: 'Contoh: 1',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PopupMenuButton<int>(
                  onSelected: (k) => setState(() {
                    row.unit = PantryOptions.units[k];
                    if (row.error == 'Pilih satuan') row.error = null;
                  }),
                  itemBuilder: (_) => [
                    for (var k = 0; k < PantryOptions.units.length; k++)
                      PopupMenuItem(
                        value: k,
                        child: Text(
                          PantryOptions.units[k].label,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                  ],
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 54),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(AppRadius.input),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.unit?.label ?? 'Pilih satuan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: row.unit == null
                                  ? AppColors.muted
                                  : AppColors.green,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down,
                          size: 18,
                          color: AppColors.green,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (row.error != null) ...[
            const SizedBox(height: 8),
            Text(
              row.error!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    ),
    );
  }
}

class _DarkCircleButton extends StatelessWidget {
  const _DarkCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: AppColors.surface, size: 22),
          ),
        ),
      ),
    );
  }
}

class _CameraActionButton extends StatelessWidget {
  const _CameraActionButton({
    required this.tooltip,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: AppColors.cameraButton,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: Icon(
                    icon,
                    color: enabled ? AppColors.green : AppColors.muted,
                    size: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: enabled ? AppColors.ink : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Garis glow yang naik-turun di area bracket. Hanya dipasang saat `_scanning`, jadi
/// `repeat()` berhenti (dispose) begitu OCR selesai; statis bila gerakan dikurangi.
class _ScanGlow extends StatefulWidget {
  const _ScanGlow({super.key});

  @override
  State<_ScanGlow> createState() => _ScanGlowState();
}

class _ScanGlowState extends State<_ScanGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
    value: 0.5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TakarMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = SizedBox(
      height: 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.lime,
          borderRadius: const BorderRadius.all(Radius.circular(2)),
          boxShadow: [
            BoxShadow(
              color: AppColors.lime.withValues(alpha: 0.6),
              blurRadius: 14,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: Alignment.topCenter,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, (constraints.maxHeight - 3) * _controller.value),
            child: child,
          ),
          child: line,
        ),
      ),
    );
  }
}

class _ReceiptBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.surface.withValues(alpha: 0.9)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const padX = 36.0;
    const topY = 86.0;
    final bottomY = size.height - 130;
    if (bottomY <= topY + 60) return;

    const len = 28.0;
    const r = 14.0;
    final rect = Rect.fromLTRB(padX, topY, size.width - padX, bottomY);

    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.top + len)
        ..lineTo(rect.left, rect.top + r)
        ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
        ..lineTo(rect.left + len, rect.top),
      paint,
    );
    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - len, rect.top)
        ..lineTo(rect.right - r, rect.top)
        ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
        ..lineTo(rect.right, rect.top + len),
      paint,
    );
    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - len)
        ..lineTo(rect.left, rect.bottom - r)
        ..quadraticBezierTo(rect.left, rect.bottom, rect.left + r, rect.bottom)
        ..lineTo(rect.left + len, rect.bottom),
      paint,
    );
    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - len, rect.bottom)
        ..lineTo(rect.right - r, rect.bottom)
        ..quadraticBezierTo(rect.right, rect.bottom, rect.right, rect.bottom - r)
        ..lineTo(rect.right, rect.bottom - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu progres pindai struk berpersen. AI tidak melaporkan progres, jadi persentase adalah
/// perkiraan yang melambat menuju 92% dan kartu hilang begitu hasil datang.
class _ScanProgressCard extends StatefulWidget {
  const _ScanProgressCard();

  @override
  State<_ScanProgressCard> createState() => _ScanProgressCardState();
}

class _ScanProgressCardState extends State<_ScanProgressCard>
    with SingleTickerProviderStateMixin {
  static const _stages = [
    (0.0, 'Mengunggah foto struk…'),
    (0.15, 'AI membaca struk…'),
    (0.6, 'Merapikan nama bahan…'),
  ];

  // Satu kali jalan (tidak repeat) agar test dan "kurangi gerakan" tetap aman.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..forward();
  late final Animation<double> _progress = Tween(begin: 0.03, end: 0.92)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TakarCard(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: SizedBox(
        width: 260,
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            final value = _progress.value;
            final percent = (value * 100).round();
            final label = _stages.lastWhere((stage) => value >= stage.$1).$2;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: AppColors.green,
                    backgroundColor: AppColors.soft,
                    semanticsLabel: 'Progres pindai struk',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Biasanya 5–30 detik, bisa lebih saat ramai. Hasil bisa kamu cek dulu sebelum disimpan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
