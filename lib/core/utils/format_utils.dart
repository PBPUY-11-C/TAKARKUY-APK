/// Format bersama semua modul, sama dengan tampilan web (mis. "Rp 14.000", "2,3 g").
library;

String formatRupiah(int amount) {
  final digits = amount.abs().toString();
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}Rp $grouped';
}

/// Format angka takaran tampilan bergaya Indonesia (koma untuk desimal):
/// - >= 10: dibulatkan ke bilangan bulat (`13.672` -> `14`)
/// - 1..10: maks 1 desimal pakai koma (`2.25` -> `2,3`, `2.0` -> `2`)
/// - < 1: maks 2 desimal pakai koma (`0.25` -> `0,25`, `0.50` -> `0,5`)
String formatAmount(double value) {
  if (!value.isFinite) return '0';
  final abs = value.abs();
  if (abs >= 10) {
    return value.round().toString();
  }
  if (abs >= 1) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1).replaceAll('.', ',');
  }
  final rounded = (value * 100).round() / 100;
  if (rounded == 0) return '0';
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  final trimmed = rounded
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.replaceAll('.', ',');
}

/// Format angka desimal bergaya Indonesia dengan koma (mis. `36.2` -> `36,2`, `36.0` -> `36`).
String formatDecimalId(double value, {int decimals = 1}) {
  if (!value.isFinite) return '0';
  final fixed = value.toStringAsFixed(decimals);
  final trimmed = fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.replaceAll('.', ',');
}
