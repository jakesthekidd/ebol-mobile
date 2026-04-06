import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import 'bol_signing_state_provider.dart';
import 'document_completeness_provider.dart';
import 'widgets/document_completeness_chip.dart';
import 'find/claimed_shipments_provider.dart';
import 'find/find_map_widget.dart';
import 'find/shipper_bottom_sheet.dart';
import 'widgets/ebol_module_shell.dart';

// ─── Mock data ────────────────────────────────────────────────────────────────

class _BolInitialState {
  const _BolInitialState({
    required this.bolNumber,
    required this.driverSigned,
    required this.consigneeSigned,
  });

  final String bolNumber;
  final bool driverSigned;
  final bool consigneeSigned;
}

const _kActiveShipments = [
  _ShipmentData(
    shipmentNumber: '12345678',
    pickupLocation: 'UNITETEST',
    bolCount: 3,
    stopsCount: 2,
    pagesCount: 5,
    bols: [
      _BolInitialState(bolNumber: 'BOL-2024-001', driverSigned: false, consigneeSigned: false),
      _BolInitialState(bolNumber: 'BOL-2024-002', driverSigned: true, consigneeSigned: false),
      _BolInitialState(bolNumber: 'BOL-2024-003', driverSigned: true, consigneeSigned: true),
    ],
  ),
  _ShipmentData(
    shipmentNumber: '87654321',
    pickupLocation: 'CHICAGO DIST',
    bolCount: 2,
    stopsCount: 4,
    pagesCount: 8,
    bols: [
      _BolInitialState(bolNumber: 'CHI-2024-001', driverSigned: true, consigneeSigned: true),
      _BolInitialState(bolNumber: 'CHI-2024-002', driverSigned: true, consigneeSigned: false),
    ],
  ),
];

const _kRecentShipments = [
  _ShipmentData(
    shipmentNumber: '55512399',
    pickupLocation: 'DETROIT HUB',
    bolCount: 4,
    stopsCount: 3,
    pagesCount: 12,
    bols: [
      _BolInitialState(bolNumber: 'DET-2024-001', driverSigned: true, consigneeSigned: true),
      _BolInitialState(bolNumber: 'DET-2024-002', driverSigned: true, consigneeSigned: true),
      _BolInitialState(bolNumber: 'DET-2024-003', driverSigned: true, consigneeSigned: true),
      _BolInitialState(bolNumber: 'DET-2024-004', driverSigned: true, consigneeSigned: true),
    ],
  ),
  _ShipmentData(
    shipmentNumber: '99887766',
    pickupLocation: 'MEMPHIS YARD',
    bolCount: 1,
    stopsCount: 1,
    pagesCount: 3,
    bols: [
      _BolInitialState(bolNumber: 'MEM-2024-001', driverSigned: true, consigneeSigned: true),
    ],
  ),
];

// ─── Data classes ─────────────────────────────────────────────────────────────

class _ShipmentData {
  const _ShipmentData({
    required this.shipmentNumber,
    required this.pickupLocation,
    required this.bolCount,
    required this.stopsCount,
    required this.pagesCount,
    required this.bols,
  });

  final String shipmentNumber;
  final String pickupLocation;
  final int bolCount;
  final int stopsCount;
  final int pagesCount;
  final List<_BolInitialState> bols;
}

// ─── Screen ──────────────────────────────────────────────────────────────────

class EbolHomeScreen extends ConsumerStatefulWidget {
  const EbolHomeScreen({super.key});

  @override
  ConsumerState<EbolHomeScreen> createState() => _EbolHomeScreenState();
}

