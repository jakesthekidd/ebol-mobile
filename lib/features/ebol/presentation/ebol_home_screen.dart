import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../domain/shipment_model.dart';
import 'bol_signing_state_provider.dart';
import 'document_completeness_provider.dart';
import 'widgets/document_completeness_chip.dart';
import 'completed_shipments_provider.dart';
import 'find/claimed_shipments_provider.dart';
import 'find/find_map_widget.dart';
import 'find/request_ebol_sheet.dart';
import 'find/shipper_bottom_sheet.dart';
import 'shipments_provider.dart';
import 'widgets/ebol_module_shell.dart';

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
      seedDocumentCompletenessDemo(
        ref.read(documentCompletenessProvider.notifier),
      );
      // Jump to tab requested by another screen (e.g. consignee success sheet).
      final requestedTab = ref.read(ebolInitialTabProvider);
      if (requestedTab != 0) {
        _tabController.animateTo(requestedTab);
        ref.read(ebolInitialTabProvider.notifier).state = 0;
      }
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

class _EbolHeader extends ConsumerWidget {
  const _EbolHeader();

  void _showDemoResetDialog(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Demo'),
        content: const Text(
          'Clear all claimed shipments and signing state so the demo can be run again from scratch?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(claimedShipmentsProvider.notifier).reset();
              ref.read(completedShipmentIdsProvider.notifier).reset();
              ref.read(bolSigningStateProvider.notifier).reset();
              ref.invalidate(activeShipmentsProvider);
              ref.invalidate(recentShipmentsProvider);
              // Reset demo shipment in DB so claim flow can run again.
              ref
                  .read(shipmentsRepositoryProvider)
                  .resetShipmentBolsForDemo('12345678')
                  .catchError((_) {});
              Navigator.pop(ctx);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            offset: const Offset(0, 1),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onLongPress: () => _showDemoResetDialog(context, ref),
            child: SvgPicture.asset(
              'assets/images/ebol_logo.svg',
              height: 44,
            ),
          ),
          const Spacer(),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: () {},
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                CupertinoIcons.bell,
                color: AppColors.primary,
                size: 20,
              ),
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

