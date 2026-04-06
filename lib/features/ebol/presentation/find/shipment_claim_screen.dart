import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/mock_find_data.dart';
import '../../domain/shipment_model.dart';
import '../bol_signing_state_provider.dart';
import '../widgets/ebol_full_page_message.dart';
import '../widgets/ebol_module_shell.dart';
import 'claimed_shipments_provider.dart';

class ShipmentClaimScreen extends ConsumerStatefulWidget {
  const ShipmentClaimScreen({
    super.key,
    required this.shipmentId,
  });

  final String shipmentId;

  @override
  ConsumerState<ShipmentClaimScreen> createState() => _ShipmentClaimScreenState();
}

class _ShipmentClaimScreenState extends ConsumerState<ShipmentClaimScreen> {
  late Shipment? _shipment;
  bool _isClaiming = false;

  @override
  void initState() {
    super.initState();
    _shipment = getShipmentById(widget.shipmentId);
    
    if (_shipment != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final notifier = ref.read(bolSigningStateProvider.notifier);
        for (final bol in _shipment!.bols) {
          notifier.initFromMock(
            bol.bolNumber,
            driverSigned: bol.driverSigned,
            consigneeSigned: bol.consigneeSigned,
          );
        }
      });
    }
  }

  Future<void> _claimAllDocuments() async {
    if (_shipment == null) return;

    setState(() => _isClaiming = true);

    await Future.delayed(const Duration(milliseconds: 500));

    ref.read(claimedShipmentsProvider.notifier).claimShipment(_shipment!);

    if (mounted) {
      setState(() => _isClaiming = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Shipment #${_shipment!.shipmentNumber} claimed successfully!'),
          backgroundColor: AppPalette.green500,
          behavior: SnackBarBehavior.floating,
        ),
      );

      context.go(AppRoutes.ebolHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_shipment == null) {
      return EbolModuleShell(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: EbolFullPageMessage(
            icon: Icons.inventory_2_outlined,
            title: 'Shipment not found',
            subtitle:
                'We could not find shipment #${widget.shipmentId}. Check the ID or open Find to search again.',
            primaryLabel: 'eBOL home',
            onPrimary: () => context.go(AppRoutes.ebolHome),
            secondaryLabel: 'Main app',
            onSecondary: () => context.go(AppRoutes.dashboard),
          ),
        ),
      );
    }

    return EbolModuleShell(
      child: Scaffold(
        backgroundColor: const Color(0xFFF2F4F7),
        appBar: _buildAppBar(),
        body: Column(
          children: [
            _buildClaimButton(),
            Expanded(
              child: _buildBolList(),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: GestureDetector(
        onTap: () => context.pop(),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.arrow_back_ios, color: AppColors.primary, size: 16),
              Text(
                'Back',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
      leadingWidth: 80,
      title: Text(
        'Shipment ID: ${_shipment!.shipmentNumber}',
        style: const TextStyle(
          color: Color(0xFF1A1A2E),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      centerTitle: true,
    );
  }

  Widget _buildClaimButton() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isClaiming ? null : _claimAllDocuments,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
          ),
          child: _isClaiming
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Claim All Documents',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBolList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _shipment!.bols.length,
      itemBuilder: (context, index) {
        return _BolClaimCard(
          bol: _shipment!.bols[index],
          onViewAndSign: () => _navigateToSigning(_shipment!.bols[index]),
        );
      },
    );
  }

  void _navigateToSigning(Bol bol) {
    context.push(
      AppRoutes.documentSigningPath(bol.bolNumber),
      extra: {
        'bolNumber': bol.bolNumber,
        'totalPages': bol.totalPages,
        'signerRole': 'driver',
        'shipmentNumber': _shipment!.id,
      },
    );
  }
}

class _BolClaimCard extends ConsumerWidget {
  const _BolClaimCard({
    required this.bol,
    required this.onViewAndSign,
  });

  final Bol bol;
  final VoidCallback onViewAndSign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signingStates = ref.watch(bolSigningStateProvider);
    final status = signingStates[bol.bolNumber] ??
        BolSigningStatus(
          driverSigned: bol.driverSigned,
          consigneeSigned: bol.consigneeSigned,
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          _buildDocumentPreview(),
          _buildSigningStatus(status),
          _buildViewSignButton(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.borderLight),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'BOL ',
                      style: TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '(BOL NUMBER)',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  bol.bolNumber,
                  style: const TextStyle(
                    color: Color(0xFF1A1A2E),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ship: ${bol.shipperName}',
                  style: const TextStyle(
                    color: Color(0xFF666666),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onViewAndSign,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('View & Sign'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'BILL OF LADING',
                        style: TextStyle(
                          color: Color(0xFF1A1A2E),
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Divider(height: 1),
                      SizedBox(height: 4),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _DocLine(),
                            SizedBox(height: 2),
                            _DocLine(),
                            SizedBox(height: 2),
                            _DocLine(),
                            SizedBox(height: 2),
                            _DocLine(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSigningStatus(BolSigningStatus status) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          _SigningStatusChip(
            label: 'Driver',
            isSigned: status.driverSigned,
          ),
          const SizedBox(width: 12),
          _SigningStatusChip(
            label: 'Consignee',
            isSigned: status.consigneeSigned,
          ),
        ],
      ),
    );
  }

  Widget _buildViewSignButton() {
    return const SizedBox.shrink();
  }
}

class _DocLine extends StatelessWidget {
  const _DocLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}

class _SigningStatusChip extends StatelessWidget {
  const _SigningStatusChip({
    required this.label,
    required this.isSigned,
  });

  final String label;
  final bool isSigned;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSigned
            ? AppPalette.green500.withValues(alpha: 0.1)
            : const Color(0xFFF7F8F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSigned ? AppPalette.green500 : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSigned ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 14,
            color: isSigned ? AppPalette.green500 : const Color(0xFF999999),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isSigned ? AppPalette.green600 : const Color(0xFF666666),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            isSigned ? 'Signed' : 'Not Signed',
            style: TextStyle(
              color: isSigned ? AppPalette.green600 : const Color(0xFF999999),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
