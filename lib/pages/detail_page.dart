import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/report_item.dart';
import '../services/supabase_service.dart';
import '../widgets/app_modal.dart';
import 'add_report_page.dart';

class DetailPage extends StatefulWidget {
  final ReportItem item;
  final Map<String, String> userProfile;
  final Function(ReportItem) onStatusChanged;
  final Function(ReportItem) onToggleBookmark;
  final Function(String id)? onDelete;
  final VoidCallback? onGoToAccount;

  const DetailPage({
    super.key,
    required this.item,
    this.userProfile = const {},
    required this.onStatusChanged,
    required this.onToggleBookmark,
    this.onDelete,
    this.onGoToAccount,
  });

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  late ReportItem _currentItem;
  bool _isCheckingIn = false;
  StreamSubscription<ReportItem?>? _liveSub;

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
    final nim = (widget.userProfile['nim'] ?? '').trim();
    _liveSub = SupabaseService.watchReportById(_currentItem.id, nim)?.listen(
      (latest) {
        if (latest != null && mounted) {
          setState(() => _currentItem = latest);
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    super.dispose();
  }

  String _formatDateFull(DateTime dt) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  bool get _isClaimantProfileComplete =>
      (widget.userProfile['name']?.trim().isNotEmpty ?? false) &&
      (widget.userProfile['nim']?.trim().isNotEmpty ?? false) &&
      (widget.userProfile['phone']?.trim().isNotEmpty ?? false);

  String _getGeneratedWhatsAppMessage() {
    final claimName = widget.userProfile['name']?.trim() ?? '';
    final claimNim = widget.userProfile['nim']?.trim() ?? '';
    final claimProdi = widget.userProfile['prodi']?.trim() ?? '';
    final identity = claimName.isNotEmpty
        ? ' Saya $claimName (NIM: $claimNim${claimProdi.isNotEmpty ? ", $claimProdi" : ""}).'
        : '';

    return _currentItem.type == ReportType.lost
        ? 'Halo ${_currentItem.reporterName}, saya melihat laporan barang hilang Anda ("${_currentItem.title}") di aplikasi TemuKampus UNIMAL.$identity Saya ingin mengabarkan informasi terkait barang tersebut.'
        : 'Halo ${_currentItem.reporterName}, saya melihat laporan barang ditemukan ("${_currentItem.title}") di aplikasi TemuKampus UNIMAL.$identity Saya ingin mengonfirmasi bahwa itu barang saya.';
  }

  String _getCleanWhatsAppNumber() {
    var cleanNumber = _currentItem.contactPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanNumber.startsWith('0')) {
      cleanNumber = '62${cleanNumber.substring(1)}';
    } else if (cleanNumber.startsWith('8')) {
      cleanNumber = '62$cleanNumber';
    }
    return cleanNumber;
  }

  void _showWhatsAppSheet() {
    if (!_isClaimantProfileComplete) {
      AppModal.showNotification(
        context,
        title: 'Lengkapi Biodata untuk Klaim',
        message:
            'Untuk mencegah klaim palsu dan penipuan, Anda wajib melengkapi Nama, NIM, dan No. WhatsApp di menu Akun sebelum menghubungi pelapor.',
        type: AppModalType.warning,
        buttonText: 'Buka Menu Akun',
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
          widget.onGoToAccount?.call();
        },
      );
      return;
    }

    final cleanPhone = _getCleanWhatsAppNumber();
    final message = _getGeneratedWhatsAppMessage();
    final waUrl = 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Header Sheet
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Color(0xFF25D366),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hubungi ${_currentItem.reporterName}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'No. Terproteksi: ${_currentItem.maskedPhone}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kotak Panduan Aman UNIMAL Mandiri (Tanpa Server)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Row(
                      children: [
                        Icon(Icons.shield_rounded, color: Color(0xFFB45309), size: 18),
                        SizedBox(width: 8),
                        Text(
                          'SOP Keamanan Serah Terima UNIMAL:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      '1. Titik Temu Wajib: Pos Satpam Utama FT Bukit Indah, Pos Satpam Reuleuet, atau Pos Satpam Cunda.\n2. Verifikasi Fisik KTM: Wajib saling periksa kartu KTM asli pihak kedua sebelum serah terima.\n3. Jangan Pergi Sendirian: Selalu ajak teman kampus dan tolak jika diajak bertemu di kos-kosan atau malam hari.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF92400E),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Opsi 1: Buka WhatsApp Langsung
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await launchUrl(
                      Uri.parse(waUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (_) {
                    // Fallback jika diblokir browser
                    await launchUrl(
                      Uri.parse(waUrl),
                      mode: LaunchMode.platformDefault,
                      webOnlyWindowName: '_blank',
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text(
                  'Buka Chat WhatsApp',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              const SizedBox(height: 10),

              // Opsi 2: Salin Format Pesan
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: message));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Draf pesan konfirmasi berhasil disalin!',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: Color(0xFF1E3A8A),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Salin Draf Pesan Chat'),
              ),
              const SizedBox(height: 10),

              // Opsi 3: Salin Nomor HP Asli
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _currentItem.contactPhone));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Nomor kontak berhasil disalin ke clipboard!',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: Color(0xFF0D9488),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.phone_rounded, size: 16),
                label: const Text('Salin Nomor Telepon'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _appendActivityLog(String action, String detail) {
    final actorName = (widget.userProfile['name'] ?? '').trim();
    final actorNim = (widget.userProfile['nim'] ?? '').trim();
    final actor = actorName.isNotEmpty
        ? (actorNim.isNotEmpty ? '$actorName ($actorNim)' : actorName)
        : 'Pengguna';
    _currentItem.activityLogs.insert(0, {
      'action': action,
      'actor': actor,
      'detail': detail,
      'at': DateTime.now().toIso8601String(),
    });
    if (_currentItem.activityLogs.length > 30) {
      _currentItem.activityLogs = _currentItem.activityLogs.sublist(0, 30);
    }
  }

  Future<bool> _allowGpsAction() async {
    final role = (widget.userProfile['role'] ?? '').toLowerCase();
    final email = (widget.userProfile['email'] ?? '').toLowerCase();
    if (role == 'admin' || email == 'muslim.240170036@mhs.unimal.ac.id') {
      return true;
    }
    final nim = (widget.userProfile['nim'] ?? 'anon').trim();
    final prefs = await SharedPreferences.getInstance();
    final countKey = 'gps_cnt_${_currentItem.id}_$nim';
    final timeKey = 'gps_ts_${_currentItem.id}_$nim';
    final count = prefs.getInt(countKey) ?? 0;
    final lastMs = prefs.getInt(timeKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (count >= 5) {
      if (mounted) {
        AppModal.showNotification(
          context,
          title: 'Batas Check-in Tercapai',
          message:
              'Demi mencegah spam, aksi Check-in GPS dibatasi maksimal 5 kali per laporan.',
          type: AppModalType.warning,
        );
      }
      return false;
    }
    final elapsedSec = (nowMs - lastMs) ~/ 1000;
    if (lastMs > 0 && elapsedSec < 20) {
      if (mounted) {
        AppModal.showNotification(
          context,
          title: 'Tunggu Sebentar',
          message:
              'Mohon tunggu ${20 - elapsedSec} detik sebelum melakukan Check-in GPS lagi.',
          type: AppModalType.warning,
        );
      }
      return false;
    }
    await prefs.setInt(countKey, count + 1);
    await prefs.setInt(timeKey, nowMs);
    return true;
  }

  Future<void> _openInGoogleMaps(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _performGpsHandoverCheckIn() async {
    final currentNim = (widget.userProfile['nim'] ?? '').trim();
    final isReporter = currentNim.isNotEmpty &&
            _currentItem.reporterNim.trim().isNotEmpty
        ? _currentItem.reporterNim.trim() == currentNim
        : _currentItem.isMyReport;
    final hasBiodata = (widget.userProfile['name']?.trim().isNotEmpty ?? false) &&
        currentNim.isNotEmpty &&
        (widget.userProfile['phone']?.trim().isNotEmpty ?? false);
    if (!isReporter && !hasBiodata) {
      AppModal.showNotification(
        context,
        title: 'Lengkapi Biodata Dahulu',
        message:
            'Untuk mencegah penyalahgunaan, Anda wajib melengkapi Nama, NIM, dan No. WhatsApp di menu Akun sebelum melakukan Check-in GPS.',
        type: AppModalType.warning,
      );
      return;
    }
    final existingClaimerNim = (_currentItem.claimerNim ?? '').trim();
    if (!isReporter &&
        existingClaimerNim.isNotEmpty &&
        existingClaimerNim != currentNim) {
      AppModal.showNotification(
        context,
        title: 'Sedang Dalam Serah Terima',
        message:
            'Pihak lain sedang aktif melakukan Check-in GPS pada laporan ini. Hubungi pelapor lewat WhatsApp jika Anda pemilik/penemu sebenarnya.',
        type: AppModalType.warning,
      );
      return;
    }
    if (!await _allowGpsAction()) return;
    setState(() => _isCheckingIn = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          AppModal.showNotification(
            context,
            title: 'GPS Belum Aktif',
            message: 'Aktifkan layanan lokasi (GPS) di perangkat Anda terlebih dahulu.',
            type: AppModalType.warning,
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          AppModal.showNotification(
            context,
            title: 'Izin Lokasi Ditolak',
            message: 'Berikan izin akses lokasi pada browser/aplikasi untuk verifikasi zona aman kampus.',
            type: AppModalType.warning,
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      // Koordinat referensi 3 Kampus UNIMAL (Lhokseumawe / Aceh Utara)
      final campuses = [
        {'name': 'Kampus Bukit Indah', 'lat': 5.2015, 'lng': 97.0642, 'radius': 1800.0},
        {'name': 'Kampus Reuleuet', 'lat': 5.2225, 'lng': 96.9765, 'radius': 1800.0},
        {'name': 'Kampus Cunda', 'lat': 5.1768, 'lng': 97.1335, 'radius': 1200.0},
      ];

      String? matchedCampus;
      for (final c in campuses) {
        final dist = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          c['lat'] as double,
          c['lng'] as double,
        );
        if (dist <= (c['radius'] as double)) {
          matchedCampus = c['name'] as String;
          break;
        }
      }

      final isSafe = matchedCampus != null;
      final zoneText = isSafe
          ? 'Dalam Zona Aman UNIMAL ($matchedCampus)'
          : 'Di Luar Area Kampus UNIMAL (Waspada!)';

      if (!mounted) return;
      final currentNim = (widget.userProfile['nim'] ?? '').trim();
      final isReporter = currentNim.isNotEmpty &&
              _currentItem.reporterNim.trim().isNotEmpty
          ? _currentItem.reporterNim.trim() == currentNim
          : _currentItem.isMyReport;
      setState(() {
        if (isReporter) {
          _currentItem.handoverLat = pos.latitude;
          _currentItem.handoverLng = pos.longitude;
          _currentItem.handoverZone = zoneText;
          _currentItem.handoverAt = DateTime.now();
          _appendActivityLog(
            'Check-in Pelapor',
            '$zoneText (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})',
          );
        } else {
          _currentItem.isMyReport = false;
          _currentItem.claimerLat = pos.latitude;
          _currentItem.claimerLng = pos.longitude;
          _currentItem.claimerZone = zoneText;
          _currentItem.claimerAt = DateTime.now();
          _currentItem.claimerName = widget.userProfile['name']?.trim() ?? '';
          _currentItem.claimerNim = currentNim;
          _appendActivityLog(
            'Check-in Pengklaim',
            '$zoneText (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})',
          );
        }
      });
      widget.onStatusChanged(_currentItem);

      await AppModal.showNotification(
        context,
        title: isSafe ? 'Zona Aman Terverifikasi' : 'Peringatan: Di Luar Kampus!',
        message: isSafe
            ? 'Lokasi Anda terdeteksi berada di $matchedCampus (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}). Anda dapat membagikan titik ini ke teman sebelum serah terima.'
            : 'Koordinat Anda (${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}) terdeteksi di luar area kampus UNIMAL. Selalu ajak teman dan utamakan ketemu di Pos Satpam kampus!',
        type: isSafe ? AppModalType.success : AppModalType.warning,
      );
    } catch (_) {
      if (mounted) {
        AppModal.showNotification(
          context,
          title: 'Gagal Membaca GPS',
          message: 'Pastikan izin lokasi browser/perangkat aktif dan coba lagi.',
          type: AppModalType.warning,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingIn = false);
      }
    }
  }

  void _shareSafetyLocation() {
    final lat = _currentItem.handoverLat;
    final lng = _currentItem.handoverLng;
    final mapsLink = (lat != null && lng != null)
        ? 'https://maps.google.com/?q=$lat,$lng'
        : 'Lokasi belum di-check-in';
    final safetyText =
        '[INFO KEAMANAN SERAH TERIMA - TemuKampus UNIMAL]\n'
        'Saya sedang melakukan serah terima barang: "${_currentItem.title}"\n'
        'Pihak yang ditemui: ${_currentItem.reporterName} (${_currentItem.maskedPhone})\n'
        'Status Zona: ${_currentItem.handoverZone ?? "Belum Check-in"}\n'
        'Titik Lokasi GPS: $mapsLink';
    Clipboard.setData(ClipboardData(text: safetyText));
    AppModal.showNotification(
      context,
      title: 'Link Keamanan Disalin!',
      message:
          'Koordinat GPS & identitas lawan bicara siap ditempel ke WhatsApp teman/keluarga agar mereka dapat memantau pertemuan Anda.',
      type: AppModalType.info,
      buttonText: 'Siap',
    );
  }

  Future<bool> _verifyPinIfNeeded(String actionTitle) async {
    if (_currentItem.secretPin.isEmpty) return true;

    final pinController = TextEditingController();
    String? errorText;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            icon: const Icon(Icons.lock_rounded, size: 34, color: Color(0xFF1E3A8A)),
            title: Text(
              actionTitle,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Masukkan 4 digit PIN keamanan yang Anda buat saat mempublikasikan laporan ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                  ),
                  decoration: InputDecoration(
                    hintText: '••••',
                    errorText: errorText,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
                onPressed: () {
                  if (pinController.text.trim() == _currentItem.secretPin) {
                    Navigator.pop(ctx, true);
                  } else {
                    setDlgState(() {
                      errorText = 'PIN salah. Coba periksa kembali.';
                    });
                  }
                },
                child: const Text('Verifikasi'),
              ),
            ],
          );
        },
      ),
    );

    pinController.dispose();
    return result == true;
  }

