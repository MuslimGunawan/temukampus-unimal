import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../widgets/app_modal.dart';

class AccountPage extends StatelessWidget {
  final bool isDarkMode;
  final Function(bool) onToggleDarkMode;
  final VoidCallback onResetData;
  final Map<String, String> userProfile;
  final Function(Map<String, String>)? onSaveProfile;
  final int myReportsCount;
  final Future<void> Function()? onLogout;

  const AccountPage({
    super.key,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    required this.onResetData,
    this.userProfile = const {},
    this.onSaveProfile,
    this.myReportsCount = 0,
    this.onLogout,
  });

  bool get _isProfileComplete =>
      (userProfile['name']?.trim().isNotEmpty ?? false) &&
      (userProfile['nim']?.trim().isNotEmpty ?? false) &&
      (userProfile['phone']?.trim().isNotEmpty ?? false);

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: userProfile['name'] ?? '');
    final nimCtrl = TextEditingController(text: userProfile['nim'] ?? '');
    final prodiCtrl = TextEditingController(text: userProfile['prodi'] ?? '');
    final phoneCtrl = TextEditingController(text: userProfile['phone'] ?? '');
    final pinCtrl = TextEditingController(text: userProfile['pin'] ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.badge_rounded, size: 34, color: Color(0xFF0D9488)),
        title: const Text(
          'Lengkapi Biodata Mahasiswa',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Biodata wajib dilengkapi sebagai syarat sebelum membuat laporan barang hilang/temuan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 10),
                TextFormField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'PIN Akun (4 Digit) *',
                    hintText: 'Rahasia untuk pulihkan akun di HP lain',
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 18),
                  ),
                  validator: (v) {
                    final clean = (v ?? '').trim();
                    if (clean.length != 4 || int.tryParse(clean) == null) {
                      return 'PIN Akun harus tepat 4 digit angka';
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
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D9488)),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final updated = {
                'name': nameCtrl.text.trim(),
                'nim': nimCtrl.text.trim(),
                'prodi': prodiCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'pin': pinCtrl.text.trim(),
              };
              Navigator.pop(ctx);
              if (onSaveProfile != null) {
                onSaveProfile!(updated);
              }
              AppModal.showNotification(
                context,
                title: 'Biodata Disimpan!',
                message:
                    'Profil mahasiswa berhasil disimpan. Sekarang Anda dapat membuat laporan dan data akan terisi otomatis.',
                type: AppModalType.success,
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showRestoreByNimDialog(BuildContext context) {
    final nimCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    bool isSearching = false;
    String? errorMsg;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          icon: const Icon(Icons.sync_rounded, size: 34, color: Color(0xFF1E3A8A)),
          title: const Text(
            'Pulihkan Akun via NIM & PIN',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Masukkan NIM dan PIN Akun 4 digit Anda untuk menyinkronkan biodata & laporan dengan aman di perangkat ini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nimCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Masukkan NIM Anda',
                  hintText: 'Contoh: 240170036',
                  prefixIcon: Icon(Icons.numbers_rounded, size: 18),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: 'PIN Akun (4 Digit)',
                  hintText: '••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSearching ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A)),
              onPressed: isSearching
                  ? null
                  : () async {
                      final nim = nimCtrl.text.trim();
                      final pin = pinCtrl.text.trim();
                      if (nim.isEmpty || pin.length != 4) {
                        setDlgState(() => errorMsg = 'NIM dan PIN 4 digit wajib diisi');
                        return;
                      }
                      setDlgState(() {
                        isSearching = true;
                        errorMsg = null;
                      });
                      final found = await SupabaseService.fetchProfileByNim(
                        nim,
                        pin: pin,
                      );
                      if (!ctx.mounted) return;
                      if (found == null) {
                        setDlgState(() {
                          isSearching = false;
                          errorMsg = 'NIM belum terdaftar atau PIN Akun salah.';
                        });
                        return;
                      }
                      Navigator.pop(ctx);
                      onSaveProfile?.call(found);
                      AppModal.showNotification(
                        context,
                        title: 'Akun Berhasil Dipulihkan!',
                        message:
                            'Selamat datang kembali, ${found['name']} (NIM: ${found['nim']}). Biodata dan daftar laporan Anda telah disinkronkan.',
                        type: AppModalType.success,
                      );
                    },
              child: Text(isSearching ? 'Memverifikasi...' : 'Sinkronkan'),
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
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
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
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor:
                                  const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                              child: Text(
                                m['nama']![0],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E3A8A),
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
                      'Versi 2.2.0 • Dosen: Mukti Qamal, ST., M.IT.',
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

    return Scaffold(
      appBar: AppBar(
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
                // ===============================================================
                // 1. PROFILE HEADER CARD (GAYA REFERENSI 3)
                // ===============================================================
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
                            child: Center(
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
                                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF334155)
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
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _isProfileComplete
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _isProfileComplete
                              ? '✓ Biodata Lengkap • Siap Lapor ($myReportsCount Laporan)'
                              : '⚠ Biodata Belum Lengkap (Wajib untuk Lapor)',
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
                ),
                const SizedBox(height: 22),

                // ===============================================================
                // 2. PERSONAL INFO CARD (TERINSPIRASI REFERENSI 3)
                // ===============================================================
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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

                // ===============================================================
                // 3. SETELAN APLIKASI
                // ===============================================================
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Setelan Aplikasi',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                ),
                Material(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    children: [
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
                                : const Color(0xFF1E3A8A).withValues(alpha: 0.1),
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
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                      ListTile(
                        onTap: () => _showRestoreByNimDialog(context),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3A8A).withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.sync_rounded,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        title: const Text(
                          'Pulihkan Akun via NIM',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Sinkronkan biodata & laporan saat ganti HP/laptop',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      ),
                      Divider(
                        height: 1,
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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
                      Divider(
                        height: 1,
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                      ListTile(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Reset Data Demo?'),
                              content: const Text(
                                'Ini akan mengembalikan seluruh laporan ke data awal sampel UNIMAL.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E3A8A),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    onResetData();
                                    AppModal.showNotification(
                                      context,
                                      title: 'Data Demo Direset',
                                      message:
                                          'Seluruh data laporan telah dikembalikan ke sampel awal TemuKampus UNIMAL.',
                                      type: AppModalType.info,
                                    );
                                  },
                                  child: const Text('Reset'),
                                ),
                              ],
                            ),
                          );
                        },
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.refresh_rounded,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                        title: const Text(
                          'Reset Data Demo ke Semula',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        subtitle: const Text(
                          'Kembalikan daftar laporan ke sampel awal',
                          style: TextStyle(fontSize: 11.5),
                        ),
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
                                  backgroundColor: const Color(0xFFEF4444)),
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
