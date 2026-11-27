import 'package:html_unescape/html_unescape.dart';

final _unescape = HtmlUnescape();

/// Limpia texto que viene de las APIs: quita etiquetas HTML y convierte
/// entidades como `&aacute;` en "á".
String? cleanText(String? input) {
  if (input == null) return null;
  var t = input
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  // Dos pasadas por si el texto viene doblemente escapado (&amp;aacute;).
  t = _unescape.convert(_unescape.convert(t));
  t = t.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  return t.isEmpty ? null : t;
}

/// "LA METAMORFOSIS" -> "La metamorfosis"
String sentenceCase(String input) {
  final lower = input.toLowerCase().trim();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    if (ch.toUpperCase() != ch) {
      return lower.substring(0, i) + ch.toUpperCase() + lower.substring(i + 1);
    }
  }
  return lower;
}

/// "CARLO ROVELLI" -> "Carlo Rovelli"
String titleCase(String input) => input
    .toLowerCase()
    .trim()
    .split(RegExp(r'\s+'))
    .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
    .join(' ');

/// Minúsculas y sin tildes, para búsquedas.
String foldForSearch(String input) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final idx = from.indexOf(lower[i]);
    buffer.write(idx >= 0 ? to[idx] : lower[i]);
  }
  return buffer.toString();
}

/// Separa "a, b; c" en ["a", "b", "c"].
List<String> splitList(String input) => input
    .split(RegExp(r'[,;\n]'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();
