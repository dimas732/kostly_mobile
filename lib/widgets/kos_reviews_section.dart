import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/review_model.dart';
import '../services/review_service.dart';

class KosReviewsSection extends StatefulWidget {
  final String kosId;
  final String kosName;

  const KosReviewsSection({
    super.key,
    required this.kosId,
    required this.kosName,
  });

  @override
  State<KosReviewsSection> createState() => _KosReviewsSectionState();
}

class _KosReviewsSectionState extends State<KosReviewsSection> {
  final ReviewService _reviewService = ReviewService();

  String _formatDate(DateTime? date) {
    if (date == null) return 'Baru saja';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
  }

  Future<void> _openReviewSheet({ReviewModel? existingReview}) async {
    final primaryBlue = AppTheme.primaryBlue;
    double selectedRating = existingReview?.rating ?? 5.0;
    final commentController =
    TextEditingController(text: existingReview?.comment ?? '');
    bool isSubmitting = false;
    String? errorMessage;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;

            Future<void> handleSave() async {
              if (commentController.text.trim().isEmpty) {
                setSheetState(() {
                  errorMessage = 'Tulis dulu ulasanmu sebelum mengirim.';
                });
                return;
              }

              setSheetState(() {
                isSubmitting = true;
                errorMessage = null;
              });

              try {
                await _reviewService.submitReview(
                  kosId: widget.kosId,
                  rating: selectedRating,
                  comment: commentController.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ulasan berhasil disimpan.'),
                    ),
                  );
                }
              } catch (e) {
                setSheetState(() {
                  isSubmitting = false;
                  errorMessage = e.toString().replaceFirst('StateError: ', '');
                });
              }
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      existingReview == null ? 'Tulis Ulasan' : 'Edit Ulasan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.kosName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pemilih bintang 1 - 5
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starValue = (index + 1).toDouble();
                        final active = starValue <= selectedRating;
                        return IconButton(
                          onPressed: isSubmitting
                              ? null
                              : () => setSheetState(
                                () => selectedRating = starValue,
                          ),
                          icon: Icon(
                            active
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 36,
                            color: active
                                ? Colors.amber.shade600
                                : Colors.grey.shade400,
                          ),
                        );
                      }),
                    ),
                    Center(
                      child: Text(
                        'Rating: ${selectedRating.toStringAsFixed(1)} / 5.0',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      maxLength: 400,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        hintText:
                        'Ceritakan kenyamanan kamar, kebersihan, atau pelayanan pemilik...',
                        filled: true,
                        fillColor: primaryBlue.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    if (errorMessage != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: isSubmitting
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Kirim Ulasan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    commentController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = AppTheme.primaryBlue;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<List<ReviewModel>>(
      stream: _reviewService.getReviewsByKos(widget.kosId),
      builder: (context, snapshot) {
        final reviews = snapshot.data ?? const <ReviewModel>[];
        final int totalCount = reviews.length;
        final double average = totalCount == 0
            ? 0.0
            : reviews.map((r) => r.rating).reduce((a, b) => a + b) / totalCount;

        ReviewModel? myReview;
        if (currentUid != null) {
          for (final item in reviews) {
            if (item.userId == currentUid) {
              myReview = item;
              break;
            }
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Rating & Ulasan',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openReviewSheet(existingReview: myReview),
                  icon: Icon(
                    myReview == null
                        ? Icons.rate_review_outlined
                        : Icons.edit_outlined,
                    size: 18,
                    color: primaryBlue,
                  ),
                  label: Text(
                    myReview == null ? 'Tulis Ulasan' : 'Edit Ulasan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Ringkasan skor
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5EAF2)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          totalCount == 0 ? '-' : average.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: primaryBlue,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(5, (idx) {
                            return Icon(
                              idx < average.round()
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 14,
                              color: Colors.amber.shade600,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          totalCount == 0
                              ? 'Belum ada ulasan'
                              : '$totalCount ulasan penghuni & pencari',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          totalCount == 0
                              ? 'Jadilah yang pertama membagikan pengalamanmu.'
                              : 'Penilaian berdasarkan pengalaman pengguna di KostLy.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            if (snapshot.connectionState == ConnectionState.waiting &&
                reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (reviews.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5EAF2)),
                ),
                child: Text(
                  'Belum ada ulasan tertulis untuk kos ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reviews.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = reviews[index];
                  final initial = item.userName.trim().isNotEmpty
                      ? item.userName.trim()[0].toUpperCase()
                      : 'K';

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5EAF2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: primaryBlue.withValues(alpha: 0.14),
                              child: Text(
                                initial,
                                style: TextStyle(
                                  color: primaryBlue,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      ...List.generate(5, (starIdx) {
                                        return Icon(
                                          starIdx < item.rating.round()
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 14,
                                          color: Colors.amber.shade600,
                                        );
                                      }),
                                      const SizedBox(width: 6),
                                      Text(
                                        _formatDate(item.createdAt),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          item.comment,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}