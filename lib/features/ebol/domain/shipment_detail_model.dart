/// Domain model for the shipment detail screen.
/// Separate from [Shipment] because the detail view needs per-BOL stop info
/// that isn't required by the list views.
class BolDetail {
  const BolDetail({
    required this.id,
    required this.bolNumber,
    required this.stopId,
    required this.stopName,
    required this.pageCount,
    required this.initialDriverSigned,
    required this.initialConsigneeSigned,
    this.pdfUrl,
    this.packageWeight,
    this.status = 'pending',
  });

  /// Supabase UUID — the primary key for the bols row.
  final String id;
  final String bolNumber;
  final String stopId;
  final String stopName;
  final int pageCount;
  final bool initialDriverSigned;
  final bool initialConsigneeSigned;

  /// Public URL of the uploaded BOL PDF from Supabase storage (bols.pdf_url).
  final String? pdfUrl;

  /// Pre-filled package weight from bols.package_weight (e.g. "1840 lbs").
  final String? packageWeight;

  /// Raw BOL status from DB (pending | claimed | driver_signed |
  /// consignee_signed | completed). Used for display labels.
  final String status;
}

class ShipmentDetail {
  const ShipmentDetail({
    required this.shipmentId,
    required this.bols,
    this.arrivalTime,
  });

  final String shipmentId;
  final List<BolDetail> bols;

  /// Pre-filled arrival time from shipments.arrival_time (e.g. "08:30").
  final String? arrivalTime;
}
