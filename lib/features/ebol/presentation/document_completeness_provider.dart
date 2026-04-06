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
    if (next.isEmpty) {
      updated.remove(shipmentNumber);
    } else {
      updated[shipmentNumber] = next;
    }
    state = updated;
  }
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
