import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/document_completeness_item.dart';
import '../document_completeness_provider.dart';
import '../document_completeness_sheet.dart';

/// Compact status chip for Option A — tap opens the document completeness sheet.
class DocumentCompletenessChip extends ConsumerWidget {
  const DocumentCompletenessChip({
    super.key,
    required this.shipmentNumber,
    this.compact = false,
  });

  final String shipmentNumber;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items =
        ref.watch(documentCompletenessProvider)[shipmentNumber] ?? const [];
    var blocking = 0;
    var optional = 0;
    for (final i in items) {
      if (i.blocking) {
        blocking++;
      } else {
        optional++;
      }
    }
    // Hide the chip entirely when there is nothing to surface.
    // "Document complete" is misleading on home-screen cards for shipments
    // whose completeness data hasn't been seeded yet (i.e. the detail screen
    // was never opened), because an empty item list also means "not loaded".
    if (blocking == 0) {
      return const SizedBox.shrink();
    }
    final summary = DocumentCompletenessSummary(
      blockingOpenCount: blocking,
      optionalOpenCount: optional,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showDocumentCompletenessSheet(
          context: context,
          shipmentNumber: shipmentNumber,
        ),
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: _backgroundColor(summary),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderColor(summary)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _icon(summary),
                size: compact ? 14 : 16,
                color: _iconColor(summary),
              ),
              SizedBox(width: compact ? 4 : 6),
              Text(
                _label(summary),
                style: TextStyle(
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w600,
                  color: _textColor(summary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _backgroundColor(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      return const Color(0xFFFFF7ED);
    }
    if (summary.hasOptionalOnly) {
      return const Color(0xFFF8FAFC);
    }
    return const Color(0xFFE5F9EA);
  }

  Color _borderColor(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      return const Color(0xFFFDBA74);
    }
    if (summary.hasOptionalOnly) {
      return const Color(0xFFE2E8F0);
    }
    return const Color(0xFF86EFAC);
  }

  Color _iconColor(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      return const Color(0xFFC2410C);
    }
    if (summary.hasOptionalOnly) {
      return const Color(0xFF64748B);
    }
    return const Color(0xFF15803D);
  }

  Color _textColor(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      return const Color(0xFF9A3412);
    }
    if (summary.hasOptionalOnly) {
      return const Color(0xFF475569);
    }
    return const Color(0xFF166534);
  }

  IconData _icon(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      return Icons.warning_amber_rounded;
    }
    if (summary.hasOptionalOnly) {
      return Icons.add_task;
    }
    return Icons.check_circle_outline;
  }

  String _label(DocumentCompletenessSummary summary) {
    if (summary.hasBlockingWork) {
      final n = summary.blockingOpenCount;
      return n == 1 ? '1 action' : '$n actions';
    }
    if (summary.hasOptionalOnly) {
      final n = summary.optionalOpenCount;
      return n == 1 ? '1 optional' : '$n optional';
    }
    return 'Document complete';
  }
}
