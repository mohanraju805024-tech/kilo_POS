import 'package:hive/hive.dart';

part 'supplier_order_item_model.g.dart';

@HiveType(typeId: 13)
class SupplierOrderItemModel extends HiveObject {
  @HiveField(0)
  final String productName;

  @HiveField(1)
  double wantedQty;

  @HiveField(2)
  String unit;

  @HiveField(3)
  final String productId;

  SupplierOrderItemModel({
    required this.productName,
    required this.wantedQty,
    required this.unit,
    required this.productId,
  });

  SupplierOrderItemModel copyWith({
    String? productName,
    double? wantedQty,
    String? unit,
    String? productId,
  }) {
    return SupplierOrderItemModel(
      productName: productName ?? this.productName,
      wantedQty: wantedQty ?? this.wantedQty,
      unit: unit ?? this.unit,
      productId: productId ?? this.productId,
    );
  }
}