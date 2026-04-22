import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks shipment IDs that have been fully completed (all BOLs signed + all
/// data collected) and confirmed by the user to move out of Active.
class CompletedShipmentsNotifier extends StateNotifier<Set<String>> {
  CompletedShipmentsNotifier() : super(const {});

  void markComplete(String shipmentId) {
    state = {...state, shipmentId};
  }

  void reset() => state = {};
}

final completedShipmentIdsProvider =
    StateNotifierProvider<CompletedShipmentsNotifier, Set<String>>(
  (ref) => CompletedShipmentsNotifier(),
);
