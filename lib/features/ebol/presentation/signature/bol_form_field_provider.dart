import 'dart:ui' show Offset;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/form_field_placement_model.dart';

/// Placed form-field values on the document, keyed by BOL (same key as signing flow).
final bolFormFieldProvider = StateNotifierProvider.family<BolFormFieldNotifier,
    BolFormFieldState, String>(
  (ref, bolNumber) => BolFormFieldNotifier(),
);

class BolFormFieldState {
  const BolFormFieldState({this.pageFormValues = const {}});

  final Map<int, List<PlacedFormValue>> pageFormValues;

  List<PlacedFormValue> valuesForPage(int page) =>
      pageFormValues[page] ?? [];

  BolFormFieldState copyWith({
    Map<int, List<PlacedFormValue>>? pageFormValues,
  }) {
    return BolFormFieldState(
      pageFormValues: pageFormValues ?? this.pageFormValues,
    );
  }
}

class BolFormFieldNotifier extends StateNotifier<BolFormFieldState> {
  BolFormFieldNotifier() : super(const BolFormFieldState());

  void placeValue(int page, PlacedFormValue value) {
    final updated = Map<int, List<PlacedFormValue>>.from(state.pageFormValues);
    updated[page] = [...(updated[page] ?? []), value];
    state = state.copyWith(pageFormValues: updated);
  }

  void updatePosition(int page, String id, Offset newPosition) {
    final updated = Map<int, List<PlacedFormValue>>.from(state.pageFormValues);
    updated[page] = (updated[page] ?? []).map((v) {
      if (v.id == id) v.position = newPosition;
      return v;
    }).toList();
    state = state.copyWith(pageFormValues: updated);
  }

  void updateTransform(int page, String id, double scale, double rotation) {
    final updated = Map<int, List<PlacedFormValue>>.from(state.pageFormValues);
    updated[page] = (updated[page] ?? []).map((v) {
      if (v.id == id) {
        v.scale = scale;
        v.rotation = rotation;
      }
      return v;
    }).toList();
    state = state.copyWith(pageFormValues: updated);
  }

  void removeValue(int page, String id) {
    final updated = Map<int, List<PlacedFormValue>>.from(state.pageFormValues);
    updated[page] = (updated[page] ?? []).where((v) => v.id != id).toList();
    state = state.copyWith(pageFormValues: updated);
  }
}
