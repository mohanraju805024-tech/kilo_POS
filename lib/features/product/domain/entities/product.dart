import 'package:equatable/equatable.dart';

class Product extends Equatable {
  final String
      id; // Using barcode as ID usually, but keeping separate ID is safer
  final String name;
  final String barcode;
  final double price; // Default/fallback price (Purchase Price)
  final double ws; // Wholesale rate
  final double mrp; // Maximum Retail Price (MRP)
  final int stock; // Available quantity
  final int batchNo; // Number of units per scan (default 1)
  final String? unit; // Unit of measurement (e.g., kg, pcs, box)
  final double alertQuantity; // Low stock alert threshold
  final bool isAlertIgnored; // Whether alert is muted forever
  final DateTime? ignoreAlertUntil; // Temporary mute until this date

  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    this.ws = 0.0,
    this.mrp = 0.0,
    this.stock = 0,
    this.batchNo = 1,
    this.unit,
    this.alertQuantity = 0.0,
    this.isAlertIgnored = false,
    this.ignoreAlertUntil,
  });

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    double? ws,
    double? mrp,
    int? stock,
    int? batchNo,
    String? unit,
    double? alertQuantity,
    bool? isAlertIgnored,
    DateTime? ignoreAlertUntil,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      ws: ws ?? this.ws,
      mrp: mrp ?? this.mrp,
      stock: stock ?? this.stock,
      batchNo: batchNo ?? this.batchNo,
      unit: unit ?? this.unit,
      alertQuantity: alertQuantity ?? this.alertQuantity,
      isAlertIgnored: isAlertIgnored ?? this.isAlertIgnored,
      ignoreAlertUntil: ignoreAlertUntil ?? this.ignoreAlertUntil,
    );
  }

  @override
  List<Object?> get props => [id, name, barcode, price, ws, mrp, stock, batchNo, unit, alertQuantity, isAlertIgnored, ignoreAlertUntil];
}
