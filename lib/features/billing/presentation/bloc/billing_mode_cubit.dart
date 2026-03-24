import 'package:flutter_bloc/flutter_bloc.dart';

/// Enum representing the billing mode - Wholesale or Retail
enum BillingMode { wholesale, retail }

/// Enum representing the scan mode - Add or Remove items from cart
enum ScanMode { add, remove }

/// Cubit to manage the global Wholesale/Retail toggle state
/// This determines which price is used when calculating cart totals
class BillingModeCubit extends Cubit<BillingMode> {
  BillingModeCubit() : super(BillingMode.wholesale);

  /// Toggle between wholesale and retail mode
  void toggle() {
    emit(state == BillingMode.wholesale
        ? BillingMode.retail
        : BillingMode.wholesale);
  }

  /// Explicitly set the billing mode
  void setMode(BillingMode mode) => emit(mode);

  /// Check if currently in wholesale mode
  bool get isWholesale => state == BillingMode.wholesale;

  /// Check if currently in retail mode
  bool get isRetail => state == BillingMode.retail;
}

/// Cubit to manage the Add/Remove scan mode
/// This determines whether scanning adds or removes items from cart
class ScanModeCubit extends Cubit<ScanMode> {
  ScanModeCubit() : super(ScanMode.add);

  /// Toggle between add and remove mode
  void toggle() {
    emit(state == ScanMode.add ? ScanMode.remove : ScanMode.add);
  }

  /// Explicitly set the scan mode
  void setMode(ScanMode mode) => emit(mode);

  /// Check if currently in add mode
  bool get isAddMode => state == ScanMode.add;

  /// Check if currently in remove mode
  bool get isRemoveMode => state == ScanMode.remove;
}
