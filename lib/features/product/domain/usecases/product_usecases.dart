import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/entities/product.dart';

class GetProductsUseCase implements UseCase<List<Product>, NoParams> {
  final ProductRepository repository;

  GetProductsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Product>>> call(NoParams params) {
    return repository.getProducts();
  }
}

class AddProductUseCase implements UseCase<void, Product> {
  final ProductRepository repository;

  AddProductUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(Product params) async {
    // Check if product name already exists
    final nameCheckResult = await repository.checkProductNameExists(params.name);
    
    return nameCheckResult.fold(
      (failure) => Left(failure),
      (exists) async {
        if (exists) {
          return Left(ValidationFailure('A product with the name "${params.name}" already exists. Please use a different name.'));
        }
        // Proceed with adding the product
        return repository.addProduct(params);
      },
    );
  }
}

class UpdateProductUseCase implements UseCase<void, Product> {
  final ProductRepository repository;

  UpdateProductUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(Product params) async {
    // Check if product name already exists (excluding current product)
    final nameCheckResult = await repository.checkProductNameExists(
      params.name,
      excludeId: params.id,
    );
    
    return nameCheckResult.fold(
      (failure) => Left(failure),
      (exists) async {
        if (exists) {
          return Left(ValidationFailure('A product with the name "${params.name}" already exists. Please use a different name.'));
        }
        // Proceed with updating the product
        return repository.updateProduct(params);
      },
    );
  }
}

class DeleteProductUseCase implements UseCase<void, String> {
  final ProductRepository repository;

  DeleteProductUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deleteProduct(params);
  }
}

class GetProductByBarcodeUseCase implements UseCase<Product, String> {
  final ProductRepository repository;

  GetProductByBarcodeUseCase(this.repository);

  @override
  Future<Either<Failure, Product>> call(String params) {
    return repository.getProductByBarcode(params);
  }
}

class GetLowStockProductsUseCase implements UseCase<List<Product>, NoParams> {
  final ProductRepository repository;

  GetLowStockProductsUseCase(this.repository);

  @override
  Future<Either<Failure, List<Product>>> call(NoParams params) {
    return repository.getLowStockProducts();
  }
}

/// Parameters for adjusting product stock
class AdjustStockParams {
  final String productId;
  final int adjustmentQuantity;
  final bool isAddition; // true for add (+), false for subtract (-)

  const AdjustStockParams({
    required this.productId,
    required this.adjustmentQuantity,
    required this.isAddition,
  });
}

class AdjustProductStockUseCase implements UseCase<void, AdjustStockParams> {
  final ProductRepository repository;

  AdjustProductStockUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(AdjustStockParams params) async {
    try {
      // First get the product to calculate new stock
      final productsResult = await repository.getProducts();

      return productsResult.fold(
        (failure) => Left(failure),
        (products) {
          // Find the product by ID
          final product = products.firstWhere(
            (p) => p.id == params.productId,
            orElse: () => throw Exception('Product not found'),
          );

          // Calculate new stock
          int newStock;
          if (params.isAddition) {
            newStock = product.stock + params.adjustmentQuantity;
          } else {
            newStock = product.stock - params.adjustmentQuantity;
            // Ensure stock doesn't go below zero
            if (newStock < 0) {
              newStock = 0;
            }
          }

          // Create updated product
          final updatedProduct = product.copyWith(stock: newStock);

          // Update in repository
          return repository.updateProduct(updatedProduct);
        },
      );
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
