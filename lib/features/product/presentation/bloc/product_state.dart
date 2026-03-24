part of 'product_bloc.dart';

enum ProductStatus { initial, loading, loaded, error, success }

enum SortOption {
  nameAsc,
  nameDesc,
  barcodeAsc,
  barcodeDesc,
}

class ProductState extends Equatable {
  final ProductStatus status;
  final List<Product> products;
  final String? message;
  final SortOption sortOption;

  const ProductState({
    this.status = ProductStatus.initial,
    this.products = const [],
    this.message,
    this.sortOption = SortOption.nameAsc,
  });

  ProductState copyWith({
    ProductStatus? status,
    List<Product>? products,
    String? message,
    SortOption? sortOption,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      message: message,
      sortOption: sortOption ?? this.sortOption,
    );
  }

  @override
  List<Object?> get props => [status, products, message, sortOption];
}
