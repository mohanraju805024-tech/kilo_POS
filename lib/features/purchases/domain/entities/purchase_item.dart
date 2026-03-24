import 'package:equatable/equatable.dart';

class PurchaseItem extends Equatable {
  final String productId;
  final String productName;
  final String barcode;
  final double quantity;
  final double purchasePrice;
  final double ws;
  final double mrp;
  final int availableStock;

  const PurchaseItem({
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.purchasePrice,
    required this.ws,
    required this.mrp,
    this.availableStock = 0,
  });

  double get total => quantity * purchasePrice;

  PurchaseItem copyWith({
    String? productId,
    String? productName,
    String? barcode,
    double? quantity,
    double? purchasePrice,
    double? ws,
    double? mrp,
    int? availableStock,
  }) {
    return PurchaseItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      barcode: barcode ?? this.barcode,
      quantity: quantity ?? this.quantity,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      ws: ws ?? this.ws,
      mrp: mrp ?? this.mrp,
      availableStock: availableStock ?? this.availableStock,
    );
  }

  @override
  List<Object> get props => [
        productId,
        productName,
        barcode,
        quantity,
        purchasePrice,
        ws,
        mrp,
        availableStock,
      ];
}
