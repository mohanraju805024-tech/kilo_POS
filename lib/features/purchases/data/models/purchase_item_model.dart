import 'package:hive/hive.dart';
import '../../domain/entities/purchase_item.dart';

part 'purchase_item_model.g.dart';

@HiveType(typeId: 2)
class PurchaseItemModel extends PurchaseItem {
  @override
  @HiveField(0)
  final String productId;

  @override
  @HiveField(1)
  final String productName;

  @override
  @HiveField(2)
  final String barcode;

  @override
  @HiveField(3)
  final double quantity;

  @override
  @HiveField(4)
  final double purchasePrice;

  @override
  @HiveField(5)
  final double ws;

  @override
  @HiveField(6)
  final double mrp;

  @override
  @HiveField(7)
  final int availableStock;

  const PurchaseItemModel({
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.purchasePrice,
    required this.ws,
    required this.mrp,
    this.availableStock = 0,
  }) : super(
          productId: productId,
          productName: productName,
          barcode: barcode,
          quantity: quantity,
          purchasePrice: purchasePrice,
          ws: ws,
          mrp: mrp,
          availableStock: availableStock,
        );

  factory PurchaseItemModel.fromEntity(PurchaseItem item) {
    return PurchaseItemModel(
      productId: item.productId,
      productName: item.productName,
      barcode: item.barcode,
      quantity: item.quantity,
      purchasePrice: item.purchasePrice,
      ws: item.ws,
      mrp: item.mrp,
      availableStock: item.availableStock,
    );
  }

  PurchaseItem toEntity() {
    return PurchaseItem(
      productId: productId,
      productName: productName,
      barcode: barcode,
      quantity: quantity,
      purchasePrice: purchasePrice,
      ws: ws,
      mrp: mrp,
      availableStock: availableStock,
    );
  }
}
