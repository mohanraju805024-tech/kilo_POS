import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/entities/product_history_item.dart';
import '../../domain/usecases/detailed_purchase_history_usecase.dart';

part 'detailed_purchase_history_event.dart';
part 'detailed_purchase_history_state.dart';

class DetailedPurchaseHistoryBloc
    extends Bloc<DetailedPurchaseHistoryEvent, DetailedPurchaseHistoryState> {
  final DetailedPurchaseHistoryUseCase searchPurchaseUseCase;

  DetailedPurchaseHistoryBloc({
    required this.searchPurchaseUseCase,
  }) : super(const DetailedPurchaseHistoryState()) {
    on<SearchPurchaseEvent>(_onSearchPurchase);
    on<ClearSearchEvent>(_onClearSearch);
    on<InitializeWithProductEvent>(_onInitializeWithProduct);
  }

  Future<void> _onSearchPurchase(
    SearchPurchaseEvent event,
    Emitter<DetailedPurchaseHistoryState> emit,
  ) async {
    if (event.query.trim().isEmpty) {
      emit(state.copyWith(
        status: DetailedPurchaseHistoryStatus.initial,
        searchQuery: '',
      ));
      return;
    }

    emit(state.copyWith(
      status: DetailedPurchaseHistoryStatus.loading,
      searchQuery: event.query,
    ));

    final result = await searchPurchaseUseCase(
      SearchPurchaseParams(query: event.query),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: DetailedPurchaseHistoryStatus.error,
        errorMessage: failure.message,
      )),
      (searchResult) {
        if (searchResult.isInvoiceFound) {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.invoiceFound,
            invoiceRecord: searchResult.invoice,
            productHistory: [],
          ));
        } else if (searchResult.isProductFound) {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.productFound,
            invoiceRecord: null,
            productHistory: searchResult.productHistory,
          ));
        } else {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.notFound,
            invoiceRecord: null,
            productHistory: [],
          ));
        }
      },
    );
  }

  void _onClearSearch(
    ClearSearchEvent event,
    Emitter<DetailedPurchaseHistoryState> emit,
  ) {
    emit(const DetailedPurchaseHistoryState());
  }

  Future<void> _onInitializeWithProduct(
    InitializeWithProductEvent event,
    Emitter<DetailedPurchaseHistoryState> emit,
  ) async {
    // First set the search query in the UI
    emit(state.copyWith(
      status: DetailedPurchaseHistoryStatus.loading,
      searchQuery: event.productQuery,
    ));

    final result = await searchPurchaseUseCase(
      SearchPurchaseParams(query: event.productQuery),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: DetailedPurchaseHistoryStatus.error,
        errorMessage: failure.message,
      )),
      (searchResult) {
        if (searchResult.isInvoiceFound) {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.invoiceFound,
            invoiceRecord: searchResult.invoice,
            productHistory: [],
          ));
        } else if (searchResult.isProductFound) {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.productFound,
            invoiceRecord: null,
            productHistory: searchResult.productHistory,
          ));
        } else {
          emit(state.copyWith(
            status: DetailedPurchaseHistoryStatus.notFound,
            invoiceRecord: null,
            productHistory: [],
          ));
        }
      },
    );
  }
}
