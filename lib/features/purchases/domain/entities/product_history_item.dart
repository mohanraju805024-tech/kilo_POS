import 'package:equatable/equatable.dart';

/// Custom UI model for displaying product purchase history
/// This is used when searching for a product to show its purchase history
class ProductHistoryItem extends Equatable {
  final String invoiceNumber;
  final DateTime date;
  final String supplierName;
  final double quantityPurchased;
  final double purchasePrice;

  const ProductHistoryItem({
    required this.invoiceNumber,
    required this.date,
    required this.supplierName,
    required this.quantityPurchased,
    required this.purchasePrice,
  });

  double get totalAmount => quantityPurchased * purchasePrice;

  @override
  List<Object?> get props => [
        invoiceNumber,
        date,
        supplierName,
        quantityPurchased,
        purchasePrice,
      ];
}
