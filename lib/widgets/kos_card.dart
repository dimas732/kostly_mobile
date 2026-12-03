import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../services/firestore_service.dart';

class KosCard extends StatelessWidget {
  final KosModel kost;
  final VoidCallback onTap;

  const KosCard({super.key, required this.kost, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final FirestoreService firestoreService = FirestoreService();
    final String tipeKos = kost.type.trim().toLowerCase();

    final Color badgeColor = switch (tipeKos) {
      'putra' => const Color(0xFFD9EEFF),
      'putri' => const Color(0xFFFBE4E7),
      _ => const Color(0xFFEAEAF3),
    };

    final Color badgeTextColor = switch (tipeKos) {
      'putra' => const Color(0xFF22759C),
      'putri' => const Color(0xFFB83F50),
      _ => const Color(0xFF585878),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Gambar Kos
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  child: SizedBox(
                    height: 112,
                    width: double.infinity,
                    child: _buildImageWidget(),
                  ),
                ),

                // 2. Informasi Detail (Nama, Alamat, Fasilitas, Harga)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kost.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: Color(0xFF242424),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: Color(0xFF8B95A1),
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    kost.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF8B95A1),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _KosFacilityChips(kost: kost),
                          ],
                        ),
                        RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: 'Rp ${formatHarga(kost.rentPrice)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppTheme.primaryBlue,
                                ),
                              ),
                              const TextSpan(
                                text: ' /bln',
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: 11,
                                  color: Color(0xFF8B95A1),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Badge Tipe Kos
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  kost.type,
                  style: TextStyle(
                    color: badgeTextColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Badge Sisa Kamar
            if (kost.kamarTersedia > 0)
              Positioned(
                top: 84,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Sisa ${kost.kamarTersedia} Kamar',
                    style: const TextStyle(
                      color: Color(0xFF1A82FF),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            // Tombol Ikon Wishlist di Pojok Kanan Atas
            Positioned(
              top: 8,
              right: 8,
              child: currentUserId.isEmpty
                  ? const SizedBox.shrink()
                  : StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUserId)
                    .snapshots(),
                builder: (context, snapshot) {
                  bool isFavorite = false;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data =
                    snapshot.data!.data() as Map<String, dynamic>?;
                    final List<dynamic> favorites =
                        data?['favorites'] ?? [];
                    isFavorite = favorites.contains(kost.id);
                  }

                  return InkWell(
                    onTap: () {
                      firestoreService.toggleFavorite(
                        kost.id,
                        isFavorite,
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: isFavorite ? Colors.red : Colors.grey[700],
                        size: 18,
                      ),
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

  String formatHarga(int harga) {
    if (harga >= 1000000) {
      final juta = harga / 1000000;
      final nilai = juta.toStringAsFixed(juta % 1 == 0 ? 0 : 1);
      return '${nilai.replaceAll('.', ',')}jt';
    }

    if (harga >= 1000) {
      final ribu = harga / 1000;
      final nilai = ribu.toStringAsFixed(ribu % 1 == 0 ? 0 : 1);
      return '${nilai.replaceAll('.', ',')}rb';
    }

    return harga.toString();
  }

  Widget _buildImageWidget() {
    try {
      if (kost.images.isNotEmpty) {
        final String imgStr = kost.images.first.trim();

        if (imgStr.contains('base64,')) {
          final base64String = imgStr.split(',').last.trim();
          final decodedBytes = base64Decode(base64String);
          return Image.memory(
            decodedBytes,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _errorPlaceholder(),
          );
        } else if (imgStr.startsWith('http://') ||
            imgStr.startsWith('https://')) {
          return Image.network(
            imgStr,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _errorPlaceholder(),
          );
        }
      }
    } catch (e) {
      debugPrint('Error decoding image: $e');
    }
    return _errorPlaceholder();
  }

  Widget _errorPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.home, color: Colors.grey, size: 32),
    );
  }
}

class _KosFacilityChips extends StatelessWidget {
  final KosModel kost;
  const _KosFacilityChips({required this.kost});

  Widget _chip(String text, {bool shrink = false}) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        style: const TextStyle(
          fontSize: 9,
          color: Color(0xFF46566B),
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (shrink) {
      return Flexible(child: child);
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final all = [...kost.fasilitasKamar, ...kost.fasilitasArea];
    if (all.isEmpty) return const SizedBox.shrink();

    // Tampilkan maksimal 1 fasilitas utama + badge sisa agar selalu muat di grid 2 kolom
    final String firstFacility = all.first;
    final int remaining = all.length - 1;

    return Row(
      children: [
        _chip(firstFacility, shrink: true),
        if (remaining > 0) ...[
          const SizedBox(width: 4),
          _chip('+$remaining'),
        ],
      ],
    );
  }
}