import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report_item.dart';

/// Layanan sinkronisasi real-time laporan & profil berbasis NIM ke Supabase Cloud.
class SupabaseService {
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
    String currentNim,
  ) {
    final id = row['id'] as String;
    final category = row['category'] as String? ?? 'Lainnya';
    final repNim = (row['reporter_nim'] as String? ?? '').trim();
    final isMine = myIds.contains(id) ||
        (currentNim.isNotEmpty && repNim.isNotEmpty && repNim == currentNim);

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
    };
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
      return (rows as List)
          .map((r) => _fromRow(
              r as Map<String, dynamic>, myIds, bookmarkIds, currentNim.trim()))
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
            final currentNim = getNim().trim();
            return rows
                .map((r) => _fromRow(r, myIds, bookmarkIds, currentNim))
                .toList();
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

  static Future<void> deleteReport(String id) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.from('reports').delete().eq('id', id);
    } catch (_) {}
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
        'name': (profile['name'] ?? '').trim(),
        'prodi': (profile['prodi'] ?? '').trim(),
        'phone': (profile['phone'] ?? '').trim(),
        'pin': (profile['pin'] ?? '').trim(),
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
      };
    } catch (_) {
      return null;
    }
  }
}
