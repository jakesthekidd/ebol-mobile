import 'package:equatable/equatable.dart';

class Shipper extends Equatable {
  const Shipper({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.shipmentIds = const [],
  });

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final List<String> shipmentIds;

  @override
  List<Object?> get props => [id, name, address, latitude, longitude, shipmentIds];
}
