part of 'detailed_purchase_history_bloc.dart';

abstract class DetailedPurchaseHistoryEvent extends Equatable {
  const DetailedPurchaseHistoryEvent();

  @override
  List<Object?> get props => [];
}

/// Event to search for purchase by invoice number or product
class SearchPurchaseEvent extends DetailedPurchaseHistoryEvent {
  final String query;

  const SearchPurchaseEvent({required this.query});

  @override
  List<Object?> get props => [query];
}

/// Event to clear the search and reset to initial state
class ClearSearchEvent extends DetailedPurchaseHistoryEvent {
  const ClearSearchEvent();
}

/// Event to initialize search with a pre-filled product query
/// Used when navigating from ProductCard with a product name/barcode
class InitializeWithProductEvent extends DetailedPurchaseHistoryEvent {
  final String productQuery;

  const InitializeWithProductEvent({required this.productQuery});

  @override
  List<Object?> get props => [productQuery];
}
