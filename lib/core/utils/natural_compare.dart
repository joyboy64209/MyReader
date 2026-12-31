/// Case-insensitive natural comparison: "Vol 2" comes before "Vol 10".
int naturalCompare(String a, String b) {
  final String left = a.toLowerCase().trim();
  final String right = b.toLowerCase().trim();
  var i = 0;
  var j = 0;
  while (i < left.length && j < right.length) {
    final bool leftDigit = _isDigit(left.codeUnitAt(i));
    final bool rightDigit = _isDigit(right.codeUnitAt(j));
    if (leftDigit && rightDigit) {
      final List<int> numbers = _compareNumbers(left, right, i, j);
      if (numbers[0] != 0) return numbers[0];
      i = numbers[1];
      j = numbers[2];
      continue;
    }
    final int diff = left.codeUnitAt(i) - right.codeUnitAt(j);
    if (diff != 0) return diff;
    i++;
    j++;
  }
  return (left.length - i) - (right.length - j);
}

/// Returns [compareResult, nextLeftIndex, nextRightIndex].
List<int> _compareNumbers(String left, String right, int i, int j) {
  final int startLeft = i;
  final int startRight = j;
  while (i < left.length && _isDigit(left.codeUnitAt(i))) {
    i++;
  }
  while (j < right.length && _isDigit(right.codeUnitAt(j))) {
    j++;
  }
  final int a = int.parse(left.substring(startLeft, i));
  final int b = int.parse(right.substring(startRight, j));
  return [a.compareTo(b), i, j];
}

bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;

/// Comparator for nullable text values that keeps missing values last.
int compareNullableText(String? a, String? b) {
  final String left = (a ?? '').trim();
  final String right = (b ?? '').trim();
  if (left.isEmpty && right.isEmpty) return 0;
  if (left.isEmpty) return 1;
  if (right.isEmpty) return -1;
  return naturalCompare(left, right);
}

/// Comparator for nullable numbers that keeps missing values last.
int compareNullableInt(int? a, int? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

/// Extracts the first number from a volume string such as "Vol. 3" or "#12".
int? volumeNumber(String? volume) {
  if (volume == null) return null;
  final RegExpMatch? match = RegExp(r'\d+').firstMatch(volume);
  return match == null ? null : int.tryParse(match.group(0)!);
}
