DateTime? parseApiDateTime(dynamic value) {
  if (value == null) return null;
  if (value is int) {
    final millis = value.abs() < 100000000000 ? value * 1000 : value;
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal();
  }
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  if (RegExp(r'^-?\d+$').hasMatch(text)) {
    final epoch = int.tryParse(text);
    if (epoch != null) {
      final millis = epoch.abs() < 100000000000 ? epoch * 1000 : epoch;
      return DateTime.fromMillisecondsSinceEpoch(
        millis,
        isUtc: true,
      ).toLocal();
    }
  }
  final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(text);
  final normalized = text.contains(' ') && !text.contains('T')
      ? text.replaceFirst(' ', 'T')
      : text;
  // Naive API timestamps without an offset originate from the UTC server.
  if (!hasZone &&
      RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}').hasMatch(normalized)) {
    return DateTime.tryParse('${normalized}Z')?.toLocal();
  }
  return DateTime.tryParse(normalized)?.toLocal();
}

DateTime? parseHttpDateHeader(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final match = RegExp(
    r'^(?:[A-Za-z]{3},\s*)?(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})\s+(?:GMT|UTC)$',
  ).firstMatch(raw.trim());
  if (match == null) return null;
  const months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };
  final month = months[match.group(2)!.toLowerCase()];
  final day = int.tryParse(match.group(1)!);
  final year = int.tryParse(match.group(3)!);
  final hour = int.tryParse(match.group(4)!);
  final minute = int.tryParse(match.group(5)!);
  final second = int.tryParse(match.group(6)!);
  if (month == null ||
      day == null ||
      year == null ||
      hour == null ||
      minute == null ||
      second == null) {
    return null;
  }
  return DateTime.utc(year, month, day, hour, minute, second).toLocal();
}
