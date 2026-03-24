import 'package:hive_flutter/hive_flutter.dart';
import 'hive_database.dart';

class UnitsService {
  static const String _unitsKey = 'custom_units';
  static const List<String> _defaultUnits = ['pcs', 'kg', 'g', 'liter', 'box', 'pack', 'dozen', 'meter'];

  /// Get all custom units, creating default if none exist
  static List<String> getUnits() {
    try {
      final box = HiveDatabase.settingsBox;
      final units = box.get(_unitsKey);
      if (units == null) {
        // Initialize with default units
        box.put(_unitsKey, _defaultUnits);
        return _defaultUnits;
      }
      return List<String>.from(units);
    } catch (e) {
      return _defaultUnits;
    }
  }

  /// Add a new unit
  static Future<bool> addUnit(String unit) async {
    try {
      final box = HiveDatabase.settingsBox;
      final units = getUnits();
      
      // Check if unit already exists (case-insensitive)
      final normalizedUnit = unit.trim().toLowerCase();
      final exists = units.any((u) => u.toLowerCase() == normalizedUnit);
      
      if (exists) {
        return false;
      }
      
      units.add(unit.trim());
      await box.put(_unitsKey, units);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Remove a unit
  static Future<bool> removeUnit(String unit) async {
    try {
      final box = HiveDatabase.settingsBox;
      final units = getUnits();
      
      units.removeWhere((u) => u.toLowerCase() == unit.toLowerCase());
      await box.put(_unitsKey, units);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if a unit exists
  static bool unitExists(String unit) {
    final units = getUnits();
    return units.any((u) => u.toLowerCase() == unit.toLowerCase());
  }
}
