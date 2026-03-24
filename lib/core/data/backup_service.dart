import 'dart:io';
import 'package:fpdart/fpdart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_archive/flutter_archive.dart';
import '../error/failure.dart';
import '../utils/file_utils.dart';
export '../utils/file_utils.dart' show ExternalFolderType;
import 'hive_database.dart';

/// Result of a backup operation
class BackupResult {
  final String backupPath;
  final DateTime timestamp;
  final List<String> filesBackedUp;

  const BackupResult({
    required this.backupPath,
    required this.timestamp,
    required this.filesBackedUp,
  });
}

/// Service for handling automated and manual backups
class BackupService {
  /// Create a backup of all Hive database files
  /// Routes to "flutter billing app auto backup" folder
  /// Returns Either<Failure, BackupResult>
  static Future<Either<Failure, BackupResult>> createBackup() async {
    try {
      // Get the new auto backup folder
      final folderResult = await FileUtils.getAutoBackupDirectoryNew();
      
      return folderResult.fold(
        (failure) => Left(failure),
        (backupRootFolder) async {
          try {
            final timestamp = DateTime.now();
            final backupDirName = 'QuickBill_Backup_${timestamp.millisecondsSinceEpoch}';
            final backupDir = Directory('${backupRootFolder.path}/$backupDirName');
            
            // Create backup directory
            await backupDir.create(recursive: true);
            
            final List<String> backedUpFiles = [];
            
            // Backup each Hive box
            await _backupBox(
              HiveDatabase.productBox,
              'products.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.shopBox,
              'shop.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.supplierBox,
              'suppliers.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.purchaseBox,
              'purchases.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.billLayoutBox,
              'bill_layouts.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.barcodeLayoutBox,
              'barcode_layouts.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.appConfigBox,
              'app_config.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.customerBox,
              'customers.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.creditTransactionBox,
              'credit_transactions.hive',
              backupDir.path,
              backedUpFiles,
            );
            await _backupBox(
              HiveDatabase.salesBox,
              'sales.hive',
              backupDir.path,
              backedUpFiles,
            );
            
            // Save metadata file
            final metadataContent = '''
Backup created: ${timestamp.toIso8601String()}
Files: ${backedUpFiles.join(', ')}
''';
            await File('${backupDir.path}/metadata.txt').writeAsString(metadataContent);
            
            return Right(BackupResult(
              backupPath: backupDir.path,
              timestamp: timestamp,
              filesBackedUp: backedUpFiles,
            ));
          } catch (e) {
            return Left(FileFailure('Failed to create backup: $e'));
          }
        },
      );
    } catch (e) {
      return Left(FileFailure('Backup failed: $e'));
    }
  }

  /// Backup a single Hive box
  static Future<void> _backupBox(
    Box box,
    String fileName,
    String backupPath,
    List<String> backedUpFiles,
  ) async {
    try {
      // Get the Hive box path
      final boxPath = box.path;
      if (boxPath != null) {
        final sourceFile = File(boxPath);
        if (await sourceFile.exists()) {
          final destPath = '$backupPath/$fileName';
          await sourceFile.copy(destPath);
          backedUpFiles.add(fileName);
        }
      }
    } catch (e) {
      // Continue with other boxes even if one fails
      backedUpFiles.add('$fileName (failed)');
    }
  }

