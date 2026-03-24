import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/supplier.dart';
import '../repositories/supplier_repository.dart';

class GetSuppliersUseCase implements UseCase<List<Supplier>, NoParams> {
  final SupplierRepository repository;

  GetSuppliersUseCase(this.repository);

  @override
  Future<Either<Failure, List<Supplier>>> call(NoParams params) {
    return repository.getSuppliers();
  }
}

class AddSupplierUseCase implements UseCase<void, Supplier> {
  final SupplierRepository repository;

  AddSupplierUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(Supplier params) {
    return repository.addSupplier(params);
  }
}

class UpdateSupplierUseCase implements UseCase<void, Supplier> {
  final SupplierRepository repository;

  UpdateSupplierUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(Supplier params) {
    return repository.updateSupplier(params);
  }
}

class DeleteSupplierUseCase implements UseCase<void, String> {
  final SupplierRepository repository;

  DeleteSupplierUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deleteSupplier(params);
  }
}

class UpdateSupplierCreditBalanceUseCase
    implements UseCase<void, UpdateCreditBalanceParams> {
  final SupplierRepository repository;

  UpdateSupplierCreditBalanceUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(UpdateCreditBalanceParams params) {
    return repository.updateCreditBalance(params.supplierId, params.amount);
  }
}

class UpdateCreditBalanceParams {
  final String supplierId;
  final double amount; // Positive for adding debt, negative for payments

  const UpdateCreditBalanceParams({
    required this.supplierId,
    required this.amount,
  });
}
