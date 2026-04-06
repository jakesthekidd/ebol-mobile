import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../domain/document_completeness_item.dart';
import '../domain/document_completeness_query.dart';
import 'bol_signing_state_provider.dart';
import 'document_completeness_provider.dart';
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
  late final _ShipmentDetailData _shipment;

  @override
  void initState() {
    super.initState();
    _shipment = _getMockShipment(widget.shipmentId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(bolSigningStateProvider.notifier);
      for (final bol in _shipment.bols) {
        notifier.initFromMock(
          bol.bolNumber,
          driverSigned: bol.initialDriverSigned,
          consigneeSigned: bol.initialConsigneeSigned,
        );
      }
      seedDocumentCompletenessDemo(
        ref.read(documentCompletenessProvider.notifier),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final signingStates = ref.watch(bolSigningStateProvider);
    final completenessItems =
        ref.watch(documentCompletenessProvider)[widget.shipmentId] ??
            const [];
    final masterBlocking = completenessMasterItems(completenessItems)
        .where((e) => e.blocking)
        .length;
    final anyBlockingFields =
        completenessItems.where((e) => e.blocking).isNotEmpty;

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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: masterBlocking > 0
                ? Material(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.layers_outlined,
                            size: 20,
                            color: Color(0xFF1D4ED8),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              masterBlocking == 1
                                  ? 'Shipment-wide field: open View & Sign on any BOL, then Fields.'
                                  : '$masterBlocking shipment-wide fields: View & Sign → Fields.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E3A8A),
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DocumentCompletenessChip(
                            shipmentNumber: widget.shipmentId,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: anyBlockingFields
                            ? Text(
                                'Finish line fields in View & Sign (Fields).',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  color: Colors.black.withValues(alpha: 0.55),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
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
    for (final b in _shipment.bols) {
      if (!orderedStopIds.contains(b.stopId)) {
        orderedStopIds.add(b.stopId);
      }
    }
    final children = <Widget>[];
    for (final stopId in orderedStopIds) {
      final bolsHere =
          _shipment.bols.where((b) => b.stopId == stopId).toList();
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

  final _BolData bol;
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
                suppressLineStatusChip: stopBanner != null &&
                    stopHasOpenBlocking(
                      completenessItems,
                      stopBanner!.stopId,
                    ),
              ),
              _BolDocumentPreview(bol: bol),
              _BolSignatureStatus(
                driverSigned: signingStatus.driverSigned,
                consigneeSigned: signingStatus.consigneeSigned,
              ),
              _BolActions(
                bol: bol,
                signingStatus: signingStatus,
                shipmentNumber: shipmentNumber,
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
  });

  final _BolData bol;
  final List<DocumentCompletenessItem> completenessItems;
  final bool omitStopLine;
  final bool suppressLineStatusChip;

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
                    Text(
                      bol.bolNumber,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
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
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: const Text(
                  'Data needed',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF9A3412),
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

  final _BolData bol;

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
          child: Stack(
            children: [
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
  });

  final bool driverSigned;
  final bool consigneeSigned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _SignatureChip(
              label: 'Driver',
              isSigned: driverSigned,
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
  });

  final String label;
  final bool isSigned;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isSigned ? const Color(0xFFE5F9EA) : const Color(0xFFF6F9FC);
    final iconColor =
        isSigned ? const Color(0xFF00BF30) : const Color(0x80000000);
    final textColor =
        isSigned ? const Color(0xFF004C13) : const Color(0x80000000);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            isSigned ? Icons.check_circle : Icons.draw_outlined,
            size: 17,
            color: iconColor,
          ),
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
                isSigned ? 'Signed' : 'Not Signed',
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

class _BolActions extends StatelessWidget {
  const _BolActions({
    required this.bol,
    required this.signingStatus,
    required this.shipmentNumber,
  });

  final _BolData bol;
  final BolSigningStatus signingStatus;
  final String shipmentNumber;

  void _navigateToSigning(BuildContext context, SignerRole role) {
    context.push(
      AppRoutes.documentSigningPath(bol.bolNumber),
      extra: {
        'bolNumber': bol.bolNumber,
        'totalPages': bol.pageCount,
        'signerRole': role,
        'shipmentNumber': shipmentNumber,
      },
    );
  }

  Future<void> _openConsigneeSignatureSheet(BuildContext context) async {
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
                  _navigateToSigning(context, SignerRole.consignee);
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
  Widget build(BuildContext context) {
    if (signingStatus.driverSigned && signingStatus.consigneeSigned) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFE5F9EA),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: Color(0xFF00BF30), size: 16),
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
                    _navigateToSigning(context, SignerRole.driver),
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
                onPressed: () => _openConsigneeSignatureSheet(context),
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

// Data classes

class _BolData {
  const _BolData({
    required this.bolNumber,
    required this.stopId,
    required this.stopName,
    required this.pageCount,
    required this.initialDriverSigned,
    required this.initialConsigneeSigned,
  });

  final String bolNumber;
  final String stopId;
  final String stopName;
  final int pageCount;
  final bool initialDriverSigned;
  final bool initialConsigneeSigned;
}

class _ShipmentDetailData {
  const _ShipmentDetailData({
    required this.shipmentId,
    required this.bols,
  });

  final String shipmentId;
  final List<_BolData> bols;
}

_ShipmentDetailData _getMockShipment(String shipmentId) {
  final mockShipments = {
    '12345678': const _ShipmentDetailData(
      shipmentId: '12345678',
      bols: [
        _BolData(
          bolNumber: 'BOL-2024-001',
          stopId: 'stop_1',
          stopName: 'UNITETEST Warehouse',
          pageCount: 3,
          initialDriverSigned: false,
          initialConsigneeSigned: false,
        ),
        _BolData(
          bolNumber: 'BOL-2024-002',
          stopId: 'stop_2',
          stopName: 'Chicago Distribution',
          pageCount: 2,
          initialDriverSigned: true,
          initialConsigneeSigned: false,
        ),
        _BolData(
          bolNumber: 'BOL-2024-003',
          stopId: 'stop_3',
          stopName: 'Detroit Hub',
          pageCount: 4,
          initialDriverSigned: true,
          initialConsigneeSigned: true,
        ),
      ],
    ),
    '87654321': const _ShipmentDetailData(
      shipmentId: '87654321',
      bols: [
        _BolData(
          bolNumber: 'CHI-2024-001',
          stopId: 'chi_1',
          stopName: 'Chicago Distribution',
          pageCount: 2,
          initialDriverSigned: true,
          initialConsigneeSigned: true,
        ),
        _BolData(
          bolNumber: 'CHI-2024-002',
          stopId: 'chi_2',
          stopName: 'Memphis Yard',
          pageCount: 1,
          initialDriverSigned: true,
          initialConsigneeSigned: false,
        ),
      ],
    ),
  };

  return mockShipments[shipmentId] ??
      _ShipmentDetailData(
        shipmentId: shipmentId,
        bols: const [
          _BolData(
            bolNumber: 'UNKNOWN',
            stopId: 'unknown',
            stopName: 'Unknown Stop',
            pageCount: 1,
            initialDriverSigned: false,
            initialConsigneeSigned: false,
          ),
        ],
      );
}
