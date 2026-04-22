import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/shipment_model.dart';

class ClaimedShipmentsNotifier extends StateNotifier<List<Shipment>> {
  ClaimedShipmentsNotifier() : super([]);

  void claimShipment(Shipment shipment) {
    if (!state.any((s) => s.id == shipment.id)) {
      state = [...state, shipment];
    }
  }

  void unclaimShipment(String shipmentId) {
    state = state.where((s) => s.id != shipmentId).toList();
  }

  bool isShipmentClaimed(String shipmentId) {
    return state.any((s) => s.id == shipmentId);
  }

  void reset() => state = [];
}

final claimedShipmentsProvider =
    StateNotifierProvider<ClaimedShipmentsNotifier, List<Shipment>>(
  (ref) => ClaimedShipmentsNotifier(),
);
