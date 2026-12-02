import 'dart:convert'; // 🔹 Wajib untuk decode Base64

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../services/firestore_service.dart';
import '../services/whatsapp_service.dart';
import 'electricity_calculator_screen.dart'; // Pastikan path file kalkulator sudah benar

class DetailScreen extends StatefulWidget {
  final KosModel kost;

  const DetailScreen({super.key, required this.kost});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final _property = FirestoreService().publicDetail(widget.kost.id);
  final WhatsAppService _whatsAppService = WhatsAppService();

  int _currentImageIndex = 0; // 🔹 Menyimpan indeks foto yang sedang aktif di slider
  bool _isOpeningWhatsApp = false;

  // Helper format angka ke Rupiah, contoh: 1500000 -> Rp 1.500.000
  String _formatRupiah(num amount) {
    final formatted = amount.round().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
          (Match m) => '${m[1]}.',
    );
    return 'Rp $formatted';
  }

  Future<void> _handleHubungiPemilik(KosModel kos) async {
    if (_isOpeningWhatsApp) return;

    setState(() => _isOpeningWhatsApp = true);

    try {
      await _whatsAppService.openKosOwnerChat(kos);
    } catch (e) {
      if (!mounted) return;
      final message = e is StateError
          ? e.message
          : 'Gagal membuka WhatsApp: $e';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _isOpeningWhatsApp = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KosModel?>(
      stream: _property,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final kos = snapshot.data;
        if (snapshot.hasError || kos == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Properti tidak tersedia.')),
          );
        }
        return _detail(kos);
      },
    );
  }

  Widget _detail(KosModel kos) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // Slider Gambar dengan app bar yang ikut ter-scroll
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            flexibleSpace: FlexibleSpaceBar(background: _buildImageSlider(kos)),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama & tipe
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          kos.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          kos.type,
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Alamat
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          kos.address,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Harga
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Harga sewa',
                          style: TextStyle(fontSize: 14, color: Colors.black54),
                        ),
                        Text(
                          '${_formatRupiah(kos.rentPrice)} / bulan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Deskripsi
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    kos.description.isEmpty
                        ? 'Belum ada deskripsi.'
                        : kos.description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),

      // Tombol aksi di bagian bawah
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🔹 Tombol Utama: Hubungi Pemilik via WhatsApp
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isOpeningWhatsApp
                      ? null
                      : () => _handleHubungiPemilik(kos),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    disabledBackgroundColor: AppTheme.primaryBlue.withOpacity(
                      0.7,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: _isOpeningWhatsApp
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: Text(
                    _isOpeningWhatsApp
                        ? 'Membuka WhatsApp...'
                        : 'Hubungi Pemilik',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // 🔹 Tombol Kedua: Kalkulator Biaya Listrik
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                        const ElectricityCalculatorScreen(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: BorderSide(color: AppTheme.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  icon: Icon(
                    Icons.flash_on_rounded,
                    color: AppTheme.primaryBlue,
                    size: 20,
                  ),
                  label: Text(
                    'Kalkulator Biaya Listrik',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🔹 Widget Slider untuk Mendukung Banyak Foto + Indikator Titik
  Widget _buildImageSlider(KosModel kos) {
    final images = kos.images;

    final placeholder = Container(
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.home_work_outlined, size: 56, color: Colors.grey),
      ),
    );

    if (images.isEmpty) return placeholder;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        PageView.builder(
          itemCount: images.length,
          onPageChanged: (index) {
            setState(() {
              _currentImageIndex = index;
            });
          },
          itemBuilder: (context, index) {
            return _renderSingleImage(images[index]);
          },
        ),

        // Indikator Titik (Dots) jika foto lebih dari satu
        if (images.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: images.asMap().entries.map((entry) {
                return Container(
                  width: 8.0,
                  height: 8.0,
                  margin: const EdgeInsets.symmetric(horizontal: 4.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(
                      _currentImageIndex == entry.key ? 0.9 : 0.4,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  // 🔹 Helper untuk Menampilkan Gambar (Mendukung Base64 Lokal & URL Network)
  Widget _renderSingleImage(String imagePath) {
    if (imagePath.isEmpty) {
      return Container(
        color: Colors.grey[300],
        child: const Center(
          child: Icon(Icons.home_work_outlined, size: 56, color: Colors.grey),
        ),
      );
    }

    try {
      String base64Str = imagePath;
      if (imagePath.startsWith('data:image')) {
        base64Str = imagePath.split(',').last;
      }

      // Coba decode sebagai Base64
      final bytes = base64Decode(base64Str);
      return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
    } catch (e) {
      // Jika gagal decode Base64, anggap sebagai URL internet biasa
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[300],
          child: const Center(
            child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
          ),
        ),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
      );
    }
  }
}