part of 'sales_history_bloc.dart';

abstract class SalesHistoryState extends Equatable {
  const SalesHistoryState();

  @override
  List<Object?> get props => [];
}

class SalesHistoryInitial extends SalesHistoryState {}

class SalesHistoryLoading extends SalesHistoryState {}

class SalesHistoryLoaded extends SalesHistoryState {
  final List<SaleRecord> sales;
  final List<SaleRecord> filteredSales;
  final String searchQuery;

  const SalesHistoryLoaded({
    required this.sales,
    required this.filteredSales,
    this.searchQuery = '',
  });

  double get totalSales =>
      filteredSales.fold(0.0, (sum, sale) => sum + sale.total);

  @override
  List<Object?> get props => [sales, filteredSales, searchQuery];

  SalesHistoryLoaded copyWith({
    List<SaleRecord>? sales,
    List<SaleRecord>? filteredSales,
    String? searchQuery,
  }) {
    return SalesHistoryLoaded(
      sales: sales ?? this.sales,
      filteredSales: filteredSales ?? this.filteredSales,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class SalesHistoryError extends SalesHistoryState {
  final String message;

  const SalesHistoryError(this.message);

  @override
  List<Object?> get props => [message];
}

class SaleDeleted extends SalesHistoryState {}
