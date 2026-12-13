import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/report_item.dart';
import '../services/supabase_service.dart';
import '../widgets/app_modal.dart';
import '../widgets/photo_editor_dialog.dart';

class AccountPage extends StatelessWidget {
  final bool isDarkMode;
  final Function(bool) onToggleDarkMode;
  final Map<String, String> userProfile;
  final Function(Map<String, String>)? onSaveProfile;
  final int myReportsCount;
  final Future<void> Function()? onLogout;
  final List<ReportItem> allReports;
  final Function(String id)? onDeleteReport;

  const AccountPage({
    super.key,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    this.userProfile = const {},
    this.onSaveProfile,
    this.myReportsCount = 0,
    this.onLogout,
    this.allReports = const [],
    this.onDeleteReport,
  });

  bool get _isAdmin {
    final role = (userProfile['role'] ?? '').toLowerCase();
    final email = (userProfile['email'] ?? '').toLowerCase();
    return role == 'admin' || email == 'muslim.240170036@mhs.unimal.ac.id';
  }

  bool get _isProfileComplete =>
      (userProfile['name']?.trim().isNotEmpty ?? false) &&
      (userProfile['nim']?.trim().isNotEmpty ?? false) &&
      (userProfile['phone']?.trim().isNotEmpty ?? false);

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: userProfile['name'] ?? '');
    final nimCtrl = TextEditingController(text: userProfile['nim'] ?? '');
    final prodiCtrl = TextEditingController(text: userProfile['prodi'] ?? '');
    final phoneCtrl = TextEditingController(text: userProfile['phone'] ?? '');
    final formKey = GlobalKey<FormState>();
    var avatarUrl = (userProfile['avatar_url'] ?? '').trim();
    var isUploadingAvatar = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> pickAndUploadAvatar() async {
            try {
              final picker = ImagePicker();
              final picked = await picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: 1024,
                maxHeight: 1024,
                imageQuality: 85,
              );
              if (picked == null || !ctx.mounted) return;
              final rawBytes = await picked.readAsBytes();
              if (!ctx.mounted) return;
              final editedBytes = await PhotoEditorDialog.show(ctx, rawBytes);
              if (editedBytes == null || !ctx.mounted) return;

              setDialogState(() => isUploadingAvatar = true);
              final uploadedUrl = await SupabaseService.uploadAvatarImage(
                editedBytes,
                'avatar_${DateTime.now().millisecondsSinceEpoch}.png',
              );
              if (!ctx.mounted) return;
              setDialogState(() {
                isUploadingAvatar = false;
                if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
                  avatarUrl = uploadedUrl;
                }
              });

              if (uploadedUrl == null || uploadedUrl.isEmpty) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Gagal mengunggah foto profil. Coba lagi.'),
                    ),
                  );
                }
              }
            } catch (_) {
              if (ctx.mounted) {
                setDialogState(() => isUploadingAvatar = false);
              }
            }
          }

          final currentName = (nameCtrl.text.trim().isNotEmpty)
              ? nameCtrl.text.trim()
              : (userProfile['name']?.trim().isNotEmpty == true
                  ? userProfile['name']!.trim()
                  : 'M');

          return AlertDialog(
            icon: const Icon(Icons.badge_rounded, size: 34, color: Color(0xFF0D9488)),
            title: const Text(
              'Edit Biodata Mahasiswa',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: isUploadingAvatar ? null : pickAndUploadAvatar,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 78,
                                  height: 78,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: avatarUrl.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            avatarUrl,
                                            width: 78,
                                            height: 78,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Center(
                                              child: Text(
                                                currentName[0].toUpperCase(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                      : Center(
                                          child: Text(
                                            currentName[0].toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 28,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                ),
                                if (isUploadingAvatar)
                                  Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.45),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0D9488),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton.icon(
                                onPressed:
                                    isUploadingAvatar ? null : pickAndUploadAvatar,
                                icon: const Icon(Icons.photo_library_outlined, size: 15),
                                label: Text(
                                  avatarUrl.isEmpty ? 'Tambah Foto' : 'Ganti Foto',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              if (avatarUrl.isNotEmpty)
                                TextButton(
                                  onPressed: isUploadingAvatar
                                      ? null
                                      : () => setDialogState(() => avatarUrl = ''),
                                  child: const Text(
                                    'Hapus',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap *',
                        hintText: 'Masukkan nama lengkap',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nimCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'NIM *',
                        hintText: 'Masukkan NIM Anda',
                        prefixIcon: Icon(Icons.numbers_rounded, size: 18),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'NIM wajib diisi' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: prodiCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Program Studi',
                        hintText: 'Contoh: Teknik Informatika',
                        prefixIcon: Icon(Icons.school_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'No. WhatsApp *',
                        hintText: '08xxxxxxxxxx',
                        prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'No. WhatsApp wajib diisi';
                        }
                        final clean = v.replaceAll(RegExp(r'[^0-9]'), '');
                        if (clean.length < 9 || clean.length > 14) {
                          return 'Nomor HP tidak valid (9-14 digit)';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                ),
                onPressed: isUploadingAvatar
                    ? null
                    : () {
                        if (!formKey.currentState!.validate()) return;
                        final updated = {
                          'name': nameCtrl.text.trim(),
                          'nim': nimCtrl.text.trim(),
                          'prodi': prodiCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                          'email': userProfile['email'] ?? '',
                          'role': userProfile['role'] ?? (_isAdmin ? 'admin' : 'student'),
                          'avatar_url': avatarUrl,
                        };
                        Navigator.pop(ctx);
                        onSaveProfile?.call(updated);
                        AppModal.showNotification(
                          context,
                          title: 'Biodata Disimpan!',
                          message: 'Profil & foto mahasiswa Anda berhasil diperbarui dan disinkronkan.',
                          type: AppModalType.success,
                        );
                      },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAdminModerationSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sorted = [...allReports]..sort((a, b) {
        if (a.isFlagged != b.isFlagged) return a.isFlagged ? -1 : 1;
        return b.date.compareTo(a.date);
      });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.78,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF171921) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.admin_panel_settings_rounded,
                    color: Color(0xFF0D9488), size: 22),
                const SizedBox(width: 8),
                Text(
                  'Panel Moderasi Admin (${sorted.length})',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Laporan yang ditandai mencurigakan ditampilkan paling atas untuk ditindak.',
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const Divider(height: 20),
            Expanded(
              child: sorted.isEmpty
                  ? const Center(child: Text('Belum ada laporan aktif.'))
                  : ListView.separated(
                      itemCount: sorted.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = sorted[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF0D0E12)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: item.isFlagged
                                  ? const Color(0xFFEF4444)
                                  : (isDark
                                      ? const Color(0xFF262A36)
                                      : const Color(0xFFE2E8F0)),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (item.isFlagged)
                                      Container(
                                        margin: const EdgeInsets.only(bottom: 4),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '⚠ DILAPORKAN: ${item.flagReason ?? "Mencurigakan"}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      'Pelapor: ${item.reporterName} • ${item.campus}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus Laporan (Admin)',
                                icon: const Icon(Icons.delete_forever_rounded,
                                    color: Color(0xFFEF4444)),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  onDeleteReport?.call(item.id);
                                  AppModal.showNotification(
                                    context,
                                    title: 'Dihapus oleh Admin',
                                    message:
                                        'Laporan "${item.title}" telah dihapus dari sistem oleh Admin.',
                                    type: AppModalType.delete,
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final List<Map<String, String>> anggota = [
      {'nama': 'Muslim Gunawan', 'nim': '240170036', 'peran': 'Lead Mobile Developer'},
      {'nama': 'Dio Tri Firnanda', 'nim': '240170052', 'peran': 'UI/UX & Frontend Designer'},
      {'nama': 'Jihan Nur Alifah', 'nim': '240170057', 'peran': 'System Analyst & Documentation'},
      {'nama': 'Nadin Rahmatika Piliang', 'nim': '240170079', 'peran': 'Database & Content Management'},
      {'nama': 'Farid Deza Amin Nur Rasyid', 'nim': '240170231', 'peran': 'Quality Assurance & Testing'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.82,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF171921) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            'assets/images/logo.jpg',
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'TemuKampus UNIMAL',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Pusat Layanan Barang Hilang & Ditemukan\nTeknik Informatika • UNIMAL 2026',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tim Pengembang (Kelompok 6 • A2)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  ...anggota.map((m) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0D0E12) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF262A36)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor:
                                  const Color(0xFF0D9488).withValues(alpha: 0.16),
                              child: Text(
                                m['nama']![0],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0D9488),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m['nama']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'NIM: ${m['nim']} • ${m['peran']}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Versi 3.0.0 Production • Dosen: Mukti Qamal, ST., M.IT.',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF64748B)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayName = (userProfile['name']?.isNotEmpty ?? false)
        ? userProfile['name']!
        : 'Mahasiswa UNIMAL';
    final displayNim = (userProfile['nim']?.isNotEmpty ?? false)
        ? userProfile['nim']!
        : 'Belum diisi';
    final displayProdi = (userProfile['prodi']?.isNotEmpty ?? false)
        ? userProfile['prodi']!
        : 'Belum diisi';
    final displayPhone = (userProfile['phone']?.isNotEmpty ?? false)
        ? userProfile['phone']!
        : 'Belum diisi';
    final displayEmail = userProfile['email'] ?? '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Akun & Setelan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'about') {
                _showAboutSheet(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'about',
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('Tentang Aplikasi & Tim'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          Container(
                            width: 82,
                            height: 82,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0D9488).withValues(alpha: 0.28),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: (userProfile['avatar_url'] ?? '').trim().isNotEmpty
                                ? ClipOval(
                                    child: Image.network(
                                      userProfile['avatar_url']!.trim(),
                                      width: 82,
                                      height: 82,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          displayName[0].toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 32,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      displayName[0].toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: InkWell(
                              onTap: () => _showEditProfileDialog(context),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF171921) : Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF262A36)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: Color(0xFF0D9488),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (displayEmail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          displayEmail,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          if (_isAdmin)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '★ ADMIN UNIMAL',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isProfileComplete
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _isProfileComplete
                                  ? '✓ Terverifikasi • $myReportsCount Laporan'
                                  : '⚠ Lengkapi Biodata',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _isProfileComplete
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // BIODATA CARD
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF171921) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? const Color(0xFF262A36) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Biodata Mahasiswa',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _showEditProfileDialog(context),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('Edit'),
                          ),
                        ],
                      ),
                      const Divider(height: 14),
                      _buildInfoItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Nama Lengkap',
                        value: displayName,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        icon: Icons.badge_outlined,
                        label: 'NIM',
                        value: displayNim,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        icon: Icons.school_outlined,
                        label: 'Program Studi',
                        value: displayProdi,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        icon: Icons.phone_outlined,
                        label: 'No. WhatsApp',
                        value: displayPhone,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // SETELAN APLIKASI
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Setelan Aplikasi',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                ),
                Material(
                  color: isDark ? const Color(0xFF171921) : Colors.white,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF262A36) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    children: [
                      if (_isAdmin) ...[
                        ListTile(
                          onTap: () => _showAdminModerationSheet(context),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0D9488).withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings_rounded,
                              color: Color(0xFF0D9488),
                            ),
                          ),
                          title: const Text(
                            'Panel Moderasi Admin',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                          ),
                          subtitle: const Text(
                            'Tinjau laporan mencurigakan & moderasi konten',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                        ),
                        Divider(
                          height: 1,
                          color: isDark ? const Color(0xFF262A36) : const Color(0xFFE2E8F0),
                        ),
                      ],
                      SwitchListTile(
                        title: const Text(
                          'Mode Gelap (Dark Mode)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Tampilan nyaman di kondisi minim cahaya',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.amber.withValues(alpha: 0.15)
                                : const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isDarkMode
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            color: isDarkMode ? Colors.amber : const Color(0xFF1E3A8A),
                          ),
                        ),
                        value: isDarkMode,
                        onChanged: onToggleDarkMode,
                      ),
                      Divider(
                        height: 1,
                        color: isDark ? const Color(0xFF262A36) : const Color(0xFFE2E8F0),
                      ),
                      ListTile(
                        onTap: () async {
                          final res = await SupabaseService.checkForUpdate();
                          if (!context.mounted) return;
                          if (res == null) {
                            AppModal.showNotification(
                              context,
                              title: 'Gagal Mengecek Pembaruan',
                              message:
                                  'Pastikan perangkat terhubung ke internet lalu coba lagi.',
                              type: AppModalType.warning,
                            );
                            return;
                          }
                          if (res.hasUpdate) {
                            AppModal.showUpdateDialog(
                              context,
                              currentVersion: SupabaseService.currentAppVersion,
                              latestVersion: res.latestVersion,
                              apkUrl: res.apkUrl,
                              changelog: res.changelog,
                            );
                          } else {
                            AppModal.showNotification(
                              context,
                              title: 'Aplikasi Sudah Terbaru!',
                              message:
                                  'Anda sedang menggunakan TemuKampus UNIMAL versi ${SupabaseService.currentAppVersion} (versi paling baru).',
                              type: AppModalType.success,
                            );
                          }
                        },
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.system_update_rounded,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        title: const Text(
                          'Cek Pembaruan Aplikasi',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Versi terpasang: ${SupabaseService.currentAppVersion}',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                      Divider(
                        height: 1,
                        color: isDark ? const Color(0xFF262A36) : const Color(0xFFE2E8F0),
                      ),
                      ListTile(
                        onTap: () => _showAboutSheet(context),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            color: Color(0xFF0D9488),
                          ),
                        ),
                        title: const Text(
                          'Tentang Aplikasi & Tim',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Profil TemuKampus UNIMAL & Kelompok 6',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
                if (onLogout != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          icon: const Icon(Icons.logout_rounded,
                              color: Color(0xFFEF4444), size: 32),
                          title: const Text('Keluar dari Akun?'),
                          content: const Text(
                            'Anda dapat masuk kembali kapan saja menggunakan email dan password Anda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFEF4444),
                                  foregroundColor: Colors.white),
                              onPressed: () {
                                Navigator.pop(ctx);
                                onLogout!();
                              },
                              child: const Text('Ya, Keluar'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'Keluar Akun (Logout)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 19,
          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
