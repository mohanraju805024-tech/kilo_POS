import 'package:hive/hive.dart';
import '../../domain/entities/bill_layout.dart';

part 'bill_layout_model.g.dart';

@HiveType(typeId: 10)
class BillLayoutModel extends BillLayout {
  @override
  @HiveField(0)
  final String id;
  
  @override
  @HiveField(1)
  final String name;
  
  @override
  @HiveField(2)
  final String headerText;
  
  @override
  @HiveField(3)
  final String footerText;
  
  @override
  @HiveField(4)
  final bool showLogo;
  
  @override
  @HiveField(5)
  final int paperWidth;
  
  @override
  @HiveField(6)
  final bool isDefault;

  const BillLayoutModel({
    required this.id,
    required this.name,
    required this.headerText,
    required this.footerText,
    required this.showLogo,
    required this.paperWidth,
    required this.isDefault,
  }) : super(
    id: id,
    name: name,
    headerText: headerText,
    footerText: footerText,
    showLogo: showLogo,
    paperWidth: paperWidth,
    isDefault: isDefault,
  );

  factory BillLayoutModel.fromEntity(BillLayout layout) {
    return BillLayoutModel(
      id: layout.id,
      name: layout.name,
      headerText: layout.headerText,
      footerText: layout.footerText,
      showLogo: layout.showLogo,
      paperWidth: layout.paperWidth,
      isDefault: layout.isDefault,
    );
  }

  BillLayout toEntity() {
    return BillLayout(
      id: id,
      name: name,
      headerText: headerText,
      footerText: footerText,
      showLogo: showLogo,
      paperWidth: paperWidth,
      isDefault: isDefault,
    );
  }
}
