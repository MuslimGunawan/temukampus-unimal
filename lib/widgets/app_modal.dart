import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/apk_updater.dart';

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

  static Future<void> showUpdateDialog(
    BuildContext context, {
    required String currentVersion,
    required String latestVersion,
    required String apkUrl,
    required String changelog,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var isDownloading = false;
        var cancelled = false;
        var receivedBytes = 0;
        var totalBytes = 0;
        String? errorMessage;

        String formatMb(int bytes) =>
            (bytes / (1024 * 1024)).toStringAsFixed(1);

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final progress = (totalBytes > 0)
                ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
                : null;
            final percentText = (progress != null)
                ? '${(progress * 100).round()}%'
                : '';

            Future<void> startInAppUpdate() async {
              if (!supportsInAppApkUpdate) {
                Navigator.pop(ctx);
                final uri = Uri.tryParse(apkUrl);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
                return;
              }

              setModalState(() {
                isDownloading = true;
                cancelled = false;
                receivedBytes = 0;
                totalBytes = 0;
                errorMessage = null;
              });

              final result = await downloadAndInstallApk(
                url: apkUrl,
                version: latestVersion,
                isCancelled: () => cancelled,
                onProgress: (received, total) {
                  if (!ctx.mounted) return;
                  setModalState(() {
                    receivedBytes = received;
                    totalBytes = total;
                  });
                },
              );

              if (!ctx.mounted) return;
              if (result.success) {
                Navigator.pop(ctx);
              } else {
                setModalState(() {
                  isDownloading = false;
                  errorMessage = cancelled
                      ? null
                      : (result.message ?? 'Gagal memasang pembaruan.');
                });
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488).withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDownloading
                            ? Icons.downloading_rounded
                            : Icons.system_update_rounded,
                        size: 38,
                        color: const Color(0xFF0D9488),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isDownloading
                          ? 'Mengunduh Pembaruan...'
                          : 'Pembaruan Aplikasi Tersedia!',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Versi $currentVersion → $latestVersion',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D9488),
                      ),
                    ),
                    if (!isDownloading && changelog.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        changelog,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                    if (isDownloading) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF0D9488),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        totalBytes > 0
                            ? '$percentText  •  ${formatMb(receivedBytes)} / ${formatMb(totalBytes)} MB'
                            : receivedBytes > 0
                                ? '${formatMb(receivedBytes)} MB terunduh...'
                                : 'Menghubungkan ke server...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                      ),
                      if (progress != null && progress >= 1.0) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Membuka pemasang aplikasi...',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF0D9488),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFEF4444),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (isDownloading)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            setModalState(() {
                              cancelled = true;
                              isDownloading = false;
                            });
                          },
                          child: const Text('Batal'),
                        ),
                      )
                    else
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
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Nanti'),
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
                              onPressed: startInAppUpdate,
                              child: Text(
                                errorMessage != null
                                    ? 'Coba Lagi'
                                    : (supportsInAppApkUpdate
                                        ? 'Update Sekarang'
                                        : 'Unduh APK'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final uri = Uri.tryParse(apkUrl);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        child: const Text(
                          'Buka di Browser sebagai alternatif',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
