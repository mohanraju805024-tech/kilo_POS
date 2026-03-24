import 'dart:io';
import 'package:fpdart/fpdart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:app_settings/app_settings.dart';
import 'package:external_path/external_path.dart';
import '../error/failure.dart';

/// Folder names for external storage
/// NEW STRUCTURE as per requirements:
/// /storage/emulated/0/Download/billing_app/
/// /storage/emulated/0/flutter billing app downloads/
class ExternalFolders {
  // Root folder names - MUST match exactly as specified
  // Using billing_app in Downloads folder for persistent backup
  static const String autoBackup = 'billing_app';
  static const String downloads = 'flutter billing app downloads';
  
  // Sub-folders inside downloads
  static const String sampleFormats = 'sample formats';
  static const String invoices = 'invoices';
  static const String salesReports = 'sales reports';
  
  // Legacy - kept for backward compatibility but maps to new structure
  static const String backups = 'backups';
  static const String posDownloads = 'flutter billing app downloads';
}

/// Enum for external folder types
enum ExternalFolderType {
  sampleFormats,   // → flutter billing app downloads/sample formats
  invoices,        // → flutter billing app downloads/invoices
  salesReports,    // → flutter billing app downloads/sales reports
  backups,         // → billing_app (for auto-backups)
  exports,         // → billing_app/exports (for user exports)
}

class FileUtils {
  /// Track if storage permission has been granted
  static bool _storagePermissionGranted = false;
  
  /// Check if storage permission is already granted
  static bool get hasStoragePermission => _storagePermissionGranted;
  
  /// Request storage permission for Android
  /// For Android 11+ (API 30+), requests MANAGE_EXTERNAL_STORAGE permission
  /// This is CRITICAL for creating folders in external storage
  static Future<Either<Failure, bool>> requestStoragePermission() async {
    try {
      if (Platform.isAndroid) {
        // Check if we already have MANAGE_EXTERNAL_STORAGE permission
        var manageStatus = await Permission.manageExternalStorage.status;
        
        if (manageStatus.isGranted) {
          _storagePermissionGranted = true;
          return const Right(true);
        }
        
        if (manageStatus.isDenied) {
          // Request MANAGE_EXTERNAL_STORAGE permission
          manageStatus = await Permission.manageExternalStorage.request();
          
          if (manageStatus.isGranted) {
            _storagePermissionGranted = true;
            return const Right(true);
          }
        }
        
        // Permission denied or permanently denied
        if (manageStatus.isPermanentlyDenied) {
          return const Left(StorageFailure(
            'Storage permission permanently denied. Please enable it in app settings to create backup and export folders.',
          ));
        }
        
        // Also check legacy storage permission for older Android versions
        var storageStatus = await Permission.storage.status;
        
        if (storageStatus.isDenied) {
          storageStatus = await Permission.storage.request();
        }
        
        if (storageStatus.isGranted) {
          _storagePermissionGranted = true;
          return const Right(true);
        }
        
        return const Left(StorageFailure(
          'Storage permission denied. The app needs storage access to create backup and export folders.',
        ));
      }
      
      // iOS doesn't need explicit storage permission for documents
      return const Right(true);
    } catch (e) {
      return Left(StorageFailure('Failed to request storage permission: $e'));
    }
  }

  /// Check if MANAGE_EXTERNAL_STORAGE permission is granted
  static Future<bool> isManageExternalStorageGranted() async {
    if (Platform.isAndroid) {
      final status = await Permission.manageExternalStorage.status;
      return status.isGranted;
    }
    return true;
  }

  /// Open app settings for the user to manually grant MANAGE_EXTERNAL_STORAGE permission
  static Future<void> openStorageSettings() async {
    // On Android, this opens the app's settings page where user can grant storage permission
    await AppSettings.openAppSettings();
  }

  /// Open app settings (general)
  static Future<void> openAppSettings() async {
    await AppSettings.openAppSettings();
  }

