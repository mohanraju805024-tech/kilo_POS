import 'package:equatable/equatable.dart';

class BillLayout extends Equatable {
  final String id;
  final String name;
  final String headerText;
  final String footerText;
  final bool showLogo;
  final int paperWidth; // 58 or 80 mm
  final bool isDefault;

  const BillLayout({
    required this.id,
    required this.name,
    this.headerText = '',
    this.footerText = '',
    this.showLogo = true,
    this.paperWidth = 58,
    this.isDefault = false,
  });

  BillLayout copyWith({
    String? id,
    String? name,
    String? headerText,
    String? footerText,
    bool? showLogo,
    int? paperWidth,
    bool? isDefault,
  }) {
    return BillLayout(
      id: id ?? this.id,
      name: name ?? this.name,
      headerText: headerText ?? this.headerText,
      footerText: footerText ?? this.footerText,
      showLogo: showLogo ?? this.showLogo,
      paperWidth: paperWidth ?? this.paperWidth,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => [id, name, headerText, footerText, showLogo, paperWidth, isDefault];
}
