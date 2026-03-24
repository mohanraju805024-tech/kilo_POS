import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_settings/app_settings.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/data/hive_database.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/input_label.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../bloc/printer_bloc.dart';
import '../bloc/printer_event.dart';
import '../bloc/printer_state.dart';
import '../bloc/app_config_bloc.dart';
import '../bloc/app_config_event.dart';
import '../bloc/app_config_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Master override password
  static const String _masterOverridePassword = '8073';

  late final TextEditingController _labelFormatController;
  late final FocusNode _labelFormatFocusNode;
  late final TextEditingController _globalAlertQuantityController;
  late final TextEditingController _paperWidthController;

  @override
  void initState() {
    super.initState();
    // Initialize label format controller with current setting
    final currentFormat = HiveDatabase.settingsBox.get('defaultLabelFormat', defaultValue: 'Single Label') as String;
    _labelFormatController = TextEditingController(text: currentFormat);
    _labelFormatFocusNode = FocusNode();
    _labelFormatFocusNode.addListener(_onLabelFormatFocusChange);
    // Initialize global alert quantity controller
    final currentGlobalAlert = HiveDatabase.settingsBox.get('globalAlertQuantity', defaultValue: 0.0);
    _globalAlertQuantityController = TextEditingController(text: currentGlobalAlert.toString());
    // Initialize thermal paper width controller
    final currentPaperWidth = HiveDatabase.settingsBox.get('paperWidthMm', defaultValue: 80.0);
    _paperWidthController = TextEditingController(text: currentPaperWidth.toString());
    // Re-initialize printer state whenever settings page opens
    context.read<PrinterBloc>().add(InitPrinterEvent());
  }

  void _onLabelFormatFocusChange() {
    // When focus is lost, save the custom text if it's not empty
    if (!_labelFormatFocusNode.hasFocus && _labelFormatController.text.isNotEmpty && mounted) {
      setState(() {
        HiveDatabase.settingsBox.put('defaultLabelFormat', _labelFormatController.text);
      });
    }
  }

  @override
  void dispose() {
    _labelFormatFocusNode.removeListener(_onLabelFormatFocusChange);
    _labelFormatController.dispose();
    _labelFormatFocusNode.dispose();
    _globalAlertQuantityController.dispose();
    _paperWidthController.dispose();
    super.dispose();
  }

  /// Shows password verification dialog and navigates on success
  void _verifyAndNavigate(String route) async {
    // Reset the password validation state BEFORE showing the dialog
    // This ensures the BLoC is in a clean state for fresh validation
    context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
    
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: context.read<AppConfigBloc>(),
        child: BlocConsumer<AppConfigBloc, AppConfigState>(
          listener: (context, state) async {
            if (state.status == AppConfigStatus.passwordValidated) {
              Navigator.pop(dialogContext);
              // Clear the controller immediately upon successful validation
              passwordController.clear();
              
              // Navigate and wait for the user to return
              await context.push(route);
              
              // THIS RUNS WHEN THE USER COMES BACK:
              // Reset the password validation state so it can be triggered again
              // Use mounted check to avoid using context after widget is disposed
              if (!mounted) return;
              context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
            } else if (state.status == AppConfigStatus.passwordInvalid) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Incorrect password'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          builder: (context, state) {
            return AlertDialog(
              title: const Text('Enter Admin Password'),
              content: TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Enter admin password',
                ),
                onSubmitted: (value) {
                  _validatePassword(context, value, route, passwordController);
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    _validatePassword(context, passwordController.text, route, passwordController);
                  },
                  child: const Text('Verify'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _validatePassword(BuildContext context, String password, String route, TextEditingController controller) async {
    final trimmedPassword = password.trim();
    if (trimmedPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter password')),
      );
      return;
    }

    // Check for master override password
    if (trimmedPassword == _masterOverridePassword) {
      Navigator.pop(context);
      controller.clear();
      await context.push(route);
      // Reset state when user returns - check mounted to avoid context usage after dispose
      if (!mounted) return;
      context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
      return;
    }

    // Check against stored password
    final config = context.read<AppConfigBloc>().state.config;
    if (config != null && config.hasPassword) {
      context.read<AppConfigBloc>().add(ValidatePasswordEvent(password: trimmedPassword));
    } else {
      // No password set, use admin
      if (trimmedPassword == 'admin') {
        Navigator.pop(context);
        controller.clear();
        await context.push(route);
        // Reset state when user returns - check mounted to avoid context usage after dispose
        if (!mounted) return;
        context.read<AppConfigBloc>().add(ClearPasswordValidationEvent());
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
        title: const Text('Settings',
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
        child: Column(
          children: [
            // Profile Section
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
              child: BlocBuilder<ShopBloc, ShopState>(
                builder: (context, state) {
                  String shopName = 'Elite Groceries';
                  String initials = 'EG';
                  if (state is ShopLoaded && state.shop.name.isNotEmpty) {
                    shopName = state.shop.name;
                    final parts = shopName.split(' ');
                    initials = parts
                        .take(2)
                        .map((p) => p.isNotEmpty ? p[0].toUpperCase() : '')
                        .join('');
                    if (initials.isEmpty) initials = 'S';
                  }

                  return Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.2),
                                blurRadius: 15,
                                spreadRadius: 5,
                              )
                            ]),
                        alignment: Alignment.center,
                        child: Text(initials,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -1)),
                      ),
                      const SizedBox(height: 16),
                      Text(shopName.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // Management Section
            _buildSectionHeader('Management'),
            _buildListGroup(
              children: [
                _buildListItem(
                  icon: Icons.qr_code_scanner,
                  title: 'Products',
                  subtitle: 'Manage stock and barcodes',
                  onTap: () => context.push('/products'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.storefront,
                  title: 'Shop Details',
                  subtitle: 'Edit business info & address',
                  onTap: () => _verifyAndNavigate('/shop'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.people,
                  title: 'Suppliers',
                  subtitle: 'Manage suppliers',
                  onTap: () => context.push('/settings/suppliers'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.person_add,
                  title: 'Customer Directory',
                  subtitle: 'Manage customers',
                  onTap: () => context.push('/settings/customers'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.account_balance_wallet,
                  title: 'Creditor Balances',
                  subtitle: 'Manage credit & ledger',
                  onTap: () => _verifyAndNavigate('/settings/credit-management'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.shopping_cart,
                  title: 'Purchases',
                  subtitle: 'Purchase history & entry',
                  onTap: () => _verifyAndNavigate('/settings/purchases'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.history,
                  title: 'Detailed Purchase History',
                  subtitle: 'Search invoices & product history',
                  onTap: () => _verifyAndNavigate('/settings/purchases/detailed-history'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.receipt_long,
                  title: 'Sales History',
                  subtitle: 'Billing history & bills',
                  onTap: () => _verifyAndNavigate('/settings/sales'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.analytics,
                  title: 'Item-wise Sales Report',
                  subtitle: 'Product sales analytics',
                  onTap: () => context.push('/settings/product-analytics'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.shopping_bag,
                  title: 'Item-wise Purchase Report',
                  subtitle: 'Product purchase analytics',
                  onTap: () => _verifyAndNavigate('/settings/purchases/product-report'),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Alerts Section
            _buildSectionHeader('Alerts'),
            _buildListGroup(
              children: [
                _buildListItem(
                  icon: Icons.warning_amber,
                  title: 'Inventory Alerts',
                  subtitle: 'View out of stock products',
                  onTap: () => context.push('/settings/inventory-alerts'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.notifications_active,
                  title: 'Due Notifications',
                  subtitle: 'View pending due payments',
                  onTap: () => context.push('/settings/due-notifications'),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Hardware Section
            _buildSectionHeader('Hardware'),
            BlocConsumer<PrinterBloc, PrinterState>(
              listener: (context, state) {
                if (state.errorMessage != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(state.errorMessage!),
                      backgroundColor: Colors.red));
                } else if (state.status == PrinterStatus.connected) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Connected to printer'),
                      backgroundColor: Colors.green));
                }
              },
              builder: (context, state) {
                return _buildListGroup(
                  children: [
                    _buildListItem(
                      icon: Icons.print,
                      title: 'Print Device',
                      subtitleWidget: Row(
                        children: [
                          Text(
                            state.connectedMac != null
                                ? (state.connectedName ?? 'Printer connected')
                                : 'No printer connected',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[500]),
                          ),
                          if (state.connectedMac != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: Colors.teal[100],
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.teal[200]!)),
                              child: Text(
                                'CONNECTED',
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal[700]),
                              ),
                            ),
                          ]
                        ],
                      ),
                      trailingWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.status == PrinterStatus.scanning ||
                              state.status == PrinterStatus.connecting)
                            const SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                          else
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: () => context
                                  .read<PrinterBloc>()
                                  .add(RefreshPrinterEvent()),
                              color: AppTheme.primaryColor,
                            ),
                          IconButton(
                            icon: const Icon(Icons.settings),
                            onPressed: () {
                              AppSettings.openAppSettings(
                                  type: AppSettingsType.bluetooth);
                            },
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                    _buildDivider(),
                    _buildListItem(
                      icon: Icons.straighten,
                      title: 'Thermal Paper Width (mm)',
                      subtitle: 'Customize receipt paper width',
                      onTap: () {},
                      trailingWidget: SizedBox(
                        width: 80,
                        child: TextField(
                          controller: _paperWidthController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            hintText: '80',
                          ),
                          onSubmitted: (value) {
                            final parsedValue = double.tryParse(value);
                            if (parsedValue != null && parsedValue > 0 && parsedValue <= 300) {
                              HiveDatabase.settingsBox.put('paperWidthMm', parsedValue);
                            } else {
                              _paperWidthController.text = HiveDatabase.settingsBox.get('paperWidthMm', defaultValue: 80.0).toString();
                            }
                          },
                        ),
                      ),
                    ),
                    _buildDivider(),
                    _buildListItem(
                      icon: Icons.qr_code_scanner,
                      title: 'Camera Scanner',
                      subtitle: 'Enable/disable barcode scanner',
                      onTap: () => context.push('/settings/camera-scanner'),
                    ),
                    _buildDivider(),
                    _buildListItem(
                      icon: Icons.devices,
                      title: 'Device Management',
                      subtitle: 'Rename printer, manage connections',
                      onTap: () => context.push('/settings/device-management'),
                    ),
                  ],
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                "To connect a new device, tap on the Settings gear to pair in phone's Bluetooth settings, then return and hit Refresh.",
                style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[500]),
              ),
            ),

            const SizedBox(height: 24),

            // Configuration Section
            _buildSectionHeader('Configuration'),
            _buildListGroup(
              children: [
                _buildListItem(
                  icon: Icons.lock,
                  title: 'Security',
                  subtitle: 'Password & layout imports',
                  onTap: () => context.push('/settings/security'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.restore,
                  title: 'Backup & Restore',
                  subtitle: 'Backup & restore data',
                  onTap: () => _verifyAndNavigate('/settings/restore-data'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.qr_code,
                  title: 'UPI/Payment Setup',
                  subtitle: 'UPI ID & payment QR code',
                  onTap: () => _verifyAndNavigate('/settings/upi-payment'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.shopping_bag,
                  title: 'Checkout Settings',
                  subtitle: 'Customize checkout experience',
                  onTap: () => _verifyAndNavigate('/settings/checkout-settings'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.straighten,
                  title: 'Product Units',
                  subtitle: 'Manage product measurement units',
                  onTap: () => context.push('/settings/units'),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Payment Method Controls Section
            _buildSectionHeader('Payment Methods'),
            _buildPaymentMethodControls(),

            const SizedBox(height: 24),

            // Product Action Controls Section
            _buildSectionHeader('Product Action Controls'),
            _buildProductActionControls(),

            const SizedBox(height: 24),

            // Layout Section
            _buildSectionHeader('Layout'),
            _buildListGroup(
              children: [
                _buildListItem(
                  icon: Icons.view_agenda,
                  title: 'Layout Configuration',
                  subtitle: 'Customize bill & barcode layouts',
                  onTap: () => _verifyAndNavigate('/settings/layout-config'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.qr_code,
                  title: 'Print Barcode Labels',
                  subtitle: 'Generate barcode labels for products',
                  onTap: () => context.push('/print-barcodes'),
                ),
              ],
            ),

            const SizedBox(height: 32),
            Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Developer Info',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Developer : Chirag Raj Purohit',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final Uri url = Uri.parse('tel:+917483292225');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text(
                        'Contact Number : +91 7483292225',
                        style: TextStyle(fontSize: 14, color: Colors.blue, decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                  SizedBox(height: 4),
                  InkWell(
                    onTap: () async {
                      final Uri url = Uri.parse('mailto:chiragvijayraj@gmail.com');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text(
                        'E-mail : chiragvijayraj@gmail.com',
                        style: TextStyle(fontSize: 14, color: Colors.blue, decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                  SizedBox(height: 24),
                ],
              ),
            ),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2),
        ),
      ),
    );
  }

  Widget _buildListGroup({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Colors.grey[50], indent: 64);
  }

  Widget _buildListItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? subtitleWidget,
    Widget? trailingWidget,
    IconData? trailingIcon = Icons.chevron_right,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppTheme.primaryColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                  if (subtitleWidget != null) ...[
                    const SizedBox(height: 4),
                    subtitleWidget,
                  ]
                ],
              ),
            ),
            if (trailingWidget != null)
              trailingWidget
            else if (trailingIcon != null)
              Icon(trailingIcon, color: Colors.grey[300]),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodControls() {
    final settingsBox = HiveDatabase.settingsBox;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.money, color: Colors.green, size: 20),
            ),
            title: const Text(
              'Enable Cash Payment',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Allow payments via cash',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('enableCash', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('enableCash', value);
              });
            },
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey[50], indent: 64),
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.qr_code, color: Colors.purple, size: 20),
            ),
            title: const Text(
              'Enable UPI Payment',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Allow payments via UPI QR',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('enableUPI', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('enableUPI', value);
              });
            },
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey[50], indent: 64),
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.credit_card, color: Colors.blue, size: 20),
            ),
            title: const Text(
              'Enable Card Payment',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Allow payments via card',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('enableCard', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('enableCard', value);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProductActionControls() {
    final settingsBox = HiveDatabase.settingsBox;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Column(
        children: [
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.qr_code, color: Colors.purple, size: 20),
            ),
            title: const Text(
              'Enable Print Label Button',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Show print sticker button in product list',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('showPrintLabel', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('showPrintLabel', value);
              });
            },
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey[50], indent: 64),
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.history, color: Colors.blue, size: 20),
            ),
            title: const Text(
              'Enable Purchase Info Button',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Show purchase history button in product list',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('showPurchaseInfo', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('showPurchaseInfo', value);
              });
            },
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey[50], indent: 64),
          SwitchListTile(
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.analytics, color: Colors.teal, size: 20),
            ),
            title: const Text(
              'Enable Sales Info Button',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Show sales analytics button in product list',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            value: settingsBox.get('showSalesInfo', defaultValue: true) as bool,
            activeTrackColor: AppTheme.primaryColor,
            onChanged: (value) {
              setState(() {
                settingsBox.put('showSalesInfo', value);
              });
            },
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF5F5F5), indent: 64),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.format_list_bulleted, color: Colors.orange, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Default Sticker Roll Format',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Label format used when printing stickers',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 8),
                      DropdownMenu<String>(
                        controller: _labelFormatController,
                        focusNode: _labelFormatFocusNode,
                        initialSelection: HiveDatabase.settingsBox.get('defaultLabelFormat', defaultValue: 'Single Label') as String,
                        dropdownMenuEntries: const [
                          DropdownMenuEntry(
                            value: 'Single Label',
                            label: 'Single Label (Standard)',
                          ),
                          DropdownMenuEntry(
                            value: '2-Column Label',
                            label: '2-Column Label (Side-by-Side)',
                          ),
                        ],
                        onSelected: (value) {
                          if (value != null) {
                            setState(() {
                              HiveDatabase.settingsBox.put('defaultLabelFormat', value);
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF5F5F5), indent: 64),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.warning_amber, color: Colors.red, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Default Low Stock Alert Quantity',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Alert threshold for new products (use 0 to disable)',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _globalAlertQuantityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: '0',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onChanged: (value) {
                          final parsed = double.tryParse(value) ?? 0.0;
                          HiveDatabase.settingsBox.put('globalAlertQuantity', parsed);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
