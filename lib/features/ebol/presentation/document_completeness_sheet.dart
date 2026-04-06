import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../domain/document_completeness_item.dart';
import 'document_completeness_provider.dart';

Future<void> showDocumentCompletenessSheet({
  required BuildContext context,
  required String shipmentNumber,
  /// When true, lists pending fields only — placement happens in View & Sign.
  bool readOnly = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => _DocumentCompletenessSheetBody(
      shipmentNumber: shipmentNumber,
      readOnly: readOnly,
    ),
  );
}

class _DocumentCompletenessSheetBody extends ConsumerStatefulWidget {
  const _DocumentCompletenessSheetBody({
    required this.shipmentNumber,
    required this.readOnly,
  });

  final String shipmentNumber;
  final bool readOnly;

  @override
  ConsumerState<_DocumentCompletenessSheetBody> createState() =>
      _DocumentCompletenessSheetBodyState();
}

class _DocumentCompletenessSheetBodyState
    extends ConsumerState<_DocumentCompletenessSheetBody> {
  @override
  Widget build(BuildContext context) {
    final items = ref.watch(documentCompletenessProvider)[widget.shipmentNumber] ??
        const <DocumentCompletenessItem>[];
    final blocking = items.where((e) => e.blocking).toList();
    final optional = items.where((e) => !e.blocking).toList();

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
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
              'Document data',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A2E),
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Shipment #${widget.shipmentNumber}',
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            if (widget.readOnly && items.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Text(
                  'Open View & Sign on each BOL below, tap “Fields”, then place each value on the document where it belongs.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E40AF),
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (items.isEmpty) ...[
              const Icon(Icons.check_circle, color: Color(0xFF00BF30), size: 48),
              const SizedBox(height: 12),
              const Text(
                'All required fields are complete.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'We’ll notify you if new system data needs to be applied.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ] else ...[
              if (blocking.isNotEmpty) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Needs attention',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...blocking.map((e) => _ItemTile(
                      item: e,
                      shipmentNumber: widget.shipmentNumber,
                      readOnly: widget.readOnly,
                    )),
              ],
              if (optional.isNotEmpty) ...[
                if (blocking.isNotEmpty) const SizedBox(height: 16),
                ...optional.map((e) => _ItemTile(
                      item: e,
                      shipmentNumber: widget.shipmentNumber,
                      isOptional: true,
                      readOnly: widget.readOnly,
                    )),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile({
    required this.item,
    required this.shipmentNumber,
    this.isOptional = false,
    this.readOnly = false,
  });

  final DocumentCompletenessItem item;
  final String shipmentNumber;
  final bool isOptional;
  final bool readOnly;

  Future<void> _onApply(WidgetRef ref, BuildContext context) async {
    ref
        .read(documentCompletenessProvider.notifier)
        .removeItem(shipmentNumber, item.id);
    final remaining =
        ref.read(documentCompletenessProvider)[shipmentNumber] ?? [];
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.title} applied to ${item.bolNumber}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (remaining.isEmpty) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _onEnterManually(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: item.blocking ? 'Required value' : 'Value',
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    ref
        .read(documentCompletenessProvider.notifier)
        .removeItem(shipmentNumber, item.id);
    final remaining =
        ref.read(documentCompletenessProvider)[shipmentNumber] ?? [];
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.title} saved for ${item.bolNumber}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (remaining.isEmpty) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSystem = item.source == DocumentCompletenessSource.systemProposed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isSystem ? Icons.satellite_alt : Icons.edit_note,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.scope == DocumentCompletenessScope.shipment
                              ? 'Master BOL (all documents)'
                              : (item.bolNumber.isEmpty
                                  ? '—'
                                  : item.bolNumber),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.detail,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                          ),
                        ),
                        if (isSystem && item.proposedValue != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.borderLight,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'System: ',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Text(
                                  item.proposedValue!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (!readOnly) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: isSystem
                      ? FilledButton(
                          onPressed: () => _onApply(ref, context),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Apply to document'),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isOptional)
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(documentCompletenessProvider
                                          .notifier)
                                      .removeItem(shipmentNumber, item.id);
                                  final left = ref.read(
                                          documentCompletenessProvider)[
                                      shipmentNumber] ??
                                      [];
                                  if (left.isEmpty && context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                child: const Text('Skip'),
                              ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () => _onEnterManually(context, ref),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: Text(
                                isOptional ? 'Add' : 'Enter',
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
