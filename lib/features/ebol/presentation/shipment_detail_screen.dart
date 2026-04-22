import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../domain/document_completeness_item.dart';
import '../domain/document_completeness_query.dart';
import '../domain/shipment_detail_model.dart';
import 'bol_signing_state_provider.dart';
import 'completed_shipments_provider.dart';
import 'document_completeness_provider.dart';
import 'shipments_provider.dart';
import 'signature/signature_provider.dart';
import 'widgets/document_completeness_chip.dart';
import 'widgets/ebol_module_shell.dart';

class ShipmentDetailScreen extends ConsumerStatefulWidget {
  const ShipmentDetailScreen({
    super.key,
    required this.shipmentId,
  });

  final String shipmentId;

  @override
  ConsumerState<ShipmentDetailScreen> createState() =>
      _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends ConsumerState<ShipmentDetailScreen> {
  ShipmentDetail? _shipment;

  /// Guard: prevents the completion sheet being queued multiple times in the
  /// same session before the user interacts with it.
  bool _completionShown = false;

  bool _isShipmentFullyComplete(
    Map<String, BolSigningStatus> signingStates,
    List<DocumentCompletenessItem> completenessItems,
  ) {
    // Guard: an empty BOL list must never be treated as complete.
    if (_shipment == null || _shipment!.bols.isEmpty) return false;
    final allSigned = _shipment!.bols.every((bol) {
      final status = signingStates[bol.bolNumber] ??
          BolSigningStatus(
            driverSigned: bol.initialDriverSigned,
            consigneeSigned: bol.initialConsigneeSigned,
          );
      // Requires BOTH driver AND consignee to have signed.
      return status.driverSigned && status.consigneeSigned;
    });
    return allSigned && completenessItems.isEmpty;
  }

  void _showCompletionSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 36, 24, 24 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFFE5F9EA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF00BF30),
                  size: 44,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Shipment Complete!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'All BOLs are signed and data is\ncollected for shipment #${widget.shipmentId}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref
                        .read(completedShipmentIdsProvider.notifier)
                        .markComplete(widget.shipmentId);
                    context.go(AppRoutes.ebolHome);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Move to Recents',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Keep in Active for now',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _loadShipmentDetail();
  }

  Future<void> _loadShipmentDetail() async {
    try {
      final detail = await ref.read(
        shipmentDetailProvider(widget.shipmentId).future,
      );
      if (!mounted) return;
      setState(() => _shipment = detail);
      final notifier = ref.read(bolSigningStateProvider.notifier);
      for (final bol in detail.bols) {
        notifier.initFromMock(
          bol.bolNumber,
          driverSigned: bol.initialDriverSigned,
          consigneeSigned: bol.initialConsigneeSigned,
        );
      }
      // Only seed completeness fields for BOLs that haven't been fully
      // signed yet — completed/consignee_signed BOLs have no pending work.
      final pendingBols = detail.bols
          .where((b) => b.status != 'completed' && b.status != 'consignee_signed')
          .toList();
      seedBolRequiredFields(
        ref.read(documentCompletenessProvider.notifier),
        widget.shipmentId,
        pendingBols.map((b) => b.bolNumber).toList(),
        arrivalTime: detail.arrivalTime,
        packageWeights: {
          for (final b in pendingBols) b.bolNumber: b.packageWeight,
        },
      );
      seedDocumentCompletenessDemo(
        ref.read(documentCompletenessProvider.notifier),
      );
    } catch (_) {
      // Detail fetch failed; screen will show a loading indicator
      // until data arrives or connection is restored.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_shipment == null) {
      return EbolModuleShell(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final signingStates = ref.watch(bolSigningStateProvider);
    final completenessItems =
        ref.watch(documentCompletenessProvider)[widget.shipmentId] ??
            const [];
    final masterBlocking = completenessMasterItems(completenessItems)
        .where((e) => e.blocking)
        .length;
    final completedIds = ref.watch(completedShipmentIdsProvider);

    // Trigger completion sheet once when the shipment first becomes fully done.
    if (_isShipmentFullyComplete(signingStates, completenessItems) &&
        !completedIds.contains(widget.shipmentId) &&
        !_completionShown) {
      _completionShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionSheet();
      });
    }

    return EbolModuleShell(
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
          ),
          leadingWidth: 56,
          title: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Shipment ID: ',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                TextSpan(
                  text: widget.shipmentId,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          centerTitle: true,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact top status row — chip only, with a brief label when
            // shipment-wide fields are pending (those can go on any BOL).
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  if (masterBlocking > 0) ...[
                    const Icon(
                      Icons.layers_outlined,
                      size: 15,
                      color: Color(0xFF1D4ED8),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Shipment-wide data fields pending',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  DocumentCompletenessChip(
                    shipmentNumber: widget.shipmentId,
                    compact: true,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: _buildStopSections(
                  completenessItems: completenessItems,
                  signingStates: signingStates,
                  shipmentId: widget.shipmentId,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStopSections({
    required List<DocumentCompletenessItem> completenessItems,
    required Map<String, BolSigningStatus> signingStates,
    required String shipmentId,
  }) {
    final orderedStopIds = <String>[];
    for (final b in _shipment!.bols) {
      if (!orderedStopIds.contains(b.stopId)) {
        orderedStopIds.add(b.stopId);
      }
    }
    final children = <Widget>[];
    for (final stopId in orderedStopIds) {
      final bolsHere =
          _shipment!.bols.where((b) => b.stopId == stopId).toList();
      final stopName = bolsHere.first.stopName;
      for (var i = 0; i < bolsHere.length; i++) {
        final bol = bolsHere[i];
        final status = signingStates[bol.bolNumber] ??
            BolSigningStatus(
              driverSigned: bol.initialDriverSigned,
              consigneeSigned: bol.initialConsigneeSigned,
            );
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BolCard(
              bol: bol,
              signingStatus: status,
              shipmentNumber: shipmentId,
              completenessItems: completenessItems,
              stopBanner: i == 0
                  ? _StopBannerInfo(
                      stopId: stopId,
                      stopName: stopName,
                    )
                  : null,
            ),
          ),
        );
      }
    }
    return children;
  }
}

class _StopBannerInfo {
  const _StopBannerInfo({
    required this.stopId,
    required this.stopName,
  });

  final String stopId;
  final String stopName;
}

/// Stop name + status tag as the top strip of the card (no gap above the BOL block).
class _StopBannerInCard extends StatelessWidget {
  const _StopBannerInCard({
    required this.stopId,
    required this.stopName,
    required this.completenessItems,
  });

  final String stopId;
  final String stopName;
  final List<DocumentCompletenessItem> completenessItems;

  @override
  Widget build(BuildContext context) {
    final blocking = stopHasOpenBlocking(completenessItems, stopId);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(
          bottom: BorderSide(color: Color(0xFFE8EEF4)),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.place_outlined, size: 18, color: Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              stopName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A2E),
              ),
            ),
          ),
          if (blocking)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFDBA74)),
              ),
              child: const Text(
                'Needs data',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF9A3412),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BolCard extends StatelessWidget {
  const _BolCard({
    required this.bol,
    required this.signingStatus,
    required this.shipmentNumber,
    required this.completenessItems,
    this.stopBanner,
  });

  final BolDetail bol;
  final BolSigningStatus signingStatus;
  final String shipmentNumber;
  final List<DocumentCompletenessItem> completenessItems;
  final _StopBannerInfo? stopBanner;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stopBanner != null)
                _StopBannerInCard(
                  stopId: stopBanner!.stopId,
                  stopName: stopBanner!.stopName,
                  completenessItems: completenessItems,
                ),
              _BolHeader(
                bol: bol,
                completenessItems: completenessItems,
                omitStopLine: stopBanner != null,
                suppressLineStatusChip: (stopBanner != null &&
                        stopHasOpenBlocking(
                          completenessItems,
                          stopBanner!.stopId,
                        )) ||
                    // Bottom banner handles this when fully signed; avoid double indicator.
                    (signingStatus.driverSigned && signingStatus.consigneeSigned),
                onDataNeededTap: () => context.push(
                  AppRoutes.documentSigningPath(bol.bolNumber),
                  extra: {
                    'bolId': bol.id,
                    'bolNumber': bol.bolNumber,
                    'totalPages': bol.pageCount,
                    'signerRole': SignerRole.driver,
                    'shipmentNumber': shipmentNumber,
                    'pdfUrl': bol.pdfUrl,
                  },
                ),
              ),
              _BolDocumentPreview(bol: bol),
              _BolSignatureStatus(
                driverSigned: signingStatus.driverSigned,
                consigneeSigned: signingStatus.consigneeSigned,
                rawBolStatus: bol.status,
              ),
              _BolActions(
                bol: bol,
                signingStatus: signingStatus,
                shipmentNumber: shipmentNumber,
                completenessItems: completenessItems,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BolHeader extends StatelessWidget {
  const _BolHeader({
    required this.bol,
    required this.completenessItems,
    this.omitStopLine = false,
    this.suppressLineStatusChip = false,
    this.onDataNeededTap,
  });

  final BolDetail bol;
  final List<DocumentCompletenessItem> completenessItems;
  final bool omitStopLine;
  final bool suppressLineStatusChip;
  final VoidCallback? onDataNeededTap;

  @override
  Widget build(BuildContext context) {
    final lineItems = completenessItems
        .where(
          (e) =>
              e.scope == DocumentCompletenessScope.bolOnly &&
              e.bolNumber == bol.bolNumber,
        )
        .toList();
    final lineBlocking = lineItems.any((e) => e.blocking);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'BOL: ',
                      style: TextStyle(
                        color: Colors.black.withValues(alpha: 0.3),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        bol.bolNumber,
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (!omitStopLine) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Stop: ',
                        style: TextStyle(
                          color: Colors.black.withValues(alpha: 0.3),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          bol.stopName,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (lineBlocking && !suppressLineStatusChip)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: GestureDetector(
                onTap: onDataNeededTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDBA74)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Data needed',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                      if (onDataNeededTap != null) ...[
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward,
                          size: 10,
                          color: Color(0xFF9A3412),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.more_vert,
              color: Color(0xFF717B8B),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}

class _BolDocumentPreview extends StatelessWidget {
  const _BolDocumentPreview({required this.bol});

  final BolDetail bol;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 184,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Card thumbnail is always the static placeholder — the real
              // PDF iframe only renders on the full signing screen.  Embedding
              // an iframe here shows Chrome's PDF toolbar and steals pointer
              // events from the card.
              const Positioned.fill(
                child: _BolDocumentPlaceholder(),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${bol.pageCount} pages',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BolDocumentPlaceholder extends StatelessWidget {
  const _BolDocumentPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAFAFA),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const Text(
            'BILL OF LADING',
            style: TextStyle(
              color: Color(0xFF333333),
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const _PlaceholderLine(width: 0.7),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.9),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.6),
                  const SizedBox(height: 12),
                  const _PlaceholderLine(width: 0.8),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.75),
                  const SizedBox(height: 6),
                  const _PlaceholderLine(width: 0.85),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: const Color(0xFFE0E0E0),
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderLine extends StatelessWidget {
  const _PlaceholderLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: width,
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFFE8E8E8),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _BolSignatureStatus extends StatelessWidget {
  const _BolSignatureStatus({
    required this.driverSigned,
    required this.consigneeSigned,
    required this.rawBolStatus,
  });

  final bool driverSigned;
  final bool consigneeSigned;

  /// Raw bols.status from DB — used to distinguish "claimed" from "pending"
  /// when the driver hasn't signed yet.
  final String rawBolStatus;

  @override
  Widget build(BuildContext context) {
    final driverClaimed =
        !driverSigned && rawBolStatus == 'claimed';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _SignatureChip(
              label: 'Driver',
              isSigned: driverSigned,
              isClaimed: driverClaimed,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _SignatureChip(
              label: 'Consignee',
              isSigned: consigneeSigned,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignatureChip extends StatelessWidget {
  const _SignatureChip({
    required this.label,
    required this.isSigned,
    this.isClaimed = false,
  });

  final String label;
  final bool isSigned;

  /// True when the driver has claimed the BOL but not yet signed it.
  final bool isClaimed;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color iconColor;
    final Color textColor;
    final IconData icon;
    final String statusLabel;

    if (isSigned) {
      bgColor = const Color(0xFFE5F9EA);
      iconColor = const Color(0xFF00BF30);
      textColor = const Color(0xFF004C13);
      icon = Icons.check_circle;
      statusLabel = 'Signed';
    } else if (isClaimed) {
      bgColor = const Color(0xFFFFF7ED);
      iconColor = const Color(0xFFD97706);
      textColor = const Color(0xFF92400E);
      icon = Icons.lock_outline;
      statusLabel = 'Claimed';
    } else {
      bgColor = const Color(0xFFF6F9FC);
      iconColor = const Color(0x80000000);
      textColor = const Color(0x80000000);
      icon = Icons.draw_outlined;
      statusLabel = 'Not Signed';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
              ),
              Text(
                statusLabel,
                style: TextStyle(
                  color: textColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BolActions extends ConsumerWidget {
  const _BolActions({
    required this.bol,
    required this.signingStatus,
    required this.shipmentNumber,
    required this.completenessItems,
  });

  final BolDetail bol;
  final BolSigningStatus signingStatus;
  final String shipmentNumber;
  final List<DocumentCompletenessItem> completenessItems;

  Future<void> _navigateToSigning(
      BuildContext context, WidgetRef ref, SignerRole role) async {
    final signed = await context.push<bool>(
      AppRoutes.documentSigningPath(bol.bolNumber),
      extra: {
        'bolId': bol.id,
        'bolNumber': bol.bolNumber,
        'totalPages': bol.pageCount,
        'signerRole': role,
        'shipmentNumber': shipmentNumber,
        'pdfUrl': bol.pdfUrl,
      },
    );
    // Bug Fix 6: after consignee signs, show a completion sheet with
    // "Done" and "View Recents" so the driver knows what to do next.
    if (signed == true &&
        role == SignerRole.consignee &&
        context.mounted) {
      await _showConsigneeSuccessSheet(context, ref);
    }
  }

  Future<void> _showConsigneeSuccessSheet(
      BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 36, 24, 24 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFE5F9EA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF00BF30),
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Consignee Signed',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'BOL ${bol.bolNumber} has been signed by the consignee.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  // Jump to Recents tab (index 2) on the eBOL home screen.
                  ref.read(ebolInitialTabProvider.notifier).state = 2;
                  context.go(AppRoutes.ebolHome);
                },
                child: const Text(
                  'View Recents',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openConsigneeSignatureSheet(
      BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        final bottom = MediaQuery.paddingOf(sheetContext).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E6EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Consignee signature',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A2E),
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                bol.bolNumber,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.draw, color: AppColors.primary),
                title: const Text(
                  'Sign on this device',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                subtitle: const Text(
                  'Open the document; add fields or sign in one flow.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _navigateToSigning(context, ref, SignerRole.consignee);
                },
              ),
              const Divider(height: 24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.send_outlined,
                    color: AppColors.primary),
                title: const Text(
                  'Send link for signature',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                subtitle: const Text(
                  'Email or text a link so the consignee signs remotely.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Send link for signature — coming soon.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (signingStatus.driverSigned && signingStatus.consigneeSigned) {
      final pendingItems =
          completenessItemsApplicableToBol(completenessItems, bol.bolNumber);
      final hasDataPending = pendingItems.isNotEmpty;

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: hasDataPending
            ? Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    const Icon(Icons.check_circle,
                        color: Color(0xFF00BF30), size: 14),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Signed · Data incomplete',
                        style: TextStyle(
                          color: Color(0xFF9A3412),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _navigateToSigning(context, ref, SignerRole.driver),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF9A3412),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Complete data',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 13),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F9EA),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle,
                        color: Color(0xFF00BF30), size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Fully Signed',
                      style: TextStyle(
                        color: Color(0xFF004C13),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          if (!signingStatus.driverSigned) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () =>
                    _navigateToSigning(context, ref, SignerRole.driver),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  elevation: 0,
                ),
                icon: const Text(
                  'Driver Sign On Device',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                label: const Icon(Icons.edit, size: 14),
              ),
            ),
          ],
          if (signingStatus.driverSigned && !signingStatus.consigneeSigned) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openConsigneeSignatureSheet(context, ref),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  elevation: 0,
                ),
                icon: const Text(
                  'Consignee signature',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                label: const Icon(Icons.how_to_reg_outlined, size: 18),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// _BolData, _ShipmentDetailData, and _getMockShipment removed.
// Data now comes from ShipmentDetail / BolDetail domain models via
// shipmentDetailProvider (Supabase).
