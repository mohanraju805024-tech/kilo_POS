import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class CameraScannerSettingsPage extends StatefulWidget {
  const CameraScannerSettingsPage({super.key});

  @override
  State<CameraScannerSettingsPage> createState() => _CameraScannerSettingsPageState();
}

class _CameraScannerSettingsPageState extends State<CameraScannerSettingsPage> {
  @override
  void initState() {
    super.initState();
    // Load scanner settings when page opens
    context.read<AppConfigBloc>().add(LoadScannerSettingsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Camera Scanner',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocBuilder<AppConfigBloc, AppConfigState>(
        builder: (context, state) {
          return Column(
            children: [
              const SizedBox(height: 16),
              // Scanner Enable/Disable Toggle
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[100]!),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.qr_code_scanner,
                      color: AppTheme.primaryColor,
                      size: 24,
                    ),
                  ),
                  title: const Text(
                    'Enable Barcode Scanner',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      state.scannerEnabled
                          ? 'Scanner is active on Home/Billing page'
                          : 'Scanner is hidden on Home/Billing page',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ),
                  trailing: Switch.adaptive(
                    value: state.scannerEnabled,
                    activeColor: AppTheme.primaryColor,
                    onChanged: (value) {
                      context.read<AppConfigBloc>().add(
                            SetScannerEnabledEvent(value),
                          );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Info Section
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue[700],
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'When enabled, the camera preview will appear on the Home/Billing page for scanning barcodes. '
                        'When disabled, the search bar will expand to fill the space.',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Footer
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Scanner preference is saved automatically',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
