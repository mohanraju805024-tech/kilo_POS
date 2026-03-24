import 'package:equatable/equatable.dart';

class Supplier extends Equatable {
  final String id;
  final String name;
  final double outstandingBalance; // Outstanding credit balance (amount supplier owes)

  const Supplier({
    required this.id,
    required this.name,
    this.outstandingBalance = 0.0,
  });

  Supplier copyWith({
    String? id,
    String? name,
    double? outstandingBalance,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
    );
  }

  @override
  List<Object> get props => [id, name, outstandingBalance];
}
