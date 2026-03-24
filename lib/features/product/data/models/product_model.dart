import 'package:hive/hive.dart';
import '../../domain/entities/product.dart';
import '../../../../core/data/hive_database.dart';

part 'product_model.g.dart'; // Hive generator

@HiveType(typeId: 0)
class ProductModel extends Product {
  @override
  @HiveField(0)
  final String id;
  @override
  @HiveField(1)
  final String name;
  @override
  @HiveField(2)
  final String barcode;
  @override
  @HiveField(3)
  final double price;
  @override
  @HiveField(4)
  final int stock;
  @override
  @HiveField(5)
  final double ws;
  @override
  @HiveField(6)
  final double mrp;
  @override
  @HiveField(7)
  final int batchNo;
  @override
  @HiveField(8)
  final String? unit;
  @HiveField(9)
  final double alertQuantity;
  @HiveField(10)
  final bool isAlertIgnored;
  @HiveField(11)
  final DateTime? ignoreAlertUntil;

  ProductModel({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.stock,
    required this.ws,
    required this.mrp,
    this.batchNo = 1,
    this.unit,
    double? alertQuantity,
    this.isAlertIgnored = false,
    this.ignoreAlertUntil,
  })  : alertQuantity = alertQuantity ?? _getDefaultAlertQuantity(),
        super(
          id: id,
          name: name,
          barcode: barcode,
          price: price,
          stock: stock,
          ws: ws,
          mrp: mrp,
          batchNo: batchNo,
          unit: unit,
          alertQuantity: alertQuantity ?? _getDefaultAlertQuantity(),
          isAlertIgnored: false,
          ignoreAlertUntil: null,
        );

  /// Get default alert quantity from global settings
  static double _getDefaultAlertQuantity() {
    try {
      return HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0) as double;
    } catch (e) {
      return 0.0;
    }
  }

  factory ProductModel.fromEntity(Product product) {
    return ProductModel(
      id: product.id,
      name: product.name,
      barcode: product.barcode,
      price: product.price,
      stock: product.stock,
      ws: product.ws,
      mrp: product.mrp,
      batchNo: product.batchNo,
      unit: product.unit,
      alertQuantity: product.alertQuantity,
      isAlertIgnored: product.isAlertIgnored,
      ignoreAlertUntil: product.ignoreAlertUntil,
    );
  }

  Product toEntity() {
    return Product(
      id: id,
      name: name,
      barcode: barcode,
      price: price,
      stock: stock,
      ws: ws,
      mrp: mrp,
      batchNo: batchNo,
      unit: unit,
      alertQuantity: alertQuantity,
      isAlertIgnored: isAlertIgnored,
      ignoreAlertUntil: ignoreAlertUntil,
    );
  }
}
