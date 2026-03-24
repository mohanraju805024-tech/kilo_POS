import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vibration/vibration.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../features/settings/presentation/bloc/app_config_bloc.dart';
import '../../../../features/settings/presentation/bloc/app_config_event.dart';
import '../../../../features/settings/presentation/bloc/app_config_state.dart';
import '../../../billing/presentation/bloc/billing_bloc.dart';
import '../../../billing/presentation/bloc/billing_mode_cubit.dart';
import '../../domain/entities/cart_item.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/bloc/product_bloc.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic>? editModeData;

  const HomePage({super.key, this.editModeData});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    returnImage: false,
  );

  // Search functionality
  bool _isSearchVisible = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  List<Product> _filteredProducts = [];
  OverlayEntry? _searchOverlayEntry;

  bool _isCameraOn = true;
  bool _isFlashOn = false;

  // Cooldown mapping to prevent rapid firing of the same barcode
  final Map<String, DateTime> _lastScanTimes = {};

  // Zoom control variables
  double _currentZoom = 1.0;
  double _minZoom = 1.0;
  double _maxZoom = 4.0;

  @override
  void initState() {
    super.initState();
    _initializeZoom();
    _checkEditMode();
    // Load app config for scanner settings
    context.read<AppConfigBloc>().add(LoadAppConfigEvent());
  }

  void _checkEditMode() {
    // Check if we have edit mode data from navigation
    if (widget.editModeData != null && widget.editModeData!['editMode'] == true) {
      final saleId = widget.editModeData!['saleId'] as String?;
      if (saleId != null) {
        // Get the billing mode
        final billingModeStr = widget.editModeData!['billingMode'] as String? ?? 'wholesale';
        final billingMode = billingModeStr == 'retail' ? BillingMode.retail : BillingMode.wholesale;
        
        // Trigger load sale for edit
        WidgetsBinding.instance.addPostFrameCallback((_) {
          context.read<BillingBloc>().add(LoadSaleForEditEvent(
            saleId: saleId,
            customerName: widget.editModeData!['customerName'] as String?,
            customerPhone: widget.editModeData!['customerPhone'] as String?,
            isCreditSale: widget.editModeData!['isCreditSale'] as bool? ?? false,
            customerId: widget.editModeData!['customerId'] as String?,
            billingMode: billingMode,
          ));
        });
      }
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _removeSearchOverlay();
    super.dispose();
  }

  void _filterProducts(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredProducts = [];
      });
      _removeSearchOverlay();
      return;
    }

    final productState = context.read<ProductBloc>().state;
    final lowercaseQuery = query.toLowerCase();
    
    setState(() {
      _filteredProducts = productState.products.where((product) {
        return product.name.toLowerCase().contains(lowercaseQuery) ||
               product.barcode.toLowerCase().contains(lowercaseQuery);
      }).take(10).toList();
    });

    if (_filteredProducts.isNotEmpty) {
      _showSearchOverlay();
    } else {
      _removeSearchOverlay();
    }
  }

  void _showSearchOverlay() {
    _removeSearchOverlay();
    
    final overlay = Overlay.of(context);
    
    // Position the overlay at the search bar location
    // When camera is ON, search bar is in scanner section (top area)
    // When camera is OFF, search bar is in bottom panel
    double topPosition;
    if (_isCameraOn) {
      topPosition = MediaQuery.of(context).padding.top + 70; // Below search bar
    } else {
      topPosition = 120; // Near top of bottom panel (below search bar)
    }

    _searchOverlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: 16,
        right: 16,
        top: topPosition,
        child: Material(
          elevation: 12,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.inventory_2, color: Colors.grey),
                  ),
                  title: Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    '₹${product.price.toStringAsFixed(2)}${product.unit != null ? '/${product.unit}' : ''}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  trailing: Text(
                    'Stock: ${product.stock}',
                    style: TextStyle(
                      color: product.stock > 0 ? Colors.green : Colors.red,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    _selectProduct(product);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );

    overlay.insert(_searchOverlayEntry!);
  }

  void _removeSearchOverlay() {
    _searchOverlayEntry?.remove();
    _searchOverlayEntry = null;
  }

  void _selectProduct(Product product) {
    context.read<BillingBloc>().add(AddProductToCartEvent(product));
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _isSearchVisible = false;
      _filteredProducts = [];
    });
    _removeSearchOverlay();
  }

  Future<void> _initializeZoom() async {
    setState(() {
      _minZoom = 1.0;
      _maxZoom = 4.0;
      _currentZoom = 1.0;
    });
  }

  Future<void> _setZoom(double zoom) async {
    final clampedZoom = zoom.clamp(_minZoom, _maxZoom);
    try {
      // Normalize the zoom value to 0.0-1.0 range for mobile_scanner
      // 0.0 = minimum zoom, 1.0 = maximum zoom
      final normalizedZoom = (clampedZoom - _minZoom) / (_maxZoom - _minZoom);
      final clampedNormalized = normalizedZoom.clamp(0.0, 1.0);
      await _scannerController.setZoomScale(clampedNormalized);
      setState(() {
        _currentZoom = clampedZoom;
      });
    } catch (e) {
      debugPrint('Error setting zoom: $e');
    }
  }

  void _onDetect(BarcodeCapture capture) async {
    final List<Barcode> barcodes = capture.barcodes;
    final now = DateTime.now();

    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        final rawValue = barcode.rawValue!;

        // Cooldown logic: 2 seconds per identical barcode
        if (_lastScanTimes.containsKey(rawValue)) {
          final lastScan = _lastScanTimes[rawValue]!;
          if (now.difference(lastScan).inSeconds < 2) {
            continue;
          }
        }

        _lastScanTimes[rawValue] = now;

        // Vibrate
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate();
        }

        if (mounted) {
          context.read<BillingBloc>().add(ScanBarcodeEvent(rawValue));
        }
        break; // Process one barcode at a time per frame
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: BlocListener<BillingBloc, BillingState>(
        listenWhen: (previous, current) =>
            previous.error != current.error && current.error != null,
        listener: (context, state) {
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: Stack(
          children: [
            // SCANNER VIEW (TOP 50%) - Only show when camera is ON AND scanner is enabled
            if (_isCameraOn)
              BlocBuilder<AppConfigBloc, AppConfigState>(
                builder: (context, appState) {
                  if (!appState.scannerEnabled) {
                    // If scanner is disabled in settings, show message and hide camera
                    return Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: MediaQuery.of(context).size.height * 0.4,
                      child: _buildScannerDisabledState(),
                    );
                  }
                  return Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: MediaQuery.of(context).size.height * 0.4,
                    child: _buildScannerSection(),
                  );
                },
              ),

            // BOTTOM PANEL - Expands to full screen when camera is OFF
            Positioned(
              top: _isCameraOn
                  ? (MediaQuery.of(context).size.height * 0.4) - 24 // overlap when camera ON
                  : 0, // Start from top when camera OFF
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomPanel(),
            ),
          ],
        ),
      ),
      bottomSheet:
          BlocBuilder<BillingBloc, BillingState>(builder: (context, state) {
        return PrimaryButton(
          onPressed: state.cartItems.isEmpty
              ? null
              : () async {
                  _scannerController.stop();
                  await context.push('/checkout');
                  if (_isCameraOn && mounted) _scannerController.start();
                },
          icon: Icons.payment,
          label: 'Review Order',
        );
      }),
    );
  }

  Widget _buildScannerSection() {
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),
          if (!_isCameraOn) _buildCameraOffState(),

          // Overlay Actions (Top Right)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: Column(
              children: [
                if (_isCameraOn)
                  _buildOverlayButton(
                    icon:
                        _isFlashOn ? Icons.flashlight_off : Icons.flashlight_on,
                    onPressed: () {
                      setState(() => _isFlashOn = !_isFlashOn);
                      _scannerController.toggleTorch();
                    },
                  ),
                if (_isCameraOn) const SizedBox(height: 16),
                if (_isCameraOn)
                  _buildOverlayButton(
                    icon: Icons.cameraswitch,
                    onPressed: () {
                      _scannerController.switchCamera();
                    },
                  ),
                if (_isCameraOn) const SizedBox(height: 16),
              ],
            ),
          ),

          // Central Overlay Bounding Box
          if (_isCameraOn)
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    // Corners
                    _buildCorner(Alignment.topLeft),
                    _buildCorner(Alignment.topRight),
                    _buildCorner(Alignment.bottomLeft),
                    _buildCorner(Alignment.bottomRight),
                  ],
                ),
              ),
            ),

          // Right-Side Vertical Zoom Slider
          if (_isCameraOn)
            Positioned(
              right: 16,
              bottom: 40,
              height: 200,
              child: RotatedBox(
                quarterTurns: 3,
                child: _buildVerticalZoomSlider(),
              ),
            ),

          // Close Button (Top Left) - Returns to Search Bar View
          if (_isCameraOn)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              child: _buildOverlayButton(
                icon: Icons.close,
                onPressed: () {
                  // Close camera and return to search bar view
                  _removeSearchOverlay();
                  _searchController.clear();
                  setState(() {
                    _isCameraOn = false;
                    _isSearchVisible = false;
                    _filteredProducts = [];
                  });
                  _scannerController.stop();
                },
              ),
            ),

          // Search Bar Overlay
          if (_isSearchVisible)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 16,
              right: 60,
              child: _buildSearchBar(),
            ),
          
          // Search button - Always visible when camera is ON
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: _buildSearchToggleButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchToggleButton() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.black45,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
      child: IconButton(
        icon: Icon(
          _isSearchVisible ? Icons.search_off : Icons.search,
          color: Colors.white,
        ),
        onPressed: () {
          setState(() {
            _isSearchVisible = !_isSearchVisible;
          });
          if (_isSearchVisible) {
            Future.delayed(const Duration(milliseconds: 100), () {
              _searchFocusNode.requestFocus();
            });
          } else {
            _removeSearchOverlay();
            _searchController.clear();
            _searchFocusNode.unfocus();
          }
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return SafeArea(
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: (value) {
            _filterProducts(value);
          },
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: 'Search products...',
            hintStyle: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: Colors.grey[600],
            ),
            suffixIcon: IconButton(
              icon: Icon(
                Icons.close,
                color: Colors.grey[600],
              ),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _isSearchVisible = false;
                  _filteredProducts = [];
                });
                _searchFocusNode.unfocus();
                _removeSearchOverlay();
              },
            ),
            fillColor: Colors.white,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  // Vertical Zoom Slider for right-side placement
  Widget _buildVerticalZoomSlider() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.zoom_in, color: Colors.white, size: 20),
          Slider(
            value: _currentZoom,
            min: _minZoom,
            max: _maxZoom,
            activeColor: Colors.green,
            inactiveColor: Colors.white30,
            onChanged: (value) {
              _setZoom(value);
            },
          ),
          const Icon(Icons.zoom_out, color: Colors.white, size: 20),
          const SizedBox(height: 4),
          Text(
            '${_currentZoom.toStringAsFixed(1)}x',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraOffState() {
    return Container(
      color: const Color(0xFF1E293B), // slate-800
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFF334155), // slate-700
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child:
                const Icon(Icons.videocam_off, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 16),
          const Text(
            'Camera is turned off',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Turn on your camera to start scanning barcodes and items automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: const Icon(Icons.videocam),
            label: const Text('Turn on Camera',
                style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              setState(() => _isCameraOn = true);
              _scannerController.start();
            },
          )
        ],
      ),
    );
  }

  // Scanner disabled state - shown when scanner is disabled in settings
  Widget _buildScannerDisabledState() {
    return Container(
      color: const Color(0xFF1E293B), // slate-800
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFF334155), // slate-700
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 16),
          const Text(
            'Scanner Disabled',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'The scanner has been disabled in settings. Please enable it to scan barcodes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: const Icon(Icons.settings),
            label: const Text('Open Settings',
                style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              // Close camera and navigate to settings
              setState(() => _isCameraOn = false);
              _scannerController.stop();
              context.push('/settings');
            },
          )
        ],
      ),
    );
  }

  Widget _buildOverlayButton(
      {required IconData icon, required VoidCallback onPressed, Color? color}) {
    return Container(
      width: 44,
      height: 44,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: color ?? Colors.black45,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildCorner(Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          border: Border(
            top: (alignment == Alignment.topLeft ||
                    alignment == Alignment.topRight)
                ? const BorderSide(color: Colors.greenAccent, width: 4)
                : BorderSide.none,
            bottom: (alignment == Alignment.bottomLeft ||
                    alignment == Alignment.bottomRight)
                ? const BorderSide(color: Colors.greenAccent, width: 4)
                : BorderSide.none,
            left: (alignment == Alignment.topLeft ||
                    alignment == Alignment.bottomLeft)
                ? const BorderSide(color: Colors.greenAccent, width: 4)
                : BorderSide.none,
            right: (alignment == Alignment.topRight ||
                    alignment == Alignment.bottomRight)
                ? const BorderSide(color: Colors.greenAccent, width: 4)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      clipBehavior: Clip.none,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 15, offset: Offset(0, -5))
        ],
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              // Drag handle indicator
              Container(
                width: 48,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

          // Header with Search Bar, Settings, and Scanner icons
          BlocBuilder<BillingBloc, BillingState>(
            builder: (context, state) {
              final totalItems =
                  state.cartItems.fold<int>(0, (sum, i) => sum + i.quantity.round());
              return BlocBuilder<AppConfigBloc, AppConfigState>(
                builder: (context, appState) {
                  final bool scannerEnabled = appState.scannerEnabled;
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        // Search Bar Row - Always visible when camera is OFF
                        if (!_isCameraOn)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _buildSearchBar(),
                                ),
                                const SizedBox(width: 8),
                                // Settings Icon Button
                                IconButton(
                                  icon: Icon(
                                    Icons.settings,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  tooltip: 'Settings',
                                  onPressed: () {
                                    context.push('/settings');
                                  },
                                ),
                                // Scanner Icon Button - Only show if scanner is enabled in settings
                                if (scannerEnabled)
                                  IconButton(
                                    icon: Icon(
                                      Icons.qr_code_scanner,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    tooltip: 'Open Scanner',
                                    onPressed: () {
                                      _removeSearchOverlay();
                                      _searchController.clear();
                                      setState(() {
                                        _isCameraOn = true;
                                        _isSearchVisible = false;
                                        _filteredProducts = [];
                                      });
                                      _scannerController.start();
                                    },
                                  ),
                              ],
                            ),
                          ),
                        // Items count and Total Price Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Scanned Items',
                                    style: TextStyle(
                                        fontSize: 18, fontWeight: FontWeight.w600)),
                                Text('$totalItems items total',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('TOTAL PRICE',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                        letterSpacing: 1.2)),
                                Text(
                                  '₹${state.totalAmount.toStringAsFixed(2)}',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: Theme.of(context).primaryColor),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const Divider(height: 1),

          // List View
          Expanded(
            child: Stack(children: [
              BlocBuilder<BillingBloc, BillingState>(
                builder: (context, state) {
                  if (state.cartItems.isEmpty) {
                    return _buildEmptyCart();
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(
                        left: 15, right: 15, top: 16, bottom: 100),
                    itemCount: state.cartItems.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = state.cartItems[index];
                      return _buildCartItemCard(context, item);
                    },
                  );
                },
              ),
            ]),
          ),
        ],
      ),
    ),
    ),
  );
}

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child:
                Icon(Icons.shopping_basket, size: 40, color: Colors.grey[300]),
          ),
          const SizedBox(height: 16),
          const Text('List is empty',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Scanned items will appear here as you scan them with the camera above.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(
    BuildContext context,
    CartItem item,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 1,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  item.product.unit != null && item.product.unit!.isNotEmpty
                      ? '₹${item.product.price.toStringAsFixed(2)}/${item.product.unit}'
                      : '₹${item.product.price.toStringAsFixed(2)}',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _circularIconButton(
                    icon: Icons.remove,
                    onPressed: () {
                      if (item.quantity > 1) {
                        context.read<BillingBloc>().add(UpdateQuantityEvent(
                            item.product.id, item.quantity - 1));
                      } else {
                        context
                            .read<BillingBloc>()
                            .add(RemoveProductFromCartEvent(item.product.id));
                      }
                    }),
                SizedBox(
                  width: 50,
                  child: Text(
                    item.product.unit != null && item.product.unit!.isNotEmpty
                        ? '${item.quantity.toInt()} ${item.product.unit}'
                        : '${item.quantity.toInt()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                _circularIconButton(
                    icon: Icons.add,
                    onPressed: () {
                      context.read<BillingBloc>().add(UpdateQuantityEvent(
                          item.product.id, item.quantity + 1));
                    }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circularIconButton(
      {required IconData icon, required VoidCallback onPressed}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Icon(icon, size: 20, color: Colors.grey[600]),
      ),
    );
  }

  // A floating Details/Checkout Button at the very bottom
  // Added a Stack wrapper below to overlay this button
}
