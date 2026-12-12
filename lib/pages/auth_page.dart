import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../widgets/app_modal.dart';

/// Halaman Login & Registrasi Mahasiswa menggunakan Supabase Auth (Email & Password).
class AuthPage extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const AuthPage({super.key, required this.onAuthenticated});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _nimCtrl = TextEditingController();
  final _prodiCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _nimCtrl.dispose();
    _prodiCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (_isLogin) {
      final err = await SupabaseService.signInWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _isLoading = false;
          _errorMessage = err;
        });
        return;
      }

      final cloudProfile = await SupabaseService.fetchCurrentUserProfile();
      if (cloudProfile != null) {
        await StorageService.saveUserProfile(cloudProfile);
      }
      if (!mounted) return;
      widget.onAuthenticated();
    } else {
      final res = await SupabaseService.signUpWithEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        name: _nameCtrl.text,
        nim: _nimCtrl.text,
        prodi: _prodiCtrl.text,
        phone: _phoneCtrl.text,
      );
      if (!mounted) return;
      if (res.error != null) {
        setState(() {
          _isLoading = false;
          _errorMessage = res.error;
        });
        return;
      }

      await StorageService.saveUserProfile({
        'name': _nameCtrl.text.trim(),
        'nim': _nimCtrl.text.trim(),
        'prodi': _prodiCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
      });

      if (!mounted) return;
      if (res.needsConfirm) {
        setState(() {
          _isLoading = false;
          _isLogin = true;
        });
        AppModal.showNotification(
          context,
          title: 'Cek Email Anda',
          message:
              'Pendaftaran berhasil! Silakan klik tautan konfirmasi yang dikirim ke ${_emailCtrl.text.trim()}, lalu masuk menggunakan email dan password Anda.',
          type: AppModalType.info,
        );
      } else {
        widget.onAuthenticated();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: isDark ? 0.16 : 0.12,
            child: Image.asset(
              'assets/images/campus_bg_2.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/images/logo.jpg',
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isLogin ? 'Selamat Datang!' : 'Daftar Akun Baru',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isLogin
                          ? 'Masuk untuk melapor & mengklaim barang di TemuKampus UNIMAL'
                          : 'Lengkapi data mahasiswa Anda sekali untuk semua perangkat',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Segmented Toggle Masuk / Daftar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF171921)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          _buildTabPill('Masuk', _isLogin, () {
                            setState(() {
                              _isLogin = true;
                              _errorMessage = null;
                            });
                          }, isDark),
                          _buildTabPill('Daftar', !_isLogin, () {
                            setState(() {
                              _isLogin = false;
                              _errorMessage = null;
                            });
                          }, isDark),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (_errorMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: Color(0xFFEF4444), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFB91C1C),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (!_isLogin) ...[
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap *',
                          hintText: 'Masukkan nama lengkap Anda',
                          prefixIcon:
                              Icon(Icons.person_outline_rounded, size: 19),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama lengkap wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _nimCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'NIM *',
                                hintText: 'NIM Anda',
                                prefixIcon:
                                    Icon(Icons.badge_outlined, size: 19),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'NIM wajib diisi'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _prodiCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Prodi',
                                hintText: 'Contoh: Informatika',
                                prefixIcon:
                                    Icon(Icons.school_outlined, size: 19),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'No. WhatsApp *',
                          hintText: '08xxxxxxxxxx',
                          prefixIcon: Icon(Icons.phone_outlined, size: 19),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'No. WhatsApp wajib diisi';
                          }
                          final clean = v.replaceAll(RegExp(r'[^0-9]'), '');
                          if (clean.length < 9 || clean.length > 14) {
                            return 'Nomor HP tidak valid';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                    ],

                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email *',
                        hintText: 'nama@email.com',
                        prefixIcon: Icon(Icons.email_outlined, size: 19),
                      ),
                      validator: (v) {
                        if (v == null || !v.contains('@')) {
                          return 'Masukkan alamat email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password *',
                        hintText: 'Minimal 6 karakter',
                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19,
                          ),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return 'Password minimal 6 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),

                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isLogin ? 'Masuk Sekarang' : 'Daftar & Masuk',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildTabPill(
      String label, bool active, VoidCallback onTap, bool isDark) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? (isDark ? const Color(0xFF0D9488) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: active
                  ? (isDark ? Colors.white : const Color(0xFF0F172A))
                  : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
        ],
      ),
    );
  }
}
