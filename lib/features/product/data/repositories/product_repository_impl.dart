import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      final products = box.values.toList();
      return Right(products);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Product>> getProductByBarcode(String barcode) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      final product = box.values.firstWhere(
        (element) => element.barcode == barcode,
        orElse: () => throw Exception('Product not found'),
      );
      return Right(product);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> checkProductNameExists(String name, {String? excludeId}) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      final normalizedName = name.trim().toLowerCase();
      
      final exists = box.values.any((product) {
        final existingName = product.name.trim().toLowerCase();
        // If excludeId is provided, skip that product (for update scenario)
        if (excludeId != null && product.id == excludeId) {
          return false;
        }
        return existingName == normalizedName;
      });
      
      return Right(exists);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addProduct(Product product) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      // You can use add() or put()
      final model = ProductModel.fromEntity(product);
      await box.put(model.id, model); // Using ID as key
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateProduct(Product product) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      final model = ProductModel.fromEntity(product);
      await box.put(model.id, model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Product>>> getLowStockProducts() async {
    try {
      // Check if box is open, if not try to reopen
      if (!Hive.isBoxOpen(HiveDatabase.productBoxName)) {
        await Hive.openBox<ProductModel>(HiveDatabase.productBoxName);
      }
      final box = HiveDatabase.productBox;
      // Get global alert quantity from settings
      final globalAlertQuantity = HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0) as double;
      // Filter products where currentQuantity <= alertQuantity
      // For legacy products with alertQuantity = 0, use globalAlertQuantity
      // Also filter out ignored alerts
      final lowStockProducts = box.values
          .where((product) {
            final effectiveAlertQuantity = product.alertQuantity > 0 
                ? product.alertQuantity 
                : globalAlertQuantity;
            
            // Check if alert should be shown
            final isLowStock = product.stock <= effectiveAlertQuantity;
            final isNotIgnoredForever = product.isAlertIgnored != true;
            final isNotTemporarilyMuted = product.ignoreAlertUntil == null || 
                product.ignoreAlertUntil!.isBefore(DateTime.now());
            
            return isLowStock && isNotIgnoredForever && isNotTemporarilyMuted;
          })
          .map((model) => model.toEntity())
          .toList();
      return Right(lowStockProducts);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
