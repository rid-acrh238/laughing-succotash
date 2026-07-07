import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/absensi_service.dart';
import 'absensi_screen.dart';
import 'riwayat_screen.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import '../models/absensi_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  UserModel? _currentUser;
  final AbsensiService _absensiService = AbsensiService();

  bool _loadingGrafik = true;
  List<AbsensiModel> _riwayatDashboard = [];

  final _authService = AuthService();

  final GlobalKey<RiwayatScreenState> _riwayatKey =
      GlobalKey<RiwayatScreenState>();

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  void _goToPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _loadUser() async {
    final user = await _authService.getSesi();

    if (!mounted) return;

    setState(() {
      _currentUser = user;
    });

    await _loadGrafikKehadiran();
  }

  void _onAbsensiSuccess() {
    _loadGrafikKehadiran();
    _riwayatKey.currentState?.loadRiwayat();
  }

  Future<void> _loadGrafikKehadiran() async {
    final user = _currentUser;
    if (user == null) {
      if (mounted) setState(() => _loadingGrafik = false);
      return;
    }

    try {
      final data = await _absensiService.getRiwayat(user.userId);
      if (!mounted) return;

      setState(() {
        _riwayatDashboard = data;
        _loadingGrafik = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingGrafik = false);
      debugPrint('Gagal memuat grafik kehadiran: $e');
    }
  }

  Future<void> _doLogout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Konfirmasi Logout'),
        content: const Text('Yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              minimumSize: const Size(100, 45),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (konfirmasi != true) return;
    await _authService.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        user: _currentUser,
        chartLoading: _loadingGrafik,
        riwayat: _riwayatDashboard,
        onGoToAbsensi: () => _goToPage(1),
        onGoToRiwayat: () => _goToPage(2),
      ),
      AbsensiScreen(
        user: _currentUser,
        onAbsensiSuccess: _onAbsensiSuccess,
      ),
      RiwayatScreen(
        key: _riwayatKey,
        user: _currentUser,
      ),
    ];

    final appBarTitles = ['Dashboard', 'Absensi', 'Riwayat'];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          appBarTitles[_selectedIndex],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A5F),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
            onPressed: _doLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
            if (index == 1) {
              _riwayatKey.currentState?.loadRiwayat();
            }
          },
          backgroundColor: Colors.white,
          elevation: 0,
          height: 72,
          indicatorColor: const Color(0xFFD1FAE5),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined, size: 26),
              selectedIcon: Icon(Icons.dashboard_rounded,
                  color: Color(0xFF059669), size: 26),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.fingerprint_outlined, size: 26),
              selectedIcon: Icon(Icons.fingerprint_rounded,
                  color: Color(0xFF059669), size: 26),
              label: 'Absensi',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined, size: 26),
              selectedIcon: Icon(Icons.history_rounded,
                  color: Color(0xFF059669), size: 26),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
    );
  }
}
