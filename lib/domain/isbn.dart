/// Utilidades para validar y convertir ISBN-10 / ISBN-13.
abstract final class Isbn {
  static final _digits13 = RegExp(r'^\d{13}$');
  static final _digits10 = RegExp(r'^\d{9}[\dX]$');

  /// Quita guiones, espacios y cualquier carácter que no sea dígito o X.
  static String clean(String input) =>
      input.toUpperCase().replaceAll(RegExp(r'[^0-9X]'), '');

  static bool isValid13(String s) {
    if (!_digits13.hasMatch(s)) return false;
    return _check13(s.substring(0, 12)) == s[12];
  }

  static bool isValid10(String s) {
    if (!_digits10.hasMatch(s)) return false;
    var sum = 0;
    for (var i = 0; i < 10; i++) {
      final c = s[i];
      final d = c == 'X' ? 10 : c.codeUnitAt(0) - 48;
      sum += d * (10 - i);
    }
    return sum % 11 == 0;
  }

  static String _check13(String first12) {
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final d = first12.codeUnitAt(i) - 48;
      sum += i.isEven ? d : d * 3;
    }
    return '${(10 - sum % 10) % 10}';
  }

  static String? to13(String isbn10) {
    if (!isValid10(isbn10)) return null;
    final core = '978${isbn10.substring(0, 9)}';
    return core + _check13(core);
  }

  static String? to10(String isbn13) {
    if (!isValid13(isbn13) || !isbn13.startsWith('978')) return null;
    final core = isbn13.substring(3, 12);
    var sum = 0;
    for (var i = 0; i < 9; i++) {
      sum += (core.codeUnitAt(i) - 48) * (10 - i);
    }
    final check = (11 - sum % 11) % 11;
    return core + (check == 10 ? 'X' : '$check');
  }

  /// Devuelve un ISBN-13 válido a partir de lo que escriba o escanee la
  /// persona (ISBN-10 o ISBN-13, con o sin guiones), o null si no es válido.
  static String? normalize(String input) {
    final c = clean(input);
    if (isValid13(c)) return c;
    if (isValid10(c)) return to13(c);
    return null;
  }
}
