import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/usecases/purchase_usecases.dart';
import '../../../../core/usecase/usecase.dart';

part 'purchase_history_event.dart';
part 'purchase_history_state.dart';

class PurchaseHistoryBloc
    extends Bloc<PurchaseHistoryEvent, PurchaseHistoryState> {
  final GetPurchasesUseCase getPurchasesUseCase;
  final GetPurchasesByDateRangeUseCase getPurchasesByDateRangeUseCase;
  final SavePurchaseUseCase savePurchaseUseCase;
  final UpdatePurchaseUseCase updatePurchaseUseCase;
  final DeletePurchaseUseCase deletePurchaseUseCase;

  PurchaseHistoryBloc({
    required this.getPurchasesUseCase,
    required this.getPurchasesByDateRangeUseCase,
    required this.savePurchaseUseCase,
    required this.updatePurchaseUseCase,
    required this.deletePurchaseUseCase,
  }) : super(const PurchaseHistoryState()) {
    on<LoadPurchases>(_onLoadPurchases);
    on<FilterPurchasesByDate>(_onFilterPurchasesByDate);
    on<ClearDateFilter>(_onClearDateFilter);
    on<SelectPurchaseForEdit>(_onSelectPurchaseForEdit);
    on<SavePurchase>(_onSavePurchase);
    on<UpdatePurchase>(_onUpdatePurchase);
    on<DeletePurchase>(_onDeletePurchase);
  }

  Future<void> _onLoadPurchases(
      LoadPurchases event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(status: PurchaseHistoryStatus.loading));
    final result = await getPurchasesUseCase(NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (purchases) => emit(state.copyWith(
            status: PurchaseHistoryStatus.loaded,
            purchases: purchases,
            filteredPurchases: purchases,
          )),
    );
  }

  Future<void> _onFilterPurchasesByDate(
      FilterPurchasesByDate event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(
      status: PurchaseHistoryStatus.loading,
      fromDate: event.from,
      toDate: event.to,
    ));

    final result = await getPurchasesByDateRangeUseCase(
      DateRangeParams(from: event.from, to: event.to),
    );

    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (purchases) => emit(state.copyWith(
            status: PurchaseHistoryStatus.loaded,
            filteredPurchases: purchases,
          )),
    );
  }

  Future<void> _onClearDateFilter(
      ClearDateFilter event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(
      fromDate: null,
      toDate: null,
      status: PurchaseHistoryStatus.loading,
    ));

    final result = await getPurchasesUseCase(NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (purchases) => emit(state.copyWith(
            status: PurchaseHistoryStatus.loaded,
            purchases: purchases,
            filteredPurchases: purchases,
          )),
    );
  }

  void _onSelectPurchaseForEdit(
      SelectPurchaseForEdit event, Emitter<PurchaseHistoryState> emit) {
    emit(state.copyWith(selectedPurchase: event.purchase));
  }

  Future<void> _onSavePurchase(
      SavePurchase event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(status: PurchaseHistoryStatus.loading));
    final result = await savePurchaseUseCase(event.purchase);
    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: PurchaseHistoryStatus.success,
            message: 'Purchase saved successfully'));
        add(LoadPurchases());
      },
    );
  }

  Future<void> _onUpdatePurchase(
      UpdatePurchase event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(status: PurchaseHistoryStatus.loading));
    final result = await updatePurchaseUseCase(event.purchase);
    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: PurchaseHistoryStatus.success,
            message: 'Purchase updated successfully'));
        add(LoadPurchases());
      },
    );
  }

  Future<void> _onDeletePurchase(
      DeletePurchase event, Emitter<PurchaseHistoryState> emit) async {
    emit(state.copyWith(status: PurchaseHistoryStatus.loading));
    final result = await deletePurchaseUseCase(event.id);
    result.fold(
      (failure) => emit(state.copyWith(
          status: PurchaseHistoryStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: PurchaseHistoryStatus.success,
            message: 'Purchase deleted successfully'));
        add(LoadPurchases());
      },
    );
  }
}
