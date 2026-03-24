part of 'purchase_history_bloc.dart';

abstract class PurchaseHistoryEvent extends Equatable {
  const PurchaseHistoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadPurchases extends PurchaseHistoryEvent {}

class FilterPurchasesByDate extends PurchaseHistoryEvent {
  final DateTime from;
  final DateTime to;

  const FilterPurchasesByDate({required this.from, required this.to});

  @override
  List<Object?> get props => [from, to];
}

class ClearDateFilter extends PurchaseHistoryEvent {}

class SelectPurchaseForEdit extends PurchaseHistoryEvent {
  final PurchaseRecord purchase;

  const SelectPurchaseForEdit(this.purchase);

  @override
  List<Object?> get props => [purchase];
}

class SavePurchase extends PurchaseHistoryEvent {
  final PurchaseRecord purchase;

  const SavePurchase(this.purchase);

  @override
  List<Object?> get props => [purchase];
}

class UpdatePurchase extends PurchaseHistoryEvent {
  final PurchaseRecord purchase;

  const UpdatePurchase(this.purchase);

  @override
  List<Object?> get props => [purchase];
}

class DeletePurchase extends PurchaseHistoryEvent {
  final String id;

  const DeletePurchase(this.id);

  @override
  List<Object?> get props => [id];
}
