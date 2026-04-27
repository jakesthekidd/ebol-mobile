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
import '../shipments_provider.dart';
import 'bol_form_field_provider.dart';
import 'form_field_picker_sheet.dart';
import 'signature_provider.dart';
import 'draw_signature_screen.dart';
import 'type_signature_screen.dart';
import 'type_value_screen.dart';
import 'signature_creation_drawer.dart';
import 'widgets/draggable_form_field_overlay.dart';
import 'widgets/draggable_signature_overlay.dart';
import 'widgets/draggable_date_overlay.dart';
import 'widgets/document_preview.dart';
import 'widgets/signature_renderer.dart';
import 'widgets/signature_thumbnail.dart';

class DocumentSigningScreen extends ConsumerStatefulWidget {
  const DocumentSigningScreen({
    super.key,
    required this.bolId,
    required this.bolNumber,
    required this.totalPages,
    required this.signerRole,
    this.shipmentNumber,
    this.pdfUrl,
  });

  final String bolId;
  final String bolNumber;
  final int totalPages;
  final SignerRole signerRole;

  /// When set, driver can place shipment/BOL form fields on the document.
  final String? shipmentNumber;

  /// Public URL of the uploaded BOL PDF. When non-null, the real document is
  /// rendered; otherwise the synthetic placeholder is shown.
  final String? pdfUrl;

  @override
  ConsumerState<DocumentSigningScreen> createState() =>
      _DocumentSigningScreenState();
}

class _DocumentSigningScreenState extends ConsumerState<DocumentSigningScreen> {
  int _currentPage = 1;
  final _uuid = const Uuid();
  static const _darkSurface = Color(0xFF3D3D3D);

  /// Key on the document preview Stack so we can read its rendered size at
  /// confirm-time and convert pixel placements to percentages for the DB.
  final GlobalKey _documentAreaKey = GlobalKey();

  /// True while a sub-screen (Draw / TypeSignature / TypeValue) is on top.
  /// On Flutter Web, HtmlElementView iframes stay in the DOM when a new route
  /// is pushed and can cover Flutter canvas widgets (drawing area, previews).
  /// We remove the DocumentPreview from the tree while the sub-screen is active
  /// so the iframe is fully destroyed, then restore it when the user returns.
  bool _subScreenActive = false;

  SignerRole get _role => widget.signerRole;

  /// Composite key used to scope this BOL's signature state — ensures
  /// signatures placed on one BOL never appear when signing a different BOL.
  SignatureKey get _sigKey => (_role, widget.bolNumber);

  String get _roleLabel =>
      _role == SignerRole.driver ? 'Driver' : 'Consignee';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(signatureProvider(_sigKey));

      // Exception 1: signature already saved in palette — don't interrupt.
      if (state.savedSignatures.isNotEmpty) return;

      // Exception 2: driver has a placed signature but still has fields to
      // complete — let them finish the data before revisiting the drawer.
      if (_role == SignerRole.driver &&
          state.hasAnyPlacements &&
          widget.shipmentNumber != null) {
        final all =
            ref.read(documentCompletenessProvider)[widget.shipmentNumber!] ??
                const [];
        final applicable =
            completenessItemsApplicableToBol(all, widget.bolNumber);
        if (applicable.isNotEmpty) return;
      }

