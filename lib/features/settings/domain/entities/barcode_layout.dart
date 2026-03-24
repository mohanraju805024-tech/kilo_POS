import 'package:equatable/equatable.dart';

class BarcodeLayout extends Equatable {
  final String id;
  final String name;
  final String barcodeType; // CODE128, QR, EAN13, etc.
  final bool includePrice;
  final bool includeName;
  final String labelSize; // small, medium, large
  final int stickerWidth; // in mm
  final int stickerHeight; // in mm
  final String stickerLayoutTemplate; // 'single' or 'two_column'
  final bool isDefault;

  const BarcodeLayout({
    required this.id,
    required this.name,
    this.barcodeType = 'CODE128',
    this.includePrice = true,
    this.includeName = true,
    this.labelSize = 'medium',
    this.stickerWidth = 50,
    this.stickerHeight = 25,
    this.stickerLayoutTemplate = 'single',
    this.isDefault = false,
  });

  BarcodeLayout copyWith({
    String? id,
    String? name,
    String? barcodeType,
    bool? includePrice,
    bool? includeName,
    String? labelSize,
    int? stickerWidth,
    int? stickerHeight,
    String? stickerLayoutTemplate,
    bool? isDefault,
  }) {
    return BarcodeLayout(
      id: id ?? this.id,
      name: name ?? this.name,
      barcodeType: barcodeType ?? this.barcodeType,
      includePrice: includePrice ?? this.includePrice,
      includeName: includeName ?? this.includeName,
      labelSize: labelSize ?? this.labelSize,
      stickerWidth: stickerWidth ?? this.stickerWidth,
      stickerHeight: stickerHeight ?? this.stickerHeight,
      stickerLayoutTemplate: stickerLayoutTemplate ?? this.stickerLayoutTemplate,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => [id, name, barcodeType, includePrice, includeName, labelSize, stickerWidth, stickerHeight, stickerLayoutTemplate, isDefault];
}
