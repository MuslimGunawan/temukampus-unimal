import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/report_item.dart';
import '../data/sample_data.dart';
import '../services/supabase_service.dart';
import '../widgets/app_modal.dart';
import '../widgets/photo_editor_dialog.dart';

class AddReportPage extends StatefulWidget {
  final Function(ReportItem) onAddReport;
  final ReportItem? existingItem;
  final Map<String, String>? userProfile;
  final VoidCallback? onGoToAccount;

  const AddReportPage({
    super.key,
    required this.onAddReport,
    this.existingItem,
    this.userProfile,
    this.onGoToAccount,
  });

  @override
  State<AddReportPage> createState() => _AddReportPageState();
}

class _AddReportPageState extends State<AddReportPage> {
  final _formKey = GlobalKey<FormState>();

  ReportType _selectedType = ReportType.lost;
  String _selectedCategory = 'Dokumen & Kartu';
  String _selectedCampus = 'Kampus Bukit Indah';
  DateTime _selectedDate = DateTime.now();

  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController(); // Kosong by default, diisi mandiri
  final _imageUrlController = TextEditingController();

  bool _obscurePin = true;
  bool _useLocalPhoto = true;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _isUploading = false;

  bool get _isEditMode => widget.existingItem != null;

  bool get _isBiodataComplete {
    if (_isEditMode) return true;
    final profile = widget.userProfile;
    if (profile == null) return false;
    return (profile['name']?.trim().isNotEmpty ?? false) &&
        (profile['nim']?.trim().isNotEmpty ?? false) &&
        (profile['phone']?.trim().isNotEmpty ?? false);
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingItem;
    if (existing != null) {
      _selectedType = existing.type;
      _selectedCategory = existing.category;
      _selectedCampus = existing.campus;
      _selectedDate = existing.date;
      _titleController.text = existing.title;
      _locationController.text = existing.specificLocation;
      _descriptionController.text = existing.description;
      _nameController.text = existing.reporterName;
      _phoneController.text = existing.contactPhone;
      _pinController.text = existing.secretPin;
      _imageUrlController.text = existing.imageUrl ?? '';
    } else if (widget.userProfile != null) {
      _nameController.text = widget.userProfile!['name'] ?? '';
      _phoneController.text = widget.userProfile!['phone'] ?? '';
    }
  }

