import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:vibration/vibration.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
    facing: CameraFacing.back,
  );
  bool _isScanned = false;
  
  // Zoom control variables
  double _currentZoom = 1.0;
  double _minZoom = 1.0;
  double _maxZoom = 4.0;
  double _baseZoom = 1.0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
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
      await controller.setZoomScale(clampedNormalized);
      setState(() {
        _currentZoom = clampedZoom;
      });
    } catch (e) {
      debugPrint('Error setting zoom: $e');
    }
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isScanned) return;
    final List<Barcode> barcodes = capture.barcodes;

    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        _isScanned = true;
        // Vibrate
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate();
        }

        if (mounted) {
          context.pop(barcode.rawValue);
        }
        break; // Only take first one
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: () => context.pop(),
          ),
          title: const Text('Scan Barcode',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
      body: Stack(
        children: [
          GestureDetector(
            onScaleStart: (details) {
              _baseZoom = _currentZoom;
            },
            onScaleUpdate: (details) {
              if (details.scale != 1.0) {
                final newZoom = _baseZoom * details.scale;
                _setZoom(newZoom);
              }
            },
            child: MobileScanner(
              controller: controller,
              onDetect: _onDetect,
            ),
          ),
          // Simple border overlay manually
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.transparent, width: 0),
            ),
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.green, width: 2),
                  // borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _corner(0),
                          _corner(1),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _corner(3),
                          _corner(2),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Left-side vertical zoom slider
          Positioned(
            left: 16,
            bottom: 120,
            child: Container(
              height: 250,
              width: 50,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(24),
              ),
              child: RotatedBox(
                quarterTurns: 3,
                child: Slider(
                  value: _currentZoom,
                  min: _minZoom,
                  max: _maxZoom,
                  activeColor: Colors.green,
                  inactiveColor: Colors.white30,
                  onChanged: (value) {
                    _setZoom(value);
                  },
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 16,
            right: 16,
            child: Column(
              children: [
                const Text(
                  'Align barcode within frame',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _corner(int index) {
    return Container(
      width: 15,
      height: 15,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}
