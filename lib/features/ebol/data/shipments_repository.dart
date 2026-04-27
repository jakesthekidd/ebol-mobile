import 'dart:ui' show Size;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/shipment_detail_model.dart';
import '../domain/shipment_model.dart';
import '../domain/signature_model.dart';

/// Repository for fetching shipment lists and detail from Supabase.
class ShipmentsRepository {
  ShipmentsRepository(this._client);

  final SupabaseClient _client;

  static const _listSelect = '''
    id,
    shipment_number,
    carrier_name,
    status,
    stops(id, stop_name, sequence),
    bols(id, bol_number, page_count, status, driver_email, pdf_url)
  ''';

  /// Same as [_listSelect] but uses an INNER JOIN on bols so the
  /// driver_email filter also filters the parent shipment row.
  static const _driverListSelect = '''
    id,
    shipment_number,
    carrier_name,
    status,
    stops(id, stop_name, sequence),
    bols!inner(id, bol_number, page_count, status, driver_email, pdf_url)
  ''';

  /// Fetches a single shipment by its UUID — used by the claim screen.
  Future<Shipment?> fetchShipmentById(String id) async {
    final data = await _client
        .from('shipments')
        .select(_listSelect)
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return _mapRows([data]).first;
  }

  /// Fetches in-transit shipments from the DB for [driverEmail] — shown in
  /// the Active tab. Uses an INNER JOIN so only shipments that have at least
  /// one BOL claimed/signed by this driver are returned.
  Future<List<Shipment>> fetchActiveShipments(String driverEmail) async {
    final data = await _client
        .from('shipments')
        .select(_driverListSelect)
        .eq('status', 'in_transit')
        .eq('bols.driver_email', driverEmail);
    return _mapRows(data as List);
  }

  /// Fetches delivered shipments for [driverEmail] — shown in the Recents tab.
  Future<List<Shipment>> fetchRecentShipments(String driverEmail) async {
    final data = await _client
        .from('shipments')
        .select(_driverListSelect)
        .eq('status', 'delivered')
        .eq('bols.driver_email', driverEmail)
        .order('updated_at', ascending: false)
        .limit(20);
    return _mapRows(data as List);
  }

  /// Fetches the BOL-level detail for a single shipment by [shipmentNumber].
  Future<ShipmentDetail> fetchShipmentDetail(String shipmentNumber) async {
    final data = await _client.from('shipments').select('''
      id,
      shipment_number,
      arrival_time,
      bols(
        id,
        bol_number,
        status,
        page_count,
        stop_id,
        pdf_url,
        package_weight,
        stops(id, stop_name)
      )
    ''').eq('shipment_number', shipmentNumber).single();

    final arrivalTime = _formatTime(data['arrival_time']);
    final bolsRaw = (data['bols'] as List?) ?? [];
    final bols = bolsRaw.map((b) {
      final bolStatus = (b['status'] as String?) ?? 'pending';
      final stopData = b['stops'] as Map<String, dynamic>?;
      return BolDetail(
        id: (b['id'] as String?) ?? '',
        bolNumber: (b['bol_number'] as String?) ?? '',
        stopId: (b['stop_id'] as String?) ?? '',
        stopName: (stopData?['stop_name'] as String?) ?? '',
        pageCount: (b['page_count'] as int?) ?? 1,
        initialDriverSigned: _isDriverSigned(bolStatus),
        initialConsigneeSigned: _isConsigneeSigned(bolStatus),
        pdfUrl: b['pdf_url'] as String?,
        packageWeight: _formatWeight(b['package_weight']),
        status: bolStatus,
      );
    }).toList();

    return ShipmentDetail(
      shipmentId: shipmentNumber,
      bols: bols,
      arrivalTime: arrivalTime,
    );
  }

  // ─── Formatters ─────────────────────────────────────────────────────────────

