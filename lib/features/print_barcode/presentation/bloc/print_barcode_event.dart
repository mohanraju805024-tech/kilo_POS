import 'package:equatable/equatable.dart';

abstract class PrintBarcodeEvent extends Equatable {
  const PrintBarcodeEvent();

  @override
  List<Object?> get props => [];
}

class LoadProductsEvent extends PrintBarcodeEvent {}

class UpdateProductQuantityEvent extends PrintBarcodeEvent {
  final String productId;
  final int quantity;

  const UpdateProductQuantityEvent({
    required this.productId,
    required this.quantity,
  });

  @override
  List<Object?> get props => [productId, quantity];
}

class GenerateLabelsEvent extends PrintBarcodeEvent {}

class ResetSelectionEvent extends PrintBarcodeEvent {}

class SearchProductsEvent extends PrintBarcodeEvent {
  final String query;

  const SearchProductsEvent({required this.query});

  @override
  List<Object?> get props => [query];
}
