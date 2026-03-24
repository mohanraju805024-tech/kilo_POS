import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/sale_record.dart';
import '../repositories/sales_repository.dart';

class GetSales implements UseCase<List<SaleRecord>, NoParams> {
  final SalesRepository repository;

  GetSales(this.repository);

  @override
  Future<Either<Failure, List<SaleRecord>>> call(NoParams params) {
    return repository.getSales();
  }
}

class GetSaleById implements UseCase<SaleRecord, String> {
  final SalesRepository repository;

  GetSaleById(this.repository);

  @override
  Future<Either<Failure, SaleRecord>> call(String id) {
    return repository.getSaleById(id);
  }
}

class SaveSale implements UseCase<void, SaleRecord> {
  final SalesRepository repository;

  SaveSale(this.repository);

  @override
  Future<Either<Failure, void>> call(SaleRecord sale) {
    return repository.saveSale(sale);
  }
}

class UpdateSale implements UseCase<void, SaleRecord> {
  final SalesRepository repository;

  UpdateSale(this.repository);

  @override
  Future<Either<Failure, void>> call(SaleRecord sale) {
    return repository.updateSale(sale);
  }
}

class DeleteSale implements UseCase<void, String> {
  final SalesRepository repository;

  DeleteSale(this.repository);

  @override
  Future<Either<Failure, void>> call(String id) {
    return repository.deleteSale(id);
  }
}
