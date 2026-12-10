/// "6a" -> 60, "6a+" -> 61, "6b" -> 63 ... inconnu -> -1
int niveauCotation(String cotation) {
  final m = RegExp(r'^(\d)([abc])(\+?)$', caseSensitive: false)
      .firstMatch(cotation.trim());
  if (m == null) return -1;
  return int.parse(m[1]!) * 10 +
      (m[2]!.toLowerCase().codeUnitAt(0) - 97) * 3 +
      (m[3] == '+' ? 1 : 0);
}

/// Cotation la plus haute de la liste (null si vide)
String? cotationMax(Iterable<String> cotations) {
  String? max;
  for (final c in cotations) {
    if (max == null || niveauCotation(c) > niveauCotation(max)) max = c;
  }
  return max;
}
