import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class AboutKostlyScreen extends StatelessWidget {
  const AboutKostlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppTheme.primaryBlue;
    final darkBlue = Color.lerp(primaryBlue, const Color(0xFF0A3D91), 0.28)!;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Tentang KostLy',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Logo & Versi Aplikasi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primaryBlue, darkBlue],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: primaryBlue.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Image.asset(
                      'assets/img/logo_kostly(fix).png',
                      height: 52,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.home_work_rounded,
                        size: 48,
                        color: primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'KostLy',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hunian Nyaman & Terverifikasi',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Versi 1.0.0',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Kartu Tentang Aplikasi
            _buildInfoCard(
              title: 'Apa itu KostLy?',
              child: const Text(
                'KostLy adalah platform pencarian hunian kos yang memudahkan mahasiswa dan pekerja menemukan kamar kos sesuai lokasi, tipe penghuni, serta anggaran bulanan secara cepat dan transparan.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF334155),
                  height: 1.55,
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Kartu Fitur Utama
            _buildInfoCard(
              title: 'Fitur Unggulan',
              child: Column(
                children: [
                  _buildFeatureRow(
                    icon: Icons.tune_rounded,
                    color: primaryBlue,
                    title: 'Filter Pencarian Lengkap',
                    subtitle:
                    'Saring berdasarkan nama, alamat, rentang harga, dan tipe kos (Putra, Putri, Campur).',
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureRow(
                    icon: Icons.star_rounded,
                    color: Colors.amber.shade700,
                    title: 'Rating & Ulasan Penghuni',
                    subtitle:
                    'Lihat penilaian asli sebelum menyewa dan bagikan pengalamanmu.',
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureRow(
                    icon: Icons.chat_outlined,
                    color: const Color(0xFF16A34A),
                    title: 'Terhubung ke Pemilik & Maps',
                    subtitle:
                    'Tanya ketersediaan kamar langsung via WhatsApp dan cek lokasi akurat di Google Maps.',
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureRow(
                    icon: Icons.electric_bolt_outlined,
                    color: const Color(0xFF57224A),
                    title: 'Kalkulator Estimasi Biaya Listrik',
                    subtitle:
                    'Hitung estimasi biaya listrik yang akan anda kenakan dengan peralatan elektronik yang anda bawa.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Kartu Tim Pengembang
            _buildInfoCard(
              title: 'Informasi Pengembang',
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dikembangkan oleh Tim KostLy',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111827),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Sistem Informasi — Universitas Negeri Surabaya',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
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

  Widget _buildInfoCard({required String title, required Widget child}) {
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildFeatureRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}