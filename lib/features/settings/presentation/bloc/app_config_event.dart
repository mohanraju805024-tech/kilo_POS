import 'package:equatable/equatable.dart';
import '../../domain/entities/bill_layout.dart';
import '../../domain/entities/barcode_layout.dart';

abstract class AppConfigEvent extends Equatable {
  const AppConfigEvent();

  @override
  List<Object?> get props => [];
}

class LoadAppConfigEvent extends AppConfigEvent {}

class LoadBillLayoutsEvent extends AppConfigEvent {}

class LoadBarcodeLayoutsEvent extends AppConfigEvent {}

class SaveBillLayoutEvent extends AppConfigEvent {
  final BillLayout layout;

  const SaveBillLayoutEvent(this.layout);

  @override
  List<Object?> get props => [layout];
}

class DeleteBillLayoutEvent extends AppConfigEvent {
  final String id;

  const DeleteBillLayoutEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class SaveBarcodeLayoutEvent extends AppConfigEvent {
  final BarcodeLayout layout;

  const SaveBarcodeLayoutEvent(this.layout);

  @override
  List<Object?> get props => [layout];
}

class DeleteBarcodeLayoutEvent extends AppConfigEvent {
  final String id;

  const DeleteBarcodeLayoutEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class ValidatePasswordEvent extends AppConfigEvent {
  final String password;
  final String defaultPassword;

  const ValidatePasswordEvent({
    required this.password,
    this.defaultPassword = 'admin', // First launch trigger password
  });

  @override
  List<Object?> get props => [password, defaultPassword];
}

/// Master override password to bypass any password prompt
class MasterPasswordOverrideEvent extends AppConfigEvent {
  final String password;

  const MasterPasswordOverrideEvent({required this.password});

  @override
  List<Object?> get props => [password];
}

/// Event to check if this is first launch (no password set)
class CheckFirstLaunchEvent extends AppConfigEvent {}

class SetPasswordEvent extends AppConfigEvent {
  final String password;

  const SetPasswordEvent(this.password);

  @override
  List<Object?> get props => [password];
}

class UpdatePrinterNameEvent extends AppConfigEvent {
  final String name;

  const UpdatePrinterNameEvent(this.name);

  @override
  List<Object?> get props => [name];
}

class ClearPasswordValidationEvent extends AppConfigEvent {}

class SetUpiIdEvent extends AppConfigEvent {
  final String upiId;

  const SetUpiIdEvent(this.upiId);

  @override
  List<Object?> get props => [upiId];
}

class LoadUpiIdEvent extends AppConfigEvent {}

class SetShowDownloadBillOptionEvent extends AppConfigEvent {
  final bool show;

  const SetShowDownloadBillOptionEvent(this.show);

  @override
  List<Object?> get props => [show];
}

class LoadCheckoutSettingsEvent extends AppConfigEvent {}

class SetScannerEnabledEvent extends AppConfigEvent {
  final bool enabled;

  const SetScannerEnabledEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class LoadScannerSettingsEvent extends AppConfigEvent {}

class SetEnableBillPreviewEvent extends AppConfigEvent {
  final bool enabled;

  const SetEnableBillPreviewEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class LoadBillPreviewSettingsEvent extends AppConfigEvent {}