  /// Restore from a backup
  /// CRITICAL FIX: Properly closes Hive, extracts files to correct location,
  /// clears old files, and prepares for restart
  /// Returns Either<Failure, bool>
  static Future<Either<Failure, bool>> restoreBackup(String backupPath) async {
    try {
      // ============================================================
      // STEP 1: CRITICAL - Close ALL Hive boxes FIRST
      // ============================================================
      // Use Hive.close() to ensure all boxes are properly closed
      await Hive.close();
      
      // Get the app's documents directory where Hive files are stored
      final documentsDir = await getApplicationDocumentsDirectory();
      final docsPath = documentsDir.path;
      
      // ============================================================
      // STEP 2: Handle ZIP file extraction if needed
      // ============================================================
      String extractionPath = backupPath;
      
      // Check if the backup is a zip file
      if (backupPath.toLowerCase().endsWith('.zip')) {
        final zipFile = File(backupPath);
        if (await zipFile.exists()) {
          // Extract zip directly to documents directory
          try {
            await ZipFile.extractToDirectory(
              zipFile: zipFile,
              destinationDir: Directory(docsPath),
            );
            // The extraction path becomes the docs path since we extracted directly
            extractionPath = docsPath;
          } catch (e) {
            return Left(FileFailure('Failed to extract backup zip: $e'));
          }
        } else {
          return const Left(FileFailure('Backup zip file not found'));
        }
      } else {
        // It's a folder - check if we need to look inside for files
        final backupDir = Directory(backupPath);
        if (!await backupDir.exists()) {
          return const Left(FileFailure('Backup directory does not exist'));
        }
        
        // Check if there's a nested backup folder inside (common extraction issue)
        // e.g., app_docs/billing_app/backup_123456/ instead of app_docs/backup_123456/
        final List<String> hiveFiles = [];
        await for (final entity in backupDir.list()) {
          if (entity is File && (entity.path.endsWith('.hive') || entity.path.endsWith('.lock'))) {
            hiveFiles.add(entity.path);
          }
        }
        
        // If no hive files in root, look for nested folders
        if (hiveFiles.isEmpty) {
          await for (final entity in backupDir.list()) {
            if (entity is Directory) {
              await for (final subEntity in entity.list()) {
                if (subEntity is File && 
                    (subEntity.path.endsWith('.hive') || subEntity.path.endsWith('.lock'))) {
                  hiveFiles.add(subEntity.path);
                  // Found nested structure - update extraction path
                  extractionPath = entity.path;
                }
              }
            }
          }
        }
      }
      
      // ============================================================
      // STEP 3: Clear OLD .hive and .lock files from documents directory
      // This prevents corrupted merges with stale data
      // ============================================================
      final docsDirectory = Directory(docsPath);
      await for (final entity in docsDirectory.list()) {
        if (entity is File) {
          final fileName = entity.path.toLowerCase();
          if (fileName.endsWith('.hive') || fileName.endsWith('.lock')) {
            try {
              await entity.delete();
            } catch (e) {
              // Ignore - file might be in use or already deleted
            }
          }
        }
      }
      
      // ============================================================
      // STEP 4: Copy backup files directly to documents directory
      // Files must be at: docsPath/products.hive NOT docsPath/products/products.hive
      // ============================================================
      final extractedDir = Directory(extractionPath);
      
      // List of expected backup files to restore
      final backupFiles = [
        'products.hive',
        'shop.hive',
        'suppliers.hive',
        'purchases.hive',
        'bill_layouts.hive',
        'barcode_layouts.hive',
        'app_config.hive',
        'customers.hive',
        'credit_transactions.hive',
        'sales.hive',
      ];
      
      // Restore each file from backup to documents directory
      await for (final entity in extractedDir.list()) {
        if (entity is File) {
          final fileName = entity.path.split('/').last.split('\\').last;
          
          // Check if this is a backup hive file we want to restore
          if (backupFiles.contains(fileName)) {
            final destPath = '$docsPath/$fileName';
            try {
              await entity.copy(destPath);
              
              // Also copy corresponding .lock file if it exists
              final lockFilePath = entity.path.replaceAll('.hive', '.lock');
              final lockFile = File(lockFilePath);
              if (await lockFile.exists()) {
                await lockFile.copy(destPath.replaceAll('.hive', '.lock'));
              }
            } catch (e) {
              // Log but continue - some boxes might not exist in backup
            }
          }
        }
      }
      
      // ============================================================
      // STEP 5: Return success - UI will handle the restart dialog
      // Do NOT reopen boxes here - the app must be restarted to reload data
      // ============================================================
      return const Right(true);
      
    } catch (e) {
      return Left(FileFailure('Restore failed: $e'));
    }
  }

