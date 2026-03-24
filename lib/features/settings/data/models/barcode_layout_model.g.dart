// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'barcode_layout_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BarcodeLayoutModelAdapter extends TypeAdapter<BarcodeLayoutModel> {
  @override
  final int typeId = 11;

  @override
  BarcodeLayoutModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BarcodeLayoutModel(
      id: fields[0] as String,
      name: fields[1] as String,
      barcodeType: fields[2] as String,
      includePrice: fields[3] as bool,
      includeName: fields[4] as bool,
      labelSize: fields[5] as String,
      stickerWidth: fields[6] as int,
      stickerHeight: fields[7] as int,
      stickerLayoutTemplate: fields[9] as String,
      isDefault: fields[8] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, BarcodeLayoutModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.barcodeType)
      ..writeByte(3)
      ..write(obj.includePrice)
      ..writeByte(4)
      ..write(obj.includeName)
      ..writeByte(5)
      ..write(obj.labelSize)
      ..writeByte(6)
      ..write(obj.stickerWidth)
      ..writeByte(7)
      ..write(obj.stickerHeight)
      ..writeByte(9)
      ..write(obj.stickerLayoutTemplate)
      ..writeByte(8)
      ..write(obj.isDefault);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BarcodeLayoutModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
