import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/kos_card.dart';
import 'auth/auth_gate.dart';
import 'auth/profile_screen.dart';
import 'details_kos_screen.dart';
import 'search_filter_screen.dart';
import './wishlist_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  // Filter pencarian (nama, lokasi, tipe kos, harga)
  KosFilter _filter = const KosFilter();

  int _selectedBottomNav = 0;
  late final Future<String> _userNameFuture;

  @override
  void initState() {
    super.initState();
    _userNameFuture = _loadUserName();
  }

  Future<String> _loadUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Pengguna';

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final firestoreName = (data?['name'] ??
          data?['nama'] ??
          data?['fullName'] ??
          data?['username'] ??
          '')
          .toString()
          .trim();
      if (firestoreName.isNotEmpty) return firestoreName;
    } catch (e) {
      debugPrint('Gagal mengambil nama pengguna: $e');
    }

    final displayName = user.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;

    final emailName = user.email?.split('@').first.trim() ?? '';
    return emailName.isNotEmpty ? emailName : 'Pengguna';
  }

  final List<({String label, IconData icon, Color cardBg, Color iconTint})>
  _quickTypes = const [
    (
    label: 'Putra',
    icon: Icons.man_rounded,
    cardBg: Color(0xFFEAF3FF),
    iconTint: Color(0xFF1A82FF),
    ),
    (
    label: 'Putri',
    icon: Icons.woman_rounded,
    cardBg: Color(0xFFFCE7F3),
    iconTint: Color(0xFFDB2777),
    ),
    (
    label: 'Campur',
    icon: Icons.groups_rounded,
    cardBg: Color(0xFFEDE9FE),
    iconTint: Color(0xFF7C3AED),
    ),
  ];

  bool get _hasActiveFilter =>
      _filter.query.trim().isNotEmpty ||
          _filter.location.trim().isNotEmpty ||
          _filter.type != 'Semua' ||
          !_filter.isPriceDefault;

  void _openDetail(KosModel kost) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DetailScreen(kost: kost)),
    );
  }

  Future<void> _handleSignOut() async {
    await AuthService().signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const AuthGate()),
          (route) => false,
    );
  }

  Future<void> _openSearch() async {
    final result = await Navigator.push<KosFilter>(
      context,
      MaterialPageRoute(
        builder: (context) => SearchFilterScreen(initial: _filter),
      ),
    );

    if (!mounted) return;

    setState(() {
      if (result != null) _filter = result;
      _selectedBottomNav = 0;
    });
  }

  Future<void> _openProfile() async {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(userId: currentUserId),
      ),
    );

    if (!mounted) return;

    setState(() {
      _selectedBottomNav = 0;
    });
  }

  void _onNavItemSelected(int index) {
    setState(() {
      _selectedBottomNav = index;
    });

    if (index == 1) {
      _openSearch();
    } else if (index == 3) {
      _openProfile();
    }
  }

  void _toggleTypeFilter(String type) {
    final nextType = _filter.type == type ? 'Semua' : type;
    setState(() {
      _filter = KosFilter(
        query: _filter.query,
        location: _filter.location,
        type: nextType,
        price: _filter.price,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    final List<Widget> pages = [
      _buildHomeContent(),
      const Center(
        child: Text(
          'Halaman Cari / Explore',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ),
      const WishlistScreen(),
      ProfileScreen(userId: currentUserId),
    ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: true,
      body: IndexedStack(index: _selectedBottomNav, children: pages),
      bottomNavigationBar: _buildElevatedBottomNav(AppTheme.primaryBlue),
    );
  }

  Widget _buildElevatedBottomNav(Color primaryBlue) {
    final items = const [
      (icon: Icons.home_rounded, label: 'Home'),
      (icon: Icons.search_rounded, label: 'Cari'),
      (icon: Icons.favorite_rounded, label: 'Favorit'),
      (icon: Icons.person_rounded, label: 'Profil'),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: SizedBox(
          height: 76,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Kapsul latar navbar
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFE5EAF2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),

              // Lingkaran aktif yang menonjol ke atas
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double slotWidth = constraints.maxWidth / items.length;
                    const double circleSize = 50;
                    final double bubbleLeft =
                        (_selectedBottomNav * slotWidth) +
                            (slotWidth - circleSize) / 2;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          left: bubbleLeft,
                          top: 0,
                          child: Container(
                            width: circleSize,
                            height: circleSize,
                            decoration: BoxDecoration(
                              color: primaryBlue,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.background,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryBlue.withValues(alpha: 0.32),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(items.length, (index) {
                            final item = items[index];
                            final bool isSelected = _selectedBottomNav == index;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _onNavItemSelected(index),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    SizedBox(
                                      height: circleSize,
                                      child: Center(
                                        child: AnimatedScale(
                                          scale: isSelected ? 1.04 : 1.0,
                                          duration:
                                          const Duration(milliseconds: 180),
                                          child: Icon(
                                            item.icon,
                                            size: 22,
                                            color: isSelected
                                                ? Colors.white
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 7),
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? primaryBlue
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    final primaryBlue = AppTheme.primaryBlue;

    return StreamBuilder<List<KosModel>>(
      stream: _firestoreService.getDaftarKos(),
      builder: (context, snapshot) {
        final List<KosModel> semuaKos = snapshot.data ?? const [];
        final List<KosModel> daftarKos =
        semuaKos.where(_filter.matches).toList();

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // 1. Header Biru + Floating Search Bar
            SliverToBoxAdapter(
              child: _buildHeaderAndSearchSection(primaryBlue),
            ),

            // 2. 3 Quick Category Tiles (Putra, Putri, Campur)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: _buildQuickTypeGrid(primaryBlue),
              ),
            ),

            // 3. Header Section Daftar Kos
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Daftar Kos',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (_filter.type != 'Semua') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: primaryBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _filter.type,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: primaryBlue,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Row(
                      children: [
                        if (_hasActiveFilter)
                          GestureDetector(
                            onTap: () =>
                                setState(() => _filter = const KosFilter()),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Text(
                                'Reset',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: primaryBlue,
                                ),
                              ),
                            ),
                          ),
                        Text(
                          '${daftarKos.length} properti',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // 4. Status Loading / Error / Kosong / Grid Daftar Kos
            if (snapshot.connectionState == ConnectionState.waiting &&
                semuaKos.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snapshot.hasError)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text('Terjadi kesalahan: ${snapshot.error}'),
                ),
              )
            else if (daftarKos.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      'Kos tidak ditemukan',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 104),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.68,
                    ),
                    delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final kost = daftarKos[index];
                        return KosCard(
                          kost: kost,
                          onTap: () => _openDetail(kost),
                        );
                      },
                      childCount: daftarKos.length,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  Widget _buildHeaderAndSearchSection(Color primaryBlue) {
    final darkBlue = Color.lerp(primaryBlue, const Color(0xFF0A3D91), 0.28)!;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(bottom: 36),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryBlue, darkBlue],
            ),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Image.asset(
                              'assets/img/logo_kostly(fix).png',
                              height: 24,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.home_work_rounded,
                                size: 24,
                                color: primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'KostLy',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                  height: 1.05,
                                ),
                              ),
                              Text(
                                'Hunian Nyaman & Terverifikasi',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Filter',
                            onPressed: _openSearch,
                            icon: const Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: Colors.white,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor:
                              Colors.white.withValues(alpha: 0.18),
                              fixedSize: const Size(38, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Keluar',
                            onPressed: _handleSignOut,
                            icon: const Icon(
                              Icons.logout_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor:
                              Colors.white.withValues(alpha: 0.18),
                              fixedSize: const Size(38, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FutureBuilder<String>(
                    future: _userNameFuture,
                    builder: (context, snapshot) {
                      final name = snapshot.data ?? 'Pengguna';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat datang, $name!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Yuk, temukan kost impianmu!',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),

        // Floating Search Bar menumpuk di bawah header biru
        Positioned(
          left: 18,
          right: 18,
          bottom: -22,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            elevation: 0,
            child: InkWell(
              onTap: _openSearch,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE6EBF2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: Colors.grey.shade500,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _hasActiveFilter
                            ? _filter.label
                            : 'Cari nama kos atau lokasi...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: _hasActiveFilter
                              ? const Color(0xFF111827)
                              : Colors.grey.shade500,
                          fontWeight: _hasActiveFilter
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (_hasActiveFilter)
                      GestureDetector(
                        onTap: () =>
                            setState(() => _filter = const KosFilter()),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.grey.shade500,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickTypeGrid(Color primaryBlue) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: List.generate(_quickTypes.length, (index) {
          final item = _quickTypes[index];
          final isSelected = _filter.type == item.label;

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index < _quickTypes.length - 1 ? 12 : 0,
              ),
              child: InkWell(
                onTap: () => _toggleTypeFilter(item.label),
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 82,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isSelected ? primaryBlue : item.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? primaryBlue
                              : item.iconTint.withValues(alpha: 0.2),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        item.icon,
                        size: 38,
                        color: isSelected ? Colors.white : item.iconTint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                        isSelected ? FontWeight.w800 : FontWeight.w700,
                        color:
                        isSelected ? primaryBlue : const Color(0xFF1F2937),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// end