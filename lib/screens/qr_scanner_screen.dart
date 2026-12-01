import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/node_model.dart';
import '../providers/navigation_provider.dart';

/// Bina içi noktalardaki QR kodları okutup başlangıç konumunu otomatik ayarlayan ekran.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _processQrValue(String rawValue) {
    if (_handled) return;
    final provider = context.read<NavigationProvider>();
    final matchedNode = provider.applyQrCode(rawValue);

    if (matchedNode != null) {
      _handled = true;
      final floorName =
          provider.graph?.floorById[matchedNode.floorId]?.floorName ??
              '${matchedNode.floorId}. Kat';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Konum ayarlandı: ${matchedNode.label} ($floorName)'),
        ),
      );
      Navigator.of(context).pop(matchedNode);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Eşleşmeyen QR kodu: $rawValue'),
        ),
      );
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _processQrValue(value);
        break;
      }
    }
  }

  Future<void> _showManualQrDialog() async {
    final textController = TextEditingController();
    final sampleEntrances = context
        .read<NavigationProvider>()
        .graph
        ?.nodes
        .where((n) => n.type == NodeType.entrance && n.qrCode.isNotEmpty)
        .take(5)
        .toList();

    final entered = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('QR kodu elle gir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: textController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'QR_F_M1_ANA_GIRIS',
              ),
              onSubmitted: (val) => Navigator.of(ctx).pop(val),
            ),
            if (sampleEntrances != null && sampleEntrances.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Giriş noktaları',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.inkSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: sampleEntrances
                    .map(
                      (n) => ActionChip(
                        backgroundColor: AppTheme.surfaceMuted,
                        side: BorderSide.none,
                        label: Text(
                          n.label.split(' — ').first,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(n.qrCode),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textController.text),
            child: const Text('Uygula'),
          ),
        ],
      ),
    );

    textController.dispose();
    if (entered != null && entered.trim().isNotEmpty && mounted) {
      _processQrValue(entered.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR kod okut'),
        actions: [
          IconButton(
            tooltip: 'Flaş',
            onPressed: () async {
              await _controller.toggleTorch();
              if (mounted) setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(
              _torchOn ? CupertinoIcons.bolt_fill : CupertinoIcons.bolt_slash,
              size: 19,
            ),
          ),
          IconButton(
            tooltip: 'Kamerayı değiştir',
            onPressed: _controller.switchCamera,
            icon: const Icon(CupertinoIcons.camera_rotate, size: 19),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppTheme.hairline),
        ),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (_, error, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      CupertinoIcons.video_camera,
                      size: 38,
                      color: AppTheme.inkMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Kamera başlatılamadı (${error.errorCode.name}).\nQR kodunu aşağıdan elle girebilirsiniz.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.inkSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 232,
              height: 232,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D1D1F).withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Konum QR kodunu çerçeveye hizalayın',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: _showManualQrDialog,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.surface,
                      foregroundColor: AppTheme.inkPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'QR kodunu elle gir',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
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
