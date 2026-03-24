import 'package:hive/hive.dart';
import '../../domain/entities/sale_record.dart';

part 'sale_record_model.g.dart';

@HiveType(typeId: 21)
class SaleItemModel extends HiveObject {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final String productName;

  @HiveField(2)
  final double price;

  @HiveField(3)
  final int quantity;

  @HiveField(4)
  final double total;

  @HiveField(5)
  final String? unit;

  SaleItemModel({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.total,
    this.unit,
  });

  factory SaleItemModel.fromEntity(SaleItem item) {
    return SaleItemModel(
      productId: item.productId,
      productName: item.productName,
      price: item.price,
      quantity: item.quantity,
      total: item.total,
      unit: item.unit,
    );
  }

  SaleItem toEntity() {
    return SaleItem(
      productId: productId,
      productName: productName,
      price: price,
      quantity: quantity,
      total: total,
      unit: unit,
    );
  }
}

@HiveType(typeId: 22)
class SaleRecordModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime dateTime;

  @HiveField(9)
  final String? invoiceNumber;

  @HiveField(2)
  final List<SaleItemModel> items;

  @HiveField(3)
  final double subtotal;

  @HiveField(4)
  final double total;

  @HiveField(5)
  final String? customerName;

  @HiveField(6)
  final String? customerPhone;

  @HiveField(10)
  final String? customerId;

  @HiveField(7)
  final String? paymentMethod;

  @HiveField(8)
  final String? notes;

  SaleRecordModel({
    required this.id,
    required this.dateTime,
    this.invoiceNumber,
    required this.items,
    required this.subtotal,
    required this.total,
    this.customerName,
    this.customerPhone,
    this.customerId,
    this.paymentMethod,
    this.notes,
  });

  factory SaleRecordModel.fromEntity(SaleRecord record) {
    return SaleRecordModel(
      id: record.id,
      dateTime: record.dateTime,
      invoiceNumber: record.invoiceNumber,
      items: record.items.map((e) => SaleItemModel.fromEntity(e)).toList(),
      subtotal: record.subtotal,
      total: record.total,
      customerName: record.customerName,
      customerPhone: record.customerPhone,
      customerId: record.customerId,
      paymentMethod: record.paymentMethod,
      notes: record.notes,
    );
  }

  SaleRecord toEntity() {
    return SaleRecord(
      id: id,
      dateTime: dateTime,
      invoiceNumber: invoiceNumber,
      items: items.map((e) => e.toEntity()).toList(),
      subtotal: subtotal,
      total: total,
      customerName: customerName,
      customerPhone: customerPhone,
      customerId: customerId,
      paymentMethod: paymentMethod,
      notes: notes,
    );
  }
}