class _EbolHomeScreenState extends ConsumerState<EbolHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() => setState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(bolSigningStateProvider.notifier);
      for (final shipment in [..._kActiveShipments, ..._kRecentShipments]) {
        for (final bol in shipment.bols) {
          notifier.initFromMock(
            bol.bolNumber,
            driverSigned: bol.driverSigned,
            consigneeSigned: bol.consigneeSigned,
          );
        }
      }
      seedDocumentCompletenessDemo(
        ref.read(documentCompletenessProvider.notifier),
      );
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: EbolModuleShell(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: Column(
            children: [
              const _EbolHeader(),
              const SizedBox(height: 16),
              _SegmentedTabBar(
                selectedIndex: _tabController.index,
                onTabSelected: (index) => _tabController.animateTo(index),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: const [
                    _ActiveTabContent(),
                    _FindTabContent(),
                    _RecentsTabContent(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _EbolHeader extends StatelessWidget {
  const _EbolHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            'assets/images/ebol_logo.svg',
            height: 40,
          ),
          const Spacer(),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: () {},
            child: const Icon(
              CupertinoIcons.bell,
              color: AppColors.primary,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Segmented Tab Bar ────────────────────────────────────────────────────────

class _SegmentedTabBar extends StatelessWidget {
  const _SegmentedTabBar({
    required this.selectedIndex,
    required this.onTabSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  static Widget _segLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.08,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fill = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: CupertinoSlidingSegmentedControl<int>(
        groupValue: selectedIndex,
        backgroundColor: fill,
        thumbColor: CupertinoColors.white,
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        onValueChanged: (value) {
          if (value != null) onTabSelected(value);
        },
        children: {
          0: Semantics(
            label: 'Active',
            selected: selectedIndex == 0,
            button: true,
            child: _segLabel('Active'),
          ),
          1: Semantics(
            label: 'Find',
            selected: selectedIndex == 1,
            button: true,
            child: _segLabel('Find'),
          ),
          2: Semantics(
            label: 'Recents',
            selected: selectedIndex == 2,
            button: true,
            child: _segLabel('Recents'),
          ),
        },
      ),
    );
  }
}

// ─── Active Tab Content ───────────────────────────────────────────────────────

class _ActiveTabContent extends ConsumerWidget {
  const _ActiveTabContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimedShipments = ref.watch(claimedShipmentsProvider);
    
    final allShipments = [
      ...claimedShipments.map((s) => _ShipmentData(
        shipmentNumber: s.shipmentNumber,
        pickupLocation: s.pickupLocation,
        bolCount: s.bolCount,
        stopsCount: s.stopsCount,
        pagesCount: s.pagesCount,
        bols: s.bols.map((bol) => _BolInitialState(
          bolNumber: bol.bolNumber,
          driverSigned: bol.driverSigned,
          consigneeSigned: bol.consigneeSigned,
        )).toList(),
      )),
      ..._kActiveShipments,
    ];

    if (allShipments.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No active shipments',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Claim shipments from the Find tab',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: allShipments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _ShipmentCard(
            shipment: allShipments[index],
            variant: _ShipmentCardVariant.active,
          ),
        );
      },
    );
  }
}

// ─── Find Tab Content ─────────────────────────────────────────────────────────

class _FindTabContent extends StatelessWidget {
  const _FindTabContent();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _RequestEbolButton(),
          const SizedBox(height: 16),
          Expanded(
            child: FindMapWidget(
              onShipperSelected: (shipper) {
                ShipperBottomSheet.show(context, shipper);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestEbolButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        icon: const Icon(Icons.lock_outline, size: 18),
        label: const Text(
          'Request eBOL',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── Recents Tab Content ──────────────────────────────────────────────────────

class _RecentsTabContent extends StatelessWidget {
  const _RecentsTabContent();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _kRecentShipments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _ShipmentCard(
            shipment: _kRecentShipments[index],
            variant: _ShipmentCardVariant.recent,
          ),
        );
      },
    );
  }
}

// ─── Shipment Card ────────────────────────────────────────────────────────────

enum _ShipmentCardVariant { active, recent }

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({
    required this.shipment,
    this.variant = _ShipmentCardVariant.active,
  });

  final _ShipmentData shipment;
  final _ShipmentCardVariant variant;

  @override
  Widget build(BuildContext context) {
    final isRecent = variant == _ShipmentCardVariant.recent;
    return Semantics(
      label:
          'Shipment ${shipment.shipmentNumber}, ${isRecent ? 'recent' : 'active'}',
      button: true,
      child: GestureDetector(
        onTap: () {
          context.push(AppRoutes.shipmentDetailPath(shipment.shipmentNumber));
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isRecent
                  ? const Color(0xFFD1DAE3)
                  : AppColors.borderLight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isRecent ? 0.04 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeader(shipment: shipment, variant: variant),
              _CardBody(shipment: shipment),
              _CardFooter(shipment: shipment, variant: variant),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardHeader extends ConsumerWidget {
  const _CardHeader({
    required this.shipment,
    this.variant = _ShipmentCardVariant.active,
  });

  final _ShipmentData shipment;
  final _ShipmentCardVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRecent = variant == _ShipmentCardVariant.recent;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'SHIPMENT',
                      style: TextStyle(
                        color: Color(0x66000000),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    if (isRecent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: const Text(
                          'RECENT',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '#${shipment.shipmentNumber}',
                  style: TextStyle(
                    color: const Color(0xFF1A1A2E),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          DocumentCompletenessChip(
            shipmentNumber: shipment.shipmentNumber,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({required this.shipment});

  final _ShipmentData shipment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                'Pick Up: ',
                style: TextStyle(
                  color: const Color(0xFF3D3D3D).withValues(alpha: 0.6),
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                shipment.pickupLocation,
                style: const TextStyle(
                  color: Color(0xFF3D3D3D),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatChip(
                label: '${shipment.bolCount} BOLs',
                icon: Icons.description_outlined,
              ),
              const SizedBox(width: 8),
              _StatChip(
                label: '${shipment.stopsCount} Stops',
                icon: Icons.place_outlined,
              ),
              const SizedBox(width: 8),
              _StatChip(
                label: '${shipment.pagesCount} Pages',
                icon: Icons.insert_drive_file_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: const Color(0xFF64748B),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF3D3D3D),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFooter extends ConsumerWidget {
  const _CardFooter({
    required this.shipment,
    this.variant = _ShipmentCardVariant.active,
  });

  final _ShipmentData shipment;
  final _ShipmentCardVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingStates = ref.watch(bolSigningStateProvider);
    final total = shipment.bols.length;

    int driverSigned = 0;
    int consigneeSigned = 0;

    for (final bol in shipment.bols) {
      final status = signingStates[bol.bolNumber] ??
          BolSigningStatus(
            driverSigned: bol.driverSigned,
            consigneeSigned: bol.consigneeSigned,
          );
      if (status.driverSigned) driverSigned++;
      if (status.consigneeSigned) consigneeSigned++;
    }

    final isRecent = variant == _ShipmentCardVariant.recent;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isRecent ? const Color(0xFFFAFBFC) : null,
        border: Border(
          top: BorderSide(
            color: isRecent
                ? const Color(0xFFE2E8F0)
                : AppColors.borderLight,
          ),
        ),
      ),
      child: Column(
        children: [
          _SignatureProgressRow(
            label: 'Driver',
            signedCount: driverSigned,
            totalCount: total,
            muted: isRecent,
          ),
          const SizedBox(height: 12),
          _SignatureProgressRow(
            label: 'Consignee',
            signedCount: consigneeSigned,
            totalCount: total,
            muted: isRecent,
          ),
        ],
      ),
    );
  }
}

class _SignatureProgressRow extends StatelessWidget {
  const _SignatureProgressRow({
    required this.label,
    required this.signedCount,
    required this.totalCount,
    this.muted = false,
  });

  final String label;
  final int signedCount;
  final int totalCount;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0 ? signedCount / totalCount : 0.0;
    final isComplete = signedCount >= totalCount;
    final labelColor = muted
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    final trackColor =
        muted ? const Color(0xFFE8ECF0) : const Color(0xFFE2E6EB);

    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: trackColor,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: isComplete
                      ? AppPalette.green500
                      : AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 70,
          child: Text(
            '$signedCount/$totalCount signed',
            style: TextStyle(
              color: isComplete
                  ? AppPalette.green600
                  : labelColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
