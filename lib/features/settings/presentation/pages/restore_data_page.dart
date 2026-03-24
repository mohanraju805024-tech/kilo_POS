import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';
import '../bloc/backup_bloc.dart';

class RestoreDataPage extends StatefulWidget {
  const RestoreDataPage({super.key});

  @override
  State<RestoreDataPage> createState() => _RestoreDataPageState();
}

class _RestoreDataPageState extends State<RestoreDataPage> {
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVerified = false;
  bool _showPassword = false;
  
  // Master override password
  static const String _masterOverridePassword = '8073';

  @override
  void initState() {
    super.initState();
    // Load backup list when page opens (after password verification)
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _verifyPassword() {
    final password = _passwordController.text.trim();
    
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter password')),
      );
      return;
    }

    // Check for master override password
    if (password == _masterOverridePassword) {
      setState(() {
        _isPasswordVerified = true;
      });
      _passwordController.clear();
      // Load backup list
      context.read<BackupBloc>().add(LoadBackupListEvent());
      return;
    }

    // Check against stored password
    final config = context.read<AppConfigBloc>().state.config;
    if (config != null && config.hasPassword) {
      // Use bloc to validate
      context.read<AppConfigBloc>().add(ValidatePasswordEvent(password: password));
    } else {
      // No password set, use admin
      if (password == 'admin') {
        setState(() {
          _isPasswordVerified = true;
        });
        _passwordController.clear();
        context.read<BackupBloc>().add(LoadBackupListEvent());
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid password')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Restore Data',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocListener<AppConfigBloc, AppConfigState>(
        listener: (context, state) {
          if (state.status == AppConfigStatus.passwordValidated) {
            setState(() {
              _isPasswordVerified = true;
            });
            _passwordController.clear();
            context.read<BackupBloc>().add(LoadBackupListEvent());
          } else if (state.status == AppConfigStatus.passwordInvalid) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Invalid password')),
            );
          }
        },
        child: BlocListener<BackupBloc, BackupState>(
          listener: (context, state) {
            // Handle needsFilePicker state - automatically open file picker
            if (state.status == BackupStatus.needsFilePicker) {
              _openFilePicker();
            }
            
            // Handle restore success with restart dialog
            if (state.needsRestart && state.status == BackupStatus.success) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Restore Successful!'),
                  content: const Text(
                    'The app must now close to load your data. Please reopen it.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        // Exit the app to force complete restart
                        exit(0);
                      },
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
          },
          child: BlocBuilder<BackupBloc, BackupState>(
            builder: (context, backupState) {
              if (!_isPasswordVerified) {
                return _buildPasswordVerificationScreen();
              }
              return _buildRestoreScreen(backupState);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordVerificationScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter Admin Password',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Enter your admin password to access backup restoration.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 32),
          const InputLabel(text: 'Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordController,
            obscureText: true, // Always hidden for privacy
            decoration: const InputDecoration(
              hintText: 'Enter password',
            ),
          ),
          const SizedBox(height: 32),
          PrimaryButton(
            label: 'Verify Password',
            onPressed: _verifyPassword,
          ),
        ],
      ),
    );
  }

  Widget _buildRestoreScreen(BackupState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Restore Data',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Restore your data from a backup file.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 24),

          // 1-Click Auto Restore Button
          _buildAutoRestoreButton(state),
          const SizedBox(height: 16),

          // Divider with "or" text
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'OR',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 16),

          // Create backup button
          PrimaryButton(
            label: 'Create New Backup',
            onPressed: () {
              context.read<BackupBloc>().add(CreateBackupEvent());
            },
            isLoading: state.status == BackupStatus.creating,
          ),
          const SizedBox(height: 24),

          // Status messages
          if (state.status == BackupStatus.loading || state.status == BackupStatus.scanning)
            Center(
              child: Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    state.status == BackupStatus.scanning 
                        ? 'Scanning for latest backup...' 
                        : 'Loading...',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          
          if (state.status == BackupStatus.restoring)
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 8),
                  Text('Restoring data...'),
                ],
              ),
            ),
          
          if (state.errorMessage != null && state.status != BackupStatus.needsFilePicker)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text(state.errorMessage!)),
                ],
              ),
            ),
          
          if (state.successMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(child: Text(state.successMessage!)),
                ],
              ),
            ),

          // Backup list section
          const Text(
            'Available Backups',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Select a backup to restore your data manually.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          // Backup list
          if (state.status == BackupStatus.loaded || 
              state.status == BackupStatus.success ||
              state.status == BackupStatus.initial)
            _buildBackupList(state),
        ],
      ),
    );
  }

  /// Build the 1-Click Auto Restore button
  Widget _buildAutoRestoreButton(BackupState state) {
    final isLoading = state.status == BackupStatus.scanning || 
                      state.status == BackupStatus.restoring;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange[700]!, Colors.orange[500]!],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: isLoading ? null : () {
          context.read<BackupBloc>().add(AutoRestoreEvent());
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Text(
                isLoading 
                    ? (state.status == BackupStatus.scanning 
                        ? 'Scanning for backup...' 
                        : 'Restoring...')
                    : '1-Click Restore',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackupList(BackupState state) {
    if (state.backups.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'No backups found.\nCreate a backup to protect your data.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.backups.length,
      itemBuilder: (context, index) {
        final backup = state.backups[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Row(
            children: [
              const Icon(Icons.backup, color: Colors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backup',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(backup.timestamp),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // Restore button
              TextButton(
                onPressed: state.status == BackupStatus.restoring
                    ? null
                    : () => _showRestoreDialog(backup.path),
                child: state.status == BackupStatus.restoring
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Restore'),
              ),
              // Delete button
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _showDeleteDialog(backup.path),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRestoreDialog(String backupPath) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore Data'),
        content: const Text(
          'This will replace all current data with the backup. Are you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<BackupBloc>().add(RestoreBackupEvent(backupPath));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(String backupPath) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Backup'),
        content: const Text(
          'Are you sure you want to delete this backup? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<BackupBloc>().add(DeleteBackupEvent(backupPath));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Open file picker for manual backup selection (fallback)
  Future<void> _openFilePicker() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select Backup Folder',
      );

      if (result != null && mounted) {
        // Validate that it's a backup folder
        final backupDir = Directory(result);
        final hasHiveFiles = await _validateBackupFolder(backupDir);

        if (hasHiveFiles) {
          context.read<BackupBloc>().add(RestoreFromPickerEvent(result));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Selected folder does not contain valid backup files'),
              backgroundColor: Colors.red,
            ),
          );
          // Reset state to allow retry
          context.read<BackupBloc>().add(LoadBackupListEvent());
        }
      } else if (mounted) {
        // User cancelled - reset state
        context.read<BackupBloc>().add(LoadBackupListEvent());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting folder: $e'),
            backgroundColor: Colors.red,
          ),
        );
        context.read<BackupBloc>().add(LoadBackupListEvent());
      }
    }
  }

  /// Validate that the selected folder contains valid backup .hive files
  Future<bool> _validateBackupFolder(Directory dir) async {
    try {
      // Check for at least one known backup file
      final requiredFiles = [
        'products.hive',
        'shop.hive',
        'customers.hive',
        'sales.hive',
      ];

      await for (final entity in dir.list()) {
        if (entity is File) {
          final fileName = entity.path.split('/').last;
          if (requiredFiles.contains(fileName)) {
            return true;
          }
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
