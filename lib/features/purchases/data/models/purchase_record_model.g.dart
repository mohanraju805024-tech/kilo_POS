// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'purchase_record_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PurchaseRecordModelAdapter extends TypeAdapter<PurchaseRecordModel> {
  @override
  final int typeId = 3;

  @override
  PurchaseRecordModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PurchaseRecordModel(
      id: fields[0] as String,
      supplierId: fields[1] as String,
      supplierName: fields[2] as String,
      items: (fields[3] as List).cast<PurchaseItemModel>(),
      totalAmount: fields[4] as double,
      paymentMethodString: fields[5] as String,
      createdAt: fields[6] as DateTime,
      updatedAt: fields[7] as DateTime,
      dueDate: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PurchaseRecordModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.supplierId)
      ..writeByte(2)
      ..write(obj.supplierName)
      ..writeByte(3)
      ..write(obj.items)
      ..writeByte(4)
      ..write(obj.totalAmount)
      ..writeByte(5)
      ..write(obj.paymentMethodString)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt)
      ..writeByte(8)
      ..write(obj.dueDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PurchaseRecordModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
