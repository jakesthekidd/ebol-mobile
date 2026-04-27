import 'dart:ui' show Offset, Size;

enum SignatureType { drawn, typed, typedValue }

class SignatureData {
  const SignatureData({
    required this.id,
    required this.type,
    required this.createdAt,
    this.typedName,
    this.typedValue,
    this.strokes = const [],
  });

  final String id;
  final SignatureType type;
  /// For [SignatureType.typed]: the signer's name rendered in script font.
  final String? typedName;
  /// For [SignatureType.typedValue]: a freeform text value placed on the document.
  final String? typedValue;
  final List<List<Offset>> strokes;
  final DateTime createdAt;

  String get displayName {
    if (type == SignatureType.typed && typedName != null) return typedName!;
    if (type == SignatureType.typedValue && typedValue != null) return typedValue!;
    return 'Signature';
  }

  /// Serializes the drawn strokes as nested arrays of {x,y} points so the
  /// signatures.stroke_data jsonb column can rehydrate them on the web portal.
  List<List<Map<String, double>>> strokesToJson() {
    return strokes
        .map((stroke) => stroke
            .map((p) => <String, double>{'x': p.dx, 'y': p.dy})
            .toList())
        .toList();
  }
}

class PlacedSignature {
  PlacedSignature({
    required this.id,
    required this.signature,
    required this.position,
    this.size = const Size(150, 60),
    this.rotation = 0.0,
    this.scale = 1.0,
  });

  final String id;
  final SignatureData signature;
  Offset position;
  Size size;
  double rotation;
  double scale;
}

class PlacedDateStamp {
  PlacedDateStamp({
    required this.id,
    required this.date,
    required this.position,
  });

  final String id;
  final DateTime date;
  Offset position;
}
