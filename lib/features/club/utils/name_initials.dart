/// Initiales d'un nom pour un avatar ou un blason sans image.
///
/// Plusieurs mots : première lettre des [maxLetters] premiers mots
/// (« AS Viro Basket » → « AVB » avec 3). Un seul mot : ses deux premières
/// lettres (« Bron » → « BR »). Nom vide : « ? ».
String nameInitials(String name, {int maxLetters = 2}) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final word = words.first;
    return word.substring(0, word.length < 2 ? word.length : 2).toUpperCase();
  }
  return words.take(maxLetters).map((word) => word[0]).join().toUpperCase();
}
