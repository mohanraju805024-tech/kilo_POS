import 'package:equatable/equatable.dart';

class SupplierOrderItem extends Equatable {
  final String productId;
  final String productName;
  final String unit;
  final double currentStock;
  final double requiredQty;

  const SupplierOrderItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.currentStock,
    required this.requiredQty,
  });

  SupplierOrderItem copyWith({
    String? productId,
    String? productName,
    String? unit,
    double? currentStock,
    double? requiredQty,
  }) {
    return SupplierOrderItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      currentStock: currentStock ?? this.currentStock,
      requiredQty: requiredQty ?? this.requiredQty,
    );
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        unit,
        currentStock,
        requiredQty,
      ];
}
