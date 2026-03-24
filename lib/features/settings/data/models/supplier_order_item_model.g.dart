// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'supplier_order_item_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SupplierOrderItemModelAdapter
    extends TypeAdapter<SupplierOrderItemModel> {
  @override
  final int typeId = 20;

  @override
  SupplierOrderItemModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SupplierOrderItemModel(
      productName: fields[0] as String,
      wantedQty: fields[1] as double,
      unit: fields[2] as String,
      productId: fields[3] as String,
    );
  }

  @override
  void write(BinaryWriter writer, SupplierOrderItemModel obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.productName)
      ..writeByte(1)
      ..write(obj.wantedQty)
      ..writeByte(2)
      ..write(obj.unit)
      ..writeByte(3)
      ..write(obj.productId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SupplierOrderItemModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
