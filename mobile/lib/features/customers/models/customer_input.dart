String cleanName(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');

String mobileDigits(String value) => value
    .trim()
    .replaceAllMapped(
      RegExp(r'[०-९]'),
      (m) => (m[0]!.codeUnitAt(0) - 0x966).toString(),
    )
    .replaceAll(RegExp(r'[\s-]'), '');

final _namePattern = RegExp(
  r"^\p{L}[\p{L}\p{M} .’'\-\u200c\u200d]*$",
  unicode: true,
);
final _letters = RegExp(r'\p{L}', unicode: true);
final _phonePattern = RegExp(r'^(?:\+?977)?9[78]\d{8}$');
final _emailPattern = RegExp(
  r"^(?!\.)(?!.*\.\.)[a-z0-9_'+\-.]*[a-z0-9_+\-]@(?:[a-z0-9][a-z0-9\-]*\.)+[a-z]{2,}$",
  caseSensitive: false,
);
const lengths = {
  'fullName': 100,
  'phone': 30,
  'address': 300,
  'email': 254,
  'notes': 500,
};

String? validateContact(String field, String input) {
  final value = field == 'fullName' ? cleanName(input) : input.trim();
  final limit = lengths[field]!;
  if (value.length > limit) return 'Use at most $limit characters';
  if (field == 'fullName' &&
      (!_namePattern.hasMatch(value) ||
          _letters.allMatches(value).length < 2)) {
    return 'Enter a name with at least two letters and no digits';
  }
  if (field == 'phone' && !_phonePattern.hasMatch(mobileDigits(value))) {
    return 'Enter 10 digits starting with 97 or 98, with or without +977';
  }
  if (field == 'email' && value.isNotEmpty && !_emailPattern.hasMatch(value)) {
    return 'Enter a valid email address';
  }
  return null;
}
