import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../services/whatsapp_service.dart';
import '../widgets/kos_reviews_section.dart';
import 'electricity_calculator_screen.dart';

class DetailScreen extends StatefulWidget {
  final KosModel kost;

  const DetailScreen({super.key, required this.kost});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final PageController _pageController = PageController();
  final WhatsAppService _whatsAppService = WhatsAppService();

  int _currentPage = 0;
  bool _isOpeningWhatsApp = false;
  bool _isOpeningMaps = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _formatRupiah(num amount) {
    final formatted = amount.round().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
          (Match m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  Uint8List? _tryDecodeBase64(String source) {
    try {
      final clean =
      source.contains(',') ? source.split(',').last.trim() : source.trim();
      if (clean.isEmpty) return null;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  Future<void> _openInGoogleMaps(String address) async {
    if (_isOpeningMaps) return;

    final cleanAddress = address.trim();
    if (cleanAddress.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Alamat kos belum tersedia.')),
        );
      return;
    }

    setState(() => _isOpeningMaps = true);

    try {
      final encodedQuery = Uri.encodeComponent(cleanAddress);
      final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$encodedQuery',
      );

      final launched =
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
          );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal membuka Google Maps: $e')),
        );
    } finally {
      if (mounted) {
        setState(() => _isOpeningMaps = false);
      }
    }
  }

  Future<void> _handleHubungiPemilik(KosModel kos) async {
    if (_isOpeningWhatsApp) return;

    setState(() => _isOpeningWhatsApp = true);

    try {
      await _whatsAppService.openKosOwnerChat(kos);

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
            'contactCount': FieldValue.increment(1),
          }, SetOptions(merge: true));
        } catch (e) {
          debugPrint('Gagal mencatat aktivitas kontak: $e');
        }
      }
    } catch (e) {
      if (!mounted) return;

      final message =
      e is StateError ? e.message : 'Gagal membuka WhatsApp: $e';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _isOpeningWhatsApp = false);
      }
    }
  }

  Widget _buildKosImage(String imageSource) {
    final trimmed = imageSource.trim();
    final isNetwork =
        trimmed.startsWith('http://') || trimmed.startsWith('https://');

    if (isNetwork) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
      );
    }

    if (trimmed.startsWith('assets/')) {
      return Image.asset(
        trimmed,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
      );
    }

    final bytes = _tryDecodeBase64(trimmed);
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
      );
    }

    return _buildImagePlaceholder();
  }

  Widget _buildImagePlaceholder() {
    final primaryBlue = AppTheme.primaryBlue;
    return Container(
      color: primaryBlue.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          Icons.apartment_rounded,
          size: 56,
          color: primaryBlue.withValues(alpha: 0.65),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppTheme.primaryBlue;
    final kost = widget.kost;
    final images = kost.images;
    final descriptionText = kost.description.trim();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            backgroundColor: primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (images.isNotEmpty)
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (_, index) => _buildKosImage(images[index]),
                    )
                  else
                    _buildImagePlaceholder(),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.35),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (images.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(images.length, (index) {
                          final active = index == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 104),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Kos ${kost.type}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primaryBlue,
                          ),
                        ),
                      ),
                      Text(
                        '${_formatRupiah(kost.rentPrice)} / bln',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    kost.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5EAF2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kost.address,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.grey.shade800,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: _isOpeningMaps
                                    ? null
                                    : () => _openInGoogleMaps(kost.address),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.map_outlined,
                                        size: 15,
                                        color: primaryBlue,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _isOpeningMaps
                                            ? 'Membuka Maps...'
                                            : 'Buka di Google Maps',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: primaryBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE5EAF2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Deskripsi & Fasilitas',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          descriptionText.isNotEmpty
                              ? descriptionText
                              : 'Informasi detail fasilitas dan aturan kos belum ditambahkan oleh pemilik.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF334155),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _buildFacilities(kost),
                  const SizedBox(height: 22),
                  KosReviewsSection(
                    kosId: kost.id,
                    kosName: kost.name,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: Colors.grey.shade200),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harga Sewa',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${_formatRupiah(kost.rentPrice)} / bln',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _isOpeningWhatsApp
                    ? null
                    : () => _handleHubungiPemilik(kost),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                icon: _isOpeningWhatsApp
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                label: Text(
                  _isOpeningWhatsApp ? 'Membuka...' : 'Hubungi Pemilik',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _facilityIcon(String name) {
    final n = name.toLowerCase();

    if (n.contains('kasur') || n.contains('bantal')) {
      return Icons.bed_outlined;
    }

    if (n.contains('lemari')) {
      return Icons.checkroom_outlined;
    }

    if (n.contains('meja')) {
      return Icons.desk_outlined;
    }

    if (n.contains('mandi') ||
        n.contains('shower') ||
        n.contains('kloset') ||
        n.contains('km')) {
      return Icons.shower_outlined;
    }

    if (RegExp(r'\bac\b').hasMatch(n)) {
      return Icons.ac_unit;
    }

    if (n.contains('wifi') || n.contains('wi-fi')) {
      return Icons.wifi;
    }

    if (n.contains('dapur')) {
      return Icons.countertops_outlined;
    }

    if (n.contains('kulkas')) {
      return Icons.kitchen_outlined;
    }

    if (n.contains('parkir')) {
      return Icons.two_wheeler;
    }

    if (n.contains('cctv')) {
      return Icons.videocam_outlined;
    }

    if (n.contains('jam malam') || n.contains('kunci')) {
      return Icons.key_outlined;
    }

    return Icons.check_circle_outline;
  }

  String _rp(int amount) {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
          (match) => '${match[1]}.',
    );
    return 'Rp $formatted';
  }

  Widget _specBox(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryBlue),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _facilityGroup(String title, List<String> facilities) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in facilities)
                  SizedBox(
                    width: itemWidth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF3FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _facilityIcon(name),
                            size: 18,
                            color: AppTheme.primaryBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildFacilities(KosModel kos) {
    final ukuran = (kos.ukuranKamar ?? '').trim();
    final kamar = kos.fasilitasKamar;
    final area = kos.fasilitasArea;
    final showCalculatorButton = !kos.includeListrik;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spesifikasi Kamar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _specBox(
                  Icons.straighten,
                  'Ukuran',
                  ukuran.isEmpty ? '-' : ukuran,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _specBox(
                  Icons.bolt,
                  'Listrik',
                  kos.includeListrik ? 'Termasuk Sewa' : 'Token Mandiri',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _specBox(
                  Icons.water_drop_outlined,
                  'Air & Sampah',
                  kos.airCost > 0 ? '${_rp(kos.airCost)}/bln' : 'Termasuk',
                ),
              ),
            ],
          ),
          if (showCalculatorButton) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ElectricityCalculatorScreen(),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBlue,
                  side: BorderSide(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.4),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.bolt_outlined, size: 18),
                label: const Text(
                  'Hitung Estimasi Biaya Listrik',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Fasilitas Lengkap',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                'Semua Aktif',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (kamar.isNotEmpty)
            _facilityGroup('Fasilitas Kamar Pribadi', kamar),
          if (area.isNotEmpty) ...[
            const SizedBox(height: 12),
            _facilityGroup('Fasilitas Bersama & Keamanan', area),
          ],
          if (kamar.isEmpty && area.isEmpty)
            const Text(
              'Belum ada data fasilitas.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
        ],
      ),
    );
  }
}