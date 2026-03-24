import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/purchase_record.dart';
import '../repositories/purchase_repository.dart';

class DateRangeParams {
  final DateTime from;
  final DateTime to;

  const DateRangeParams({required this.from, required this.to});
}

class GetPurchasesUseCase implements UseCase<List<PurchaseRecord>, NoParams> {
  final PurchaseRepository repository;

  GetPurchasesUseCase(this.repository);

  @override
  Future<Either<Failure, List<PurchaseRecord>>> call(NoParams params) {
    return repository.getPurchases();
  }
}

class GetPurchasesByDateRangeUseCase
    implements UseCase<List<PurchaseRecord>, DateRangeParams> {
  final PurchaseRepository repository;

  GetPurchasesByDateRangeUseCase(this.repository);

  @override
  Future<Either<Failure, List<PurchaseRecord>>> call(DateRangeParams params) {
    return repository.getPurchasesByDateRange(params.from, params.to);
  }
}

class GetPurchaseByIdUseCase implements UseCase<PurchaseRecord, String> {
  final PurchaseRepository repository;

  GetPurchaseByIdUseCase(this.repository);

  @override
  Future<Either<Failure, PurchaseRecord>> call(String params) {
    return repository.getPurchaseById(params);
  }
}

class SavePurchaseUseCase implements UseCase<void, PurchaseRecord> {
  final PurchaseRepository repository;

  SavePurchaseUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(PurchaseRecord params) {
    return repository.savePurchase(params);
  }
}

class UpdatePurchaseUseCase implements UseCase<void, PurchaseRecord> {
  final PurchaseRepository repository;

  UpdatePurchaseUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(PurchaseRecord params) {
    return repository.updatePurchase(params);
  }
}

class DeletePurchaseUseCase implements UseCase<void, String> {
  final PurchaseRepository repository;

  DeletePurchaseUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deletePurchase(params);
  }
}
