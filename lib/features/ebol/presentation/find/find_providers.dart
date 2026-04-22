import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/find_repository.dart';
import '../../domain/shipment_model.dart';
import '../../domain/shipper_model.dart';

final _findRepoProvider = Provider<FindRepository>((ref) {
  return FindRepository(Supabase.instance.client);
});

/// Live locations from Supabase — drives the map pins.
final locationsProvider = FutureProvider<List<Shipper>>((ref) {
  return ref.read(_findRepoProvider).fetchLocations();
});

// ─── Shipment search state ────────────────────────────────────────────────────

class ShipmentSearchState {
  const ShipmentSearchState({
    this.results = const [],
    this.isLoading = false,
    this.error,
  });

  final List<Shipment> results;
  final bool isLoading;
  final String? error;

  ShipmentSearchState copyWith({
    List<Shipment>? results,
    bool? isLoading,
    String? error,
  }) {
    return ShipmentSearchState(
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ShipmentSearchNotifier
    extends StateNotifier<ShipmentSearchState> {
  ShipmentSearchNotifier(this._repo) : super(const ShipmentSearchState());

  final FindRepository _repo;

  Future<void> search(String locationId, String prefix) async {
    if (prefix.length < 4) {
      state = const ShipmentSearchState();
      return;
    }
    state = const ShipmentSearchState(isLoading: true);
    try {
      final results = await _repo.searchShipments(
        locationId: locationId,
        prefix: prefix,
      );
      state = ShipmentSearchState(results: results);
    } catch (e) {
      state = ShipmentSearchState(error: e.toString());
    }
  }

  void clear() => state = const ShipmentSearchState();
}

/// Keyed by location ID so each bottom sheet gets its own isolated search state.
final shipmentSearchProvider = StateNotifierProvider.autoDispose
    .family<ShipmentSearchNotifier, ShipmentSearchState, String>(
  (ref, locationId) => ShipmentSearchNotifier(ref.read(_findRepoProvider)),
);
