import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/usecases/supplier_usecases.dart';
import '../../../../core/usecase/usecase.dart';

part 'supplier_event.dart';
part 'supplier_state.dart';

class SupplierBloc extends Bloc<SupplierEvent, SupplierState> {
  final GetSuppliersUseCase getSuppliersUseCase;
  final AddSupplierUseCase addSupplierUseCase;
  final UpdateSupplierUseCase updateSupplierUseCase;
  final DeleteSupplierUseCase deleteSupplierUseCase;
  final UpdateSupplierCreditBalanceUseCase updateSupplierCreditBalanceUseCase;

  SupplierBloc({
    required this.getSuppliersUseCase,
    required this.addSupplierUseCase,
    required this.updateSupplierUseCase,
    required this.deleteSupplierUseCase,
    required this.updateSupplierCreditBalanceUseCase,
  }) : super(const SupplierState()) {
    on<LoadSuppliers>(_onLoadSuppliers);
    on<AddSupplier>(_onAddSupplier);
    on<UpdateSupplier>(_onUpdateSupplier);
    on<DeleteSupplier>(_onDeleteSupplier);
    on<SettleSupplierCredit>(_onSettleSupplierCredit);
  }

  Future<void> _onLoadSuppliers(
      LoadSuppliers event, Emitter<SupplierState> emit) async {
    try {
      emit(state.copyWith(status: SupplierStatus.loading));
      final result = await getSuppliersUseCase(NoParams());
      result.fold(
        (failure) => emit(state.copyWith(
            status: SupplierStatus.error, message: failure.message)),
        (suppliers) => emit(state.copyWith(
            status: SupplierStatus.loaded, suppliers: suppliers)),
      );
    } catch (e, stackTrace) {
      emit(state.copyWith(
          status: SupplierStatus.error, 
          message: 'Failed to load suppliers: ${e.toString()}'));
    }
  }

  Future<void> _onAddSupplier(
      AddSupplier event, Emitter<SupplierState> emit) async {
    emit(state.copyWith(status: SupplierStatus.loading));
    final result = await addSupplierUseCase(event.supplier);
    result.fold(
      (failure) => emit(state.copyWith(
          status: SupplierStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: SupplierStatus.success,
            message: 'Supplier added successfully'));
        add(LoadSuppliers());
      },
    );
  }

  Future<void> _onUpdateSupplier(
      UpdateSupplier event, Emitter<SupplierState> emit) async {
    emit(state.copyWith(status: SupplierStatus.loading));
    final result = await updateSupplierUseCase(event.supplier);
    result.fold(
      (failure) => emit(state.copyWith(
          status: SupplierStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: SupplierStatus.success,
            message: 'Supplier updated successfully'));
        add(LoadSuppliers());
      },
    );
  }

  Future<void> _onDeleteSupplier(
      DeleteSupplier event, Emitter<SupplierState> emit) async {
    emit(state.copyWith(status: SupplierStatus.loading));
    final result = await deleteSupplierUseCase(event.id);
    result.fold(
      (failure) => emit(state.copyWith(
          status: SupplierStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: SupplierStatus.success,
            message: 'Supplier deleted successfully'));
        add(LoadSuppliers());
      },
    );
  }

  Future<void> _onSettleSupplierCredit(
      SettleSupplierCredit event, Emitter<SupplierState> emit) async {
    emit(state.copyWith(status: SupplierStatus.loading));
    // Negative amount to subtract from the balance
    final result = await updateSupplierCreditBalanceUseCase(
      UpdateCreditBalanceParams(
        supplierId: event.supplierId,
        amount: -event.amount,
      ),
    );
    result.fold(
      (failure) => emit(state.copyWith(
          status: SupplierStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: SupplierStatus.success,
            message: 'Payment settled successfully'));
        add(LoadSuppliers());
      },
    );
  }
}
