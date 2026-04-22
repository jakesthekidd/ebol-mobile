import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../../features/ebol/presentation/widgets/ebol_full_page_message.dart';
import '../../features/ebol/presentation/widgets/ebol_module_shell.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/ebol/presentation/ebol_home_screen.dart';
import '../../features/ebol/presentation/shipment_detail_screen.dart';
import '../../features/ebol/presentation/signature/document_signing_screen.dart';
import '../../features/ebol/presentation/signature/signature_provider.dart';
import '../../features/ebol/presentation/find/shipment_claim_screen.dart';

part 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.ebolHome,
        name: 'ebol-home',
        builder: (context, state) => const EbolHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.shipmentDetail,
        name: 'shipment-detail',
        builder: (context, state) {
          final shipmentId = state.pathParameters['shipmentId'] ?? '';
          return ShipmentDetailScreen(shipmentId: shipmentId);
        },
      ),
      GoRoute(
        path: AppRoutes.documentSigning,
        name: 'document-signing',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          // bolId (UUID) is passed in extra; the path parameter is the
          // human-readable bolNumber used only for URL display.
          final bolId = (extra?['bolId'] as String?) ??
              state.pathParameters['bolId'] ??
              '';
          final bolNumber = (extra?['bolNumber'] as String?) ??
              state.pathParameters['bolId'] ??
              '';
          // signerRole may arrive as a SignerRole enum or as a raw String
          // (e.g. "driver" / "consignee") depending on how go_router
          // serialises the extra map — normalise both cases.
          SignerRole _parseSignerRole(dynamic value) {
            if (value is SignerRole) return value;
            if (value is String) {
              return value == 'consignee'
                  ? SignerRole.consignee
                  : SignerRole.driver;
            }
            return SignerRole.driver;
          }

          return DocumentSigningScreen(
            bolId: bolId,
            bolNumber: bolNumber,
            totalPages: extra?['totalPages'] ?? 1,
            signerRole: _parseSignerRole(extra?['signerRole']),
            shipmentNumber: extra?['shipmentNumber'] as String?,
            pdfUrl: extra?['pdfUrl'] as String?,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.claimShipment,
        name: 'claim-shipment',
        builder: (context, state) {
          final shipmentId = state.pathParameters['shipmentId'] ?? '';
          return ShipmentClaimScreen(shipmentId: shipmentId);
        },
      ),
    ],
    errorBuilder: (context, state) {
      final message = EbolFullPageMessage(
        icon: Icons.link_off_outlined,
        title: 'This screen could not be opened',
        subtitle:
            'The link may be invalid or out of date.\n${state.uri}',
        primaryLabel: 'Main app',
        onPrimary: () => context.go(AppRoutes.dashboard),
        secondaryLabel: 'eBOL home',
        onSecondary: () => context.go(AppRoutes.ebolHome),
      );
      final child = Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: message,
      );
      final useModuleChrome = state.uri.path.startsWith('/ebol');
      if (useModuleChrome) {
        return EbolModuleShell(child: child);
      }
      return child;
    },
  );
});
