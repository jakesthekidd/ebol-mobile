import 'package:flutter_riverpod/flutter_riverpod.dart';

class BolSigningStatus {
  const BolSigningStatus({
    this.driverSigned = false,
    this.consigneeSigned = false,
  });

  final bool driverSigned;
  final bool consigneeSigned;

  BolSigningStatus copyWith({
    bool? driverSigned,
    bool? consigneeSigned,
  }) {
    return BolSigningStatus(
      driverSigned: driverSigned ?? this.driverSigned,
      consigneeSigned: consigneeSigned ?? this.consigneeSigned,
    );
  }
}

class BolSigningStateNotifier extends StateNotifier<Map<String, BolSigningStatus>> {
  BolSigningStateNotifier() : super({});

  BolSigningStatus statusFor(String bolNumber) =>
      state[bolNumber] ?? const BolSigningStatus();

  void markDriverSigned(String bolNumber) {
    final current = statusFor(bolNumber);
    state = {
      ...state,
      bolNumber: current.copyWith(driverSigned: true),
    };
  }

  void markConsigneeSigned(String bolNumber) {
    final current = statusFor(bolNumber);
    state = {
      ...state,
      bolNumber: current.copyWith(consigneeSigned: true),
    };
  }

  void initFromMock(String bolNumber, {required bool driverSigned, required bool consigneeSigned}) {
    if (!state.containsKey(bolNumber)) {
      state = {
        ...state,
        bolNumber: BolSigningStatus(
          driverSigned: driverSigned,
          consigneeSigned: consigneeSigned,
        ),
      };
    }
  }
}

final bolSigningStateProvider =
    StateNotifierProvider<BolSigningStateNotifier, Map<String, BolSigningStatus>>(
  (ref) => BolSigningStateNotifier(),
);
