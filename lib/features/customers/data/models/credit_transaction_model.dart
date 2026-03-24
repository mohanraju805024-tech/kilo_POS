import 'package:hive/hive.dart';
import '../../domain/entities/credit_transaction.dart';

part 'credit_transaction_model.g.dart';

@HiveType(typeId: 14)
class CreditTransactionModel extends HiveObject {
  @HiveField(0)
  final String transactionId;

  @HiveField(1)
  final String customerId;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String type; // 'payment' or 'bill'

  @HiveField(5)
  final String? description;

  @HiveField(6)
  final String? relatedSaleId;

  @HiveField(7)
  final DateTime? dueDate;

  CreditTransactionModel({
    required this.transactionId,
    required this.customerId,
    required this.amount,
    required this.date,
    required this.type,
    this.description,
    this.relatedSaleId,
    this.dueDate,
  });

  factory CreditTransactionModel.fromEntity(CreditTransaction entity) {
    return CreditTransactionModel(
      transactionId: entity.transactionId,
      customerId: entity.customerId,
      amount: entity.amount,
      date: entity.date,
      type: entity.type == CreditTransactionType.payment ? 'payment' : 'bill',
      description: entity.description,
      relatedSaleId: entity.relatedSaleId,
      dueDate: entity.dueDate,
    );
  }

  CreditTransaction toEntity() {
    return CreditTransaction(
      transactionId: transactionId,
      customerId: customerId,
      amount: amount,
      date: date,
      type: type == 'payment' ? CreditTransactionType.payment : CreditTransactionType.bill,
      description: description,
      relatedSaleId: relatedSaleId,
      dueDate: dueDate,
    );
  }
}
