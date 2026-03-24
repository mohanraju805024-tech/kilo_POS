import 'package:hive/hive.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/sale_record.dart';
import '../../domain/repositories/sales_repository.dart';
import '../models/sale_record_model.dart';

class SalesRepositoryImpl implements SalesRepository {
  final Box<SaleRecordModel> _salesBox;

  SalesRepositoryImpl(this._salesBox);

  SaleRecord _modelToEntity(SaleRecordModel model) {
    return SaleRecord(
      id: model.id,
      dateTime: model.dateTime,
      items: model.items.map((item) => SaleItem(
        productId: item.productId,
        productName: item.productName,
        price: item.price,
        quantity: item.quantity,
        total: item.total,
      )).toList(),
      subtotal: model.subtotal,
      total: model.total,
      customerName: model.customerName,
      customerPhone: model.customerPhone,
      paymentMethod: model.paymentMethod,
      notes: model.notes,
    );
  }

  SaleRecordModel _entityToModel(SaleRecord entity) {
    return SaleRecordModel(
      id: entity.id,
      dateTime: entity.dateTime,
      items: entity.items.map((item) => SaleItemModel(
        productId: item.productId,
        productName: item.productName,
        price: item.price,
        quantity: item.quantity,
        total: item.total,
      )).toList(),
      subtotal: entity.subtotal,
      total: entity.total,
      customerName: entity.customerName,
      customerPhone: entity.customerPhone,
      paymentMethod: entity.paymentMethod,
      notes: entity.notes,
    );
  }

  @override
  Future<Either<Failure, List<SaleRecord>>> getSales() async {
    try {
      final sales = _salesBox.values.map(_modelToEntity).toList();
      // Sort by date descending (newest first)
      sales.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return Right(sales);
    } catch (e) {
      return Left(DatabaseFailure('Failed to get sales: $e'));
    }
  }

  @override
  Future<Either<Failure, SaleRecord>> getSaleById(String id) async {
    try {
      final model = _salesBox.get(id);
      if (model == null) {
        return Left(DatabaseFailure('Sale not found'));
      }
      return Right(_modelToEntity(model));
    } catch (e) {
      return Left(DatabaseFailure('Failed to get sale: $e'));
    }
  }

  @override
  Future<Either<Failure, List<SaleRecord>>> getSalesByDateRange(DateTime start, DateTime end) async {
    try {
      final sales = _salesBox.values
          .where((sale) => sale.dateTime.isAfter(start) && sale.dateTime.isBefore(end))
          .map(_modelToEntity)
          .toList();
      sales.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return Right(sales);
    } catch (e) {
      return Left(DatabaseFailure('Failed to get sales by date range: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> saveSale(SaleRecord sale) async {
    try {
      final model = _entityToModel(sale);
      await _salesBox.put(sale.id, model);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure('Failed to save sale: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> updateSale(SaleRecord sale) async {
    try {
      final model = _entityToModel(sale);
      await _salesBox.put(sale.id, model);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure('Failed to update sale: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteSale(String id) async {
    try {
      await _salesBox.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure('Failed to delete sale: $e'));
    }
  }
}
