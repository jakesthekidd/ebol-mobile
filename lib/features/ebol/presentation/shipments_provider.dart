import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/shipments_repository.dart';
import '../domain/shipment_detail_model.dart';
import '../domain/shipment_model.dart';

/// Exposed so mutation callers (signing screen, claim screen) can reach the repo.
final shipmentsRepositoryProvider = Provider<ShipmentsRepository>((ref) {
  return ShipmentsRepository(Supabase.instance.client);
});

/// Live shipments that are not yet delivered — drives the Active tab.
/// Filtered to the current driver's email so only their shipments appear.
final activeShipmentsProvider = FutureProvider<List<Shipment>>((ref) {
  final email =
      Supabase.instance.client.auth.currentUser?.email ?? '';
  return ref.read(shipmentsRepositoryProvider).fetchActiveShipments(email);
});

/// Delivered shipments — drives the Recents tab.
/// Filtered to the current driver's email so only their shipments appear.
final recentShipmentsProvider = FutureProvider<List<Shipment>>((ref) {
  final email =
      Supabase.instance.client.auth.currentUser?.email ?? '';
  return ref.read(shipmentsRepositoryProvider).fetchRecentShipments(email);
});

/// Full shipment by UUID — used by the claim screen.
final shipmentByIdProvider =
    FutureProvider.family<Shipment?, String>((ref, id) {
  return ref.read(shipmentsRepositoryProvider).fetchShipmentById(id);
});

/// BOL-level detail for a single shipment, keyed by shipment number.
final shipmentDetailProvider =
    FutureProvider.family<ShipmentDetail, String>((ref, shipmentNumber) {
  return ref.read(shipmentsRepositoryProvider).fetchShipmentDetail(shipmentNumber);
});

/// Controls which tab [EbolHomeScreen] jumps to on its next mount.
/// Consumers set this to 2 (Recents) before navigating to ebolHome,
/// then the screen resets it to 0 after applying it.
final ebolInitialTabProvider = StateProvider<int>((ref) => 0);
