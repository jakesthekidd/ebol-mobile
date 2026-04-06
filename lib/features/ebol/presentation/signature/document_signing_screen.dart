import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/document_completeness_query.dart';
import '../../domain/form_field_placement_model.dart';
import '../../domain/signature_model.dart';
import '../bol_signing_state_provider.dart';
import '../document_completeness_provider.dart';
import 'bol_form_field_provider.dart';
import 'form_field_picker_sheet.dart';
import 'signature_provider.dart';
import 'signature_creation_drawer.dart';
import 'widgets/draggable_form_field_overlay.dart';
import 'widgets/draggable_signature_overlay.dart';
import 'widgets/draggable_date_overlay.dart';
import 'widgets/document_preview.dart';
import 'widgets/signature_thumbnail.dart';

class DocumentSigningScreen extends ConsumerStatefulWidget {
  const DocumentSigningScreen({
    super.key,
    required this.bolId,
    required this.bolNumber,
    required this.totalPages,
    required this.signerRole,
    this.shipmentNumber,
  });

  final String bolId;
  final String bolNumber;
  final int totalPages;
  final SignerRole signerRole;

  /// When set, driver can place shipment/BOL form fields on the document.
  final String? shipmentNumber;

  @override
  ConsumerState<DocumentSigningScreen> createState() =>
      _DocumentSigningScreenState();
}

class _DocumentSigningScreenState extends ConsumerState<DocumentSigningScreen> {
  int _currentPage = 1;
  final _uuid = const Uuid();
  static const _darkSurface = Color(0xFF3D3D3D);

  SignerRole get _role => widget.signerRole;

