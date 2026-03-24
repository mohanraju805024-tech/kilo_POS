import 'package:equatable/equatable.dart';

class SaleItem extends Equatable {
  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final double total;
  final String? unit; // Unit of measurement (e.g., kg, pcs, box)

  const SaleItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.total,
    this.unit,
  });

  @override
  List<Object?> get props => [productId, productName, price, quantity, total, unit];
}

class SaleRecord extends Equatable {
  final String id;
  final DateTime dateTime;
  final String? invoiceNumber; // Unique invoice number
  final List<SaleItem> items;
  final double subtotal;
  final double total;
  final String? customerName;
  final String? customerPhone;
  final String? customerId; // Customer ID for credit sales
  final String? paymentMethod;
  final String? notes;

  const SaleRecord({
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

  @override
  List<Object?> get props => [
        id,
        dateTime,
        invoiceNumber,
        items,
        subtotal,
        total,
        customerName,
        customerPhone,
        customerId,
        paymentMethod,
        notes,
      ];
}
