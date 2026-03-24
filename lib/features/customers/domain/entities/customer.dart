import 'package:equatable/equatable.dart';

class Customer extends Equatable {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final double creditBalance; // Outstanding credit balance (amount customer owes)
  final DateTime? dueReminderDate; // Due date for credit reminder

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.creditBalance = 0.0,
    this.dueReminderDate,
  });

  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? address,
    double? creditBalance,
    DateTime? dueReminderDate,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      creditBalance: creditBalance ?? this.creditBalance,
      dueReminderDate: dueReminderDate ?? this.dueReminderDate,
    );
  }

  @override
  List<Object?> get props => [id, name, phone, email, address, creditBalance, dueReminderDate];
}