  static const _tabs = ['Active', 'Find', 'Recents'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.borderLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.black.withOpacity(0.07),
            width: 1,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Guard: LayoutBuilder can receive unbounded width during the first
            // layout pass on web; clamp so AnimatedPositioned never gets infinity.
            final availableWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width - 32; // 16px padding each side
            final pillWidth = availableWidth / _tabs.length;
            return Stack(
              children: [
                // Animated sliding pill
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  left: pillWidth * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: pillWidth,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
                // Tab labels (sit above the pill)
                Row(
                  children: List.generate(_tabs.length, (i) {
                    final isSelected = i == selectedIndex;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => onTabSelected(i),
                        behavior: HitTestBehavior.opaque,
                        child: Semantics(
                          label: _tabs[i],
                          selected: isSelected,
                          button: true,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.textPrimaryLight
                                    : AppColors.textSecondaryLight,
                                letterSpacing: -0.1,
                              ),
                              child: Text(_tabs[i]),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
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
    final completedIds = ref.watch(completedShipmentIdsProvider);
    final liveShipments = ref.watch(activeShipmentsProvider).valueOrNull ?? [];
    final signingStates = ref.watch(bolSigningStateProvider);

    // Only surface DB-sourced in_transit shipments if the driver has
    // at least one claimed/signed BOL on that shipment.
    final filteredLive = liveShipments.where((s) => s.bols.any((b) {
      final st = signingStates[b.bolNumber] ??
          BolSigningStatus(
              driverSigned: b.driverSigned, consigneeSigned: b.consigneeSigned);
      return st.isActive;
    }));

    final seen = <String>{};
    final allShipments = [...claimedShipments, ...filteredLive]
        .where((s) => seen.add(s.id))
        .where((s) => !completedIds.contains(s.shipmentNumber))
        // Bug Fix 1: hide shipments where every BOL has been fully signed by
        // both driver AND consignee — they belong in Recents, not Active.
        .where((s) => !s.bols.every((b) {
              final st = signingStates[b.bolNumber] ??
                  BolSigningStatus(
                      driverSigned: b.driverSigned,
                      consigneeSigned: b.consigneeSigned);
              return st.driverSigned && st.consigneeSigned;
            }))
        .toList();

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
      child: ElevatedButton(
        onPressed: () => RequestEbolSheet.show(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0E2E4B),
          foregroundColor: const Color(0xFFE9F1F8),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'Request eBOL',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            SizedBox(width: 8),
            Icon(Icons.mark_email_unread_outlined, size: 16),
          ],
        ),
      ),
    );
  }
}

// ─── Recents Tab Content ──────────────────────────────────────────────────────

class _RecentsTabContent extends ConsumerWidget {
  const _RecentsTabContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimedShipments = ref.watch(claimedShipmentsProvider);
    final completedIds = ref.watch(completedShipmentIdsProvider);
    final liveRecent = ref.watch(recentShipmentsProvider).valueOrNull ?? [];

    final completedClaimed = claimedShipments
        .where((s) => completedIds.contains(s.shipmentNumber));

    final seen = <String>{};
    final allRecents = [...completedClaimed, ...liveRecent]
        .where((s) => seen.add(s.id))
        .toList();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: allRecents.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _ShipmentCard(
            shipment: allRecents[index],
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

  final Shipment shipment;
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
              _CardBody(shipment: shipment, variant: variant),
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

  final Shipment shipment;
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

class _CardBody extends ConsumerWidget {
  const _CardBody({required this.shipment, this.variant = _ShipmentCardVariant.active});

  final Shipment shipment;
  final _ShipmentCardVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingStates = ref.watch(bolSigningStateProvider);
    final isActive = variant == _ShipmentCardVariant.active;

    final claimedCount = isActive
        ? shipment.bols.where((b) {
            final st = signingStates[b.bolNumber] ??
                BolSigningStatus(
                    driverSigned: b.driverSigned,
                    consigneeSigned: b.consigneeSigned);
            return st.isActive;
          }).length
        : shipment.bolCount;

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
                label: isActive
                    ? '$claimedCount/${shipment.bolCount} BOLs'
                    : '${shipment.bolCount} BOLs',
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

  final Shipment shipment;
  final _ShipmentCardVariant variant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingStates = ref.watch(bolSigningStateProvider);
    final isRecent = variant == _ShipmentCardVariant.recent;

    // In the Active tab, scope progress to claimed/signed BOLs only so the
    // denominator reflects what this driver is responsible for.
    final relevantBols = isRecent
        ? shipment.bols
        : shipment.bols.where((b) {
            final st = signingStates[b.bolNumber] ??
                BolSigningStatus(
                    driverSigned: b.driverSigned,
                    consigneeSigned: b.consigneeSigned);
            return st.isActive;
          }).toList();

    final total = relevantBols.isEmpty ? shipment.bols.length : relevantBols.length;

    int driverSigned = 0;
    int consigneeSigned = 0;

    for (final bol in relevantBols.isEmpty ? shipment.bols : relevantBols) {
      final status = signingStates[bol.bolNumber] ??
          BolSigningStatus(
            driverSigned: bol.driverSigned,
            consigneeSigned: bol.consigneeSigned,
          );
      if (status.driverSigned) driverSigned++;
      if (status.consigneeSigned) consigneeSigned++;
    }

    // Unclaimed count for the escape hatch (active variant only).
    final unclaimedCount = isRecent
        ? 0
        : shipment.bols.where((b) {
            final st = signingStates[b.bolNumber] ??
                BolSigningStatus(
                    driverSigned: b.driverSigned,
                    consigneeSigned: b.consigneeSigned);
            return !st.isActive;
          }).length;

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
          // ── Escape hatch ─────────────────────────────────────────────
          if (unclaimedCount > 0) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () =>
                  context.push(AppRoutes.claimShipmentPath(shipment.id)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 13,
                    color: const Color(0xFF94A3B8),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$unclaimedCount unclaimed BOL${unclaimedCount > 1 ? 's' : ''} · Claim more',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
