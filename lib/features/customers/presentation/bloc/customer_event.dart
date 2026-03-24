import 'package:equatable/equatable.dart';

abstract class CustomerEvent extends Equatable {
  const CustomerEvent();

  @override
  List<Object?> get props => [];
}

class LoadCustomersEvent extends CustomerEvent {}

class AddCustomerEvent extends CustomerEvent {
  final String name;
  final String phone;
  final String? email;
  final String? address;

  const AddCustomerEvent({
    required this.name,
    required this.phone,
    this.email,
    this.address,
  });

  @override
  List<Object?> get props => [name, phone, email, address];
}

class UpdateCustomerEvent extends CustomerEvent {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? address;
  final double balance;

  const UpdateCustomerEvent({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.address,
    this.balance = 0.0,
  });

  @override
  List<Object?> get props => [id, name, phone, email, address, balance];
}

class DeleteCustomerEvent extends CustomerEvent {
  final String id;

  const DeleteCustomerEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class SearchCustomersEvent extends CustomerEvent {
  final String query;

  const SearchCustomersEvent(this.query);

  @override
  List<Object?> get props => [query];
}
