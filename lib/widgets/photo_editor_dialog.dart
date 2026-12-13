import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Dialog editor foto interaktif (Zoom, Geser, Putar/Miringkan) sebelum diunggah.
class PhotoEditorDialog extends StatefulWidget {
  final Uint8List imageBytes;

  const PhotoEditorDialog({super.key, required this.imageBytes});

  static Future<Uint8List?> show(BuildContext context, Uint8List bytes) {
    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PhotoEditorDialog(imageBytes: bytes),
    );
  }

  @override
  State<PhotoEditorDialog> createState() => _PhotoEditorDialogState();
}

class _PhotoEditorDialogState extends State<PhotoEditorDialog> {
  final GlobalKey _cropKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();
  double _rotationDeg = 0; // -45 .. +45 derajat + kelipatan 90
  int _quarterTurns = 0;
  bool _isExporting = false;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportCroppedImage() async {
    setState(() => _isExporting = true);
    try {
      final boundary =
          _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.pop(context, widget.imageBytes);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final result = byteData?.buffer.asUint8List() ?? widget.imageBytes;
      if (mounted) Navigator.pop(context, result);
    } catch (_) {
      if (mounted) Navigator.pop(context, widget.imageBytes);
    }
  }

  void _resetTransform() {
    setState(() {
      _transformCtrl.value = Matrix4.identity();
      _rotationDeg = 0;
      _quarterTurns = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? const Color(0xFF171921) : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Sesuaikan Foto Barang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                TextButton.icon(
                  onPressed: _resetTransform,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Cubit / scroll untuk perbesar, geser posisi, atau miringkan foto.',
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),

            // Area Crop / Preview Interaktif
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                height: 240,
                color: Colors.black,
                child: RepaintBoundary(
                  key: _cropKey,
                  child: InteractiveViewer(
                    transformationController: _transformCtrl,
                    minScale: 0.5,
                    maxScale: 4.0,
                    boundaryMargin: const EdgeInsets.all(120),
                    child: Center(
                      child: Transform.rotate(
                        angle: (_quarterTurns * 90 + _rotationDeg) *
                            3.1415926535 /
                            180,
                        child: Image.memory(
                          widget.imageBytes,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Kontrol Putar 90 & Slider Kemiringan
            Row(
              children: [
                IconButton.outlined(
                  tooltip: 'Putar 90° Kiri',
                  icon: const Icon(Icons.rotate_left_rounded, size: 20),
                  onPressed: () => setState(() => _quarterTurns--),
                ),
                Expanded(
                  child: Slider(
                    value: _rotationDeg,
                    min: -45,
                    max: 45,
                    activeColor: const Color(0xFF0D9488),
                    onChanged: (v) => setState(() => _rotationDeg = v),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Putar 90° Kanan',
                  icon: const Icon(Icons.rotate_right_rounded, size: 20),
                  onPressed: () => setState(() => _quarterTurns++),
                ),
              ],
            ),
            Text(
              'Kemiringan: ${_rotationDeg.toStringAsFixed(0)}°',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed:
                        _isExporting ? null : () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _isExporting ? null : _exportCroppedImage,
                    child: Text(
                      _isExporting ? 'Memproses...' : 'Terapkan Foto',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
