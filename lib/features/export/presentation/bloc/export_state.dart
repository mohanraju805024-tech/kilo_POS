import 'package:equatable/equatable.dart';

abstract class ExportState extends Equatable {
  const ExportState();

  @override
  List<Object?> get props => [];
}

class ExportInitial extends ExportState {
  const ExportInitial();
}

class ExportLoading extends ExportState {
  final String message;

  const ExportLoading({this.message = 'Processing...'});

  @override
  List<Object?> get props => [message];
}

class ExportSuccess extends ExportState {
  final String message;
  final String? filePath;

  const ExportSuccess({required this.message, this.filePath});

  @override
  List<Object?> get props => [message, filePath];
}

class ExportError extends ExportState {
  final String message;

  const ExportError({required this.message});

  @override
  List<Object?> get props => [message];
}

class ImportProductsSuccess extends ExportState {
  final List<Map<String, dynamic>> products;

  const ImportProductsSuccess({required this.products});

  @override
  List<Object?> get props => [products];
}

class ImportCustomersSuccess extends ExportState {
  final List<Map<String, dynamic>> customers;

  const ImportCustomersSuccess({required this.customers});

  @override
  List<Object?> get props => [customers];
}

class SampleFormatGenerated extends ExportState {
  final String filePath;
  final String formatType;

  const SampleFormatGenerated({
    required this.filePath,
    required this.formatType,
  });

  @override
  List<Object?> get props => [filePath, formatType];
}
