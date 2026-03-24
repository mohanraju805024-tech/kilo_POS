import 'package:equatable/equatable.dart';
import '../../../product/domain/entities/product.dart';

abstract class InventoryAlertState extends Equatable {
  const InventoryAlertState();

  @override
  List<Object?> get props => [];
}

class InventoryAlertInitial extends InventoryAlertState {}

class InventoryAlertLoading extends InventoryAlertState {}

class InventoryAlertLoaded extends InventoryAlertState {
  final List<Product> products;

  const InventoryAlertLoaded(this.products);

  @override
  List<Object?> get props => [products];
}

class InventoryAlertError extends InventoryAlertState {
  final String message;

  const InventoryAlertError(this.message);

  @override
  List<Object?> get props => [message];
}
