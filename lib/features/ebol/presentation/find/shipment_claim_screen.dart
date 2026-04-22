import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/shipment_model.dart';
import '../bol_signing_state_provider.dart';
import '../shipments_provider.dart';
import '../widgets/ebol_full_page_message.dart';
import '../widgets/ebol_module_shell.dart';
import 'claimed_shipments_provider.dart';

class ShipmentClaimScreen extends ConsumerStatefulWidget {
  const ShipmentClaimScreen({super.key, required this.shipmentId});
  final String shipmentId;

  @override
  ConsumerState<ShipmentClaimScreen> createState() => _ShipmentClaimScreenState();
}

class _ShipmentClaimScreenState extends ConsumerState<ShipmentClaimScreen> {
  Shipment? _shipment;
  bool _loading = true;

  String get _currentDriverEmail =>
      Supabase.instance.client.auth.currentUser?.email ?? 'driver@demo.com';

  @override
  void initState() {
    super.initState();
    _loadShipment();
  }

  Future<void> _loadShipment() async {
    try {
      final shipment = await ref.read(shipmentByIdProvider(widget.shipmentId).future);
      if (!mounted) return;
      setState(() { _shipment = shipment; _loading = false; });
      if (shipment != null) {
        final notifier = ref.read(bolSigningStateProvider.notifier);
        for (final bol in shipment.bols) {
          notifier.initFromMock(bol.bolNumber,
              driverSigned: bol.driverSigned, consigneeSigned: bol.consigneeSigned);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Actions ─────────────────────────────────────────────────────────────────

  void _claimBol(Bol bol) {
    ref.read(bolSigningStateProvider.notifier).markClaimed(bol.bolNumber);
    ref.read(claimedShipmentsProvider.notifier).claimShipment(_shipment!);
    // Persist to Supabase in background.
    ref.read(shipmentsRepositoryProvider)
        .claimBols([bol.bolNumber], _currentDriverEmail)
        .catchError((e) => debugPrint('[eBOL] claimBol DB error: $e'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${bol.bolNumber} claimed.'),
        backgroundColor: AppPalette.green500,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _claimAllBols() {
    for (final bol in _shipment!.bols) {
      ref.read(bolSigningStateProvider.notifier).markClaimed(bol.bolNumber);
    }
    ref.read(claimedShipmentsProvider.notifier).claimShipment(_shipment!);
    ref.read(shipmentsRepositoryProvider)
        .claimBols(_shipment!.bols.map((b) => b.bolNumber).toList(), _currentDriverEmail)
        .catchError((e) => debugPrint('[eBOL] claimAll DB error: $e'));
    context.go(AppRoutes.ebolHome);
  }

  Future<void> _navigateToSigning(Bol bol) async {
    final signed = await context.push<bool>(
      AppRoutes.documentSigningPath(bol.bolNumber),
      extra: {
        'bolId': bol.id,
        'bolNumber': bol.bolNumber,
        'totalPages': bol.totalPages,
        'signerRole': 'driver',
        'shipmentNumber': _shipment!.id,
        'pdfUrl': bol.pdfUrl,
      },
    );
    // Auto-claim the shipment when the driver confirms a signature.
    if (signed == true && mounted) {
      ref.read(claimedShipmentsProvider.notifier).claimShipment(_shipment!);
      // DB: claimBols is a no-op if already claimed; fires before markBolDriverSigned.
      ref.read(shipmentsRepositoryProvider)
          .claimBols([bol.bolNumber], _currentDriverEmail)
          .catchError((e) => debugPrint('[eBOL] autoClaimOnSign DB error: $e'));
    }
  }

  void _navigateToView(Bol bol) {
    context.push(
      AppRoutes.documentSigningPath(bol.bolNumber),
      extra: {
        'bolId': bol.id,
        'bolNumber': bol.bolNumber,
        'totalPages': bol.totalPages,
        'signerRole': 'driver',
        'shipmentNumber': null,
        'viewOnly': true,
        'pdfUrl': bol.pdfUrl,
      },
    );
  }

  // ── Bottom sheet ─────────────────────────────────────────────────────────────

  void _showBolOptions(Bol bol, BolSigningStatus status) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BolOptionsSheet(
        bol: bol,
        status: status,
        onClaim: status.isActive
            ? null
            : () {
                Navigator.pop(context);
                _claimBol(bol);
              },
        onViewAndSign: () {
          Navigator.pop(context);
          _navigateToSigning(bol);
        },
        onView: () {
          Navigator.pop(context);
          _navigateToView(bol);
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return EbolModuleShell(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_shipment == null) {
      return EbolModuleShell(
        child: Scaffold(
          backgroundColor: AppColors.backgroundLight,
          body: EbolFullPageMessage(
            icon: Icons.inventory_2_outlined,
            title: 'Shipment not found',
            subtitle: 'We could not find shipment #${widget.shipmentId}.',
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
            _buildClaimAllButton(),
            Expanded(child: _buildBolList()),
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
          child: Row(children: [
            Icon(Icons.arrow_back_ios, color: AppColors.primary, size: 16),
            Text('Back', style: TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
      leadingWidth: 80,
      title: Text(
        'Shipment #${_shipment!.shipmentNumber}',
        style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.w600),
      ),
      centerTitle: true,
    );
  }

  Widget _buildClaimAllButton() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _claimAllBols,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: const Text('Claim All Documents',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _buildBolList() {
    final signingStates = ref.watch(bolSigningStateProvider);
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _shipment!.bols.length,
      itemBuilder: (context, index) {
        final bol = _shipment!.bols[index];
        final status = signingStates[bol.bolNumber] ??
            BolSigningStatus(driverSigned: bol.driverSigned, consigneeSigned: bol.consigneeSigned);
        return _BolCard(
          bol: bol,
          status: status,
          onTap: () => _showBolOptions(bol, status),
        );
      },
    );
  }
}

// ─── BOL Options Bottom Sheet ────────────────────────────────────────────────

class _BolOptionsSheet extends StatelessWidget {
  const _BolOptionsSheet({
    required this.bol,
    required this.status,
    required this.onClaim,
    required this.onViewAndSign,
    required this.onView,
  });

  final Bol bol;
  final BolSigningStatus status;
  final VoidCallback? onClaim;
  final VoidCallback onViewAndSign;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              bol.bolNumber,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
            ),
            Text(
              'Ship: ${bol.shipperName}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
            const SizedBox(height: 20),
            _OptionTile(
              icon: Icons.assignment_turned_in_outlined,
              title: 'Claim Document',
              subtitle: status.isActive
                  ? status.driverSigned ? 'Already signed' : 'Already claimed'
                  : 'Claim this BOL — it will appear in your Active shipments',
              color: AppColors.primary,
              enabled: !status.isActive,
              onTap: onClaim ?? () {},
            ),
            const SizedBox(height: 12),
            _OptionTile(
              icon: Icons.edit_outlined,
              title: 'View & Sign',
              subtitle: 'Open the document and add your signature. Signing automatically claims it.',
              color: AppColors.primary,
              enabled: true,
              onTap: onViewAndSign,
            ),
            const SizedBox(height: 12),
            _OptionTile(
              icon: Icons.visibility_outlined,
              title: 'View',
              subtitle: 'View the document without making any changes.',
              color: const Color(0xFF64748B),
              enabled: true,
              onTap: onView,
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600,
                            color: enabled ? const Color(0xFF1A1A2E) : const Color(0xFF94A3B8))),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: enabled ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── BOL Card ────────────────────────────────────────────────────────────────

class _BolCard extends StatelessWidget {
  const _BolCard({required this.bol, required this.status, required this.onTap});

  final Bol bol;
  final BolSigningStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: status.driverSigned
                ? AppPalette.green500.withValues(alpha: 0.4)
                : status.claimed
                    ? AppColors.primary.withValues(alpha: 0.3)
                    : AppColors.borderLight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8, offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BOL NUMBER',
                      style: TextStyle(color: Color(0xFF666666), fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.4),
                    ),
                    const SizedBox(height: 4),
                    Text(bol.bolNumber,
                        style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Ship: ${bol.shipperName}',
                        style: const TextStyle(color: Color(0xFF666666), fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _StatusBadge(status: status),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final BolSigningStatus status;

  @override
  Widget build(BuildContext context) {
    if (status.consigneeSigned) {
      return _badge('Consignee Signed', AppPalette.green500, AppPalette.green600, Icons.how_to_reg);
    }
    if (status.driverSigned) {
      return _badge('Driver Signed', AppPalette.green500, AppPalette.green600, Icons.check_circle);
    }
    if (status.claimed) {
      return _badge('Claimed', AppColors.primary, AppColors.primary, Icons.assignment_turned_in_outlined);
    }
    return _badge('Pending', const Color(0xFF94A3B8), const Color(0xFF64748B), Icons.radio_button_unchecked);
  }

  Widget _badge(String label, Color bg, Color fg, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bg.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }
}