  String get _roleLabel =>
      _role == SignerRole.driver ? 'Driver' : 'Consignee';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Shipment field flow: let users add data first; signature drawer is optional (Add).
      if (widget.shipmentNumber != null) return;
      final state = ref.read(signatureProvider(_role));
      if (state.savedSignatures.isEmpty) {
        _showSignatureCreationDrawer();
      }
    });
  }

  void _showSignatureCreationDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SignatureCreationDrawer(
        onSignatureCreated: (signature) {
          ref
              .read(signatureProvider(_role).notifier)
              .addSavedSignature(signature);
        },
      ),
    );
  }

  void _placeSignature(SignatureData signature) {
    final placed = PlacedSignature(
      id: _uuid.v4(),
      signature: signature,
      position: const Offset(100, 300),
    );
    ref.read(signatureProvider(_role).notifier).placeSignature(
        _currentPage, placed);
  }

  void _placeDateStamp() {
    final stamp = PlacedDateStamp(
      id: _uuid.v4(),
      date: DateTime.now(),
      position: const Offset(100, 400),
    );
    ref.read(signatureProvider(_role).notifier).placeDateStamp(
        _currentPage, stamp);
  }

  void _applyToAllPages() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apply to All Pages'),
        content: Text(
          'This will copy all signatures and date stamps from page $_currentPage to all ${widget.totalPages} pages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ref
                  .read(signatureProvider(_role).notifier)
                  .applyToAllPages(_currentPage, widget.totalPages);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Applied to all pages'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  bool _hasPlacedFormFields() {
    final st = ref.read(bolFormFieldProvider(widget.bolNumber));
    return st.pageFormValues.values.any((list) => list.isNotEmpty);
  }

  void _confirmSigning() {
    final state = ref.read(signatureProvider(_role));
    final hasSignatures = state.hasAnyPlacements;
    final hasPlacedFields = _hasPlacedFormFields();

    if (!hasSignatures && !hasPlacedFields) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.shipmentNumber != null
                ? 'Add fields and/or a signature on the document, then tap the check.'
                : 'Please add at least one signature.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (hasSignatures) {
      final notifier = ref.read(bolSigningStateProvider.notifier);
      if (_role == SignerRole.driver) {
        notifier.markDriverSigned(widget.bolNumber);
      } else {
        notifier.markConsigneeSigned(widget.bolNumber);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasPlacedFields
                ? 'BOL ${widget.bolNumber} — data saved and $_roleLabel signed.'
                : 'BOL ${widget.bolNumber} — $_roleLabel signed successfully!',
          ),
          backgroundColor: AppPalette.green500,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Document data saved for ${widget.bolNumber}.',
          ),
          backgroundColor: AppPalette.green500,
        ),
      );
    }
    context.pop(true);
  }

  void _openFieldPicker() {
    final sn = widget.shipmentNumber;
    if (sn == null) return;
    showFormFieldPickerSheet(
      context: context,
      ref: ref,
      shipmentNumber: sn,
      bolNumber: widget.bolNumber,
      onPicked: (item, displayText) {
        final id = _uuid.v4();
        ref.read(bolFormFieldProvider(widget.bolNumber).notifier).placeValue(
              _currentPage,
              PlacedFormValue(
                id: id,
                completenessItemId: item.id,
                shipmentNumber: sn,
                displayText: displayText,
                position: const Offset(72, 220),
                label: item.title,
              ),
            );
        ref.read(documentCompletenessProvider.notifier).removeItem(sn, item.id);
        setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signatureProvider(_role));
    final pageSigs = state.signaturesForPage(_currentPage);
    final pageStamps = state.dateStampsForPage(_currentPage);

    var pendingFields = 0;
    List<PlacedFormValue> pageForm = const [];
    if (widget.shipmentNumber != null) {
      final all =
          ref.watch(documentCompletenessProvider)[widget.shipmentNumber!] ??
              const [];
      final applicable =
          completenessItemsApplicableToBol(all, widget.bolNumber);
      final formState = ref.watch(bolFormFieldProvider(widget.bolNumber));
      pendingFields = applicable.length;
      pageForm = formState.valuesForPage(_currentPage);
    }

    return Scaffold(
      backgroundColor: _darkSurface,
      appBar: AppBar(
        backgroundColor: _darkSurface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.chevron_left, color: Colors.white),
        ),
        title: Column(
          children: [
            Text(
              widget.bolNumber,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              widget.shipmentNumber != null
                  ? 'Fields & $_roleLabel signature'
                  : '$_roleLabel Signature',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          if (widget.totalPages > 1)
            TextButton(
              onPressed: _applyToAllPages,
              child: const Text(
                'Apply All',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (widget.shipmentNumber != null && pendingFields > 0)
            Material(
              color: const Color(0xFF1E3A5F),
              child: InkWell(
                onTap: _openFieldPicker,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_document,
                          color: Color(0xFF93C5FD), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pendingFields == 1
                              ? '1 field pending — tap to add on document'
                              : '$pendingFields fields pending — tap to add on document',
                          style: const TextStyle(
                            color: Color(0xFFEFF6FF),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right,
                          color: Color(0xFF93C5FD), size: 22),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                DocumentPreview(
                  pageNumber: _currentPage,
                  totalPages: widget.totalPages,
                ),
                ...pageForm.map(
                  (placed) => DraggableFormFieldOverlay(
                    key: ValueKey(placed.id),
                    value: placed,
                    onPositionChanged: (newPos) {
                      ref
                          .read(bolFormFieldProvider(widget.bolNumber).notifier)
                          .updatePosition(_currentPage, placed.id, newPos);
                    },
                    onTransformChanged: (scale, rotation) {
                      ref
                          .read(bolFormFieldProvider(widget.bolNumber).notifier)
                          .updateTransform(
                            _currentPage,
                            placed.id,
                            scale,
                            rotation,
                          );
                    },
                    onDelete: () {
                      ref
                          .read(bolFormFieldProvider(widget.bolNumber).notifier)
                          .removeValue(_currentPage, placed.id);
                      setState(() {});
                    },
                  ),
                ),
                ...pageSigs.map(
                  (placed) => DraggableSignatureOverlay(
                    key: ValueKey(placed.id),
                    placedSignature: placed,
                    onPositionChanged: (newPos) {
                      ref
                          .read(signatureProvider(_role).notifier)
                          .updateSignaturePosition(
                              _currentPage, placed.id, newPos);
                    },
                    onTransformChanged: (scale, rotation) {
                      ref
                          .read(signatureProvider(_role).notifier)
                          .updateSignatureTransform(
                              _currentPage, placed.id, scale, rotation);
                    },
                    onDelete: () {
                      ref
                          .read(signatureProvider(_role).notifier)
                          .removePlacedSignature(_currentPage, placed.id);
                    },
                  ),
                ),
                ...pageStamps.map(
                  (stamp) => DraggableDateOverlay(
                    key: ValueKey(stamp.id),
                    placedStamp: stamp,
                    onPositionChanged: (newPos) {
                      ref
                          .read(signatureProvider(_role).notifier)
                          .updateDateStampPosition(
                              _currentPage, stamp.id, newPos);
                    },
                    onDelete: () {
                      ref
                          .read(signatureProvider(_role).notifier)
                          .removeDateStamp(_currentPage, stamp.id);
                    },
                  ),
                ),
              ],
            ),
          ),
          if (widget.totalPages > 1) _buildPageNavigator(),
          _buildBottomToolbar(state),
        ],
      ),
    );
  }

  Widget _buildPageNavigator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: _darkSurface,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: _currentPage > 1
                ? () => setState(() => _currentPage--)
                : null,
            icon: Icon(
              Icons.chevron_left,
              color: _currentPage > 1 ? Colors.white : Colors.white38,
            ),
          ),
          Text(
            'Page $_currentPage / ${widget.totalPages}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          IconButton(
            onPressed: _currentPage < widget.totalPages
                ? () => setState(() => _currentPage++)
                : null,
            icon: Icon(
              Icons.chevron_right,
              color: _currentPage < widget.totalPages
                  ? Colors.white
                  : Colors.white38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomToolbar(SignatureState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: _darkSurface),
      child: SafeArea(
        child: Row(
          children: [
            _buildAddButton(),
            if (widget.shipmentNumber != null) ...[
              const SizedBox(width: 8),
              _buildFieldsButton(),
            ],
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ...state.savedSignatures.map(
                      (sig) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SignatureThumbnail(
                          signature: sig,
                          onTap: () => _placeSignature(sig),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            _buildDateButton(),
            const SizedBox(width: 12),
            _buildConfirmButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldsButton() {
    return InkWell(
      onTap: _openFieldPicker,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFF1E3A5F),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF3B82F6)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.text_fields, color: Color(0xFF93C5FD), size: 22),
            Text(
              'Fields',
              style: TextStyle(
                color: Color(0xFF93C5FD),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return InkWell(
      onTap: _showSignatureCreationDrawer,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: Colors.white, size: 24),
            Text(
              'Add',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateButton() {
    return InkWell(
      onTap: _placeDateStamp,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFF4D4D4D),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, color: Colors.white70, size: 20),
            SizedBox(height: 2),
            Text(
              'Date',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    return InkWell(
      onTap: _confirmSigning,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppPalette.green500,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.check,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }
}
