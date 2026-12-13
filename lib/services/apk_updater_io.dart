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

  try {
    final cachePath = await _updaterChannel.invokeMethod<String>('getCacheDir');
    final dir = Directory(
      (cachePath != null && cachePath.isNotEmpty)
          ? cachePath
          : Directory.systemTemp.path,
    );
    final safeVersion = version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final apkFile = File('${dir.path}/temukampus-v$safeVersion.apk');
    final partFile = File('${dir.path}/temukampus-v$safeVersion.apk.part');

    try {
      await for (final entity in dir.list()) {
        if (entity is File) {
          final name = entity.path.split(Platform.pathSeparator).last;
          if (name.startsWith('temukampus-v') &&
              (name.endsWith('.apk') || name.endsWith('.part')) &&
              entity.path != apkFile.path) {
            await entity.delete();
          }
        }
      }
    } catch (_) {}

    if (!await apkFile.exists() || await apkFile.length() < 100000) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      final request = http.Request('GET', uri);
      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return ApkUpdateResult(
          success: false,
          message: 'Gagal mengunduh APK (HTTP ${response.statusCode}).',
        );
      }

      final totalBytes = response.contentLength ?? 0;
      final fileSink = partFile.openWrite();
      sink = fileSink;
      var receivedBytes = 0;

      await for (final chunk in response.stream) {
        if (isCancelled != null && isCancelled()) {
          await fileSink.close();
          sink = null;
          if (await partFile.exists()) {
            await partFile.delete();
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

      if (await apkFile.exists()) {
        await apkFile.delete();
      }
      await partFile.rename(apkFile.path);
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
