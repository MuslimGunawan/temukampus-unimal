import 'package:flutter/material.dart';

/// Jenis status modal notifikasi.
enum AppModalType { success, delete, warning, info }

/// Helper reusable untuk menampilkan notifikasi berbentuk modal dialog yang rapi.
class AppModal {
  static Future<void> showNotification(
    BuildContext context, {
    required String title,
    required String message,
    AppModalType type = AppModalType.success,
    String buttonText = 'Mengerti',
    VoidCallback? onPressed,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    late final IconData icon;
    late final Color accentColor;
    switch (type) {
      case AppModalType.success:
        icon = Icons.check_circle_rounded;
        accentColor = const Color(0xFF0D9488);
        break;
      case AppModalType.delete:
        icon = Icons.delete_sweep_rounded;
        accentColor = const Color(0xFFEF4444);
        break;
      case AppModalType.warning:
        icon = Icons.warning_amber_rounded;
        accentColor = const Color(0xFFD97706);
        break;
      case AppModalType.info:
        icon = Icons.info_rounded;
        accentColor = const Color(0xFF1E3A8A);
        break;
    }

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: accentColor),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  if (onPressed != null) onPressed();
                },
                child: Text(
                  buttonText,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
