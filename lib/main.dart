import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'models/report_item.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';
import 'pages/home_page.dart';
import 'pages/my_reports_page.dart';
import 'pages/add_report_page.dart';
import 'pages/account_page.dart';
import 'pages/splash_page.dart';
import 'pages/auth_page.dart';
import 'widgets/app_modal.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const TemuKampusApp());
}

class TemuKampusApp extends StatefulWidget {
  const TemuKampusApp({super.key});

  @override
  State<TemuKampusApp> createState() => _TemuKampusAppState();
}

class _TemuKampusAppState extends State<TemuKampusApp> {
  ThemeMode _themeMode = ThemeMode.light;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _loadThemeSetting();
  }

  Future<void> _loadThemeSetting() async {
    final isDark = await StorageService.loadDarkMode();
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  void _toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
    StorageService.saveDarkMode(isDark);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E3A8A); // Royal Navy UNIMAL
    const secondaryColor = Color(0xFF0D9488); // Modern Emerald Teal

    return MaterialApp(
      title: 'TemuKampus UNIMAL',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,

      // Light Theme Minimalis & Bersih (Ref 3)
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: Colors.white,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFFF4F6F9),
          foregroundColor: Color(0xFF0F172A),
        ),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          },
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          elevation: 4,
          height: 68,
          indicatorColor: primaryColor.withValues(alpha: 0.12),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              );
            }
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            );
          }),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF1F5F9),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: primaryColor, width: 1.5),
          ),
        ),
      ),

      // Dark Theme Obsidian Minimalis (Ref 4)
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0E12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: const Color(0xFF60A5FA),
          secondary: const Color(0xFF2DD4BF),
          surface: const Color(0xFF171921),
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          backgroundColor: Color(0xFF0D0E12),
          foregroundColor: Colors.white,
        ),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          },
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF262A36), width: 1),
          ),
          color: const Color(0xFF171921),
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF1E293B),
          elevation: 4,
          height: 68,
          indicatorColor: const Color(0xFF60A5FA).withValues(alpha: 0.2),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF60A5FA),
              );
            }
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF94A3B8),
            );
          }),
        ),
      ),

      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        child: !_splashDone
            ? SplashPage(
                key: const ValueKey('splash'),
                onFinished: () => setState(() => _splashDone = true),
              )
            : (SupabaseService.currentUser == null
                ? AuthPage(
                    key: const ValueKey('auth'),
                    onAuthenticated: () => setState(() {}),
                  )
                : MainNavigationScreen(
                    key: const ValueKey('main'),
                    isDarkMode: _themeMode == ThemeMode.dark,
                    onToggleDarkMode: _toggleTheme,
                    onLogout: () async {
                      await SupabaseService.signOut();
                      await StorageService.saveUserProfile(
                        {'name': '', 'nim': '', 'prodi': '', 'phone': ''},
                      );
                      if (mounted) setState(() {});
                    },
                  )),
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onToggleDarkMode;
  final Future<void> Function()? onLogout;

  const MainNavigationScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    this.onLogout,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  late final PageController _pageController;
  late final String _bgAsset;
  List<ReportItem> _reports = [];
  Map<String, String> _userProfile = {'name': '', 'nim': '', 'prodi': '', 'phone': ''};
  bool _isLoading = true;
  StreamSubscription<List<ReportItem>>? _realtimeSub;

  static const _bgAssets = [
    'assets/images/splash_bg.jpg',
    'assets/images/campus_bg_1.jpg',
    'assets/images/campus_bg_2.jpg',
    'assets/images/campus_bg_3.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _bgAsset = _bgAssets[Random().nextInt(_bgAssets.length)];
    _loadStoredData();
    _subscribeRealtime();
    _checkUpdateOnStartup();
  }

  Future<void> _checkUpdateOnStartup() async {
    final res = await SupabaseService.checkForUpdate();
    if (!mounted || res == null || !res.hasUpdate) return;
    AppModal.showUpdateDialog(
      context,
      currentVersion: SupabaseService.currentAppVersion,
      latestVersion: res.latestVersion,
      apkUrl: res.apkUrl,
      changelog: res.changelog,
    );
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToTab(int index) {
    setState(() => _currentIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _subscribeRealtime() {
    final stream = SupabaseService.watchReports(() => _userProfile['nim'] ?? '');
    if (stream == null) return;
    _realtimeSub = stream.listen(
      (cloudReports) {
        if (!mounted) return;
        setState(() {
          _reports = cloudReports;
          _isLoading = false;
        });
        _saveToStorage();
      },
      onError: (_) {},
    );
  }

  // Memuat data dari Supabase Cloud (tanpa data dummy bawaan)
  Future<void> _loadStoredData() async {
    var profile = await StorageService.loadUserProfile();
    final cloudProfile = await SupabaseService.fetchCurrentUserProfile();
    if (cloudProfile != null) {
      profile = cloudProfile;
      await StorageService.saveUserProfile(profile);
    }
    final currentNim = (profile['nim'] ?? '').trim();
    final cloudReports = await SupabaseService.fetchReports(currentNim: currentNim);
    final localReports = await StorageService.loadReports();
    if (!mounted) return;
    setState(() {
      _reports = cloudReports ?? localReports;
      _userProfile = profile;
      _isLoading = false;
    });
  }

  void _updateUserProfile(Map<String, String> profile) {
    final nim = (profile['nim'] ?? '').trim();
    final avatarUrl = (profile['avatar_url'] ?? '').trim();
    setState(() {
      _userProfile = profile;
      for (final r in _reports) {
        if (r.isMyReport || (nim.isNotEmpty && r.reporterNim.trim() == nim)) {
          r.isMyReport = true;
          r.reporterAvatarUrl = avatarUrl.isNotEmpty ? avatarUrl : null;
        }
      }
    });
    StorageService.saveUserProfile(profile);
    SupabaseService.upsertProfile(profile);
  }

  void _saveToStorage() {
    StorageService.saveReports(_reports);
  }

  void _addNewReport(ReportItem newItem) {
    final avatarUrl = (_userProfile['avatar_url'] ?? '').trim();
    if ((newItem.reporterAvatarUrl == null || newItem.reporterAvatarUrl!.isEmpty) &&
        avatarUrl.isNotEmpty) {
      newItem.reporterAvatarUrl = avatarUrl;
    }
    setState(() {
      _reports.insert(0, newItem);
      _currentIndex = 0; // Kembali ke feed beranda
    });
    _saveToStorage();
    SupabaseService.upsertReport(newItem);
  }

  void _updateReportStatus(ReportItem updatedItem) {
    setState(() {
      final index = _reports.indexWhere((r) => r.id == updatedItem.id);
      if (index != -1) {
        _reports[index] = updatedItem;
      }
    });
    _saveToStorage();
    SupabaseService.upsertReport(updatedItem);
  }

  void _toggleBookmark(ReportItem item) {
    late bool newBookmarkState;
    setState(() {
      final index = _reports.indexWhere((r) => r.id == item.id);
      if (index != -1) {
        _reports[index].isBookmarked = !_reports[index].isBookmarked;
        newBookmarkState = _reports[index].isBookmarked;
      } else {
        newBookmarkState = !item.isBookmarked;
      }
    });
    _saveToStorage();
    SupabaseService.toggleLocalBookmark(item.id, newBookmarkState);
  }

  void _deleteReport(String id) {
    setState(() {
      _reports.removeWhere((r) => r.id == id);
    });
    _saveToStorage();
    SupabaseService.deleteReport(id);
  }

  void _openAddReportPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AddReportPage(
          onAddReport: _addNewReport,
          userProfile: _userProfile,
          onGoToAccount: () {
            Navigator.pop(ctx);
            _jumpToTab(2); // Geser ke tab Akun
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final List<Widget> pages = [
      HomePage(
        reports: _reports,
        userProfile: _userProfile,
        onAddReport: _addNewReport,
        onStatusChanged: _updateReportStatus,
        onToggleBookmark: _toggleBookmark,
        onDelete: _deleteReport,
        onOpenAddReport: _openAddReportPage,
        onGoToAccount: () => _jumpToTab(2),
      ),
      MyReportsPage(
        reports: _reports,
        userProfile: _userProfile,
        onStatusChanged: _updateReportStatus,
        onToggleBookmark: _toggleBookmark,
        onDelete: _deleteReport,
        onNavigateToAdd: _openAddReportPage,
        onGoToAccount: () => _jumpToTab(2),
      ),
      AccountPage(
        isDarkMode: widget.isDarkMode,
        onToggleDarkMode: widget.onToggleDarkMode,
        userProfile: _userProfile,
        onSaveProfile: _updateUserProfile,
        myReportsCount: _reports.where((r) => r.isMyReport).length,
        onLogout: widget.onLogout,
        allReports: _reports,
        onDeleteReport: _deleteReport,
      ),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: isDark ? 0.16 : 0.11,
            child: Image.asset(
              _bgAsset,
              fit: BoxFit.cover,
            ),
          ),
          PageView(
            controller: _pageController,
            onPageChanged: (idx) => setState(() => _currentIndex = idx),
            children: pages,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1A1D26).withValues(alpha: 0.96)
                : const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF2D3343)
                  : const Color(0xFF1E293B),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildFloatingNavItem(
                index: 0,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Beranda',
              ),
              _buildFloatingNavItem(
                index: 1,
                icon: Icons.folder_shared_outlined,
                selectedIcon: Icons.folder_shared_rounded,
                label: 'Laporan Saya',
              ),
              _buildFloatingNavItem(
                index: 2,
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: 'Akun',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingNavItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _jumpToTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF0D9488)],
                )
              : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              size: 20,
              color: isSelected ? Colors.white : const Color(0xFF94A3B8),
            ),
            if (isSelected) ...[
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