  Future<void> _toggleResolveStatus() async {
    final willResolve = !_currentItem.isResolved;
    final verified = await _verifyPinIfNeeded(
      willResolve ? 'Konfirmasi Barang Kembali' : 'Aktifkan Kembali Laporan',
    );
    if (!verified || !mounted) return;

    setState(() {
      _currentItem.isResolved = willResolve;
      if (_currentItem.isResolved) {
        _currentItem.resolvedAt = DateTime.now();
      } else {
        _currentItem.resolvedAt = null;
      }
    });
    widget.onStatusChanged(_currentItem);

    await AppModal.showNotification(
      context,
      title: _currentItem.isResolved
          ? 'Alhamdulillah, Barang Kembali!'
          : 'Laporan Diaktifkan Kembali',
      message: _currentItem.isResolved
          ? 'Laporan "${_currentItem.title}" telah ditandai SELESAI dan dipindahkan ke Arsip Selesai.'
          : 'Status laporan "${_currentItem.title}" kini aktif kembali di Beranda.',
      type: _currentItem.isResolved ? AppModalType.success : AppModalType.info,
      buttonText: 'OK, Mengerti',
    );
  }

  void _toggleBookmark() {
    widget.onToggleBookmark(_currentItem);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _currentItem.isBookmarked
              ? 'Barang disimpan ke daftar favorit Anda'
              : 'Barang dihapus dari daftar favorit',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final pinController = TextEditingController();
    String? errorText;
    final hasPin = _currentItem.secretPin.isNotEmpty;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            icon: const Icon(Icons.delete_forever_rounded,
                size: 36, color: Color(0xFFEF4444)),
            title: const Text('Hapus Laporan?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Laporan ini akan dihapus secara permanen dari sistem TemuKampus.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
                if (hasPin) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 6,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Masukkan PIN Keamanan (4 Digit)',
                      hintText: '••••',
                      errorText: errorText,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444)),
                onPressed: () {
                  if (hasPin &&
                      pinController.text.trim() != _currentItem.secretPin) {
                    setDlgState(() {
                      errorText = 'PIN salah. Penghapusan dibatalkan.';
                    });
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: const Text('Ya, Hapus'),
              ),
            ],
          );
        },
      ),
    );

    pinController.dispose();

    if (confirmed == true && mounted) {
      final deletedTitle = _currentItem.title;
      if (widget.onDelete != null) {
        widget.onDelete!(_currentItem.id);
      }

      await AppModal.showNotification(
        context,
        title: 'Laporan Berhasil Dihapus',
        message:
            'Laporan "$deletedTitle" telah dihapus secara permanen dari perangkat.',
        type: AppModalType.delete,
        buttonText: 'Tutup',
      );

      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    }
  }

  void _reportSuspiciousDialog() {
    String selectedReason = 'Meminta transfer uang / imbalan mencurigakan';
    final reasons = [
      'Meminta transfer uang / imbalan mencurigakan',
      'Mengajak bertemu di lokasi sepi / luar kampus',
      'Nomor telepon fiktif / tidak dapat dihubungi',
      'Mengaku pemilik tanpa bukti fisik KTM',
      'Indikasi laporan palsu / iseng',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            icon: const Icon(Icons.shield_outlined, size: 36, color: Color(0xFFEF4444)),
            title: const Text(
              'Laporkan Laporan Mencurigakan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bantu jaga keamanan sesama mahasiswa UNIMAL dari potensi penipuan atau jebakan fisik.',
                    style: TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Alasan Pelaporan:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...reasons.map((r) {
                    final selected = selectedReason == r;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setDlgState(() => selectedReason = r),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFEF4444).withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFFEF4444)
                                  : Colors.grey.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                size: 17,
                                color: selected
                                    ? const Color(0xFFEF4444)
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _currentItem.isFlagged = true;
                    _currentItem.flagReason = selectedReason;
                    _appendActivityLog('Laporan Mencurigakan', selectedReason);
                  });
                  widget.onStatusChanged(_currentItem);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Laporan telah ditandai mencurigakan. Peringatan keamanan telah diaktifkan.',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: Color(0xFFEF4444),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: const Text('Kirim Laporan'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isResolved = _currentItem.isResolved;

    final typeColor = _currentItem.type == ReportType.lost
        ? const Color(0xFFEF4444)
        : const Color(0xFF10B981);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Laporan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Salin Info Laporan',
            onPressed: () {
              final statusLabel = _currentItem.type == ReportType.lost
                  ? 'BARANG HILANG'
                  : 'BARANG DITEMUKAN';
              final summary =
                  '[$statusLabel - TemuKampus UNIMAL]\n'
                  'Barang: ${_currentItem.title}\n'
                  'Lokasi: ${_currentItem.specificLocation} (${_currentItem.campus})\n'
                  'Tanggal: ${_formatDateFull(_currentItem.date)}\n'
                  'Pelapor: ${_currentItem.reporterName} (${_currentItem.maskedPhone})\n'
                  'Keterangan: ${_currentItem.description}';
              Clipboard.setData(ClipboardData(text: summary));
              AppModal.showNotification(
                context,
                title: 'Info Laporan Disalin!',
                message:
                    'Ringkasan laporan "${_currentItem.title}" siap ditempel (paste) ke grup WhatsApp kelas atau angkatan.',
                type: AppModalType.info,
                buttonText: 'Siap',
              );
            },
          ),
          IconButton(
            icon: Icon(
              _currentItem.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: _currentItem.isBookmarked ? const Color(0xFFF59E0B) : null,
            ),
            tooltip: _currentItem.isBookmarked ? 'Tersimpan' : 'Simpan Barang',
            onPressed: _toggleBookmark,
          ),
          if (!_currentItem.isMyReport)
            IconButton(
              icon: Icon(
                _currentItem.isFlagged ? Icons.report_rounded : Icons.report_gmailerrorred_rounded,
                color: _currentItem.isFlagged ? const Color(0xFFEF4444) : null,
              ),
              tooltip: 'Laporkan Laporan Mencurigakan',
              onPressed: _reportSuspiciousDialog,
            ),
          if (_currentItem.isMyReport && widget.onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
              tooltip: 'Hapus Laporan',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===============================================================
            // 1. HERO HEADER IMAGE / ILUSTRASI
            // ===============================================================
            if (_currentItem.imageUrl != null && _currentItem.imageUrl!.isNotEmpty)
              Stack(
                children: [
                  SizedBox(
                    height: 230,
                    width: double.infinity,
                    child: ColorFiltered(
                      colorFilter: isResolved
                          ? const ColorFilter.mode(Colors.grey, BlendMode.saturation)
                          : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                      child: Image.network(
                        _currentItem.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => _buildPlaceholderHeader(typeColor, isDark),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.2),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.4),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              _buildPlaceholderHeader(typeColor, isDark),

            // ===============================================================
            // 2. KONTEN DETAIL BARANG (OVERLAPPING ROUNDED SHEET KEKINIAN)
            // ===============================================================
            Transform.translate(
              offset: const Offset(0, -22),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  // BANNER PERINGATAN LAPORAN MENCURIGAKAN (JIKA DI-FLAG)
                  if (_currentItem.isFlagged)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PERINGATAN: Laporan Sedang Ditinjau',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Color(0xFF991B1B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Laporan ini dicurigai (${_currentItem.flagReason ?? "Diduga fiktif"}). Jangan bertransaksi atau bertemu tanpa kehadiran petugas Satpam UNIMAL.',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFFB91C1C), height: 1.3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Status Badge & Kategori
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isResolved
                              ? const Color(0xFF0F766E)
                              : (_currentItem.isInProgress
                                  ? const Color(0xFFD97706)
                                  : typeColor),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isResolved
                                  ? Icons.check_circle_rounded
                                  : (_currentItem.isInProgress
                                      ? Icons.sync_rounded
                                      : (_currentItem.type == ReportType.lost
                                          ? Icons.search_rounded
                                          : Icons.pan_tool_rounded)),
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isResolved
                                  ? 'SUDAH KEMBALI'
                                  : (_currentItem.isInProgress
                                      ? 'DALAM PROSES'
                                      : 'STATUS: ${_currentItem.typeLabel.toUpperCase()}'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          _currentItem.category,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                      if (_currentItem.isMyReport) ...[
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Laporan Anda',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Judul Barang
                  Text(
                    _currentItem.title,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      decoration: isResolved ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // CARD 1: DESKRIPSI & CIRI KHUSUS
                  _buildSectionHeader('Deskripsi & Ciri-Ciri Khusus', Icons.notes_rounded, isDark),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      _currentItem.description,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // CARD 2: LOKASI & WAKTU KEJADIAN
                  _buildSectionHeader('Informasi Lokasi & Waktu', Icons.place_rounded, isDark),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow(
                          icon: Icons.school_rounded,
                          iconColor: const Color(0xFF2563EB),
                          title: 'Kampus UNIMAL',
                          value: _currentItem.campus,
                          isDark: isDark,
                        ),
                        Divider(
                          height: 20,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                        ),
                        _buildInfoRow(
                          icon: Icons.location_on_rounded,
                          iconColor: const Color(0xFFEF4444),
                          title: 'Titik Spesifik',
                          value: _currentItem.specificLocation,
                          isDark: isDark,
                        ),
                        Divider(
                          height: 20,
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                        ),
                        _buildInfoRow(
                          icon: Icons.event_rounded,
                          iconColor: const Color(0xFF10B981),
                          title: 'Tanggal Kejadian',
                          value: _formatDateFull(_currentItem.date),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // CARD 3: KONTAK PELAPOR
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader('Kontak Pelapor', Icons.person_rounded, isDark),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.shield_rounded, size: 12, color: Color(0xFF15803D)),
                            SizedBox(width: 4),
                            Text(
                              'Privasi Terlindungi',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                          child: (_currentItem.reporterAvatarUrl != null &&
                                  _currentItem.reporterAvatarUrl!.isNotEmpty)
                              ? ClipOval(
                                  child: Image.network(
                                    _currentItem.reporterAvatarUrl!,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Text(
                                      _currentItem.reporterName.isNotEmpty
                                          ? _currentItem.reporterName[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E3A8A),
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  _currentItem.reporterName.isNotEmpty
                                      ? _currentItem.reporterName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E3A8A),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentItem.isMyReport
                                    ? '${_currentItem.reporterName} (Anda Sendiri)'
                                    : _currentItem.reporterName,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _currentItem.maskedPhone,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!_currentItem.isMyReport && !_currentItem.isResolved)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _showWhatsAppSheet,
                            icon: const Icon(Icons.chat_bubble_rounded, size: 16),
                            label: const Text('Chat WA', style: TextStyle(fontSize: 12.5)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // CARD 4: SERAH TERIMA AMAN (GPS CHECK-IN & SAFETY SHARE)
                  if (!isResolved) ...[
                    _buildSectionHeader(
                      'Serah Terima Aman (GPS Check-in)',
                      Icons.my_location_rounded,
                      isDark,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Builder(
                            builder: (context) {
                              final role = (widget.userProfile['role'] ?? '').toLowerCase();
                              final email = (widget.userProfile['email'] ?? '').toLowerCase();
                              final currentNim = (widget.userProfile['nim'] ?? '').trim();
                              final isAdmin = role == 'admin' ||
                                  email == 'muslim.240170036@mhs.unimal.ac.id';
                              final isClaimer = currentNim.isNotEmpty &&
                                  (_currentItem.claimerNim ?? '').trim() == currentNim;
                              final canSeeReporterCoords =
                                  _currentItem.isMyReport || isClaimer || isAdmin;
                              final canSeeClaimerCoords =
                                  _currentItem.isMyReport || isClaimer || isAdmin;
                              final hasAnyCheckIn =
                                  _currentItem.handoverZone != null ||
                                  _currentItem.claimerZone != null;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (canSeeReporterCoords &&
                                      _currentItem.handoverZone != null &&
                                      _currentItem.handoverLat != null &&
                                      _currentItem.handoverLng != null)
                                    _buildGpsZoneCard(
                                      roleLabel: 'Check-in Pelapor (${_currentItem.reporterName})',
                                      zone: _currentItem.handoverZone!,
                                      lat: _currentItem.handoverLat!,
                                      lng: _currentItem.handoverLng!,
                                      resetLabel: 'Reset',
                                      onReset: canSeeReporterCoords
                                          ? () {
                                              setState(() {
                                                _appendActivityLog(
                                                  'Reset Check-in Pelapor',
                                                  'Koordinat sebelumnya: ${_currentItem.handoverLat?.toStringAsFixed(5)}, ${_currentItem.handoverLng?.toStringAsFixed(5)}',
                                                );
                                                _currentItem.handoverLat = null;
                                                _currentItem.handoverLng = null;
                                                _currentItem.handoverZone = null;
                                                _currentItem.handoverAt = null;
                                              });
                                              widget.onStatusChanged(_currentItem);
                                            }
                                          : null,
                                    ),
                                  if (canSeeClaimerCoords &&
                                      _currentItem.claimerZone != null &&
                                      _currentItem.claimerLat != null &&
                                      _currentItem.claimerLng != null)
                                    _buildGpsZoneCard(
                                      roleLabel:
                                          'Check-in Pengklaim (${(_currentItem.claimerName ?? '').isNotEmpty ? _currentItem.claimerName : "Pihak Kedua"}${(_currentItem.claimerNim ?? '').isNotEmpty ? " • ${_currentItem.claimerNim}" : ""})',
                                      zone: _currentItem.claimerZone!,
                                      lat: _currentItem.claimerLat!,
                                      lng: _currentItem.claimerLng!,
                                      resetLabel:
                                          (isClaimer && !_currentItem.isMyReport)
                                              ? 'Batalkan'
                                              : 'Reset',
                                      onReset: (_currentItem.isMyReport ||
                                              isClaimer ||
                                              isAdmin)
                                          ? () {
                                              setState(() {
                                                final prevClaimer =
                                                    '${_currentItem.claimerName ?? ""} (${_currentItem.claimerNim ?? ""})';
                                                _appendActivityLog(
                                                  (isClaimer && !_currentItem.isMyReport)
                                                      ? 'Batalkan Check-in'
                                                      : 'Reset Check-in Pengklaim',
                                                  'Pengklaim: $prevClaimer • ${_currentItem.claimerLat?.toStringAsFixed(5)}, ${_currentItem.claimerLng?.toStringAsFixed(5)}',
                                                );
                                                _currentItem.claimerLat = null;
                                                _currentItem.claimerLng = null;
                                                _currentItem.claimerZone = null;
                                                _currentItem.claimerAt = null;
                                                _currentItem.claimerName = null;
                                                _currentItem.claimerNim = null;
                                              });
                                              widget.onStatusChanged(_currentItem);
                                            }
                                          : null,
                                    ),
                                  if (hasAnyCheckIn &&
                                      !canSeeReporterCoords &&
                                      !canSeeClaimerCoords)
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF0F172A)
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.lock_outline_rounded,
                                            size: 17,
                                            color: Color(0xFF0D9488),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Titik koordinat Check-in GPS tersimpan secara privat hanya untuk pihak terkait & admin.',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                height: 1.35,
                                                color: isDark
                                                    ? const Color(0xFFCBD5E1)
                                                    : const Color(0xFF475569),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (!hasAnyCheckIn) ...[
                                    Text(
                                      'Verifikasi posisi Anda di zona aman kampus UNIMAL & lihat titik koordinat langsung di Google Maps sebelum bertemu.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                ],
                              );
                            },
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0D9488),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _isCheckingIn ? null : _performGpsHandoverCheckIn,
                                  icon: _isCheckingIn
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.gps_fixed_rounded, size: 16),
                                  label: Text(
                                    _isCheckingIn ? 'Mengecek...' : 'Check-in GPS',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _shareSafetyLocation,
                                  icon: const Icon(Icons.share_location_rounded, size: 16),
                                  label: const Text(
                                    'Bagikan ke Teman',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildActivityLogCard(isDark),
                    const SizedBox(height: 22),
                  ] else
                    const SizedBox(height: 24),

                  // =========================================================
                  // 4. ACTION BAR / POV LOGIC
                  // =========================================================

                  // KASUS A: LAPORAN SUDAH SELESAI
                  if (isResolved) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.verified_rounded, color: Color(0xFF16A34A), size: 32),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Barang Berhasil Dikembalikan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Laporan ini telah ditutup secara resmi. Fitur klaim dan kontak pelapor telah dinonaktifkan.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF15803D),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_currentItem.isMyReport) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _toggleResolveStatus,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Buka Kembali Laporan Ini'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ]

                  // KASUS B: LAPORAN AKTIF & DILIHAT OLEH PELAPOR SENDIRI (POV PELAPOR)
                  else if (_currentItem.isMyReport) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.admin_panel_settings_rounded,
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Anda adalah pelapor barang ini. Anda dapat menandai barang sudah kembali atau menghapus laporan sewaktu-waktu.',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    FilledButton.icon(
                      onPressed: _toggleResolveStatus,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text('Tandai Barang Sudah Kembali / Selesai'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final updated = await Navigator.push<ReportItem>(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => AddReportPage(
                              existingItem: _currentItem,
                              onAddReport: (editedItem) {
                                widget.onStatusChanged(editedItem);
                              },
                            ),
                          ),
                        );
                        if (updated != null && mounted) {
                          setState(() {
                            _currentItem = updated;
                          });
                        }
                      },
                      icon: Icon(
                        Icons.edit_rounded,
                        color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                      ),
                      label: const Text('Edit Detail Laporan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                        side: BorderSide(
                          color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                      label: const Text('Hapus Laporan Ini'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: const Color(0xFFEF4444),
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ]

                  // KASUS C: LAPORAN AKTIF & DILIHAT OLEH PENGUNJUNG UMUM (POV PENGUNJUNG)
                  else ...[
                    FilledButton.icon(
                      onPressed: _showWhatsAppSheet,
                      icon: const Icon(Icons.chat_bubble_rounded),
                      label: Text(
                        _currentItem.type == ReportType.lost
                            ? 'Saya Menemukan Barang Ini'
                            : 'Ini Barang Saya / Ajukan Klaim',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFF0D9488)
                            : const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    if ((widget.userProfile['role'] == 'admin' ||
                            (widget.userProfile['email'] ?? '').toLowerCase() ==
                                'muslim.240170036@mhs.unimal.ac.id') &&
                        widget.onDelete != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          widget.onDelete!(_currentItem.id);
                          AppModal.showNotification(
                            context,
                            title: 'Dihapus oleh Admin',
                            message:
                                'Laporan "${_currentItem.title}" telah dihapus oleh Admin.',
                            type: AppModalType.delete,
                            onPressed: () {
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                            },
                          );
                        },
                        icon: const Icon(Icons.admin_panel_settings_rounded,
                            color: Color(0xFFEF4444)),
                        label: const Text('Hapus Laporan (Moderasi Admin)'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: const Color(0xFFEF4444),
                          side: const BorderSide(color: Color(0xFFEF4444)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1E3A8A)),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActivityLogCard(bool isDark) {
    final role = (widget.userProfile['role'] ?? '').toLowerCase();
    final email = (widget.userProfile['email'] ?? '').toLowerCase();
    final currentNim = (widget.userProfile['nim'] ?? '').trim();
    final isAdmin = role == 'admin' || email == 'muslim.240170036@mhs.unimal.ac.id';
    final isClaimer = currentNim.isNotEmpty &&
        (_currentItem.claimerNim ?? '').trim() == currentNim;
    final canViewLogs = _currentItem.isMyReport || isClaimer || isAdmin;

    if (!canViewLogs || _currentItem.activityLogs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: const Icon(
            Icons.history_rounded,
            size: 19,
            color: Color(0xFF0D9488),
          ),
          title: Text(
            'Riwayat Aktivitas (${_currentItem.activityLogs.length})',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            'Jejak permanen Check-in & Reset (anti-hilang jejak)',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          children: _currentItem.activityLogs.take(12).map((log) {
            final at = DateTime.tryParse(log['at']?.toString() ?? '');
            final timeStr = at != null
                ? '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}'
                : '';
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${log['action'] ?? ''} • ${log['actor'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (timeStr.isNotEmpty)
                        Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                  if ((log['detail']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      log['detail'].toString(),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildGpsZoneCard({
    required String roleLabel,
    required String zone,
    required double lat,
    required double lng,
    String resetLabel = 'Reset',
    VoidCallback? onReset,
  }) {
    final isSafe = zone.contains('Dalam Zona Aman');
    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSafe ? const Color(0xFFDCFCE7) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSafe ? Icons.verified_user_rounded : Icons.warning_amber_rounded,
                size: 18,
                color: isSafe ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      roleLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: isSafe
                            ? const Color(0xFF14532D)
                            : const Color(0xFF7F1D1D),
                      ),
                    ),
                    Text(
                      '$zone\n(${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSafe
                            ? const Color(0xFF166534)
                            : const Color(0xFF991B1B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onReset != null) ...[
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    foregroundColor: const Color(0xFFB91C1C),
                  ),
                  onPressed: onReset,
                  icon: const Icon(Icons.refresh_rounded, size: 14),
                  label: Text(
                    resetLabel,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: Colors.white.withValues(alpha: 0.75),
                  foregroundColor: isSafe
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _openInGoogleMaps(lat, lng),
                icon: const Icon(Icons.map_rounded, size: 15),
                label: const Text(
                  'Lihat di Peta',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderHeader(Color accentColor, bool isDark) {
    return Container(
      height: 190,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [accentColor.withValues(alpha: 0.15), accentColor.withValues(alpha: 0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.7),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _currentItem.icon,
            size: 54,
            color: accentColor,
          ),
        ),
      ),
    );
  }
}
