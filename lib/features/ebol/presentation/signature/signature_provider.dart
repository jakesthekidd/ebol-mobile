import 'dart:ui' show Offset;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/signature_model.dart';

enum SignerRole { driver, consignee }

/// Composite key: (role, bolNumber).
/// Using a per-BOL key ensures that driver signatures placed on BOL-A are
/// never visible when opening BOL-B, and the consignee reads exactly the
/// placements for the BOL they are signing.
typedef SignatureKey = (SignerRole, String);

final signatureProvider = StateNotifierProvider.family<SignatureNotifier,
    SignatureState, SignatureKey>(
  (ref, key) => SignatureNotifier(),
);

class SignatureState {
  const SignatureState({
    this.savedSignatures = const [],
    this.pageSignatures = const {},
    this.pageDateStamps = const {},
  });

  final List<SignatureData> savedSignatures;
  final Map<int, List<PlacedSignature>> pageSignatures;
  final Map<int, List<PlacedDateStamp>> pageDateStamps;

  List<PlacedSignature> signaturesForPage(int page) =>
      pageSignatures[page] ?? [];

  List<PlacedDateStamp> dateStampsForPage(int page) =>
      pageDateStamps[page] ?? [];

  bool get hasAnyPlacements =>
      pageSignatures.values.any((list) => list.isNotEmpty);

  SignatureState copyWith({
    List<SignatureData>? savedSignatures,
    Map<int, List<PlacedSignature>>? pageSignatures,
    Map<int, List<PlacedDateStamp>>? pageDateStamps,
  }) {
    return SignatureState(
      savedSignatures: savedSignatures ?? this.savedSignatures,
      pageSignatures: pageSignatures ?? this.pageSignatures,
      pageDateStamps: pageDateStamps ?? this.pageDateStamps,
    );
  }
}

class SignatureNotifier extends StateNotifier<SignatureState> {
  SignatureNotifier() : super(const SignatureState());

  void addSavedSignature(SignatureData signature) {
    state = state.copyWith(
      savedSignatures: [...state.savedSignatures, signature],
    );
  }

  void removeSavedSignature(String id) {
    state = state.copyWith(
      savedSignatures:
          state.savedSignatures.where((s) => s.id != id).toList(),
    );
  }

  void placeSignature(int page, PlacedSignature placed) {
    final updated = Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    updated[page] = [...(updated[page] ?? []), placed];
    state = state.copyWith(pageSignatures: updated);
  }

  void updateSignaturePosition(int page, String id, Offset newPosition) {
    final updated = Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    updated[page] = (updated[page] ?? []).map((s) {
      if (s.id == id) s.position = newPosition;
      return s;
    }).toList();
    state = state.copyWith(pageSignatures: updated);
  }

  void updateSignatureTransform(
      int page, String id, double scale, double rotation) {
    final updated = Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    updated[page] = (updated[page] ?? []).map((s) {
      if (s.id == id) {
        s.scale = scale;
        s.rotation = rotation;
      }
      return s;
    }).toList();
    state = state.copyWith(pageSignatures: updated);
  }

  void removePlacedSignature(int page, String id) {
    final updated = Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    updated[page] = (updated[page] ?? []).where((s) => s.id != id).toList();
    state = state.copyWith(pageSignatures: updated);
  }

  void placeDateStamp(int page, PlacedDateStamp stamp) {
    final updated = Map<int, List<PlacedDateStamp>>.from(state.pageDateStamps);
    updated[page] = [...(updated[page] ?? []), stamp];
    state = state.copyWith(pageDateStamps: updated);
  }

  void updateDateStampPosition(int page, String id, Offset newPosition) {
    final updated = Map<int, List<PlacedDateStamp>>.from(state.pageDateStamps);
    updated[page] = (updated[page] ?? []).map((s) {
      if (s.id == id) s.position = newPosition;
      return s;
    }).toList();
    state = state.copyWith(pageDateStamps: updated);
  }

  void removeDateStamp(int page, String id) {
    final updated = Map<int, List<PlacedDateStamp>>.from(state.pageDateStamps);
    updated[page] = (updated[page] ?? []).where((s) => s.id != id).toList();
    state = state.copyWith(pageDateStamps: updated);
  }

  void applyToAllPages(int fromPage, int totalPages) {
    final sigs = state.signaturesForPage(fromPage);
    final stamps = state.dateStampsForPage(fromPage);
    if (sigs.isEmpty && stamps.isEmpty) return;

    final updatedSigs =
        Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    final updatedStamps =
        Map<int, List<PlacedDateStamp>>.from(state.pageDateStamps);

    for (int page = 1; page <= totalPages; page++) {
      if (page == fromPage) continue;
      updatedSigs[page] = sigs
          .map((s) => PlacedSignature(
                id: '${s.id}_p$page',
                signature: s.signature,
                position: s.position,
                size: s.size,
                scale: s.scale,
                rotation: s.rotation,
              ))
          .toList();
      updatedStamps[page] = stamps
          .map((s) => PlacedDateStamp(
                id: '${s.id}_p$page',
                date: s.date,
                position: s.position,
              ))
          .toList();
    }

    state = state.copyWith(
      pageSignatures: updatedSigs,
      pageDateStamps: updatedStamps,
    );
  }

  void clearPage(int page) {
    final updatedSigs =
        Map<int, List<PlacedSignature>>.from(state.pageSignatures);
    final updatedStamps =
        Map<int, List<PlacedDateStamp>>.from(state.pageDateStamps);
    updatedSigs.remove(page);
    updatedStamps.remove(page);
    state = state.copyWith(
      pageSignatures: updatedSigs,
      pageDateStamps: updatedStamps,
    );
  }
}
