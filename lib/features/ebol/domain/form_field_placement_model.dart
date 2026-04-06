import 'dart:ui' show Offset, Size;

/// A BOL form value the driver placed on the document preview (like a signature).
class PlacedFormValue {
  PlacedFormValue({
    required this.id,
    required this.completenessItemId,
    required this.shipmentNumber,
    required this.displayText,
    required this.position,
    this.label,
    this.size = const Size(160, 72),
    this.rotation = 0.0,
    this.scale = 1.0,
  });

  final String id;
  final String completenessItemId;
  final String shipmentNumber;
  final String displayText;
  final String? label;
  Offset position;
  Size size;
  double rotation;
  double scale;
}
