/// Format tanggal Planner, sama dengan tampilan web (mis. "25 Nov 2026"); `formatRupiah` diteruskan
/// dari core agar impor lama (mis. Dashboard) tetap jalan.
library;

export 'package:takarkuy_apk/core/utils/format_utils.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const _weekdays = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String formatShortDate(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';

/// Contoh: "Rabu, 25 Nov 2026".
String formatLongDate(DateTime date) => '${_weekdays[date.weekday - 1]}, ${formatShortDate(date)}';