  /// Get the external downloads directory
  /// This creates "flutter billing app downloads" folder accessible from file managers
  /// Path: /storage/emulated/0/flutter billing app downloads/
  static Future<Either<Failure, Directory>> getDownloadsDirectoryNew() async {
    try {
      // Request permissions first
      final permResult = await requestStoragePermission();
      if (permResult.isLeft()) {
        return Left(permResult.getLeft().getOrElse(() => 
          StorageFailure('Permission denied')));
      }

      if (Platform.isAndroid) {
        // Navigate to primary external storage /storage/emulated/0/
        final externalDir = Directory('/storage/emulated/0');
        
        if (await externalDir.exists()) {
          // Create the exact folder name as specified: "flutter billing app downloads"
          final downloadsDir = Directory('${externalDir.path}/${ExternalFolders.downloads}');
          
          if (!await downloadsDir.exists()) {
            await downloadsDir.create(recursive: true);
          }
          
          return Right(downloadsDir);
        }
        
        // Fallback: try using Downloads directory
        final downloadDir = await getDownloadsDirectory();
        if (downloadDir != null) {
          final appDownloadsDir = Directory('${downloadDir.path}/${ExternalFolders.downloads}');
          if (!await appDownloadsDir.exists()) {
            await appDownloadsDir.create(recursive: true);
          }
          return Right(appDownloadsDir);
        }
        
        return const Left(StorageFailure('Could not access external storage'));
      } else {
        // For iOS, use the documents directory
        final docDir = await getApplicationDocumentsDirectory();
        final downloadsDir = Directory('${docDir.path}/${ExternalFolders.downloads}');
        if (!await downloadsDir.exists()) {
          await downloadsDir.create(recursive: true);
        }
        return Right(downloadsDir);
      }
    } catch (e) {
      return Left(StorageFailure('Failed to get downloads directory: $e'));
    }
  }

  /// Get the auto backup directory
  /// Creates "billing_app" folder in Downloads for persistent backup
  /// Path: /storage/emulated/0/Download/billing_app/
  /// This location survives app uninstallation
  static Future<Either<Failure, Directory>> getAutoBackupDirectoryNew() async {
    try {
      // Request permissions first
      final permResult = await requestStoragePermission();
      if (permResult.isLeft()) {
        return Left(permResult.getLeft().getOrElse(() => 
          StorageFailure('Permission denied')));
      }

      if (Platform.isAndroid) {
        // Use external_path package for reliable Downloads directory access
        try {
          // Get the Downloads directory using external_path
          final downloadsPath = await ExternalPath.getExternalStoragePublicDirectory(
            'Download',
          );
          
          // Create billing_app in Downloads folder
          final backupDir = Directory('$downloadsPath/${ExternalFolders.autoBackup}');
          
          if (!await backupDir.exists()) {
            await backupDir.create(recursive: true);
          }
          
          return Right(backupDir);
        } catch (e) {
          // Fallback: try manual path navigation
          final downloadsDir = Directory('/storage/emulated/0/Download');
          
          if (await downloadsDir.exists()) {
            final backupDir = Directory('${downloadsDir.path}/${ExternalFolders.autoBackup}');
            
            if (!await backupDir.exists()) {
              await backupDir.create(recursive: true);
            }
            
            return Right(backupDir);
          }
          
          // Final fallback: try using path_provider's external storage directory
          final externalDir = await getExternalStorageDirectory();
          if (externalDir != null) {
            String path = externalDir.path;
            if (path.contains('/Android/data/')) {
              path = path.substring(0, path.indexOf('/Android/data/'));
            } else if (path.contains('/Android/obb/')) {
              path = path.substring(0, path.indexOf('/Android/obb/'));
            }
            
            final downloadPath = '$path/Download/${ExternalFolders.autoBackup}';
            final backupDir = Directory(downloadPath);
            
            if (!await backupDir.exists()) {
              await backupDir.create(recursive: true);
            }
            return Right(backupDir);
          }
          
          return Left(StorageFailure('Could not access Downloads folder: $e'));
        }
      } else {
        // For iOS, use the documents directory
        final docDir = await getApplicationDocumentsDirectory();
        final backupDir = Directory('${docDir.path}/${ExternalFolders.autoBackup}');
        if (!await backupDir.exists()) {
          await backupDir.create(recursive: true);
        }
        return Right(backupDir);
      }
    } catch (e) {
      return Left(StorageFailure('Failed to get auto backup directory: $e'));
    }
  }

  /// Get the billing_app directory path (alias for getAutoBackupDirectoryNew)
  /// This is the public directory that survives app uninstallation
  static Future<Either<Failure, Directory>> getBillingAppBackupDirectory() async {
    return getAutoBackupDirectoryNew();
  }

  /// Legacy method - redirects to new downloads folder
  /// @deprecated Use getDownloadsDirectoryNew() instead
  static Future<Either<Failure, Directory>> getPosDownloadsDirectory() async {
    return getDownloadsDirectoryNew();
  }