      // All other cases: open the drawer immediately.
      _showSignatureCreationDrawer();
    });
  }

  void _showSignatureCreationDrawer() {
    // Capture the screen's context BEFORE showing the sheet.
    // The drawer calls our callbacks AFTER it has already popped itself, so
    // the navigation must happen from this stable outer context — never from
    // the bottom sheet's own context (which is gone by then).
    final outerContext = context;

    void onSignatureCreated(SignatureData signature) {
      ref.read(signatureProvider(_sigKey).notifier).addSavedSignature(signature);
    }

    void pushScreen(Widget screen) {
      if (!mounted) return;
      // Remove the PDF iframe from the DOM before the sub-screen renders.
      // On Flutter Web, HtmlElementView elements sit above Flutter's canvas
      // in z-order and will block the drawing canvas / font preview area.
      //
      // This runs synchronously in the same onTap handler chain as the
      // drawer's Navigator.pop — Flutter batches pop + setState + push in
      // one frame, matching the proven pattern from the original code.
      setState(() => _subScreenActive = true);
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen))
          .then((_) {
        if (mounted) setState(() => _subScreenActive = false);
      });
    }

    showModalBottomSheet<void>(
      context: outerContext,
      backgroundColor: _darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SignatureCreationDrawer(
        onSignatureCreated: onSignatureCreated,
        onDrawTapped: () => pushScreen(
          DrawSignatureScreen(onSignatureCreated: onSignatureCreated),
        ),
        onTypeSignatureTapped: () => pushScreen(
          TypeSignatureScreen(onSignatureCreated: onSignatureCreated),
        ),
        onTypeValueTapped: () => pushScreen(
          TypeValueScreen(onValueCreated: onSignatureCreated),
        ),
      ),
    );
  }

  void _placeSignature(SignatureData signature) {
    final placed = PlacedSignature(
      id: _uuid.v4(),
      signature: signature,
      position: const Offset(100, 300),
    );
    ref.read(signatureProvider(_sigKey).notifier).placeSignature(
        _currentPage, placed);
  }

  void _placeDateStamp() {
    final stamp = PlacedDateStamp(
      id: _uuid.v4(),
      date: DateTime.now(),
      position: const Offset(100, 400),
    );
    ref.read(signatureProvider(_sigKey).notifier).placeDateStamp(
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
                  .read(signatureProvider(_sigKey).notifier)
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

  String _formatStampDate(DateTime d) {
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$mm/$dd/${d.year}';
  }

  bool _hasPlacedFormFields() {
    final st = ref.read(bolFormFieldProvider(widget.bolNumber));
    return st.pageFormValues.values.any((list) => list.isNotEmpty);
  }

  void _confirmSigning() {
    final state = ref.read(signatureProvider(_sigKey));
    final hasSignatures = state.hasAnyPlacements;
    final hasPlacedFields = _hasPlacedFormFields();

    if (!hasSignatures && !hasPlacedFields) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.shipmentNumber != null && _role == SignerRole.driver
                ? 'Add fields and/or a signature on the document, then tap the check.'
                : 'Please add at least one signature.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (hasSignatures) {
      // ── 1. Update local in-memory state immediately (optimistic) ──
      final notifier = ref.read(bolSigningStateProvider.notifier);
      if (_role == SignerRole.driver) {
        notifier.markDriverSigned(widget.bolNumber);
      } else {
        notifier.markConsigneeSigned(widget.bolNumber);
      }

      // ── 2. Capture everything needed BEFORE pop — widget is disposed after ──
      final repo = ref.read(shipmentsRepositoryProvider);
      final bolId = widget.bolId;       // UUID — uniquely identifies this BOL row
      final bolNumber = widget.bolNumber; // human-readable label (for snackbar only)
      final role = _role;
      final roleStr = role == SignerRole.driver ? 'driver' : 'consignee';

      // Capture the rendered document area's size NOW so we can convert
      // pixel-space placements to percentages for portable rendering.
      final renderBox =
          _documentAreaKey.currentContext?.findRenderObject() as RenderBox?;
      final viewportSize = renderBox?.size ?? const Size(400, 600);

      // Snapshot all signature placements (state.pageSignatures is mutable).
      final pageSignatures = <int, List<PlacedSignature>>{};
      state.pageSignatures.forEach((page, list) {
        pageSignatures[page] = List<PlacedSignature>.from(list);
      });

      // Snapshot date stamps for persistence (saved via form_data jsonb).
      final pageDateStamps = <int, List<PlacedDateStamp>>{};
      state.pageDateStamps.forEach((page, list) {
        pageDateStamps[page] = List<PlacedDateStamp>.from(list);
      });

      // Collect form-field values + positions now, while Riverpod is still live.
      // Web portal uses the percentage coordinates to render overlays.
      final formData = <String, dynamic>{};
      if (role == SignerRole.driver) {
        final formState = ref.read(bolFormFieldProvider(bolNumber));
        formState.pageFormValues.forEach((page, entries) {
          for (final v in entries) {
            final key = (v.fieldKey != null && v.fieldKey!.isNotEmpty)
                ? v.fieldKey!
                : 'field_${v.id}';
            final renderedW = v.size.width * v.scale;
            final renderedH = v.size.height * v.scale;
            formData[key] = {
              'value': v.displayText,
              'label': v.label,
              'page': page,
              'x_pct': (v.position.dx / viewportSize.width) * 100.0,
              'y_pct': (v.position.dy / viewportSize.height) * 100.0,
              'width_pct': (renderedW / viewportSize.width) * 100.0,
              'height_pct': (renderedH / viewportSize.height) * 100.0,
              'rotation': v.rotation,
            };
          }
        });
        // Fold date stamps into the same blob so the portal renders them
        // alongside form fields without needing a separate table.
        pageDateStamps.forEach((page, stamps) {
          for (final s in stamps) {
            formData['__date_stamp_${s.id}'] = {
              'value': _formatStampDate(s.date),
              'label': 'Date',
              'page': page,
              'x_pct': (s.position.dx / viewportSize.width) * 100.0,
              'y_pct': (s.position.dy / viewportSize.height) * 100.0,
              'width_pct': 18.0,
              'height_pct': 4.0,
              'rotation': 0.0,
              'is_date_stamp': true,
            };
          }
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasPlacedFields
                ? 'BOL $bolNumber — data saved and $_roleLabel signed.'
                : 'BOL $bolNumber — $_roleLabel signed successfully!',
          ),
          backgroundColor: AppPalette.green500,
        ),
      );
      context.pop(true);

      // ── 3. Fire-and-forget writes after pop (widget scope is gone) ──
      // Use bolId (UUID) so the UPDATE targets exactly one row — bol_number is
      // not unique across shipments.
      // Derive a signer_name: use the first typed-signature name we find,
      // else fall back to the role label so the NOT NULL constraint is met.
      String? typedName;
      for (final list in pageSignatures.values) {
        for (final p in list) {
          if (p.signature.type == SignatureType.typed &&
              p.signature.typedName != null &&
              p.signature.typedName!.isNotEmpty) {
            typedName = p.signature.typedName;
            break;
          }
        }
        if (typedName != null) break;
      }
      final signerName = typedName ?? _roleLabel;

      repo
          .saveSignaturePlacements(
        bolId: bolId,
        signerRole: roleStr,
        pageSignatures: pageSignatures,
        viewportSize: viewportSize,
        signerName: signerName,
      )
          .catchError((e) {
        debugPrint('[eBOL] Failed to persist $roleStr placements for $bolNumber: $e');
      });

      if (role == SignerRole.driver) {
        repo.markBolDriverSigned(bolId).catchError((e) {
          debugPrint('[eBOL] Failed to persist driver signature for $bolNumber: $e');
        });
        if (formData.isNotEmpty) {
          repo.saveFormFieldData(bolId, formData).catchError((e) {
            debugPrint('[eBOL] Failed to persist form field data for $bolNumber: $e');
          });
        }
      } else {
        repo.markBolConsigneeSigned(bolId).catchError((e) {
          debugPrint('[eBOL] Failed to persist consignee signature for $bolNumber: $e');
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Document data saved for ${widget.bolNumber}.'),
          backgroundColor: AppPalette.green500,
        ),
      );
      context.pop(true);
    }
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
                fieldKey: item.fieldKey,
              ),
            );
        ref.read(documentCompletenessProvider.notifier).removeItem(sn, item.id);
        setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signatureProvider(_sigKey));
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
              widget.shipmentNumber != null && _role == SignerRole.driver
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
          if (widget.shipmentNumber != null &&
              pendingFields > 0 &&
              _role == SignerRole.driver)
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
              key: _documentAreaKey,
              children: [
                // On Flutter Web, HtmlElementView iframes persist in the DOM
                // even when a new route is on top and their z-index beats the
                // Flutter canvas.  We conditionally remove the widget entirely
                // (not just hide it) while a sub-screen is active so the iframe
                // is fully destroyed and cannot interfere with drawing/previews.
                if (!_subScreenActive)
                  DocumentPreview(
                    pageNumber: _currentPage,
                    totalPages: widget.totalPages,
                    pdfUrl: widget.pdfUrl,
                  )
                else
                  const Positioned.fill(
                    child: ColoredBox(color: _darkSurface),
                  ),
                // ── Read-only driver signature layer for consignee ──
                // Driver's placed signatures are shown as static, non-interactive
                // overlays so the consignee can see them before signing.
                // NOTE: DraggableSignatureOverlay returns Positioned as its root,
                // so we cannot wrap it in IgnorePointer (that breaks the
                // Stack→Positioned ancestry). Render a minimal static overlay instead.
                if (_role == SignerRole.consignee)
                  ...ref
                      .watch(signatureProvider((SignerRole.driver, widget.bolNumber)))
                      .signaturesForPage(_currentPage)
                      .map(
                        (placed) => Positioned(
                          key: ValueKey('driver_ro_${placed.id}'),
                          left: placed.position.dx,
                          top: placed.position.dy,
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: placed.rotation,
                              child: SizedBox(
                                width: placed.size.width * placed.scale,
                                height: placed.size.height * placed.scale,
                                child: SignatureRenderer(
                                  signature: placed.signature,
                                ),
                              ),
                            ),
                          ),
                        ),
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
                          .read(signatureProvider(_sigKey).notifier)
                          .updateSignaturePosition(
                              _currentPage, placed.id, newPos);
                    },
                    onTransformChanged: (scale, rotation) {
                      ref
                          .read(signatureProvider(_sigKey).notifier)
                          .updateSignatureTransform(
                              _currentPage, placed.id, scale, rotation);
                    },
                    onDelete: () {
                      ref
                          .read(signatureProvider(_sigKey).notifier)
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
                          .read(signatureProvider(_sigKey).notifier)
                          .updateDateStampPosition(
                              _currentPage, stamp.id, newPos);
                    },
                    onDelete: () {
                      ref
                          .read(signatureProvider(_sigKey).notifier)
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
            if (widget.shipmentNumber != null &&
                _role == SignerRole.driver) ...[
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
