// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_config_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class AppConfigModelAdapter extends TypeAdapter<AppConfigModel> {
  @override
  final int typeId = 12;

  @override
  AppConfigModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppConfigModel(
      adminPassword: fields[0] as String?,
      defaultBillLayoutId: fields[1] as String?,
      defaultBarcodeLayoutId: fields[2] as String?,
      savedPrinterName: fields[3] as String?,
      upiId: fields[4] as String?,
      showDownloadBillOption: fields[5] as bool,
      scannerEnabled: fields[6] as bool,
      enableBillPreview: fields[7] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, AppConfigModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.adminPassword)
      ..writeByte(1)
      ..write(obj.defaultBillLayoutId)
      ..writeByte(2)
      ..write(obj.defaultBarcodeLayoutId)
      ..writeByte(3)
      ..write(obj.savedPrinterName)
      ..writeByte(4)
      ..write(obj.upiId)
      ..writeByte(5)
      ..write(obj.showDownloadBillOption)
      ..writeByte(6)
      ..write(obj.scannerEnabled)
      ..writeByte(7)
      ..write(obj.enableBillPreview);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppConfigModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
