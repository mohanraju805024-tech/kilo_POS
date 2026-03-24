import 'package:hive/hive.dart';
import '../../domain/entities/purchase_record.dart';
import '../../domain/entities/payment_method.dart';
import 'purchase_item_model.dart';

part 'purchase_record_model.g.dart';

@HiveType(typeId: 3)
class PurchaseRecordModel extends PurchaseRecord {
  @override
  @HiveField(0)
  final String id;

  @override
  @HiveField(1)
  final String supplierId;

  @override
  @HiveField(2)
  final String supplierName;

  @override
  @HiveField(3)
  final List<PurchaseItemModel> items;

  @override
  @HiveField(4)
  final double totalAmount;

  @override
  @HiveField(5)
  final String paymentMethodString; // Stored as string, converted to enum

  @override
  PaymentMethod get paymentMethod => PaymentMethodExtension.fromString(paymentMethodString);

  @override
  @HiveField(6)
  final DateTime createdAt;

  @override
  @HiveField(7)
  final DateTime updatedAt;

  @override
  @HiveField(8)
  final DateTime? dueDate;

  PurchaseRecordModel({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.items,
    required this.totalAmount,
    required this.paymentMethodString,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
  }) : super(
          id: id,
          supplierId: supplierId,
          supplierName: supplierName,
          items: items,
          totalAmount: totalAmount,
          paymentMethod: PaymentMethodExtension.fromString(paymentMethodString),
          createdAt: createdAt,
          updatedAt: updatedAt,
          dueDate: dueDate,
        );

  factory PurchaseRecordModel.fromEntity(PurchaseRecord record) {
    return PurchaseRecordModel(
      id: record.id,
      supplierId: record.supplierId,
      supplierName: record.supplierName,
      items: record.items
          .map((item) => PurchaseItemModel.fromEntity(item))
          .toList(),
      totalAmount: record.totalAmount,
      paymentMethodString: record.paymentMethod.name,
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
      dueDate: record.dueDate,
    );
  }

  PurchaseRecord toEntity() {
    return PurchaseRecord(
      id: id,
      supplierId: supplierId,
      supplierName: supplierName,
      items: items.map((item) => item.toEntity()).toList(),
      totalAmount: totalAmount,
      paymentMethod: PaymentMethodExtension.fromString(paymentMethodString),
      createdAt: createdAt,
      updatedAt: updatedAt,
      dueDate: dueDate,
    );
  }
}
