import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const _updaterChannel = MethodChannel('id.ac.unimal.temu_kampus/updater');

class ApkUpdateResult {
  const ApkUpdateResult({required this.success, this.message});
  final bool success;
  final String? message;
}

bool get supportsInAppApkUpdate => Platform.isAndroid;

Future<ApkUpdateResult> downloadAndInstallApk({
  required String url,
  required String version,
  required void Function(int receivedBytes, int totalBytes) onProgress,
  bool Function()? isCancelled,
}) async {
  if (!Platform.isAndroid) {
    return const ApkUpdateResult(
      success: false,
      message: 'Pembaruan langsung hanya tersedia di Android.',
    );
  }

  final uri = Uri.tryParse(url);
  if (uri == null) {
    return const ApkUpdateResult(
      success: false,
      message: 'Tautan pembaruan tidak valid.',
    );
  }

  final client = http.Client();
  IOSink? sink;
  File? apkFile;

  try {
    final request = http.Request('GET', uri);
    final response = await client.send(request);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return ApkUpdateResult(
        success: false,
        message: 'Gagal mengunduh APK (HTTP ${response.statusCode}).',
      );
    }

    final totalBytes = response.contentLength ?? 0;
    final dir = Directory.systemTemp;
    try {
      await for (final entity in dir.list()) {
        if (entity is File &&
            entity.path.split('/').last.startsWith('temukampus-v') &&
            entity.path.endsWith('.apk')) {
          await entity.delete();
        }
      }
    } catch (_) {}
    final safeVersion = version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    apkFile = File('${dir.path}/temukampus-v$safeVersion.apk');
    if (await apkFile.exists()) {
      await apkFile.delete();
    }

    final fileSink = apkFile.openWrite();
    sink = fileSink;
    var receivedBytes = 0;

    await for (final chunk in response.stream) {
      if (isCancelled != null && isCancelled()) {
        await fileSink.close();
        sink = null;
        if (await apkFile.exists()) {
          await apkFile.delete();
        }
        return const ApkUpdateResult(
          success: false,
          message: 'Pengunduhan dibatalkan.',
        );
      }
      fileSink.add(chunk);
      receivedBytes += chunk.length;
      onProgress(receivedBytes, totalBytes);
    }

    await fileSink.flush();
    await fileSink.close();
    sink = null;

    if (receivedBytes < 100000) {
      return const ApkUpdateResult(
        success: false,
        message: 'File APK yang diunduh tidak lengkap atau rusak.',
      );
    }

    final status = await _updaterChannel.invokeMethod<String>(
      'installApk',
      {'path': apkFile.path},
    );

    if (status == 'OK') {
      return const ApkUpdateResult(success: true);
    }
    if (status == 'PERMISSION_REQUIRED') {
      return const ApkUpdateResult(
        success: false,
        message:
            'Aktifkan izin "Izinkan dari sumber ini" di Pengaturan, lalu tekan Coba Lagi.',
      );
    }

    return const ApkUpdateResult(
      success: false,
      message: 'Tidak dapat membuka pemasang APK.',
    );
  } catch (e) {
    return ApkUpdateResult(
      success: false,
      message: 'Gagal mengunduh pembaruan: $e',
    );
  } finally {
    await sink?.close();
    client.close();
  }
}
