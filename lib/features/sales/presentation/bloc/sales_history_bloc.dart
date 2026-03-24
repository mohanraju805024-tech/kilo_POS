import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/sale_record.dart';
import '../../domain/usecases/sales_usecases.dart';

part 'sales_history_event.dart';
part 'sales_history_state.dart';

class SalesHistoryBloc extends Bloc<SalesHistoryEvent, SalesHistoryState> {
  final GetSales getSales;
  final DeleteSale deleteSale;

  SalesHistoryBloc({
    required this.getSales,
    required this.deleteSale,
  }) : super(SalesHistoryInitial()) {
    on<LoadSales>(_onLoadSales);
    on<DeleteSaleEvent>(_onDeleteSale);
    on<SearchSalesEvent>(_onSearchSales);
    on<FilterSalesByDateEvent>(_onFilterSalesByDate);
  }

  Future<void> _onLoadSales(LoadSales event, Emitter<SalesHistoryState> emit) async {
    emit(SalesHistoryLoading());
    final result = await getSales(NoParams());
    result.fold(
      (failure) => emit(SalesHistoryError(failure.message)),
      (sales) => emit(SalesHistoryLoaded(sales: sales, filteredSales: sales)),
    );
  }

  Future<void> _onDeleteSale(DeleteSaleEvent event, Emitter<SalesHistoryState> emit) async {
    final result = await deleteSale(event.saleId);
    await result.fold(
      (failure) async => emit(SalesHistoryError(failure.message)),
      (_) async {
        emit(SaleDeleted());
        add(LoadSales());
      },
    );
  }

  void _onSearchSales(SearchSalesEvent event, Emitter<SalesHistoryState> emit) {
    final currentState = state;
    if (currentState is SalesHistoryLoaded) {
      final query = event.query.toLowerCase();
      if (query.isEmpty) {
        emit(currentState.copyWith(
          filteredSales: currentState.sales,
          searchQuery: '',
        ));
      } else {
        final filtered = currentState.sales.where((sale) {
          final customerName = sale.customerName?.toLowerCase() ?? '';
          final customerPhone = sale.customerPhone?.toLowerCase() ?? '';
          final id = sale.id.toLowerCase();
          return customerName.contains(query) ||
              customerPhone.contains(query) ||
              id.contains(query);
        }).toList();
        emit(currentState.copyWith(
          filteredSales: filtered,
          searchQuery: query,
        ));
      }
    }
  }

  void _onFilterSalesByDate(FilterSalesByDateEvent event, Emitter<SalesHistoryState> emit) {
    final currentState = state;
    if (currentState is SalesHistoryLoaded) {
      if (event.startDate == null && event.endDate == null) {
        emit(currentState.copyWith(filteredSales: currentState.sales));
      } else {
        final start = event.startDate ?? DateTime(2000);
        final end = event.endDate ?? DateTime.now().add(const Duration(days: 365));
        
        final filtered = currentState.sales.where((sale) {
          return sale.dateTime.isAfter(start.subtract(const Duration(days: 1))) &&
              sale.dateTime.isBefore(end.add(const Duration(days: 1)));
        }).toList();
        emit(currentState.copyWith(filteredSales: filtered));
      }
    }
  }
}
