import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import '../../../product/domain/entities/product.dart';

abstract class PrintBarcodeState extends Equatable {
  const PrintBarcodeState();

  @override
  List<Object?> get props => [];
}

class PrintBarcodeInitial extends PrintBarcodeState {}

class PrintBarcodeLoading extends PrintBarcodeState {}

class PrintBarcodeLoaded extends PrintBarcodeState {
  final List<Product> products;
  final Map<String, int> selectedQuantities;
  final String searchQuery;

  const PrintBarcodeLoaded({
    required this.products,
    this.selectedQuantities = const {},
    this.searchQuery = '',
  });

  List<Product> get filteredProducts {
    // Return all products when search query is empty
    if (searchQuery.isEmpty) return products;
    
    final query = searchQuery.toLowerCase().trim();
    
    // Return all products if query is empty after trimming
    if (query.isEmpty) return products;
    
    return products.where((p) {
      // Case-insensitive search: convert both query and fields to lowercase
      final productName = p.name.toLowerCase();
      final productBarcode = p.barcode.toLowerCase();
      return productName.contains(query) || productBarcode.contains(query);
    }).toList();
  }

  int get totalLabels {
    return selectedQuantities.values.fold(0, (sum, qty) => sum + qty);
  }

  PrintBarcodeLoaded copyWith({
    List<Product>? products,
    Map<String, int>? selectedQuantities,
    String? searchQuery,
  }) {
    return PrintBarcodeLoaded(
      products: products ?? this.products,
      selectedQuantities: selectedQuantities ?? this.selectedQuantities,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [products, selectedQuantities, searchQuery];
}

class PrintBarcodeGenerating extends PrintBarcodeState {}

class PrintBarcodeGenerated extends PrintBarcodeState {
  final Uint8List pdfBytes;

  const PrintBarcodeGenerated({required this.pdfBytes});

  @override
  List<Object?> get props => [pdfBytes];
}

class PrintBarcodeError extends PrintBarcodeState {
  final String message;

  const PrintBarcodeError({required this.message});

  @override
  List<Object?> get props => [message];
}
