import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/sale_record.dart';

abstract class SalesRepository {
  Future<Either<Failure, List<SaleRecord>>> getSales();
  Future<Either<Failure, SaleRecord>> getSaleById(String id);
  Future<Either<Failure, List<SaleRecord>>> getSalesByDateRange(DateTime start, DateTime end);
  Future<Either<Failure, void>> saveSale(SaleRecord sale);
  Future<Either<Failure, void>> updateSale(SaleRecord sale);
  Future<Either<Failure, void>> deleteSale(String id);
}