  /// Get subdirectory within downloads folder
  /// Handles both downloads subfolders AND auto-backup folder
  static Future<Either<Failure, Directory>> getExternalSubdirectory(
    ExternalFolderType folderType,
  ) async {
    try {
      // For backups, use the auto backup folder instead of downloads
      if (folderType == ExternalFolderType.backups) {
        final backupDirResult = await getAutoBackupDirectoryNew();
        return backupDirResult;
      }
      
      // For other folders, use downloads folder
      final downloadsResult = await getDownloadsDirectoryNew();
      
      return downloadsResult.fold(
        (failure) => Left(failure),
        (downloadsDir) async {
          String subfolderName;
          switch (folderType) {
            case ExternalFolderType.sampleFormats:
              subfolderName = ExternalFolders.sampleFormats;
              break;
            case ExternalFolderType.invoices:
              subfolderName = ExternalFolders.invoices;
              break;
            case ExternalFolderType.salesReports:
              subfolderName = ExternalFolders.salesReports;
              break;
            case ExternalFolderType.backups:
              // This case is handled above
              subfolderName = ExternalFolders.backups;
              break;
            case ExternalFolderType.exports:
              // Use the auto backup directory for exports
              return getAutoBackupDirectoryNew();
          }
          
          final subDir = Directory('${downloadsDir.path}/$subfolderName');
          
          if (!await subDir.exists()) {
            await subDir.create(recursive: true);
          }
          
          return Right(subDir);
        },
      );
    } catch (e) {
      return Left(StorageFailure('Failed to get subdirectory: $e'));
    }
  }

  /// Save a file to external storage
  static Future<Either<Failure, File>> saveFileToExternal(
    String fileName,
    List<int> bytes, {
    ExternalFolderType? folderType,
  }) async {
    try {
      if (folderType != null) {
        final subDirResult = await getExternalSubdirectory(folderType);
        
        return subDirResult.fold(
          (failure) => Left(failure),
          (subDir) async {
            final file = File('${subDir.path}/$fileName');
            await file.writeAsBytes(bytes);
            return Right(file);
          },
        );
      } else {
        // Save directly to pos downloads root
        final posDownloadsResult = await getPosDownloadsDirectory();
        
        return posDownloadsResult.fold(
          (failure) => Left(failure),
          (posDownloadsDir) async {
            final file = File('${posDownloadsDir.path}/$fileName');
            await file.writeAsBytes(bytes);
            return Right(file);
          },
        );
      }
    } catch (e) {
      return Left(StorageFailure('Failed to save file: $e'));
    }
  }

  /// Get list of files in a folder
  static Future<Either<Failure, List<FileSystemEntity>>> getFilesInFolder(
    ExternalFolderType folderType,
  ) async {
    try {
      final subDirResult = await getExternalSubdirectory(folderType);
      
      return subDirResult.fold(
        (failure) => Left(failure),
        (subDir) async {
          final files = await subDir.list().toList();
          return Right(files);
        },
      );
    } catch (e) {
      return Left(StorageFailure('Failed to list files: $e'));
    }
  }

  /// Delete a file
  static Future<Either<Failure, bool>> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return const Right(true);
      }
      return const Right(false);
    } catch (e) {
      return Left(StorageFailure('Failed to delete file: $e'));
    }
  }

  /// Copy a file to external storage
  static Future<Either<Failure, File>> copyFileToExternal(
    String sourcePath,
    String fileName, {
    ExternalFolderType? folderType,
  }) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        return const Left(StorageFailure('Source file does not exist'));
      }

      final bytes = await sourceFile.readAsBytes();
      return saveFileToExternal(fileName, bytes, folderType: folderType);
    } catch (e) {
      return Left(StorageFailure('Failed to copy file: $e'));
    }
  }

  /// Check if external storage is available
  static Future<bool> isExternalStorageAvailable() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.storage.status;
        return status.isGranted;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get the backup directory path (uses new auto backup folder)
  static Future<Either<Failure, Directory>> getBackupDirectory() async {
    return getAutoBackupDirectoryNew();
  }

  /// Legacy alias for backward compatibility
  static Future<Either<Failure, Directory>> getBackupDirectoryLegacy() async {
    return getExternalSubdirectory(ExternalFolderType.backups);
  }

  /// Create a timestamped backup filename
  static String generateBackupFilename() {
    final now = DateTime.now();
    final timestamp = '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    return 'quickbill_backup_$timestamp.hive';
  }

  /// Get subfolder for external folder type (legacy method)
  static Future<Either<Failure, Directory>> getSubfolder(ExternalFolderType folderType) async {
    return getExternalSubdirectory(folderType);
  }

  /// Save bytes to a file (legacy method for compatibility)
  /// Note: Parameter order is (bytes, fileName, folderType) to match existing code
  static Future<Either<Failure, File>> saveBytesToFile(
    List<int> bytes,
    String fileName, {
    ExternalFolderType? folderType,
  }) async {
    final result = await saveFileToExternal(fileName, bytes, folderType: folderType);
    return result;
  }

  /// Save string to a file (legacy method for compatibility)
  /// Note: Parameter order is (content, fileName, folderType) to match existing code
  static Future<Either<Failure, File>> saveStringToFile(
    String content,
    String fileName, {
    ExternalFolderType? folderType,
  }) async {
    final bytes = content.codeUnits;
    return saveBytesToFile(bytes, fileName, folderType: folderType);
  }
}

/// Failure class for storage operations
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}
