import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:takarkuy_apk/core/theme/app_colors.dart';

/// Avatar resmi (`assets/brand/avatars/<key>.svg`); kunci tak dikenal jatuh ke inisial nama.
class BrandAvatar extends StatelessWidget {
  const BrandAvatar({super.key, this.avatarKey, this.name, this.size = 48});

  /// Kunci avatar yang diterima server di field `avatar` profil.
  static const keys = ['carrot', 'chef', 'leaf', 'rice', 'takar', 'tempe'];

  static String assetFor(String key) => 'assets/brand/avatars/$key.svg';

  final String? avatarKey;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final key = avatarKey;
    if (key != null && keys.contains(key)) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: SvgPicture.asset(
            assetFor(key),
            width: size,
            height: size,
            fit: BoxFit.cover,
            semanticsLabel: 'Avatar $key',
          ),
        ),
      );
    }
    final initial = name?.trim().isNotEmpty == true
        ? name!.trim()[0].toUpperCase()
        : '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.soft,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          color: AppColors.green,
        ),
      ),
    );
  }
}

/// Logo TAKARKUY; `light` untuk latar gelap.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 40, this.light = false});

  final double height;
  final bool light;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    light ? 'assets/brand/logo-light.svg' : 'assets/brand/logo.svg',
    height: height,
    semanticsLabel: 'TAKARKUY',
  );
}
