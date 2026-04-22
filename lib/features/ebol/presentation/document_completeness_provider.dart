import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/document_completeness_item.dart';

final documentCompletenessProvider = StateNotifierProvider<
    DocumentCompletenessNotifier,
    Map<String, List<DocumentCompletenessItem>>>(
  (ref) => DocumentCompletenessNotifier(),
);

class DocumentCompletenessNotifier
    extends StateNotifier<Map<String, List<DocumentCompletenessItem>>> {
  DocumentCompletenessNotifier() : super({});

  List<DocumentCompletenessItem> itemsForShipment(String shipmentNumber) =>
      state[shipmentNumber] ?? const [];

  /// Idempotent demo seed — does not overwrite if already seeded.
  void seedShipmentIfEmpty(
    String shipmentNumber,
    List<DocumentCompletenessItem> items,
  ) {
    if (state.containsKey(shipmentNumber)) return;
    state = {...state, shipmentNumber: List.unmodifiable(items)};
  }

  void removeItem(String shipmentNumber, String itemId) {
    final list = state[shipmentNumber];
    if (list == null) return;
    final next = list.where((e) => e.id != itemId).toList();
    final updated = Map<String, List<DocumentCompletenessItem>>.from(state);
    // Keep the key even when the list is empty — an absent key and an empty
    // list mean different things: absent = "never seeded" (will re-seed on
    // next load), empty = "all items placed" (seedShipmentIfEmpty skips it).
    updated[shipmentNumber] = next;
    state = updated;
  }
}

/// Seeds three required BOL fields (Seal Number, Arrival Time, Package Weight)
/// for a real loaded shipment. Called after [fetchShipmentDetail] resolves so
/// we know the actual BOL numbers and DB-supplied values. Idempotent — skips
/// if already seeded.
///
/// [arrivalTime] — from shipments.arrival_time (e.g. "08:30"), shared across
/// all BOLs on the shipment.
/// [packageWeights] — map of bolNumber → formatted weight (e.g. "1840 lbs"),
/// populated from bols.package_weight.
void seedBolRequiredFields(
  DocumentCompletenessNotifier notifier,
  String shipmentNumber,
  List<String> bolNumbers, {
  String? arrivalTime,
  Map<String, String?> packageWeights = const {},
}) {
  if (bolNumbers.isEmpty) return;
  final items = <DocumentCompletenessItem>[];
  for (final bolNumber in bolNumbers) {
    final weightValue = packageWeights[bolNumber];
    items.addAll([
      DocumentCompletenessItem(
        id: 'seal_$bolNumber',
        bolNumber: bolNumber,
        title: 'Shipment Seal Number',
        detail: 'Enter the seal number and place it on the document',
        blocking: true,
        source: DocumentCompletenessSource.needsUserInput,
        fieldKey: 'seal_number',
        scope: DocumentCompletenessScope.bolOnly,
      ),
      DocumentCompletenessItem(
        id: 'arrival_$bolNumber',
        bolNumber: bolNumber,
        title: 'Arrival Time',
        detail: arrivalTime != null
            ? 'Pre-filled from shipment data — place on document'
            : 'Pre-filled — place on document to complete',
        blocking: true,
        source: DocumentCompletenessSource.systemProposed,
        proposedValue: arrivalTime ?? '08:30',
        fieldKey: 'arrival_time',
        scope: DocumentCompletenessScope.bolOnly,
      ),
      DocumentCompletenessItem(
        id: 'weight_$bolNumber',
        bolNumber: bolNumber,
        title: 'Package Weight',
        detail: weightValue != null
            ? 'Pre-filled from shipment data — place on document'
            : 'Pre-filled — place on document to complete',
        blocking: true,
        source: DocumentCompletenessSource.systemProposed,
        proposedValue: weightValue ?? '1840 lbs',
        fieldKey: 'package_weight',
        scope: DocumentCompletenessScope.bolOnly,
      ),
    ]);
  }
  notifier.seedShipmentIfEmpty(shipmentNumber, items);
}

/// Demo payloads aligned with mock shipments in home + detail screens.
void seedDocumentCompletenessDemo(DocumentCompletenessNotifier notifier) {
  notifier.seedShipmentIfEmpty('12345678', const [
    DocumentCompletenessItem(
      id: 'master_001',
      bolNumber: '',
      title: 'Shipment seal verification',
      detail: 'Master BOL — applies to all documents on this shipment',
      blocking: true,
      source: DocumentCompletenessSource.needsUserInput,
      fieldKey: 'master_seal_verify',
      stopId: '',
      scope: DocumentCompletenessScope.shipment,
    ),
    DocumentCompletenessItem(
      id: 'arr_001',
      bolNumber: 'BOL-2024-001',
      title: 'Arrival time',
      detail: 'Geofence — UNITETEST Warehouse',
      blocking: true,
      source: DocumentCompletenessSource.systemProposed,
      proposedValue: '2:14 PM',
      fieldKey: 'arrival_time',
      stopId: 'stop_1',
      scope: DocumentCompletenessScope.bolOnly,
    ),
    DocumentCompletenessItem(
      id: 'dep_002',
      bolNumber: 'BOL-2024-002',
      title: 'Departure time',
      detail: 'Stop — Chicago Distribution',
      blocking: true,
      source: DocumentCompletenessSource.needsUserInput,
      fieldKey: 'departure_time',
      stopId: 'stop_2',
      scope: DocumentCompletenessScope.bolOnly,
    ),
    DocumentCompletenessItem(
      id: 'wt_003',
      bolNumber: 'BOL-2024-003',
      title: 'Package weight',
      detail: 'Optional load attribute',
      blocking: false,
      source: DocumentCompletenessSource.needsUserInput,
      fieldKey: 'package_weight',
      stopId: 'stop_3',
      scope: DocumentCompletenessScope.bolOnly,
    ),
  ]);
}
