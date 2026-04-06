import 'package:equatable/equatable.dart';

class Bol extends Equatable {
  const Bol({
    required this.bolNumber,
    required this.shipperName,
    this.driverSigned = false,
    this.consigneeSigned = false,
    this.totalPages = 1,
  });

  final String bolNumber;
  final String shipperName;
  final bool driverSigned;
  final bool consigneeSigned;
  final int totalPages;

  Bol copyWith({
    String? bolNumber,
    String? shipperName,
    bool? driverSigned,
    bool? consigneeSigned,
    int? totalPages,
  }) {
    return Bol(
      bolNumber: bolNumber ?? this.bolNumber,
      shipperName: shipperName ?? this.shipperName,
      driverSigned: driverSigned ?? this.driverSigned,
      consigneeSigned: consigneeSigned ?? this.consigneeSigned,
      totalPages: totalPages ?? this.totalPages,
    );
  }

  @override
  List<Object?> get props => [bolNumber, shipperName, driverSigned, consigneeSigned, totalPages];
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
