String _two(int n) => n.toString().padLeft(2, '0');

/// 19/11/2026
String formatDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// 2026-11-19
String formatIsoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// "19/11/2026" -> DateTime
DateTime? parseDate(String input) {
  final m = RegExp(r'^\s*(\d{1,2})[/-](\d{1,2})[/-](\d{4})\s*$').firstMatch(input);
  if (m == null) return null;
  final d = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(int.parse(m.group(3)!), mo, d);
}

/// 15779.25 -> "$ 15.779"
String formatMoney(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '\$ $buffer';
}

/// "15.779" o "15779,25" -> double
double? parseMoney(String input) {
  final cleaned = input.replaceAll(RegExp(r'[^\d,]'), '').replaceAll(',', '.');
  return cleaned.isEmpty ? null : double.tryParse(cleaned);
}
