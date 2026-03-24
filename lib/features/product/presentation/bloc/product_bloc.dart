import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/product_usecases.dart';
import '../../../../core/usecase/usecase.dart';

part 'product_event.dart';
part 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final GetProductsUseCase getProductsUseCase;
  final AddProductUseCase addProductUseCase;
  final UpdateProductUseCase updateProductUseCase;
  final DeleteProductUseCase deleteProductUseCase;
  final AdjustProductStockUseCase adjustProductStockUseCase;

  ProductBloc({
    required this.getProductsUseCase,
    required this.addProductUseCase,
    required this.updateProductUseCase,
    required this.deleteProductUseCase,
    required this.adjustProductStockUseCase,
  }) : super(const ProductState()) {
    on<LoadProducts>(_onLoadProducts);
    on<AddProduct>(_onAddProduct);
    on<UpdateProduct>(_onUpdateProduct);
    on<DeleteProduct>(_onDeleteProduct);
    on<SortProducts>(_onSortProducts);
    on<AdjustProductStock>(_onAdjustProductStock);
  }

  List<Product> _sortProducts(List<Product> products, SortOption sortOption) {
    final sortedProducts = List<Product>.from(products);
    sortedProducts.sort((a, b) {
      switch (sortOption) {
        case SortOption.nameAsc:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case SortOption.nameDesc:
          return b.name.toLowerCase().compareTo(a.name.toLowerCase());
        case SortOption.barcodeAsc:
          return a.barcode.toLowerCase().compareTo(b.barcode.toLowerCase());
        case SortOption.barcodeDesc:
          return b.barcode.toLowerCase().compareTo(a.barcode.toLowerCase());
      }
    });
    return sortedProducts;
  }

  Future<void> _onSortProducts(
      SortProducts event, Emitter<ProductState> emit) async {
    final sortedProducts = _sortProducts(state.products, event.sortOption);
    emit(state.copyWith(
      products: sortedProducts,
      sortOption: event.sortOption,
    ));
  }

  Future<void> _onLoadProducts(
      LoadProducts event, Emitter<ProductState> emit) async {
    try {
      emit(state.copyWith(status: ProductStatus.loading));
      final result = await getProductsUseCase(NoParams());
      result.fold(
        (failure) => emit(state.copyWith(
            status: ProductStatus.error, message: failure.message)),
        (products) {
          final sortedProducts = _sortProducts(products, state.sortOption);
          emit(state.copyWith(
              status: ProductStatus.loaded, products: sortedProducts));
        },
      );
    } catch (e, stackTrace) {
      emit(state.copyWith(
          status: ProductStatus.error, 
          message: 'Failed to load products: ${e.toString()}'));
    }
  }

  Future<void> _onAddProduct(
      AddProduct event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading)); // Keep products
    final result = await addProductUseCase(event.product);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: ProductStatus.success,
            message: 'Product added successfully'));
        add(LoadProducts());
      },
    );
  }

  Future<void> _onUpdateProduct(
      UpdateProduct event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await updateProductUseCase(event.product);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: ProductStatus.success,
            message: 'Product updated successfully'));
        add(LoadProducts());
      },
    );
  }

  Future<void> _onDeleteProduct(
      DeleteProduct event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await deleteProductUseCase(event.id);
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        emit(state.copyWith(
            status: ProductStatus.success,
            message: 'Product deleted successfully'));
        add(LoadProducts());
      },
    );
  }

  Future<void> _onAdjustProductStock(
      AdjustProductStock event, Emitter<ProductState> emit) async {
    emit(state.copyWith(status: ProductStatus.loading));
    final result = await adjustProductStockUseCase(AdjustStockParams(
      productId: event.productId,
      adjustmentQuantity: event.adjustmentQuantity,
      isAddition: event.isAddition,
    ));
    result.fold(
      (failure) => emit(state.copyWith(
          status: ProductStatus.error, message: failure.message)),
      (_) {
        final action = event.isAddition ? 'added to' : 'subtracted from';
        emit(state.copyWith(
            status: ProductStatus.success,
            message:
                '${event.adjustmentQuantity} items $action stock successfully'));
        add(LoadProducts());
      },
    );
  }
}
