class ApkUpdateResult {
  const ApkUpdateResult({required this.success, this.message});
  final bool success;
  final String? message;
}

bool get supportsInAppApkUpdate => false;

Future<ApkUpdateResult> downloadAndInstallApk({
  required String url,
  required String version,
  required void Function(int receivedBytes, int totalBytes) onProgress,
  bool Function()? isCancelled,
}) async {
  return const ApkUpdateResult(
    success: false,
    message: 'Pembaruan langsung hanya tersedia di Android.',
  );
}