  @override
  void didUpdateWidget(covariant AddReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditMode && widget.userProfile != null) {
      if (_nameController.text.isEmpty &&
          (widget.userProfile!['name']?.isNotEmpty ?? false)) {
        _nameController.text = widget.userProfile!['name']!;
      }
      if (_phoneController.text.isEmpty &&
          (widget.userProfile!['phone']?.isNotEmpty ?? false)) {
        _phoneController.text = widget.userProfile!['phone']!;
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String cat) {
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  String? _validateImageUrl(String? val) {
    if (val == null || val.trim().isEmpty) {
      return null; // Opsional
    }
    final url = val.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return 'URL harus diawali dengan https:// atau http://';
    }
    if (uri.host.isEmpty || !uri.host.contains('.')) {
      return 'Domain URL tidak valid (contoh: https://i.imgur.com/foto.jpg)';
    }
    final lower = url.toLowerCase();
    if (lower.contains('drive.google.com') ||
        lower.contains('photos.google.com') ||
        lower.contains('instagram.com/p/') ||
        lower.contains('facebook.com/')) {
      return 'Gunakan tautan gambar langsung (.jpg/.png/.webp), bukan link halaman web atau Google Drive.';
    }
    return null;
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 82,
      );
      if (picked == null) return;
      final rawBytes = await picked.readAsBytes();
      if (!mounted) return;
      final editedBytes = await PhotoEditorDialog.show(context, rawBytes);
      if (editedBytes == null || !mounted) return;
      setState(() {
        _pickedImageBytes = editedBytes;
        _pickedImageName = picked.name;
      });
    } catch (_) {
      if (mounted) {
        AppModal.showNotification(
          context,
          title: 'Gagal Membuka Galeri',
          message: 'Pastikan izin akses foto/galeri telah diberikan.',
          type: AppModalType.warning,
        );
      }
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      String? imgUrl;
      if (_useLocalPhoto && _pickedImageBytes != null) {
        setState(() => _isUploading = true);
        imgUrl = await SupabaseService.uploadReportImage(
          _pickedImageBytes!,
          _pickedImageName ?? 'foto_barang.jpg',
        );
        if (!mounted) return;
        setState(() => _isUploading = false);
        if (imgUrl == null) {
          AppModal.showNotification(
            context,
            title: 'Gagal Mengunggah Foto',
            message:
                'Foto dari galeri gagal diunggah ke server. Periksa koneksi internet Anda lalu coba lagi.',
            type: AppModalType.warning,
          );
          return;
        }
      } else if (!_useLocalPhoto && _imageUrlController.text.trim().isNotEmpty) {
        imgUrl = _imageUrlController.text.trim();
      } else if (_isEditMode) {
        imgUrl = widget.existingItem?.imageUrl;
      }

      final existing = widget.existingItem;
      final newItem = ReportItem(
        id: existing?.id ?? 'rpt-${DateTime.now().millisecondsSinceEpoch}',
        title: _titleController.text.trim(),
        category: _selectedCategory,
        type: _selectedType,
        campus: _selectedCampus,
        specificLocation: _locationController.text.trim(),
        date: _selectedDate,
        description: _descriptionController.text.trim(),
        reporterName: _nameController.text.trim(),
        reporterNim: existing?.reporterNim ?? (widget.userProfile?['nim']?.trim() ?? ''),
        contactPhone: _phoneController.text.trim(),
        secretPin: _pinController.text.trim(),
        icon: _getCategoryIcon(_selectedCategory),
        imageUrl: imgUrl,
        isResolved: existing?.isResolved ?? false,
        resolvedAt: existing?.resolvedAt,
        isBookmarked: existing?.isBookmarked ?? false,
        isMyReport: true, // Otomatis masuk ke "Laporan Saya"
        isFlagged: existing?.isFlagged ?? false,
        flagReason: existing?.flagReason,
      );

      // Simpan data ke state utama
      widget.onAddReport(newItem);

      if (!_isEditMode) {
        // Bersihkan form secara menyeluruh (PIN kembali kosong)
        _titleController.clear();
        _locationController.clear();
        _descriptionController.clear();
        _nameController.clear();
        _phoneController.clear();
        _pinController.clear();
        _imageUrlController.clear();
        setState(() {
          _selectedDate = DateTime.now();
        });
      }

      if (!mounted) return;

      await AppModal.showNotification(
        context,
        title: _isEditMode
            ? 'Perubahan Disimpan!'
            : 'Laporan Dipublikasikan!',
        message: _isEditMode
            ? 'Data laporan "${newItem.title}" berhasil diperbarui dan tersimpan di perangkat.'
            : 'Laporan "${newItem.title}" kini tayang di Beranda dan tersimpan di memori perangkat.',
        type: AppModalType.success,
        buttonText: _isEditMode ? 'Kembali ke Detail' : 'Lihat di Beranda',
      );

      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context, newItem);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final filteredCampusList =
        campusList.where((c) => c != 'Semua Kampus').toList();
    final filteredCategoryList =
        categoryList.where((c) => c != 'Semua Kategori').toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Laporan' : 'Buat Laporan Baru',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: !_isBiodataComplete
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488).withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.badge_rounded,
                            size: 46,
                            color: Color(0xFF0D9488),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Lengkapi Biodata Terlebih Dahulu',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Untuk mencegah laporan palsu dan menjaga keamanan civitas akademika UNIMAL, Anda wajib melengkapi Nama, NIM, dan No. WhatsApp di menu Akun sebelum membuat laporan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.5,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0D9488),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: widget.onGoToAccount,
                          icon: const Icon(Icons.person_rounded),
                          label: const Text(
                            'Buka Menu Akun & Lengkapi Biodata',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Banner Intro Singkat
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF0D9488)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: const [
                  Icon(Icons.campaign_rounded, color: Colors.white, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Publikasikan barang hilang atau temuan Anda agar terhubung dengan civitas akademika UNIMAL.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ===============================================================
            // KELOMPOK 1: JENIS LAPORAN (HILANG vs DITEMUKAN)
            // ===============================================================
            _buildCardGroup(
              title: '1. Jenis Laporan',
              icon: Icons.swap_horiz_rounded,
              isDark: isDark,
              child: SegmentedButton<ReportType>(
                segments: const [
                  ButtonSegment(
                    value: ReportType.lost,
                    label: Text('Barang Hilang'),
                    icon: Icon(Icons.search_rounded),
                  ),
                  ButtonSegment(
                    value: ReportType.found,
                    label: Text('Barang Ditemukan'),
                    icon: Icon(Icons.pan_tool_rounded),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (Set<ReportType> newSelection) {
                  setState(() {
                    _selectedType = newSelection.first;
                  });
                },
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: _selectedType == ReportType.lost
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF10B981),
                  selectedForegroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ===============================================================
            // KELOMPOK 2: DETAIL INFORMASI BARANG
            // ===============================================================
            _buildCardGroup(
              title: '2. Informasi Barang',
              icon: Icons.info_outline_rounded,
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang *',
                      hintText: 'Contoh: Dompet Kulit Cokelat / KTM UNIMAL',
                      prefixIcon: Icon(Icons.title_rounded, size: 20),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama barang wajib diisi';
                      }
                      if (val.trim().length < 3) {
                        return 'Nama barang minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Kategori Barang',
                      prefixIcon: Icon(Icons.category_rounded, size: 20),
                    ),
                    items: filteredCategoryList.map((cat) {
                      return DropdownMenuItem(
                        value: cat,
                        child: Text(cat, style: const TextStyle(fontSize: 13.5)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedCategory = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi & Ciri-Ciri Khusus *',
                      hintText:
                          'Warna, stiker khusus, goresan, isi barang, atau tanda unik lainnya...',
                      alignLabelWithHint: true,
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Deskripsi wajib diisi';
                      }
                      if (val.trim().length < 10) {
                        return 'Deskripsi minimal 10 karakter agar mudah diidentifikasi';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ===============================================================
            // KELOMPOK 3: LOKASI & WAKTU KEJADIAN
            // ===============================================================
            _buildCardGroup(
              title: '3. Lokasi & Waktu Kejadian',
              icon: Icons.place_rounded,
              isDark: isDark,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCampus,
                    decoration: const InputDecoration(
                      labelText: 'Kampus UNIMAL',
                      prefixIcon: Icon(Icons.school_rounded, size: 20),
                    ),
                    items: filteredCampusList.map((campus) {
                      return DropdownMenuItem(
                        value: campus,
                        child: Text(campus, style: const TextStyle(fontSize: 13.5)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedCampus = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Titik Spesifik Lokasi *',
                      hintText: 'Contoh: Parkiran Gedung FT / Musala Al-Bayan',
                      prefixIcon: Icon(Icons.location_on_rounded, size: 20),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Titik lokasi spesifik wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event_rounded, size: 20, color: Color(0xFF1E3A8A)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tanggal Kejadian',
                                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                ),
                                Text(
                                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down_rounded),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ===============================================================
            // KELOMPOK 4: FOTO BARANG (GALERI LOKAL ATAU URL WEB)
            // ===============================================================
            _buildCardGroup(
              title: '4. Foto Barang (Opsional)',
              icon: Icons.photo_camera_rounded,
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('Galeri / Lokal'),
                        icon: Icon(Icons.photo_library_rounded, size: 17),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('URL Web'),
                        icon: Icon(Icons.link_rounded, size: 17),
                      ),
                    ],
                    selected: {_useLocalPhoto},
                    onSelectionChanged: (sel) {
                      setState(() => _useLocalPhoto = sel.first);
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_useLocalPhoto) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _pickFromGallery,
                      icon: const Icon(Icons.add_photo_alternate_rounded),
                      label: Text(
                        _pickedImageBytes == null
                            ? 'Pilih Foto dari Galeri / File'
                            : 'Ganti Foto (${_pickedImageName ?? "Terpilih"})',
                      ),
                    ),
                    if (_pickedImageBytes != null) ...[
                      const SizedBox(height: 12),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              _pickedImageBytes!,
                              width: double.infinity,
                              height: 150,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton.filled(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                setState(() {
                                  _pickedImageBytes = null;
                                  _pickedImageName = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ] else ...[
                    // Kotak Aturan Jelas Memasukkan Gambar dari Web
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF1E3A8A)
                            : const Color(0xFFBAE6FD),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.info_outline_rounded,
                                size: 16, color: Color(0xFF0284C7)),
                            SizedBox(width: 6),
                            Text(
                              'Aturan Memasukkan Gambar dari Web:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• Wajib diawali https:// atau http:// dan mengarah langsung ke file gambar (.jpg, .jpeg, .png, .webp).\n'
                          '• Gunakan hosting gambar yang mendukung tampilan Web/CORS (contoh: Imgur, Postimages, Unsplash, GitHub Raw).\n'
                          '• Hindari link halaman web biasa atau link Google Drive (/file/d/...) karena diblokir browser.\n'
                          '• Kosongkan jika tidak ada foto (sistem otomatis memakai ikon kategori).',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.45,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _imageUrlController,
                    keyboardType: TextInputType.url,
                    validator: _validateImageUrl,
                    decoration: InputDecoration(
                      labelText: 'Tautan URL Foto Barang',
                      hintText: 'https://contoh.com/foto-barang.jpg',
                      prefixIcon: const Icon(Icons.link_rounded, size: 20),
                      helperText:
                          'Opsional. Pastikan link dapat dibuka publik tanpa login.',
                      suffixIcon: _imageUrlController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                setState(() {
                                  _imageUrlController.clear();
                                });
                              },
                            )
                          : null,
                    ),
                    onChanged: (val) {
                      setState(() {});
                    },
                  ),
                  if (_imageUrlController.text.trim().isNotEmpty &&
                      _validateImageUrl(_imageUrlController.text) == null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        height: 140,
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF1F5F9),
                        child: Image.network(
                          _imageUrlController.text.trim(),
                          fit: BoxFit.cover,
                          loadingBuilder: (ctx, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              ),
                            );
                          },
                          errorBuilder: (ctx, err, stack) => Container(
                            padding: const EdgeInsets.all(12),
                            color: const Color(0xFFFEF2F2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.broken_image_rounded,
                                    size: 26, color: Color(0xFFEF4444)),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Gagal memuat pratinjau gambar di Web. Pastikan URL adalah link gambar langsung & mendukung akses CORS.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFFB91C1C),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ===============================================================
            // KELOMPOK 5: IDENTITAS & KEAMANAN PELAPOR
            // ===============================================================
            _buildCardGroup(
              title: '5. Identitas & Privasi Pelapor',
              icon: Icons.security_rounded,
              isDark: isDark,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap Anda *',
                      hintText: 'Masukkan nama lengkap Anda',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nama pelapor wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'No. WhatsApp *',
                      hintText: '08xxxxxxxxxx',
                      prefixIcon: Icon(Icons.phone_rounded, size: 20),
                      helperText:
                          'Nomor akan disamarkan di publik (08xx-••••-xxxx)',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Nomor telepon wajib diisi';
                      }
                      final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
                      if (clean.length < 9 || clean.length > 14) {
                        return 'Nomor HP tidak valid (9-14 digit)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: _obscurePin,
                    maxLength: 4,
                    decoration: InputDecoration(
                      labelText: 'Buat PIN Keamanan Anda (4 Digit) *',
                      hintText: 'Ketik 4 digit angka pilihan Anda',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePin ? Icons.visibility_off : Icons.visibility,
                          size: 18,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePin = !_obscurePin;
                          });
                        },
                      ),
                      helperText: 'PIN rahasia mandiri untuk otentikasi saat menutup laporan',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'PIN keamanan 4 digit wajib diisi sendiri';
                      }
                      final clean = val.trim();
                      if (clean.length != 4 || int.tryParse(clean) == null) {
                        return 'PIN harus tepat 4 digit angka';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Submit
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isUploading ? null : _submitForm,
              icon: _isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(_isEditMode ? Icons.save_rounded : Icons.send_rounded),
              label: Text(
                _isUploading
                    ? 'Mengunggah Foto...'
                    : (_isEditMode
                        ? 'Simpan Perubahan Laporan'
                        : 'Publikasikan Laporan Sekarang'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardGroup({
    required String title,
    required IconData icon,
    required Widget child,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF1E3A8A)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
