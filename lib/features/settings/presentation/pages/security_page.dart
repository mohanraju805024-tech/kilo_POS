import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';
import '../../domain/entities/bill_layout.dart';
import '../../domain/entities/barcode_layout.dart';

class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _isPasswordVerified = false;
  bool _isFirstLaunch = false; // Track if this is first launch (no password set)
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  
  // Master override password
  static const String _masterOverridePassword = '8073';
  // First launch trigger password (not visible in UI)
  static const String _firstLaunchTriggerPassword = 'admin';

  @override
  void initState() {
    super.initState();
    // Check if this is first launch and load config
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
    _checkFirstLaunch();
  }

  void _checkFirstLaunch() {
    // Check if no password has been set yet
    final state = context.read<AppConfigBloc>().state;
    if (state.config == null || !state.config!.hasPassword) {
      setState(() {
        _isFirstLaunch = true;
      });
    }
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: BlocConsumer<AppConfigBloc, AppConfigState>(
          listener: (context, state) {
            if (state.status == AppConfigStatus.loaded && !_isPasswordVerified) {
              // If no password is set yet, still require the default "3543"
              // (handled in _verifyPassword)
            }
            if (state.status == AppConfigStatus.passwordValidated) {
              setState(() {
                _isPasswordVerified = true;
              });
              _currentPasswordController.clear();
              context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
            }
            if (state.status == AppConfigStatus.passwordInvalid) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Invalid password'),
                    backgroundColor: Colors.red),
              );
              context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
            }
          },
          builder: (context, state) {
            // Check for first launch state from bloc
            if (state.status == AppConfigStatus.firstLaunch || 
                (state.isFirstLaunch && !_isPasswordVerified)) {
              return _buildFirstLaunchSetupScreen(state);
            }

            // Check for master password override
            if (state.status == AppConfigStatus.masterPasswordAccepted) {
              return _buildSecuritySettingsScreen(state);
            }

            if (state.status == AppConfigStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!_isPasswordVerified) {
              return _buildPasswordVerificationScreen(state);
            } else {
              return _buildSecuritySettingsScreen(state);
            }
          },
        ),
      ),
    );
  }

  /// First launch screen - user must enter 'admin' to trigger password creation
  Widget _buildFirstLaunchSetupScreen(AppConfigState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome to Security Setup',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Enter the setup code to create your admin password.',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 32),
        const InputLabel(text: 'Setup Code'),
        const SizedBox(height: 8),
        TextField(
          controller: _currentPasswordController,
          obscureText: true, // Always hidden as per requirement
          decoration: const InputDecoration(
            hintText: 'Enter setup code',
          ),
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Continue',
          onPressed: () => _verifyPassword(),
          isLoading: state.status == AppConfigStatus.loading,
        ),
      ],
    );
  }

  Widget _buildPasswordVerificationScreen(AppConfigState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enter Admin Password',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Please enter the admin password to access security settings.',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 32),
        const InputLabel(text: 'Password'),
        const SizedBox(height: 8),
        TextField(
          controller: _currentPasswordController,
          obscureText: true, // Always hidden as per requirement
          decoration: const InputDecoration(
            hintText: 'Enter password',
          ),
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Verify Password',
          onPressed: () => _verifyPassword(),
          isLoading: state.status == AppConfigStatus.loading,
        ),
      ],
    );
  }

  Widget _buildSecuritySettingsScreen(AppConfigState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Security Settings',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Manage your app security and configuration.',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 32),

        // Change Password Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Change Password',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const InputLabel(text: 'New Password'),
              const SizedBox(height: 8),
              TextField(
                controller: _newPasswordController,
                obscureText: true, // Always hidden as per requirement
                decoration: const InputDecoration(
                  hintText: 'Enter new password',
                ),
              ),
              const SizedBox(height: 16),
              const InputLabel(text: 'Confirm New Password'),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true, // Always hidden as per requirement
                decoration: const InputDecoration(
                  hintText: 'Confirm new password',
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Update Password',
                onPressed: () => _updatePassword(),
                isLoading: state.status == AppConfigStatus.loading,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Import Layouts Section
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Import Layouts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Paste JSON content to import custom bill and barcode layouts.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Import Bill Layout',
                      onPressed: () => _showJsonImportDialog(
                        title: 'Import Bill Layout',
                        onImport: _importBillLayoutFromJson,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Import Barcode Layout',
                      onPressed: () => _showJsonImportDialog(
                        title: 'Import Barcode Layout',
                        onImport: _importBarcodeLayoutFromJson,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _verifyPassword() {
    final password = _currentPasswordController.text.trim();
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a password')),
      );
      return;
    }

    // Check for master override password first
    if (password == _masterOverridePassword) {
      setState(() {
        _isPasswordVerified = true;
      });
      _currentPasswordController.clear();
      return;
    }

    // If no password has been set (first launch), validate against 'admin'
    final config = context.read<AppConfigBloc>().state.config;
    if (config == null || !config.hasPassword) {
      if (password == _firstLaunchTriggerPassword) {
        setState(() {
          _isFirstLaunch = true;
          _isPasswordVerified = true;
        });
        _currentPasswordController.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Invalid setup code'),
              backgroundColor: Colors.red),
        );
      }
      return;
    }

    // Validate against stored password
    context.read<AppConfigBloc>().add(ValidatePasswordEvent(password: password));
  }

  void _updatePassword() {
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (newPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a new password')),
      );
      return;
    }

    if (confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm the new password')),
      );
      return;
    }

    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    if (newPassword.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Password must be at least 4 characters')),
      );
      return;
    }

    context.read<AppConfigBloc>().add(SetPasswordEvent(newPassword));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Password updated successfully'),
          backgroundColor: Colors.green),
    );
    _newPasswordController.clear();
    _confirmPasswordController.clear();
  }

  void _showJsonImportDialog({
    required String title,
    required void Function(String) onImport,
  }) {
    final jsonController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: jsonController,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: 'Paste JSON layout content here...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final jsonText = jsonController.text.trim();
              if (jsonText.isNotEmpty) {
                Navigator.of(dialogContext).pop();
                onImport(jsonText);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _importBillLayoutFromJson(String jsonText) {
    try {
      final Map<String, dynamic> layoutData = json.decode(jsonText);
      final layout = BillLayout(
        id: layoutData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: layoutData['name'] ?? 'Imported Layout',
        headerText: layoutData['headerText'] ?? '',
        footerText: layoutData['footerText'] ?? '',
        showLogo: layoutData['showLogo'] ?? true,
        paperWidth: layoutData['paperWidth'] ?? 58,
        isDefault: layoutData['isDefault'] ?? false,
      );
      context.read<AppConfigBloc>().add(SaveBillLayoutEvent(layout));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Bill layout imported successfully'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error importing bill layout: $e'),
            backgroundColor: Colors.red),
      );
    }
  }

  void _importBarcodeLayoutFromJson(String jsonText) {
    try {
      final Map<String, dynamic> layoutData = json.decode(jsonText);
      final layout = BarcodeLayout(
        id: layoutData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: layoutData['name'] ?? 'Imported Layout',
        barcodeType: layoutData['barcodeType'] ?? 'CODE128',
        includePrice: layoutData['includePrice'] ?? true,
        includeName: layoutData['includeName'] ?? true,
        labelSize: layoutData['labelSize'] ?? 'medium',
        stickerWidth: layoutData['stickerWidth'] ?? 50,
        stickerHeight: layoutData['stickerHeight'] ?? 25,
        isDefault: layoutData['isDefault'] ?? false,
      );
      context.read<AppConfigBloc>().add(SaveBarcodeLayoutEvent(layout));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Barcode layout imported successfully'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error importing barcode layout: $e'),
            backgroundColor: Colors.red),
      );
    }
  }
}
