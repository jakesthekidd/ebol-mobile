import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/document_completeness_item.dart'
    show DocumentCompletenessItem, DocumentCompletenessScope, DocumentCompletenessSource;
import '../../domain/document_completeness_query.dart';
import '../document_completeness_provider.dart';
import 'bol_form_field_provider.dart';

typedef FormFieldPickCallback = void Function(
  DocumentCompletenessItem item,
  String displayText,
);

/// Lists BOL-applicable completeness tasks; user picks one to place on the document.
Future<void> showFormFieldPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String shipmentNumber,
  required String bolNumber,
  required FormFieldPickCallback onPicked,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => _FormFieldPickerBody(
      shipmentNumber: shipmentNumber,
      bolNumber: bolNumber,
      onPicked: onPicked,
    ),
  );
}

class _FormFieldPickerBody extends ConsumerWidget {
  const _FormFieldPickerBody({
    required this.shipmentNumber,
    required this.bolNumber,
    required this.onPicked,
  });

  final String shipmentNumber;
  final String bolNumber;
  final FormFieldPickCallback onPicked;

  Future<void> _handleItemTap(
    BuildContext context,
    DocumentCompletenessItem item,
  ) async {
    String? displayText;
    if (item.source == DocumentCompletenessSource.systemProposed &&
        item.proposedValue != null &&
        item.proposedValue!.isNotEmpty) {
      displayText = item.proposedValue;
    } else {
      final controller = TextEditingController();
      displayText = await showDialog<String>(
        context: context,
        builder: (dCtx) => AlertDialog(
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
              onPressed: () => Navigator.pop(dCtx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dCtx, controller.text.trim()),
              child: const Text('Add'),
            ),
          ],
        ),
      );
    }

    if (displayText == null || displayText.isEmpty) return;
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    onPicked(item, displayText);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all =
        ref.watch(documentCompletenessProvider)[shipmentNumber] ?? const [];
    final applicable = completenessItemsApplicableToBol(all, bolNumber);
    ref.watch(bolFormFieldProvider(bolNumber));
    final remaining = applicable;
    final blocking = remaining.where((e) => e.blocking).toList();
    final optional = remaining.where((e) => !e.blocking).toList();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.35,
      maxChildSize: 0.9,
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
              'Add field to document',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A2E),
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              bolNumber,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            if (remaining.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No pending fields for this BOL. Shipment-wide items can be placed from any BOL on this shipment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
              )
            else ...[
              ...blocking.map(
                (e) => _PickerTile(
                  item: e,
                  onTap: () => _handleItemTap(context, e),
                ),
              ),
              if (blocking.isNotEmpty && optional.isNotEmpty)
                const SizedBox(height: 12),
              ...optional.map(
                (e) => _PickerTile(
                  item: e,
                  onTap: () => _handleItemTap(context, e),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.item,
    required this.onTap,
  });

  final DocumentCompletenessItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSystem = item.source == DocumentCompletenessSource.systemProposed;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  isSystem ? Icons.satellite_alt : Icons.edit_note,
                  color: const Color(0xFF2474BB),
                  size: 22,
                ),
                const SizedBox(width: 12),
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
                            ? 'Master BOL'
                            : item.bolNumber,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isSystem && item.proposedValue != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'System: ${item.proposedValue}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.add_circle_outline, color: Color(0xFF2474BB)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