  /// Converts a Postgres time value (HH:MM:SS or HH:MM) to HH:MM.
  static String? _formatTime(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  /// Formats a numeric weight into "{n} lbs".
  static String? _formatWeight(dynamic raw) {
    if (raw == null) return null;
    final num val = raw as num;
    final str = val % 1 == 0 ? val.toInt().toString() : val.toString();
    return '$str lbs';
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  List<Shipment> _mapRows(List rows) {
    return rows.map((row) {
      final stopsRaw = List<Map<String, dynamic>>.from(
        (row['stops'] as List?) ?? [],
      )..sort(
          (a, b) => ((a['sequence'] as int?) ?? 0)
              .compareTo((b['sequence'] as int?) ?? 0),
        );

      final bolsRaw = (row['bols'] as List?) ?? [];
      final bols = bolsRaw.map((b) {
        final bolStatus = (b['status'] as String?) ?? 'pending';
        return Bol(
          id: (b['id'] as String?) ?? '',
          bolNumber: (b['bol_number'] as String?) ?? '',
          shipperName: (row['carrier_name'] as String?) ?? '',
          totalPages: (b['page_count'] as int?) ?? 1,
          driverSigned: _isDriverSigned(bolStatus),
          consigneeSigned: _isConsigneeSigned(bolStatus),
          claimedByEmail: b['driver_email'] as String?,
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

  // ─── Mutations ──────────────────────────────────────────────────────────────

  /// Claims [bolNumbers] for [driverEmail]. Only claims BOLs that are still
  /// in 'pending' status — BOLs already claimed by another driver are skipped.
  Future<void> claimBols(
    List<String> bolNumbers,
    String driverEmail,
  ) async {
    final now = DateTime.now().toIso8601String();
    for (final bn in bolNumbers) {
      await _client
          .from('bols')
          .update({
            'status': 'claimed',
            'driver_email': driverEmail,
            'updated_at': now,
          })
          .eq('bol_number', bn)
          .eq('status', 'pending'); // guard: don't overwrite another driver's claim
    }
  }

  /// Resets all BOLs for a shipment back to 'pending' (clears driver_email).
  /// Used by the demo reset flow so the claiming flow can be re-run.
  Future<void> resetShipmentBolsForDemo(String shipmentNumber) async {
    final now = DateTime.now().toIso8601String();
    // Find the shipment id first.
    final row = await _client
        .from('shipments')
        .select('id')
        .eq('shipment_number', shipmentNumber)
        .maybeSingle();
    final shipmentId = row?['id'] as String?;
    if (shipmentId == null) return;

    await _client
        .from('bols')
        .update({'status': 'pending', 'driver_email': null, 'updated_at': now})
        .eq('shipment_id', shipmentId);

    await _client
        .from('shipments')
        .update({'status': 'pending', 'updated_at': now})
        .eq('id', shipmentId);
  }

  /// Updates a BOL to 'completed' (both driver and consignee have signed).
  /// If ALL BOLs on the parent shipment are now completed, promotes the
  /// shipment to 'delivered' so the shipper sees the final status.
  Future<void> markBolConsigneeSigned(String bolId) async {
    final now = DateTime.now().toIso8601String();

    // 1. Mark this BOL as fully completed.
    await _client
        .from('bols')
        .update({'status': 'completed', 'updated_at': now})
        .eq('id', bolId);

    // 2. Find the parent shipment.
    final bolRow = await _client
        .from('bols')
        .select('shipment_id')
        .eq('id', bolId)
        .maybeSingle();
    final shipmentId = bolRow?['shipment_id'] as String?;
    if (shipmentId == null) return;

    // 3. Promote shipment to 'delivered' only when every BOL is completed.
    final allBols = await _client
        .from('bols')
        .select('status')
        .eq('shipment_id', shipmentId);
    final allComplete = (allBols as List).every(
      (b) => (b['status'] as String?) == 'completed',
    );
    if (allComplete) {
      await _client
          .from('shipments')
          .update({'status': 'delivered', 'updated_at': now})
          .eq('id', shipmentId);
    }
  }

  /// Persists driver-placed form field values + their positions (page,
  /// x_pct, y_pct, width_pct, height_pct, rotation) to bols.form_data as a
  /// jsonb object so the web portal can render them as overlays at the
  /// correct location.
  ///
  /// [formData] keys are field identifiers (e.g. seal_number, arrival_time);
  /// values are nested objects: `{value, label, page, x_pct, y_pct, ...}`.
  /// Date stamps are folded in with synthetic keys prefixed with
  /// `__date_stamp_` and an `is_date_stamp: true` flag.
  Future<void> saveFormFieldData(
    String bolId,
    Map<String, dynamic> formData,
  ) async {
    await _client
        .from('bols')
        .update({'form_data': formData})
        .eq('id', bolId);
  }

  /// Persists the user-placed signatures for one (bol_id, signer_role) pair.
  ///
  /// [signerRole] must be 'driver' or 'consignee'.
  /// Replaces any prior rows for the same (bol, role) so re-signing is
  /// idempotent. Coordinates are normalised to percentages of [viewportSize]
  /// so the web portal can render them at any iframe dimension.
  Future<void> saveSignaturePlacements({
    required String bolId,
    required String signerRole,
    required Map<int, List<PlacedSignature>> pageSignatures,
    required Size viewportSize,
    String? signerName,
  }) async {
    final now = DateTime.now().toIso8601String();

    // Wipe prior placements for this signer so re-signing replaces, not stacks.
    await _client
        .from('signatures')
        .delete()
        .eq('bol_id', bolId)
        .eq('signer_role', signerRole);

    if (pageSignatures.isEmpty) return;

    final rows = <Map<String, dynamic>>[];
    pageSignatures.forEach((page, placements) {
      for (final p in placements) {
        final renderedW = p.size.width * p.scale;
        final renderedH = p.size.height * p.scale;
        final row = <String, dynamic>{
          'bol_id': bolId,
          'signer_role': signerRole,
          'signer_type': signerRole,
          'signer_name': signerName,
          'page_number': page,
          'x_pct': (p.position.dx / viewportSize.width) * 100.0,
          'y_pct': (p.position.dy / viewportSize.height) * 100.0,
          'width_pct': (renderedW / viewportSize.width) * 100.0,
          'height_pct': (renderedH / viewportSize.height) * 100.0,
          'signed_at': now,
        };
        switch (p.signature.type) {
          case SignatureType.drawn:
            row['stroke_data'] = p.signature.strokesToJson();
            break;
          case SignatureType.typed:
            row['typed_value'] = p.signature.typedName;
            break;
          case SignatureType.typedValue:
            row['typed_value'] = p.signature.typedValue;
            break;
        }
        rows.add(row);
      }
    });

    if (rows.isNotEmpty) {
      await _client.from('signatures').insert(rows);
    }
  }

  /// Updates a BOL to 'driver_signed' and promotes the parent shipment to
  /// 'in_transit' if it is still 'pending' or 'claimed'.
  Future<void> markBolDriverSigned(String bolId) async {
    final now = DateTime.now().toIso8601String();

    // 1. Update the BOL itself — use id (UUID) to guarantee exactly one row.
    await _client
        .from('bols')
        .update({'status': 'driver_signed', 'updated_at': now})
        .eq('id', bolId);

    // 2. Find the parent shipment via the BOL row.
    final bolRow = await _client
        .from('bols')
        .select('shipment_id')
        .eq('id', bolId)
        .maybeSingle();
    final shipmentId = bolRow?['shipment_id'] as String?;
    if (shipmentId == null) return;

    // 3. Promote shipment to in_transit (only if not already further along).
    await _client
        .from('shipments')
        .update({'status': 'in_transit', 'updated_at': now})
        .eq('id', shipmentId)
        .inFilter('status', ['pending', 'claimed']);
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  static bool _isDriverSigned(String status) =>
      status == 'driver_signed' ||
      status == 'consignee_signed' ||
      status == 'completed';

  static bool _isConsigneeSigned(String status) =>
      status == 'consignee_signed' || status == 'completed';
}
