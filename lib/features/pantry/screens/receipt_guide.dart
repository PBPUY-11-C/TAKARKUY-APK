import 'package:flutter/material.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';
import 'package:takarkuy_apk/core/widgets/status_pill.dart';
import 'package:takarkuy_apk/core/widgets/takar_card.dart';

/// Halaman Panduan Foto Struk (contoh struk yang dapat & tidak dapat dipindai).
class ReceiptGuidePage extends StatelessWidget {
  const ReceiptGuidePage({
    super.key,
    this.invalidReceiptAsset = 'assets/images/struk_tidak_valid.png',
    this.validReceiptAsset = 'assets/images/struk_valid.png',
  });

  final String invalidReceiptAsset;
  final String validReceiptAsset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan Foto Struk')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _guideCard(
                    title: 'Dapat Dipindai',
                    pillLabel: 'Disarankan',
                    pillTone: StatusPillTone.safe,
                    imageAsset: validReceiptAsset,
                    description:
                        'Setiap item berada dalam satu baris teks dengan nama dan jumlah yang jelas sehingga dapat terbaca dengan benar.',
                  ),
                  const SizedBox(height: 16),
                  _guideCard(
                    title: 'Tidak Dapat Dipindai dengan Benar',
                    pillLabel: 'Hindari',
                    pillTone: StatusPillTone.danger,
                    imageAsset: invalidReceiptAsset,
                    description:
                        'Bagian struk memiliki dua baris teks terpotong atau buram. Hanya sebagian teks yang terbaca sehingga hasilnya kurang akurat.',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _guideCard({
    required String title,
    required String pillLabel,
    required StatusPillTone pillTone,
    required String imageAsset,
    required String description,
  }) {
    return TakarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(label: pillLabel, tone: pillTone),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.inset),
            child: Image.asset(
              imageAsset,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Container(
                height: 180,
                color: AppColors.canvas,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16),
                child: const Text(
                  'Gambar contoh struk belum tersedia',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
