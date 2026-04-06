import 'package:equatable/equatable.dart';

/// Pickup/delivery stop on a route (mock-friendly; ties BOL lines to location context).
class Stop extends Equatable {
  const Stop({
    required this.id,
    required this.name,
    required this.sequence,
  });

  final String id;
  final String name;
  final int sequence;

  @override
  List<Object?> get props => [id, name, sequence];
}
