part of 'sales_history_bloc.dart';

abstract class SalesHistoryEvent extends Equatable {
  const SalesHistoryEvent();

  @override
  List<Object?> get props => [];
}

class LoadSales extends SalesHistoryEvent {}

class DeleteSaleEvent extends SalesHistoryEvent {
  final String saleId;

  const DeleteSaleEvent(this.saleId);

  @override
  List<Object?> get props => [saleId];
}

class SearchSalesEvent extends SalesHistoryEvent {
  final String query;

  const SearchSalesEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterSalesByDateEvent extends SalesHistoryEvent {
  final DateTime? startDate;
  final DateTime? endDate;

  const FilterSalesByDateEvent({this.startDate, this.endDate});

  @override
  List<Object?> get props => [startDate, endDate];
}
