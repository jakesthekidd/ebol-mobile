enum DocumentCompletenessSource {
  /// System captured value; user confirms with one tap.
  systemProposed,

  /// Requires manual entry (no trusted system value yet).
  needsUserInput,
}

/// Whether the field applies to one BOL line or the whole shipment (master BOL).
enum DocumentCompletenessScope {
  bolOnly,
  shipment,
}

class DocumentCompletenessItem {
  const DocumentCompletenessItem({
    required this.id,
    required this.bolNumber,
    required this.title,
    required this.detail,
    required this.blocking,
    required this.source,
    this.proposedValue,
    this.fieldKey = '',
    this.stopId = '',
    this.scope = DocumentCompletenessScope.bolOnly,
  });

  final String id;
  /// Target BOL; empty when [scope] is [DocumentCompletenessScope.shipment].
  final String bolNumber;
  final String title;
  final String detail;
  final bool blocking;
  final DocumentCompletenessSource source;

  /// Shown when [source] is [DocumentCompletenessSource.systemProposed].
  final String? proposedValue;

  /// Stable key for future OCR / default positions (e.g. `arrival_time`).
  final String fieldKey;

  /// Links to [Stop.id] for stop-level status tags; empty if not stop-scoped.
  final String stopId;

  final DocumentCompletenessScope scope;
}

class DocumentCompletenessSummary {
  const DocumentCompletenessSummary({
    required this.blockingOpenCount,
    required this.optionalOpenCount,
  });

  final int blockingOpenCount;
  final int optionalOpenCount;

  bool get isFullyComplete => blockingOpenCount == 0 && optionalOpenCount == 0;

  bool get hasBlockingWork => blockingOpenCount > 0;

  bool get hasOptionalOnly =>
      blockingOpenCount == 0 && optionalOpenCount > 0;
}
