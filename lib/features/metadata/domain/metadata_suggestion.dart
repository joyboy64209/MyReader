/// One suggested metadata value, with the place it came from.
class MetadataSuggestion {
  const MetadataSuggestion({
    required this.field,
    required this.label,
    required this.currentValue,
    required this.suggestedValue,
    required this.source,
  });

  final String field;
  final String label;
  final String currentValue;
  final String suggestedValue;
  final String source;
}
