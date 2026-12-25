/// Helpers for values returned by role workflow endpoints.
abstract final class WorkspaceData {
  /// Reads a JSON map without exposing a cast failure to a screen.
  static Map<String, Object?> asMap(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    return const {};
  }

  /// Returns the preferred identifier or the generic `id` fallback.
  static String idFrom(Map<String, Object?> value, String preferred) =>
      firstValue(value, [preferred, 'id']);

  /// Returns the first non-empty value in the given field order.
  static String firstValue(Map<String, Object?> value, List<String> keys) {
    for (final key in keys) {
      final candidate = value[key];
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        return candidate.toString().trim();
      }
    }
    return '';
  }

  /// Converts scalar response values into readable text for UI labels.
  static String humanizeValue(Object? value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Có' : 'Không';
    if (value is Map) return value.values.map(humanizeValue).join(' • ');
    if (value is List) return value.map(humanizeValue).join(', ');
    return value.toString().replaceAll('_', ' ');
  }

  /// Selects scalar fields suitable for a compact summary card.
  static Map<String, Object?> visibleScalarFields(Object? value) {
    final map = asMap(value);
    const hidden = {
      'id',
      'userId',
      'projectId',
      'leadId',
      'siteId',
      'requestId',
      'recordId',
      'createdAt',
      'updatedAt',
      'asOf',
    };
    return {
      for (final entry in map.entries)
        if (!hidden.contains(entry.key) &&
            entry.value != null &&
            entry.value is! Map &&
            entry.value is! List)
          entry.key: entry.value,
    };
  }
}
