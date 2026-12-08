/// Validasi awal di perangkat. Validasi akun tetap wajib dilakukan oleh server.
abstract final class SignupValidation {
  /// Satu baris hint aturan kata sandi, pengganti deretan chip persyaratan.
  static const passwordHint =
      'Minimal 8 karakter, dengan huruf kapital, angka & simbol.';

  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Nama lengkap wajib diisi.';
    if (text.length > 150) return 'Nama maksimal 150 karakter.';
    return null;
  }

  static String? username(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Username wajib diisi.';
    if (!RegExp(r'^[A-Za-z0-9_.-]{3,30}$').hasMatch(text)) {
      return 'Gunakan 3–30 huruf, angka, titik, _ atau -.';
    }
    return null;
  }

  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.length > 150 ||
        text.codeUnits.any((unit) => unit > 127) ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Format email belum benar.';
    }
    return null;
  }

  static bool hasUppercase(String value) => RegExp(r'[A-Z]').hasMatch(value);
  static bool hasNumber(String value) => RegExp(r'[0-9]').hasMatch(value);
  static bool hasSymbol(String value) => RegExp(r'[^\w\s]|_').hasMatch(value);

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Kata sandi wajib diisi.';
    if (text.length < 8) return 'Minimal 8 karakter.';
    if (!hasUppercase(text)) return 'Tambahkan huruf kapital.';
    if (!hasNumber(text)) return 'Tambahkan angka.';
    if (!hasSymbol(text)) return 'Tambahkan simbol.';
    return null;
  }

  static String? confirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Konfirmasi kata sandi wajib diisi.';
    if (value != password) return 'Kata sandi belum cocok.';
    return null;
  }
}
