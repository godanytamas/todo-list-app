/// A megszólításhoz használt keresztnév a teljes névből.
///
/// Magyar nyelven a név jellemzően „Vezetéknév Keresztnév” sorrendű, ezért
/// ott az utolsó tag a keresztnév; egyébként az első.
String? firstNameOf(String? displayName, String languageCode) {
  final parts = (displayName ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return null;
  return languageCode == 'hu' ? parts.last : parts.first;
}
