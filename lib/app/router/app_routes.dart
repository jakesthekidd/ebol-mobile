part of 'app_router.dart';

abstract class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const dashboard = '/dashboard';

  // eBOL
  static const ebolHome = '/ebol/home';
  static const shipmentDetail = '/ebol/shipment/:shipmentId';
  static const documentSigning = '/ebol/sign/:bolId';
  static const claimShipment = '/ebol/claim/:shipmentId';

  static String shipmentDetailPath(String shipmentId) =>
      '/ebol/shipment/$shipmentId';

  static String documentSigningPath(String bolId) => '/ebol/sign/$bolId';

  static String claimShipmentPath(String shipmentId) =>
      '/ebol/claim/$shipmentId';
}