  /// Get list of available backups
  /// Uses the new auto backup folder
  static Future<Either<Failure, List<BackupInfo>>> getBackupList() async {
    try {
      final folderResult = await FileUtils.getAutoBackupDirectoryNew();
      
      return folderResult.fold(
        (failure) => Left(failure),
        (backupFolder) async {
          try {
            final List<BackupInfo> backups = [];
            final dir = Directory(backupFolder.path);
            
            if (await dir.exists()) {
              await for (final entity in dir.list()) {
                if (entity is Directory) {
                  final metadataFile = File('${entity.path}/metadata.txt');
                  String timestamp = 'Unknown';
                  
                  if (await metadataFile.exists()) {
                    final content = await metadataFile.readAsString();
                    final match = RegExp(r'Backup created: (.+)').firstMatch(content);
                    if (match != null) {
                      timestamp = match.group(1) ?? 'Unknown';
                    }
                  }
                  
                  backups.add(BackupInfo(
                    path: entity.path,
                    timestamp: DateTime.tryParse(timestamp) ?? DateTime.now(),
                  ));
                }
              }
            }
            
            // Sort by timestamp (newest first)
            backups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            
            return Right(backups);
          } catch (e) {
            return Left(FileFailure('Failed to list backups: $e'));
          }
        },
      );
    } catch (e) {
      return Left(FileFailure('Failed to get backup list: $e'));
    }
  }

  /// Delete a backup
  static Future<Either<Failure, bool>> deleteBackup(String backupPath) async {
    try {
      final dir = Directory(backupPath);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      return const Right(true);
    } catch (e) {
      return Left(FileFailure('Failed to delete backup: $e'));
    }
  }

  /// Get the latest backup from billing_app directory
  /// Uses dart:io Directory to scan /storage/emulated/0/Download/billing_app/
  /// Returns the path of the most recent backup or null if none found
  /// This location survives app uninstallation
  static Future<Either<Failure, String?>> getLatestBackup() async {
    try {
      final folderResult = await FileUtils.getAutoBackupDirectoryNew();
      
      return folderResult.fold(
        (failure) => Left(failure),
        (backupFolder) async {
          try {
            final dir = Directory(backupFolder.path);
            
            // Check if directory exists
            if (!await dir.exists()) {
              return const Right(null);
            }
            
            // Find all backup subdirectories
            final List<BackupInfo> backups = [];
            
            await for (final entity in dir.list()) {
              if (entity is Directory) {
                // Check if it's a backup folder (starts with 'backup_')
                final folderName = entity.path.split('/').last;
                if (folderName.startsWith('QuickBill_Backup_')) {
                  // Read metadata to get timestamp
                  final metadataFile = File('${entity.path}/metadata.txt');
                  String timestamp = 'Unknown';
                  
                  if (await metadataFile.exists()) {
                    final content = await metadataFile.readAsString();
                    final match = RegExp(r'Backup created: (.+)').firstMatch(content);
                    if (match != null) {
                      timestamp = match.group(1) ?? 'Unknown';
                    }
                  }
                  
                  backups.add(BackupInfo(
                    path: entity.path,
                    timestamp: DateTime.tryParse(timestamp) ?? DateTime.now(),
                  ));
                }
              }
            }
            
            // Sort by timestamp (newest first)
            if (backups.isEmpty) {
              return const Right(null);
            }
            
            backups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            
            // Return the path of the most recent backup
            return Right(backups.first.path);
          } catch (e) {
            return Left(FileFailure('Failed to find latest backup: $e'));
          }
        },
      );
    } catch (e) {
      return Left(FileFailure('Failed to get latest backup: $e'));
    }
  }
}

/// Information about a backup
class BackupInfo {
  final String path;
  final DateTime timestamp;

  const BackupInfo({
    required this.path,
    required this.timestamp,
  });
}
