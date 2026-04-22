import 'package:latlong2/latlong.dart';

import '../domain/shipment_model.dart';
import '../domain/shipper_model.dart';

// Centered on 3200 Fulton Industrial Blvd SW, Atlanta GA 30336
const kMockUserLocation = LatLng(33.7488, -84.5307);

const kMockShippers = [
  Shipper(
    id: 'shipper_1',
    name: 'UNITE PICK UP',
    address: '3200 Fulton Industrial Blvd SW, Atlanta, GA 30336',
    latitude: 33.7505,
    longitude: -84.5340,
    shipmentIds: ['12345678', '12345679', '12349999'],
  ),
  Shipper(
    id: 'shipper_2',
    name: 'JPI SHIPPER',
    address: '1234 Commerce Dr, Atlanta, GA 30336',
    latitude: 33.7460,
    longitude: -84.5250,
    shipmentIds: ['87654321', '87654322'],
  ),
  Shipper(
    id: 'shipper_3',
    name: 'ROCKY FREIGHT',
    address: '890 Fulton Industrial Ct, Atlanta, GA 30336',
    latitude: 33.7530,
    longitude: -84.5400,
    shipmentIds: ['55512399'],
  ),
  Shipper(
    id: 'shipper_4',
    name: 'MILE HIGH LOGISTICS',
    address: '456 Boulder Park Dr SW, Atlanta, GA 30336',
    latitude: 33.7440,
    longitude: -84.5370,
    shipmentIds: ['99887766', '99887767'],
  ),
];

final kMockFindShipments = <String, Shipment>{
  '12345678': const Shipment(
    id: '12345678',
    shipmentNumber: '12345678',
    pickupLocation: 'UNITE TEST PICK UP',
    bolCount: 3,
    stopsCount: 2,
    pagesCount: 5,
    bols: [
      Bol(
        id: '',
        bolNumber: 'BOL-2024-101',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
      Bol(
        id: '',
        bolNumber: 'BOL-2024-102',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
      Bol(
        id: '',
        bolNumber: 'BOL-2024-103',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 1,
      ),
    ],
  ),
  '12345679': const Shipment(
    id: '12345679',
    shipmentNumber: '12345679',
    pickupLocation: 'UNITE SECONDARY YARD',
    bolCount: 2,
    stopsCount: 1,
    pagesCount: 4,
    bols: [
      Bol(
        id: '',
        bolNumber: 'BOL-2024-201',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
      Bol(
        id: '',
        bolNumber: 'BOL-2024-202',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
    ],
  ),
  '12349999': const Shipment(
    id: '12349999',
    shipmentNumber: '12349999',
    pickupLocation: 'UNITE EAST HUB',
    bolCount: 1,
    stopsCount: 1,
    pagesCount: 3,
    bols: [
      Bol(
        id: '',
        bolNumber: 'BOL-2024-301',
        shipperName: 'UNITE PICK UP',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
    ],
  ),
  '87654321': const Shipment(
    id: '87654321',
    shipmentNumber: '87654321',
    pickupLocation: 'JPI MAIN WAREHOUSE',
    bolCount: 2,
    stopsCount: 3,
    pagesCount: 6,
    bols: [
      Bol(
        id: '',
        bolNumber: 'JPI-2024-001',
        shipperName: 'JPI SHIPPER',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
      Bol(
        id: '',
        bolNumber: 'JPI-2024-002',
        shipperName: 'JPI SHIPPER',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
    ],
  ),
  '87654322': const Shipment(
    id: '87654322',
    shipmentNumber: '87654322',
    pickupLocation: 'JPI NORTH DOCK',
    bolCount: 1,
    stopsCount: 2,
    pagesCount: 2,
    bols: [
      Bol(
        id: '',
        bolNumber: 'JPI-2024-003',
        shipperName: 'JPI SHIPPER',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
    ],
  ),
  '55512399': const Shipment(
    id: '55512399',
    shipmentNumber: '55512399',
    pickupLocation: 'ROCKY FREIGHT CENTER',
    bolCount: 4,
    stopsCount: 3,
    pagesCount: 12,
    bols: [
      Bol(
        id: '',
        bolNumber: 'RKY-2024-001',
        shipperName: 'ROCKY FREIGHT',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
      Bol(
        id: '',
        bolNumber: 'RKY-2024-002',
        shipperName: 'ROCKY FREIGHT',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
      Bol(
        id: '',
        bolNumber: 'RKY-2024-003',
        shipperName: 'ROCKY FREIGHT',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
      Bol(
        id: '',
        bolNumber: 'RKY-2024-004',
        shipperName: 'ROCKY FREIGHT',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
    ],
  ),
  '99887766': const Shipment(
    id: '99887766',
    shipmentNumber: '99887766',
    pickupLocation: 'MILE HIGH DOCK A',
    bolCount: 1,
    stopsCount: 1,
    pagesCount: 3,
    bols: [
      Bol(
        id: '',
        bolNumber: 'MHL-2024-001',
        shipperName: 'MILE HIGH LOGISTICS',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 3,
      ),
    ],
  ),
  '99887767': const Shipment(
    id: '99887767',
    shipmentNumber: '99887767',
    pickupLocation: 'MILE HIGH DOCK B',
    bolCount: 2,
    stopsCount: 2,
    pagesCount: 4,
    bols: [
      Bol(
        id: '',
        bolNumber: 'MHL-2024-002',
        shipperName: 'MILE HIGH LOGISTICS',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
      Bol(
        id: '',
        bolNumber: 'MHL-2024-003',
        shipperName: 'MILE HIGH LOGISTICS',
        driverSigned: false,
        consigneeSigned: false,
        totalPages: 2,
      ),
    ],
  ),
};

Shipper? getShipperById(String id) {
  try {
    return kMockShippers.firstWhere((s) => s.id == id);
  } catch (_) {
    return null;
  }
}

Shipment? getShipmentById(String id) {
  return kMockFindShipments[id];
}

List<Shipment> getShipmentsForShipper(Shipper shipper) {
  return shipper.shipmentIds
      .map((id) => kMockFindShipments[id])
      .whereType<Shipment>()
      .toList();
}

/// Minimum characters before a search fires. 4 covers alphanumeric prefixes
/// like "SHIP" while still preventing single-character fishing.
const kShipmentSearchMinPrefixLength = 4;

List<Shipment> searchShipments(Shipper shipper, String query) {
  final normalized = query.trim();
  if (normalized.length < kShipmentSearchMinPrefixLength) {
    return [];
  }
  return getShipmentsForShipper(shipper)
      .where((s) => s.shipmentNumber.startsWith(normalized))
      .toList();
}
