import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/form_field_placement_model.dart';

/// Same interaction model as [DraggableSignatureOverlay]: drag, tap to select,
/// rotate / scale handles, delete handle, long-press delete dialog.
class DraggableFormFieldOverlay extends StatefulWidget {
  const DraggableFormFieldOverlay({
    super.key,
    required this.value,
    required this.onPositionChanged,
    required this.onTransformChanged,
    required this.onDelete,
  });

  final PlacedFormValue value;
  final void Function(Offset newPosition) onPositionChanged;
  final void Function(double scale, double rotation) onTransformChanged;
  final VoidCallback onDelete;

  @override
  State<DraggableFormFieldOverlay> createState() =>
      _DraggableFormFieldOverlayState();
}

class _DraggableFormFieldOverlayState extends State<DraggableFormFieldOverlay> {
  late Offset _position;
  late double _scale;
  late double _rotation;
  bool _isSelected = false;

  static const double _handleSize = 28;
  static const double _minScale = 0.35;
  static const double _maxScale = 4.0;

  Offset? _scaleStartFocalPoint;
  double? _scaleStartScale;
  double? _rotateStartAngle;
  double? _rotateStartRotation;

  @override
  void initState() {
    super.initState();
    _position = widget.value.position;
    _scale = widget.value.scale;
    _rotation = widget.value.rotation;
  }

  @override
  void didUpdateWidget(covariant DraggableFormFieldOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value.id != widget.value.id) {
      _position = widget.value.position;
      _scale = widget.value.scale;
      _rotation = widget.value.rotation;
    } else {
      _position = widget.value.position;
      _scale = widget.value.scale;
      _rotation = widget.value.rotation;
    }
  }

  void _showDeleteDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove field'),
        content: const Text(
          'Remove this value from the document?',
        ),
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  double get _boxW => widget.value.size.width * _scale;
  double get _boxH => widget.value.size.height * _scale;

  @override
  Widget build(BuildContext context) {
    final padding = _isSelected ? _handleSize / 2 + 4 : 0.0;
    final totalW = _boxW + padding * 2 + 8;
    final totalH = _boxH + padding * 2 + 8;

    return Positioned(
      left: _position.dx - padding,
      top: _position.dy - padding,
      child: SizedBox(
        width: totalW,
        height: totalH,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: padding,
              top: padding,
              child: _buildDraggableBody(),
            ),
            if (_isSelected) ...[
              _buildRotateHandle(totalW, totalH),
              _buildScaleHandle(totalW, totalH),
              _buildDeleteHandle(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDraggableBody() {
    return GestureDetector(
      onTap: () => setState(() => _isSelected = !_isSelected),
      onLongPress: _showDeleteDialog,
      onPanUpdate: (details) {
        setState(() {
          _position = Offset(
            _position.dx + details.delta.dx,
            _position.dy + details.delta.dy,
          );
        });
      },
      onPanEnd: (_) => widget.onPositionChanged(_position),
      child: Transform.rotate(
        angle: _rotation,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: _isSelected
                  ? Colors.blue
                  : Colors.blue.withValues(alpha: 0.45),
              width: _isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          width: _boxW,
          height: _boxH,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.value.label != null) ...[
                Text(
                  widget.value.label!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.value.displayText,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A2E),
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

  Widget _buildScaleHandle(double totalW, double totalH) {
    return Positioned(
      right: 0,
      bottom: 0,
      child: GestureDetector(
        onPanStart: (details) {
          _scaleStartFocalPoint = details.globalPosition;
          _scaleStartScale = _scale;
        },
        onPanUpdate: (details) {
          if (_scaleStartFocalPoint == null || _scaleStartScale == null) return;
          final dx = details.globalPosition.dx - _scaleStartFocalPoint!.dx;
          final dy = details.globalPosition.dy - _scaleStartFocalPoint!.dy;
          final distance = (dx + dy) / 2;
          setState(() {
            _scale = (_scaleStartScale! + distance * 0.01)
                .clamp(_minScale, _maxScale);
          });
        },
        onPanEnd: (_) {
          _scaleStartFocalPoint = null;
          _scaleStartScale = null;
          widget.onTransformChanged(_scale, _rotation);
        },
        child: const _HandleDot(
          size: _handleSize,
          icon: Icons.open_in_full,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildRotateHandle(double totalW, double totalH) {
    return Positioned(
      right: 0,
      top: 0,
      child: GestureDetector(
        onPanStart: (details) {
          final center = Offset(
            _position.dx + _boxW / 2,
            _position.dy + _boxH / 2,
          );
          final angle = math.atan2(
            details.globalPosition.dy - center.dy,
            details.globalPosition.dx - center.dx,
          );
          _rotateStartAngle = angle;
          _rotateStartRotation = _rotation;
        },
        onPanUpdate: (details) {
          if (_rotateStartAngle == null || _rotateStartRotation == null) return;
          final center = Offset(
            _position.dx + _boxW / 2,
            _position.dy + _boxH / 2,
          );
          final angle = math.atan2(
            details.globalPosition.dy - center.dy,
            details.globalPosition.dx - center.dx,
          );
          setState(() {
            _rotation = _rotateStartRotation! + (angle - _rotateStartAngle!);
          });
        },
        onPanEnd: (_) {
          _rotateStartAngle = null;
          _rotateStartRotation = null;
          widget.onTransformChanged(_scale, _rotation);
        },
        child: const _HandleDot(
          size: _handleSize,
          icon: Icons.rotate_right,
          color: Colors.orange,
        ),
      ),
    );
  }

  Widget _buildDeleteHandle() {
    return Positioned(
      left: 0,
      top: 0,
      child: GestureDetector(
        onTap: _showDeleteDialog,
        child: const _HandleDot(
          size: _handleSize,
          icon: Icons.close,
          color: Colors.red,
        ),
      ),
    );
  }
}

class _HandleDot extends StatelessWidget {
  const _HandleDot({
    required this.size,
    required this.icon,
    required this.color,
  });

  final double size;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.55),
    );
  }
}
