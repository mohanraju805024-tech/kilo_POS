import 'package:hive/hive.dart';
import '../../domain/entities/barcode_layout.dart';

part 'barcode_layout_model.g.dart';

@HiveType(typeId: 11)
class BarcodeLayoutModel extends BarcodeLayout {
  @override
  @HiveField(0)
  final String id;
  
  @override
  @HiveField(1)
  final String name;
  
  @override
  @HiveField(2)
  final String barcodeType;
  
  @override
  @HiveField(3)
  final bool includePrice;
  
  @override
  @HiveField(4)
  final bool includeName;
  
  @override
  @HiveField(5)
  final String labelSize;
  
  @override
  @HiveField(6)
  final int stickerWidth;
  
  @override
  @HiveField(7)
  final int stickerHeight;
  
  @override
  @HiveField(9)
  final String stickerLayoutTemplate;
  
  @override
  @HiveField(8)
  final bool isDefault;

  const BarcodeLayoutModel({
    required this.id,
    required this.name,
    required this.barcodeType,
    required this.includePrice,
    required this.includeName,
    required this.labelSize,
    required this.stickerWidth,
    required this.stickerHeight,
    required this.stickerLayoutTemplate,
    required this.isDefault,
  }) : super(
    id: id,
    name: name,
    barcodeType: barcodeType,
    includePrice: includePrice,
    includeName: includeName,
    labelSize: labelSize,
    stickerWidth: stickerWidth,
    stickerHeight: stickerHeight,
    stickerLayoutTemplate: stickerLayoutTemplate,
    isDefault: isDefault,
  );

  factory BarcodeLayoutModel.fromEntity(BarcodeLayout layout) {
    return BarcodeLayoutModel(
      id: layout.id,
      name: layout.name,
      barcodeType: layout.barcodeType,
      includePrice: layout.includePrice,
      includeName: layout.includeName,
      labelSize: layout.labelSize,
      stickerWidth: layout.stickerWidth,
      stickerHeight: layout.stickerHeight,
      stickerLayoutTemplate: layout.stickerLayoutTemplate,
      isDefault: layout.isDefault,
    );
  }

  BarcodeLayout toEntity() {
    return BarcodeLayout(
      id: id,
      name: name,
      barcodeType: barcodeType,
      includePrice: includePrice,
      includeName: includeName,
      labelSize: labelSize,
      stickerWidth: stickerWidth,
      stickerHeight: stickerHeight,
      stickerLayoutTemplate: stickerLayoutTemplate,
      isDefault: isDefault,
    );
  }
}
