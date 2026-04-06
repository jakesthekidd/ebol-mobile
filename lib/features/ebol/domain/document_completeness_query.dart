import 'document_completeness_item.dart';

/// Open items that apply while signing [bolNumber] (that BOL + shipment-wide).
List<DocumentCompletenessItem> completenessItemsApplicableToBol(
  List<DocumentCompletenessItem> all,
  String bolNumber,
) {
  return all.where((e) {
    if (e.scope == DocumentCompletenessScope.shipment) return true;
    return e.bolNumber == bolNumber;
  }).toList();
}

List<DocumentCompletenessItem> completenessMasterItems(
  List<DocumentCompletenessItem> all,
) {
  return all.where((e) => e.scope == DocumentCompletenessScope.shipment).toList();
}

List<DocumentCompletenessItem> completenessBolOnlyItems(
  List<DocumentCompletenessItem> all,
) {
  return all.where((e) => e.scope == DocumentCompletenessScope.bolOnly).toList();
}

bool stopHasOpenBlocking(List<DocumentCompletenessItem> all, String stopId) {
  if (stopId.isEmpty) return false;
  return all.any((e) => e.stopId == stopId && e.blocking);
}

bool stopHasOpenOptional(List<DocumentCompletenessItem> all, String stopId) {
  if (stopId.isEmpty) return false;
  return all.any((e) => e.stopId == stopId && !e.blocking);
}

int countStopsWithOpenBlocking(
  List<DocumentCompletenessItem> all,
  Iterable<String> stopIds,
) {
  final ids = stopIds.toSet();
  var n = 0;
  for (final id in ids) {
    if (stopHasOpenBlocking(all, id)) n++;
  }
  return n;
}
