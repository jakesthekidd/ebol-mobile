import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/signature_model.dart';

class DraggableDateOverlay extends StatefulWidget {
  const DraggableDateOverlay({
    super.key,
    required this.placedStamp,
    required this.onPositionChanged,
    required this.onDelete,
  });

  final PlacedDateStamp placedStamp;
  final void Function(Offset newPosition) onPositionChanged;
  final VoidCallback onDelete;

  @override
  State<DraggableDateOverlay> createState() => _DraggableDateOverlayState();
}

class _DraggableDateOverlayState extends State<DraggableDateOverlay> {
  late Offset _position;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _position = widget.placedStamp.position;
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Date'),
        content: const Text('Remove this date stamp from the document?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onDelete();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('MM/dd/yyyy').format(widget.placedStamp.date);

    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onLongPress: _showDeleteDialog,
        onPanStart: (_) => setState(() => _isDragging = true),
        onPanUpdate: (details) {
          setState(() {
            _position = Offset(
              _position.dx + details.delta.dx,
              _position.dy + details.delta.dy,
            );
          });
        },
        onPanEnd: (_) {
          setState(() => _isDragging = false);
          widget.onPositionChanged(_position);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: _isDragging
                  ? Colors.blue
                  : Colors.blue.withValues(alpha: 0.5),
              width: _isDragging ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            formattedDate,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}
