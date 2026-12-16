import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report_item.dart';

/// Layanan sinkronisasi real-time laporan & profil berbasis NIM ke Supabase Cloud.
class SupabaseService {
  static const String currentAppVersion = '3.8.1';
  static const String supabaseUrl = 'https://hemqrldghswalnqldqpf.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhlbXFybGRnaHN3YWxucWxkcXBmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3MTQzMDMsImV4cCI6MjExMjI5MDMwM30.QDLikc4HnUaw8PE9q-yMlyM9zPIdHCOo8rcRSqRNACw';

  static const String _myIdsKey = 'temukampus_my_report_ids_v1';
  static const String _bookmarksKey = 'temukampus_bookmark_ids_v1';

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      _initialized = true;
    } catch (_) {
      _initialized = true;
    }
  }

  static SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static User? get currentUser => _client?.auth.currentUser;

  static Stream<AuthState>? get authStateChanges =>
      _client?.auth.onAuthStateChange;

  static Future<String?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) return 'Koneksi server belum siap.';
    try {
      await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login')) {
        return 'Email atau password salah.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Cek kotak masuk / folder spam email Anda.';
      }
      if (msg.contains('socketexception') || msg.contains('failed host lookup')) {
        return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      }
      return e.message;
    } catch (_) {
      return 'Gagal masuk. Periksa koneksi internet Anda.';
    }
  }

  static Future<({String? error, bool needsConfirm})> signUpWithEmail({
    required String email,
    required String password,
    required String name,
    required String nim,
    required String prodi,
    required String phone,
  }) async {
    final client = _client;
    if (client == null) {
      return (error: 'Koneksi server belum siap.', needsConfirm: false);
    }
    try {
      final res = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'name': name.trim(),
          'nim': nim.trim(),
          'prodi': prodi.trim(),
          'phone': phone.trim(),
        },
      );
      final user = res.user;
      if (user != null) {
        await client.from('profiles').upsert({
          'nim': nim.trim(),
          'user_id': user.id,
          'email': email.trim(),
          'name': name.trim(),
          'prodi': prodi.trim(),
          'phone': phone.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      return (error: null, needsConfirm: res.session == null);
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already registered')) {
        return (error: 'Email ini sudah terdaftar. Silakan masuk.', needsConfirm: false);
      }
      if (msg.contains('socketexception') || msg.contains('failed host lookup')) {
        return (error: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.', needsConfirm: false);
      }
      return (error: e.message, needsConfirm: false);
    } catch (_) {
      return (error: 'Gagal mendaftar. Periksa koneksi internet Anda.', needsConfirm: false);
    }
  }

  static Future<void> signOut() async {
    try {
      await _client?.auth.signOut();
    } catch (_) {}
  }

  static Future<Map<String, String>?> fetchCurrentUserProfile() async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return null;
    try {
      final row = await client
          .from('profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();
      if (row != null) {
        final email = row['email']?.toString() ?? (user.email ?? '');
        final dbRole = row['role']?.toString() ?? 'student';
        final effectiveRole =
            email.toLowerCase() == 'muslim.240170036@mhs.unimal.ac.id'
                ? 'admin'
                : dbRole;
        return {
          'nim': row['nim']?.toString() ?? '',
          'name': row['name']?.toString() ?? '',
          'prodi': row['prodi']?.toString() ?? '',
          'phone': row['phone']?.toString() ?? '',
          'email': email,
          'role': effectiveRole,
          'avatar_url': row['avatar_url']?.toString() ?? '',
        };
      }
      final meta = user.userMetadata;
      if (meta != null && (meta['name']?.toString().isNotEmpty ?? false)) {
        final email = user.email ?? '';
        return {
          'nim': meta['nim']?.toString() ?? '',
          'name': meta['name']?.toString() ?? '',
          'prodi': meta['prodi']?.toString() ?? '',
          'phone': meta['phone']?.toString() ?? '',
          'email': email,
          'role': email.toLowerCase() == 'muslim.240170036@mhs.unimal.ac.id'
              ? 'admin'
              : 'student',
        };
      }
    } catch (_) {}
    return null;
  }

  static IconData _iconFromCategory(String cat) {
    switch (cat) {
      case 'Dokumen & Kartu':
        return Icons.badge_outlined;
      case 'Kendaraan & Aksesoris':
        return Icons.sports_motorsports_outlined;
      case 'Elektronik & Gadget':
        return Icons.phone_android_outlined;
      case 'Dompet & Tas':
        return Icons.account_balance_wallet_outlined;
      case 'Pakaian & Buku':
        return Icons.menu_book_outlined;
      default:
        return Icons.help_outline;
    }
  }

  static Future<Set<String>> _loadLocalSet(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(key) ?? []).toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveLocalSet(String key, Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(key, ids.toList());
    } catch (_) {}
  }

  static Future<void> markAsMyReport(String id) async {
    final ids = await _loadLocalSet(_myIdsKey);
    ids.add(id);
    await _saveLocalSet(_myIdsKey, ids);
  }

  static Future<void> toggleLocalBookmark(String id, bool bookmarked) async {
    final ids = await _loadLocalSet(_bookmarksKey);
    if (bookmarked) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await _saveLocalSet(_bookmarksKey, ids);
  }

  static ReportItem _fromRow(
    Map<String, dynamic> row,
    Set<String> myIds,
    Set<String> bookmarkIds,
    String currentNim, [
    Map<String, String> avatarByNim = const {},
  ]) {
    final id = row['id'] as String;
    final category = row['category'] as String? ?? 'Lainnya';
    final repNim = (row['reporter_nim'] as String? ?? '').trim();
    final rowUserId = row['user_id']?.toString() ?? '';
    final uid = currentUser?.id ?? '';
    final matchesUid = uid.isNotEmpty && rowUserId.isNotEmpty && rowUserId == uid;
    final matchesNim =
        currentNim.isNotEmpty && repNim.isNotEmpty && repNim == currentNim;
    final isOtherUser =
        (uid.isNotEmpty && rowUserId.isNotEmpty && rowUserId != uid) ||
            (currentNim.isNotEmpty && repNim.isNotEmpty && repNim != currentNim);
    final isMine =
        matchesUid || matchesNim || (!isOtherUser && myIds.contains(id));

    return ReportItem(
      id: id,
      title: row['title'] as String? ?? '',
      category: category,
      type: (row['type'] == 'found') ? ReportType.found : ReportType.lost,
      campus: row['campus'] as String? ?? 'Kampus Bukit Indah',
      specificLocation: row['specific_location'] as String? ?? '',
      date: DateTime.tryParse(row['date']?.toString() ?? '') ?? DateTime.now(),
      description: row['description'] as String? ?? '',
      reporterName: row['reporter_name'] as String? ?? '',
      reporterNim: repNim,
      reporterAvatarUrl: avatarByNim[repNim],
      contactPhone: row['contact_phone'] as String? ?? '',
      secretPin: row['secret_pin'] as String? ?? '',
      icon: _iconFromCategory(category),
      imageUrl: row['image_url'] as String?,
      isResolved: row['is_resolved'] as bool? ?? false,
      resolvedAt: row['resolved_at'] != null
          ? DateTime.tryParse(row['resolved_at'].toString())
          : null,
      isMyReport: isMine,
      isBookmarked: bookmarkIds.contains(id),
      isFlagged: row['is_flagged'] as bool? ?? false,
      flagReason: row['flag_reason'] as String?,
      handoverLat: (row['handover_lat'] as num?)?.toDouble(),
      handoverLng: (row['handover_lng'] as num?)?.toDouble(),
      handoverZone: row['handover_zone'] as String?,
      handoverAt: row['handover_at'] != null
          ? DateTime.tryParse(row['handover_at'].toString())
          : null,
      claimerLat: (row['claimer_lat'] as num?)?.toDouble(),
      claimerLng: (row['claimer_lng'] as num?)?.toDouble(),
      claimerZone: row['claimer_zone'] as String?,
      claimerAt: row['claimer_at'] != null
          ? DateTime.tryParse(row['claimer_at'].toString())
          : null,
      claimerName: row['claimer_name'] as String?,
      claimerNim: row['claimer_nim'] as String?,
      activityLogs: (row['activity_logs'] is List)
          ? (row['activity_logs'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : [],
    );
  }

  static Map<String, dynamic> _toRow(ReportItem item) {
    return {
      'id': item.id,
      'title': item.title,
      'category': item.category,
      'type': item.type == ReportType.found ? 'found' : 'lost',
      'campus': item.campus,
      'specific_location': item.specificLocation,
      'date': item.date.toIso8601String(),
      'description': item.description,
      'reporter_name': item.reporterName,
      'reporter_nim': item.reporterNim,
      if (item.isMyReport && currentUser?.id != null) 'user_id': currentUser!.id,
      'contact_phone': item.contactPhone,
      'secret_pin': item.secretPin,
      'image_url': item.imageUrl,
      'is_resolved': item.isResolved,
      'resolved_at': item.resolvedAt?.toIso8601String(),
      'is_flagged': item.isFlagged,
      'flag_reason': item.flagReason,
      'handover_lat': item.handoverLat,
      'handover_lng': item.handoverLng,
      'handover_zone': item.handoverZone,
      'handover_at': item.handoverAt?.toIso8601String(),
      'claimer_lat': item.claimerLat,
      'claimer_lng': item.claimerLng,
      'claimer_zone': item.claimerZone,
      'claimer_at': item.claimerAt?.toIso8601String(),
      'claimer_name': item.claimerName,
      'claimer_nim': item.claimerNim,
      'activity_logs': item.activityLogs,
    };
  }

  static Future<Map<String, String>> _fetchAvatarMap() async {
    final client = _client;
    if (client == null) return const {};
    try {
      final rows = await client.from('profiles').select('nim, avatar_url');
      final map = <String, String>{};
      for (final r in rows as List) {
        final nim = (r['nim']?.toString() ?? '').trim();
        final url = (r['avatar_url']?.toString() ?? '').trim();
        if (nim.isNotEmpty && url.isNotEmpty) {
          map[nim] = url;
        }
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  /// Ambil semua laporan dari Supabase (diurutkan terbaru).
  static Future<List<ReportItem>?> fetchReports({String currentNim = ''}) async {
    final client = _client;
    if (client == null) return null;
    try {
      final rows = await client
          .from('reports')
          .select()
          .order('created_at', ascending: false);
      final myIds = await _loadLocalSet(_myIdsKey);
      final bookmarkIds = await _loadLocalSet(_bookmarksKey);
      final avatarByNim = await _fetchAvatarMap();
      return (rows as List)
          .map((r) => _fromRow(r as Map<String, dynamic>, myIds, bookmarkIds,
              currentNim.trim(), avatarByNim))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Stream real-time perubahan tabel `reports` agar HP A & HP B langsung sinkron.
  static Stream<List<ReportItem>>? watchReports(String Function() getNim) {
    final client = _client;
    if (client == null) return null;
    try {
      return client
          .from('reports')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .asyncMap((rows) async {
            final myIds = await _loadLocalSet(_myIdsKey);
            final bookmarkIds = await _loadLocalSet(_bookmarksKey);
            final avatarByNim = await _fetchAvatarMap();
            final currentNim = getNim().trim();
            return rows
                .map((r) => _fromRow(
                    r, myIds, bookmarkIds, currentNim, avatarByNim))
                .toList();
          });
    } catch (_) {
      return null;
    }
  }

  /// Stream real-time satu laporan berdasarkan ID agar DetailPage langsung sinkron.
  static Stream<ReportItem?>? watchReportById(String id, String currentNim) {
    final client = _client;
    if (client == null) return null;
    try {
      return client
          .from('reports')
          .stream(primaryKey: ['id'])
          .eq('id', id)
          .asyncMap((rows) async {
            if (rows.isEmpty) return null;
            final myIds = await _loadLocalSet(_myIdsKey);
            final bookmarkIds = await _loadLocalSet(_bookmarksKey);
            final avatarByNim = await _fetchAvatarMap();
            return _fromRow(
              rows.first,
              myIds,
              bookmarkIds,
              currentNim.trim(),
              avatarByNim,
            );
          });
    } catch (_) {
      return null;
    }
  }

  static Future<void> upsertReport(ReportItem item) async {
    final client = _client;
    if (client == null) return;
    try {
      if (item.isMyReport) {
        await markAsMyReport(item.id);
      }
      await client.from('reports').upsert(_toRow(item));
    } catch (_) {}
  }

  static const int maxUploadImageBytes = 3 * 1024 * 1024; // Maksimal 3 MB

  static String? _extractStoragePath(String? publicUrl) {
    if (publicUrl == null || publicUrl.isEmpty) return null;
    const marker = '/storage/v1/object/public/report-images/';
    final idx = publicUrl.indexOf(marker);
    if (idx == -1) return null;
    var path = publicUrl.substring(idx + marker.length);
    final qIdx = path.indexOf('?');
    if (qIdx != -1) path = path.substring(0, qIdx);
    return path.isEmpty ? null : Uri.decodeComponent(path);
  }

  static Future<void> deleteReport(String id) async {
    final client = _client;
    if (client == null) return;
    try {
      final row = await client
          .from('reports')
          .select('image_url')
          .eq('id', id)
          .maybeSingle();
      final storagePath = _extractStoragePath(row?['image_url']?.toString());
      await client.from('reports').delete().eq('id', id);
      if (storagePath != null) {
        await client.storage.from('report-images').remove([storagePath]);
      }
    } catch (_) {}
  }

  /// Upload foto barang dari galeri/perangkat ke Supabase Storage bucket `report-images`.
  static Future<String?> uploadReportImage(
    Uint8List bytes,
    String fileName,
  ) async {
    final client = _client;
    if (client == null || bytes.lengthInBytes > maxUploadImageBytes) return null;
    try {
      final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = '${DateTime.now().millisecondsSinceEpoch}_$cleanName';
      final lower = cleanName.toLowerCase();
      final contentType = lower.endsWith('.png')
          ? 'image/png'
          : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

      await client.storage.from('report-images').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );
      return client.storage.from('report-images').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  /// Upload foto profil mahasiswa ke Supabase Storage (1 file tetap per user, overwrite).
  static Future<String?> uploadAvatarImage(
    Uint8List bytes,
    String fileName,
  ) async {
    final client = _client;
    if (client == null || bytes.lengthInBytes > maxUploadImageBytes) return null;
    try {
      final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final uid = currentUser?.id ?? 'user';
      final lower = cleanName.toLowerCase();
      final ext = lower.endsWith('.png')
          ? 'png'
          : (lower.endsWith('.webp') ? 'webp' : 'jpg');
      final contentType = ext == 'png'
          ? 'image/png'
          : (ext == 'webp' ? 'image/webp' : 'image/jpeg');
      final path = 'avatars/$uid.$ext';

      await client.storage.from('report-images').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );
      final publicUrl = client.storage.from('report-images').getPublicUrl(path);
      return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
    } catch (_) {
      return null;
    }
  }

  // =========================================================================
  // SINKRONISASI BIODATA ANTAR PERANGKAT BERBASIS NIM
  // =========================================================================
  static Future<void> upsertProfile(Map<String, String> profile) async {
    final client = _client;
    final nim = (profile['nim'] ?? '').trim();
    if (client == null || nim.isEmpty) return;
    try {
      await client.from('profiles').upsert({
        'nim': nim,
        if (currentUser?.id != null) 'user_id': currentUser!.id,
        'email': (profile['email'] ?? currentUser?.email ?? '').trim(),
        'name': (profile['name'] ?? '').trim(),
        'prodi': (profile['prodi'] ?? '').trim(),
        'phone': (profile['phone'] ?? '').trim(),
        if (profile.containsKey('avatar_url'))
          'avatar_url': (profile['avatar_url'] ?? '').trim(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  static Future<Map<String, String>?> fetchProfileByNim(
    String nim, {
    String? pin,
  }) async {
    final client = _client;
    final cleanNim = nim.trim();
    if (client == null || cleanNim.isEmpty) return null;
    try {
      final row = await client
          .from('profiles')
          .select()
          .eq('nim', cleanNim)
          .maybeSingle();
      if (row == null) return null;

      final storedPin = row['pin']?.toString() ?? '';
      if (pin != null && storedPin.isNotEmpty && storedPin != pin.trim()) {
        return null; // PIN tidak cocok -> tolak pemulihan akun
      }

      return {
        'nim': row['nim']?.toString() ?? cleanNim,
        'name': row['name']?.toString() ?? '',
        'prodi': row['prodi']?.toString() ?? '',
        'phone': row['phone']?.toString() ?? '',
        'pin': storedPin,
        'avatar_url': row['avatar_url']?.toString() ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = lParts.length > cParts.length ? lParts.length : cParts.length;
    for (int i = 0; i < maxLen; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static Future<({bool hasUpdate, String latestVersion, String apkUrl, String changelog})?>
      checkForUpdate() async {
    final client = _client;
    if (client == null) return null;
    try {
      final row = await client
          .from('app_version')
          .select()
          .eq('id', 1)
          .maybeSingle();
      if (row == null) return null;
      final latest = row['latest_version']?.toString().trim() ?? currentAppVersion;
      final apkUrl = row['apk_url']?.toString().trim() ?? '';
      final changelog = row['changelog']?.toString().trim() ?? '';
      return (
        hasUpdate: _isNewerVersion(latest, currentAppVersion) && apkUrl.isNotEmpty,
        latestVersion: latest,
        apkUrl: apkUrl,
        changelog: changelog,
      );
    } catch (_) {
      return null;
    }
  }
}
