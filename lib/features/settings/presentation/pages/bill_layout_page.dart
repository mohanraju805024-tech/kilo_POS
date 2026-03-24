import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/bill_layout.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class BillLayoutPage extends StatefulWidget {
  const BillLayoutPage({super.key});

  @override
  State<BillLayoutPage> createState() => _BillLayoutPageState();
}

class _BillLayoutPageState extends State<BillLayoutPage> {
  @override
  void initState() {
    super.initState();
    context.read<AppConfigBloc>().add(LoadBillLayoutsEvent());
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bill Layout',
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
      body: BlocConsumer<AppConfigBloc, AppConfigState>(
        listener: (context, state) {
          if (state.status == AppConfigStatus.passwordInvalid) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Incorrect password'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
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
    if (state.billLayouts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No Bill Layouts',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to add a custom bill layout',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.billLayouts.length,
      itemBuilder: (context, index) {
        final layout = state.billLayouts[index];
        return _buildLayoutItem(layout);
      },
    );
  }

  Widget _buildLayoutItem(BillLayout layout) {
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
            child: Icon(Icons.receipt, color: AppTheme.primaryColor),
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
                  '${layout.paperWidth}mm paper',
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

  void _showAddEditDialog(BuildContext context, BillLayout? existingLayout) {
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

  void _showLayoutForm(BuildContext context, BillLayout? existingLayout) {
    final nameController = TextEditingController(text: existingLayout?.name ?? '');
    final headerController = TextEditingController(text: existingLayout?.headerText ?? '');
    final footerController = TextEditingController(text: existingLayout?.footerText ?? '');
    bool showLogo = existingLayout?.showLogo ?? true;
    int paperWidth = existingLayout?.paperWidth ?? 58;
    bool isDefault = existingLayout?.isDefault ?? false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(existingLayout == null ? 'Add Bill Layout' : 'Edit Bill Layout'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Layout Name',
                    hintText: 'e.g., Standard Bill',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: headerController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Header Text',
                    hintText: 'Company name, address',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: footerController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Footer Text',
                    hintText: 'Thank you message',
                  ),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Show Logo'),
                  value: showLogo,
                  onChanged: (value) => setState(() => showLogo = value),
                ),
                const SizedBox(height: 8),
                // Paper Width: TextField with dropdown menu for presets
                _buildNumericInputWithPresets(
                  label: 'Paper Width',
                  suffix: 'mm',
                  value: paperWidth.toString(),
                  presets: const ['58', '80'],
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null && parsed > 0) {
                      setState(() => paperWidth = parsed);
                    }
                  },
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

                final layout = BillLayout(
                  id: existingLayout?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  headerText: headerController.text,
                  footerText: footerController.text,
                  showLogo: showLogo,
                  paperWidth: paperWidth,
                  isDefault: isDefault,
                );

                context.read<AppConfigBloc>().add(SaveBillLayoutEvent(layout));
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, BillLayout layout) {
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
              context.read<AppConfigBloc>().add(DeleteBillLayoutEvent(layout.id));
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
