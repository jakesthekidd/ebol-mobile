import 'dart:ui' show Offset, Size;

enum SignatureType { drawn, typed }

class SignatureData {
  const SignatureData({
    required this.id,
    required this.type,
    required this.createdAt,
    this.typedName,
    this.strokes = const [],
  });

  final String id;
  final SignatureType type;
  final String? typedName;
  final List<List<Offset>> strokes;
  final DateTime createdAt;

  String get displayName {
    if (type == SignatureType.typed && typedName != null) {
      return typedName!;
    }
    return 'Signature';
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
