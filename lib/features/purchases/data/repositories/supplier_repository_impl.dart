import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/repositories/supplier_repository.dart';
import '../models/supplier_model.dart';

class SupplierRepositoryImpl implements SupplierRepository {
  @override
  Future<Either<Failure, List<Supplier>>> getSuppliers() async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      final suppliers = box.values.toList();
      return Right(suppliers);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Supplier>> getSupplierById(String id) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      final supplier = box.get(id);
      if (supplier == null) {
        return Left(CacheFailure('Supplier not found'));
      }
      return Right(supplier);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addSupplier(Supplier supplier) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      final model = SupplierModel.fromEntity(supplier);
      await box.put(model.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSupplier(Supplier supplier) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      final model = SupplierModel.fromEntity(supplier);
      await box.put(model.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteSupplier(String id) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateCreditBalance(
      String supplierId, double amount) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.supplierBoxName)) {
        await Hive.openBox<SupplierModel>(HiveDatabase.supplierBoxName);
      }
      final box = HiveDatabase.supplierBox;
      final supplier = box.get(supplierId);
      if (supplier == null) {
        return Left(CacheFailure('Supplier not found'));
      }
      // Update the credit balance (add amount for credit purchase, subtract for payment)
      supplier.outstandingBalance = supplier.outstandingBalance + amount;
      // Ensure balance doesn't go below zero
      if (supplier.outstandingBalance < 0) {
        supplier.outstandingBalance = 0;
      }
      await box.put(supplierId, supplier);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
