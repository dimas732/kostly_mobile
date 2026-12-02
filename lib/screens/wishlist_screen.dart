import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../services/firestore_service.dart';
import '../widgets/kos_card.dart';
import 'details_kos_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  String selectedFilter = 'Semua';

  Widget _buildFilterChip(String title, int count) {
    final bool isSelected = selectedFilter == title;

    return InkWell(
      onTap: () {
        setState(() {
          selectedFilter = title;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1A82FF)
              : const Color(0xFFEAF3FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : const Color(0xFF46566B),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : const Color(0xFF287DB8),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, KosModel kost) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailScreen(kost: kost),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final FirestoreService firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: null,
      body: currentUserId.isEmpty
          ? const Center(
        child: Text(
          'Silakan login terlebih dahulu untuk melihat favorit',
          style: TextStyle(color: Colors.grey),
        ),
      )
          : StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text('Belum ada kos favorit'));
          }

          final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
          final List<dynamic> favoriteIds = userData?['favorites'] ?? [];

          if (favoriteIds.isEmpty) {
            return SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Favorit Saya',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF242424),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD9EEFF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '0 Kost',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF287DB8),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        const SizedBox(height: 16),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip('Semua', 0),
                              const SizedBox(width: 8),
                              _buildFilterChip('Masih Tersedia', 0),
                              const SizedBox(width: 8),
                              _buildFilterChip('Penuh', 0),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_border_rounded,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada kos yang disukai',
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Menggunakan method getFavoriteKos dari FirestoreService
          return StreamBuilder<List<KosModel>>(
            stream: firestoreService.getFavoriteKos(favoriteIds.cast<String>()),
            builder: (context, kosSnapshot) {
              if (kosSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!kosSnapshot.hasData || kosSnapshot.data!.isEmpty) {
                return const Center(
                  child: Text(
                    'Kos favorit tidak ditemukan atau sudah dihapus',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              final List<KosModel> favoriteKosList = kosSnapshot.data!;
              final int totalFavorit = favoriteKosList.length;

              final List<KosModel> filteredKosList = favoriteKosList.where((kos) {
                if (selectedFilter == 'Masih Tersedia') {
                  return kos.kamarTersedia > 0;
                }

                if (selectedFilter == 'Penuh') {
                  return kos.kamarTersedia <= 0;
                }

                return true;
              }).toList();

              return SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Favorit Saya',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF242424),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD9EEFF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$totalFavorit Kost',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF287DB8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          const SizedBox(height: 16),

                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterChip(
                                  'Semua',
                                  favoriteKosList.length,
                                ),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                  'Masih Tersedia',
                                  favoriteKosList
                                      .where((kos) => kos.kamarTersedia > 0)
                                      .length,
                                ),
                                const SizedBox(width: 8),
                                _buildFilterChip(
                                  'Penuh',
                                  favoriteKosList
                                      .where((kos) => kos.kamarTersedia <= 0)
                                      .length,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.68,
                        ),
                        itemCount: filteredKosList.length,
                        itemBuilder: (context, index) {
                          final kost = filteredKosList[index];
                          return KosCard(
                            kost: kost,
                            onTap: () => _openDetail(context, kost),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  color: Color(0xFF1A82FF),
                                  size: 19,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Tips KostLy',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A82FF),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'Hubungi pemilik kos untuk memastikan ketersediaan kamar dan mengatur jadwal survei.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF46566B),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}