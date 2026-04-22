import 'package:flutter_riverpod/flutter_riverpod.dart';

class BolSigningStatus {
  const BolSigningStatus({
    this.claimed = false,
    this.driverSigned = false,
    this.consigneeSigned = false,
  });

  /// True when the driver has claimed this BOL (either via Claim or View & Sign).
  final bool claimed;
  final bool driverSigned;
  final bool consigneeSigned;

  /// A BOL is "active" for this driver if they have claimed or signed it.
  bool get isActive => claimed || driverSigned;

  BolSigningStatus copyWith({
    bool? claimed,
    bool? driverSigned,
    bool? consigneeSigned,
  }) {
    return BolSigningStatus(
      claimed: claimed ?? this.claimed,
      driverSigned: driverSigned ?? this.driverSigned,
      consigneeSigned: consigneeSigned ?? this.consigneeSigned,
    );
  }
}

class BolSigningStateNotifier extends StateNotifier<Map<String, BolSigningStatus>> {
  BolSigningStateNotifier() : super({});

  BolSigningStatus statusFor(String bolNumber) =>
      state[bolNumber] ?? const BolSigningStatus();

  void markClaimed(String bolNumber) {
    final current = statusFor(bolNumber);
    state = {...state, bolNumber: current.copyWith(claimed: true)};
  }

  void markDriverSigned(String bolNumber) {
    final current = statusFor(bolNumber);
    // Signing implies claiming.
    state = {...state, bolNumber: current.copyWith(claimed: true, driverSigned: true)};
  }

  void markConsigneeSigned(String bolNumber) {
    final current = statusFor(bolNumber);
    state = {...state, bolNumber: current.copyWith(consigneeSigned: true)};
  }

  void initFromMock(
    String bolNumber, {
    required bool driverSigned,
    required bool consigneeSigned,
  }) {
    if (!state.containsKey(bolNumber)) {
      state = {
        ...state,
        bolNumber: BolSigningStatus(
          claimed: driverSigned, // if already driver-signed, it's claimed too
          driverSigned: driverSigned,
          consigneeSigned: consigneeSigned,
        ),
      };
    }
  }

  void reset() => state = {};
}

final bolSigningStateProvider =
    StateNotifierProvider<BolSigningStateNotifier, Map<String, BolSigningStatus>>(
  (ref) => BolSigningStateNotifier(),
);
