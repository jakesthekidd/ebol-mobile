import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/shipment_model.dart';
import '../domain/shipper_model.dart';

/// Data layer for the Find tab — queries the live Supabase backend.
class FindRepository {
  FindRepository(this._client);

  final SupabaseClient _client;

  /// Fetch all locations that have coordinates — these become map pins.
  Future<List<Shipper>> fetchLocations() async {
    final data = await _client
        .from('locations')
        .select('id, name, address, city, state, zip, latitude, longitude')
        .not('latitude', 'is', null)
        .not('longitude', 'is', null);

    return (data as List).map((row) {
      final parts = <String>[
        if ((row['address'] as String?)?.isNotEmpty == true) row['address'],
        if ((row['city'] as String?)?.isNotEmpty == true) row['city'],
        if ((row['state'] as String?)?.isNotEmpty == true) row['state'],
        if ((row['zip'] as String?)?.isNotEmpty == true) row['zip'],
      ];
      return Shipper(
        id: row['id'] as String,
        name: (row['name'] as String?) ?? 'Unknown',
        address: parts.join(', '),
        latitude: (row['latitude'] as num).toDouble(),
        longitude: (row['longitude'] as num).toDouble(),
      );
    }).toList();
  }

  /// Search shipments by [prefix] that have a stop at [locationId].
  /// Requires at least 6 digits — enforced by the caller.
  Future<List<Shipment>> searchShipments({
    required String locationId,
    required String prefix,
  }) async {
    final data = await _client.from('shipments').select('''
      id,
      shipment_number,
      carrier_name,
      status,
      stops!inner(
        id,
        stop_name,
        pickup_location_id
      ),
      bols(
        id,
        bol_number,
        page_count,
        status,
        pdf_url
      )
    ''').eq('stops.pickup_location_id', locationId).ilike(
        'shipment_number', '$prefix%');

    return (data as List).map((row) {
      final stopsRaw = (row['stops'] as List?) ?? [];
      final bolsRaw = (row['bols'] as List?) ?? [];

      final bols = bolsRaw.map((b) {
        return Bol(
          id: (b['id'] as String?) ?? '',
          bolNumber: (b['bol_number'] as String?) ?? '',
          shipperName: (row['carrier_name'] as String?) ?? '',
          totalPages: (b['page_count'] as int?) ?? 1,
          pdfUrl: b['pdf_url'] as String?,
        );
      }).toList();

      return Shipment(
        id: row['id'] as String,
        shipmentNumber: (row['shipment_number'] as String?) ?? '',
        pickupLocation: stopsRaw.isNotEmpty
            ? (stopsRaw.first['stop_name'] as String?) ?? ''
            : '',
        bolCount: bols.length,
        stopsCount: stopsRaw.length,
        pagesCount: bols.fold(0, (sum, b) => sum + b.totalPages),
        bols: bols,
      );
    }).toList();
  }
}
