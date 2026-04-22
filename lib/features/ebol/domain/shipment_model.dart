import 'package:equatable/equatable.dart';

class Bol extends Equatable {
  const Bol({
    required this.id,
    required this.bolNumber,
    required this.shipperName,
    this.driverSigned = false,
    this.consigneeSigned = false,
    this.totalPages = 1,
    this.claimedByEmail,
    this.pdfUrl,
  });

  /// Supabase UUID — primary key of the bols row.
  final String id;
  final String bolNumber;
  final String shipperName;
  final bool driverSigned;
  final bool consigneeSigned;
  final int totalPages;

  /// Email of the driver who claimed this specific BOL, or null if unclaimed.
  /// In multi-driver shipments, different drivers may claim different BOLs.
  final String? claimedByEmail;

  /// Public URL of the uploaded BOL PDF from Supabase storage (bols.pdf_url).
  /// Null for demo/mock shipments — falls back to the placeholder renderer.
  final String? pdfUrl;

  bool isMine(String currentDriverEmail) => claimedByEmail == currentDriverEmail;
  bool isClaimedByOther(String currentDriverEmail) =>
      claimedByEmail != null && claimedByEmail != currentDriverEmail;

  Bol copyWith({
    String? id,
    String? bolNumber,
    String? shipperName,
    bool? driverSigned,
    bool? consigneeSigned,
    int? totalPages,
    String? claimedByEmail,
    String? pdfUrl,
  }) {
    return Bol(
      id: id ?? this.id,
      bolNumber: bolNumber ?? this.bolNumber,
      shipperName: shipperName ?? this.shipperName,
      driverSigned: driverSigned ?? this.driverSigned,
      consigneeSigned: consigneeSigned ?? this.consigneeSigned,
      totalPages: totalPages ?? this.totalPages,
      claimedByEmail: claimedByEmail ?? this.claimedByEmail,
      pdfUrl: pdfUrl ?? this.pdfUrl,
    );
  }

  @override
  List<Object?> get props =>
      [id, bolNumber, shipperName, driverSigned, consigneeSigned, totalPages, claimedByEmail, pdfUrl];
}

class Shipment extends Equatable {
  const Shipment({
    required this.id,
    required this.shipmentNumber,
    required this.pickupLocation,
    this.bolCount = 0,
    this.stopsCount = 0,
    this.pagesCount = 0,
    this.bols = const [],
  });

  final String id;
  final String shipmentNumber;
  final String pickupLocation;
  final int bolCount;
  final int stopsCount;
  final int pagesCount;
  final List<Bol> bols;

  Shipment copyWith({
    String? id,
    String? shipmentNumber,
    String? pickupLocation,
    int? bolCount,
    int? stopsCount,
    int? pagesCount,
    List<Bol>? bols,
  }) {
    return Shipment(
      id: id ?? this.id,
      shipmentNumber: shipmentNumber ?? this.shipmentNumber,
      pickupLocation: pickupLocation ?? this.pickupLocation,
      bolCount: bolCount ?? this.bolCount,
      stopsCount: stopsCount ?? this.stopsCount,
      pagesCount: pagesCount ?? this.pagesCount,
      bols: bols ?? this.bols,
    );
  }

  @override
  List<Object?> get props => [id, shipmentNumber, pickupLocation, bolCount, stopsCount, pagesCount, bols];
}
