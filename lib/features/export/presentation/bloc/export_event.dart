import 'package:equatable/equatable.dart';

abstract class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => [];
}

// Export Events
class ExportProductsEvent extends ExportEvent {
  const ExportProductsEvent();
}

class ExportCustomersEvent extends ExportEvent {
  const ExportCustomersEvent();
}

class GenerateSampleProductFormatEvent extends ExportEvent {
  const GenerateSampleProductFormatEvent();
}

class GenerateSampleCustomerFormatEvent extends ExportEvent {
  const GenerateSampleCustomerFormatEvent();
}

// Import Events
class ImportProductsEvent extends ExportEvent {
  final String filePath;

  const ImportProductsEvent({required this.filePath});

  @override
  List<Object?> get props => [filePath];
}

class ImportCustomersEvent extends ExportEvent {
  final String filePath;

  const ImportCustomersEvent({required this.filePath});

  @override
  List<Object?> get props => [filePath];
}

// PDF Events
class GenerateBillPdfEvent extends ExportEvent {
  const GenerateBillPdfEvent();
}

class GenerateSalesReportPdfEvent extends ExportEvent {
  final DateTime startDate;
  final DateTime endDate;

  const GenerateSalesReportPdfEvent({
    required this.startDate,
    required this.endDate,
  });

  @override
  List<Object?> get props => [startDate, endDate];
}

class ShareBillPdfEvent extends ExportEvent {
  const ShareBillPdfEvent();
}

// Reset state
class ResetExportStateEvent extends ExportEvent {
  const ResetExportStateEvent();
}
