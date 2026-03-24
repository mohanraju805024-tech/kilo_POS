import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/barcode_layout.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class BarcodeLayoutPage extends StatefulWidget {
  const BarcodeLayoutPage({super.key});

  @override
  State<BarcodeLayoutPage> createState() => _BarcodeLayoutPageState();
}

class _BarcodeLayoutPageState extends State<BarcodeLayoutPage> {
  @override
  void initState() {
    super.initState();
    context.read<AppConfigBloc>().add(LoadBarcodeLayoutsEvent());
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Barcode Layout',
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
              Expanded(
                child: _buildLayoutList(state),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(context, null),
        backgroundColor: AppTheme.primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Layout', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildLayoutList(AppConfigState state) {
    if (state.barcodeLayouts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.qr_code, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No Barcode Layouts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to add a custom barcode layout',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.barcodeLayouts.length,
      itemBuilder: (context, index) {
        final layout = state.barcodeLayouts[index];
        return _buildLayoutItem(layout);
      },
    );
  }

  Widget _buildLayoutItem(BarcodeLayout layout) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: layout.isDefault ? AppTheme.primaryColor : Colors.grey[100]!,
          width: layout.isDefault ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.qr_code, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      layout.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    if (layout.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'DEFAULT',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${layout.barcodeType} - ${layout.labelSize} size',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _showAddEditDialog(context, layout);
              } else if (value == 'delete') {
                _showDeleteDialog(context, layout);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddEditDialog(BuildContext context, BarcodeLayout? existingLayout) {
    // First check password
    _showPasswordDialog(context, onValidated: () {
      _showLayoutForm(context, existingLayout);
    });
  }

  void _showPasswordDialog(BuildContext context, {required VoidCallback onValidated}) {
    // Reset the password validation state BEFORE showing the dialog
    // This ensures the BLoC is in a clean state for fresh validation
    context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
    
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => BlocListener<AppConfigBloc, AppConfigState>(
        listener: (context, state) {
          if (state.status == AppConfigStatus.passwordValidated || 
              state.status == AppConfigStatus.masterPasswordAccepted) {
            // Password is valid, proceed
            Navigator.pop(dialogContext);
            onValidated();
            // Clear the password validation state after success
            context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
          } else if (state.status == AppConfigStatus.passwordInvalid) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Incorrect password'),
                backgroundColor: Colors.red,
              ),
            );
          } else if (state.status == AppConfigStatus.firstLaunch) {
            // First launch - 'admin' was entered, proceed
            Navigator.pop(dialogContext);
            onValidated();
            context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
          }
        },
        child: AlertDialog(
          title: const Text('Enter Password'),
          content: TextField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              hintText: 'Enter admin password',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final password = passwordController.text.trim();
                if (password.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter password')),
                  );
                  return;
                }
                // Check for master override password '8073'
                if (password == '8073') {
                  context.read<AppConfigBloc>().add(
                    MasterPasswordOverrideEvent(password: password),
                  );
                } else {
                  context.read<AppConfigBloc>().add(
                    ValidatePasswordEvent(password: password),
                  );
                }
              },
              child: const Text('Validate'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLayoutForm(BuildContext context, BarcodeLayout? existingLayout) {
    final nameController = TextEditingController(text: existingLayout?.name ?? '');
    String barcodeType = existingLayout?.barcodeType ?? 'CODE128';
    bool includePrice = existingLayout?.includePrice ?? true;
    bool includeName = existingLayout?.includeName ?? true;
    String labelSize = existingLayout?.labelSize ?? 'medium';
    int stickerWidth = existingLayout?.stickerWidth ?? 50;
    int stickerHeight = existingLayout?.stickerHeight ?? 25;
    String stickerLayoutTemplate = existingLayout?.stickerLayoutTemplate ?? 'single';
    bool isDefault = existingLayout?.isDefault ?? false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(existingLayout == null ? 'Add Barcode Layout' : 'Edit Barcode Layout'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Layout Name',
                    hintText: 'e.g., Price Label',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: barcodeType,
                  decoration: const InputDecoration(
                    labelText: 'Barcode Type',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'CODE128', child: Text('CODE128')),
                    DropdownMenuItem(value: 'QR', child: Text('QR Code')),
                    DropdownMenuItem(value: 'EAN13', child: Text('EAN-13')),
                    DropdownMenuItem(value: 'EAN8', child: Text('EAN-8')),
                    DropdownMenuItem(value: 'UPC', child: Text('UPC-A')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => barcodeType = value);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: labelSize,
                  decoration: const InputDecoration(
                    labelText: 'Label Size',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'small', child: Text('Small')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'large', child: Text('Large')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => labelSize = value);
                  },
                ),
                const SizedBox(height: 16),
                // Sticker Width: TextField with dropdown menu for presets
                _buildNumericInputWithPresets(
                  context: context,
                  label: 'Sticker Width',
                  suffix: 'mm',
                  value: stickerWidth.toString(),
                  presets: const ['50', '40', '30', '80'],
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null && parsed > 0) {
                      setState(() => stickerWidth = parsed);
                    }
                  },
                ),
                const SizedBox(height: 16),
                // Sticker Height: TextField with dropdown menu for presets
                _buildNumericInputWithPresets(
                  context: context,
                  label: 'Sticker Height',
                  suffix: 'mm',
                  value: stickerHeight.toString(),
                  presets: const ['25', '20', '15', '30'],
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null && parsed > 0) {
                      setState(() => stickerHeight = parsed);
                    }
                  },
                ),
                const SizedBox(height: 16),
                // Sticker Layout Template: Dropdown for single or two-column
                DropdownButtonFormField<String>(
                  value: stickerLayoutTemplate,
                  decoration: const InputDecoration(
                    labelText: 'Sticker Layout Template',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'single',
                      child: Text('Single Label (Standard)'),
                    ),
                    DropdownMenuItem(
                      value: 'two_column',
                      child: Text('2-Column Label (Side-by-Side)'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => stickerLayoutTemplate = value);
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Include Price'),
                  value: includePrice,
                  onChanged: (value) => setState(() => includePrice = value),
                ),
                SwitchListTile(
                  title: const Text('Include Product Name'),
                  value: includeName,
                  onChanged: (value) => setState(() => includeName = value),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Set as Default'),
                  value: isDefault,
                  onChanged: (value) => setState(() => isDefault = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a name')),
                  );
                  return;
                }

                final layout = BarcodeLayout(
                  id: existingLayout?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  barcodeType: barcodeType,
                  includePrice: includePrice,
                  includeName: includeName,
                  labelSize: labelSize,
                  stickerWidth: stickerWidth,
                  stickerHeight: stickerHeight,
                  stickerLayoutTemplate: stickerLayoutTemplate,
                  isDefault: isDefault,
                );

                context.read<AppConfigBloc>().add(SaveBarcodeLayoutEvent(layout));
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, BarcodeLayout layout) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Layout'),
        content: Text('Are you sure you want to delete "${layout.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<AppConfigBloc>().add(DeleteBarcodeLayoutEvent(layout.id));
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Builds a TextField with a PopupMenuButton for preset values.
  /// Allows free-text entry while providing quick access to common presets.
  Widget _buildNumericInputWithPresets({
    required BuildContext context,
    required String label,
    required String suffix,
    required String value,
    required List<String> presets,
    required ValueChanged<String> onChanged,
  }) {
    final controller = TextEditingController(text: value);
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        suffixIcon: PopupMenuButton<String>(
          icon: const Icon(Icons.arrow_drop_down),
          tooltip: 'Select preset',
          onSelected: (selectedValue) {
            controller.text = selectedValue;
            onChanged(selectedValue);
          },
          itemBuilder: (context) => presets
              .map((preset) => PopupMenuItem<String>(
                    value: preset,
                    child: Text('$preset $suffix'),
                  ))
              .toList(),
        ),
      ),
      onChanged: onChanged,
    );
  }
}
