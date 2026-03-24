import 'package:hive/hive.dart';
import '../../domain/entities/supplier.dart';

part 'supplier_model.g.dart';

@HiveType(typeId: 4)
class SupplierModel extends Supplier {
  @override
  @HiveField(0)
  final String id;

  @override
  @HiveField(1)
  final String name;

  @override
  @HiveField(2)
  double outstandingBalance;

  SupplierModel({
    required this.id,
    required this.name,
    this.outstandingBalance = 0.0,
  }) : super(
          id: id,
          name: name,
          outstandingBalance: outstandingBalance,
        );

  factory SupplierModel.fromEntity(Supplier supplier) {
    return SupplierModel(
      id: supplier.id,
      name: supplier.name,
      outstandingBalance: supplier.outstandingBalance,
    );
  }

  Supplier toEntity() {
    return Supplier(
      id: id,
      name: name,
      outstandingBalance: outstandingBalance,
    );
  }
}
