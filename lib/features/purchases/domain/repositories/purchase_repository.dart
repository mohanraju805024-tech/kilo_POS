import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/purchase_record.dart';

abstract class PurchaseRepository {
  Future<Either<Failure, List<PurchaseRecord>>> getPurchases();
  Future<Either<Failure, List<PurchaseRecord>>> getPurchasesByDateRange(
      DateTime from, DateTime to);
  Future<Either<Failure, PurchaseRecord>> getPurchaseById(String id);
  Future<Either<Failure, void>> savePurchase(PurchaseRecord purchase);
  Future<Either<Failure, void>> updatePurchase(PurchaseRecord purchase);
  Future<Either<Failure, void>> deletePurchase(String id);
}
