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
    this.fieldKey,
    this.size = const Size(160, 72),
    this.rotation = 0.0,
    this.scale = 1.0,
  });

  final String id;
  final String completenessItemId;
  final String shipmentNumber;
  final String displayText;
  final String? label;

  /// DB column key (e.g. 'seal_number', 'arrival_time', 'package_weight').
  /// Used when persisting placed values to bols.form_data in Supabase.
  final String? fieldKey;

  Offset position;
  Size size;
  double rotation;
  double scale;
}
