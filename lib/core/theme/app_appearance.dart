import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan ukuran teks di Pengaturan; dikalikan dengan skala aksesibilitas sistem.
enum AppTextSize {
  kecil('Kecil', 0.9),
  normal('Normal', 1),
  besar('Besar', 1.15),
  ekstraBesar('Ekstra Besar', 1.3);

  const AppTextSize(this.label, this.factor);

  final String label;
  final double factor;
}

/// Mode gelap/terang dan ukuran teks seluruh aplikasi, disimpan di perangkat.
class AppAppearanceController extends ChangeNotifier {
  static const darkKey = 'takarkuy.appearance.dark';
  static const textSizeKey = 'takarkuy.appearance.text_size';

  bool _dark = false;
  AppTextSize _textSize = AppTextSize.normal;

  bool get isDark => _dark;
  AppTextSize get textSize => _textSize;
  ThemeMode get themeMode => _dark ? ThemeMode.dark : ThemeMode.light;

  Future<void> load() async {
    final preferences = await _preferences();
    if (preferences == null) return;
    final dark = preferences.getBool(darkKey) ?? false;
    final size =
        AppTextSize.values.asNameMap()[preferences.getString(textSizeKey)] ??
        AppTextSize.normal;
    if (dark == _dark && size == _textSize) return;
    _dark = dark;
    _textSize = size;
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    if (value == _dark) return;
    _dark = value;
    notifyListeners();
    await (await _preferences())?.setBool(darkKey, value);
  }

  Future<void> setTextSize(AppTextSize value) async {
    if (value == _textSize) return;
    _textSize = value;
    notifyListeners();
    await (await _preferences())?.setString(textSizeKey, value.name);
  }

  Future<SharedPreferences?> _preferences() async {
    try {
      return await SharedPreferences.getInstance();
    } on Object {
      // Tetap berfungsi (tanpa disimpan) di platform tanpa plugin preferences.
      return null;
    }
  }
}
