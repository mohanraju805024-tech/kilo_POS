import 'package:equatable/equatable.dart';
import 'purchase_item.dart';
import 'payment_method.dart';

class PurchaseRecord extends Equatable {
  final String id;
  final String supplierId;
  final String supplierName;
  final List<PurchaseItem> items;
  final double totalAmount;
  final PaymentMethod paymentMethod;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? dueDate;

  const PurchaseRecord({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.items,
    required this.totalAmount,
    this.paymentMethod = PaymentMethod.cash,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
  });

  PurchaseRecord copyWith({
    String? id,
    String? supplierId,
    String? supplierName,
    List<PurchaseItem>? items,
    double? totalAmount,
    PaymentMethod? paymentMethod,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) {
    return PurchaseRecord(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
    );
  }

  @override
  List<Object?> get props => [
        id,
        supplierId,
        supplierName,
        items,
        totalAmount,
        paymentMethod,
        createdAt,
        updatedAt,
        dueDate,
      ];
}
