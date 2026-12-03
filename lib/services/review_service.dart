import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/review_model.dart';

class ReviewService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference _reviewsRef(String kosId) {
    return _db.collection('kos').doc(kosId).collection('reviews');
  }

  Map<String, dynamic> _asStringKeyMap(Object? raw) {
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return <String, dynamic>{};
  }

  Stream<List<ReviewModel>> getReviewsByKos(String kosId) {
    if (kosId.trim().isEmpty) {
      return Stream.value(const <ReviewModel>[]);
    }

    return _reviewsRef(kosId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = _asStringKeyMap(doc.data());
        return ReviewModel.fromMap(data, doc.id);
      }).toList();
    }).asBroadcastStream();
  }

  Future<void> submitReview({
    required String kosId,
    required double rating,
    required String comment,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Silakan login terlebih dahulu untuk memberi ulasan.');
    }

    final cleanComment = comment.trim();
    if (cleanComment.isEmpty) {
      throw ArgumentError('Ulasan tidak boleh kosong.');
    }

    String reviewerName = (user.displayName ?? '').trim();
    try {
      final userDoc = await _db.collection('users').doc(user.uid).get();
      final userData = _asStringKeyMap(userDoc.data());
      final firestoreName =
      (userData['name'] ?? userData['fullName'] ?? '').toString().trim();
      if (firestoreName.isNotEmpty) {
        reviewerName = firestoreName;
      }
    } catch (_) {}

    if (reviewerName.isEmpty) {
      final emailPrefix = (user.email ?? '').split('@').first.trim();
      reviewerName = emailPrefix.isNotEmpty ? emailPrefix : 'Pengguna KostLy';
    }

    final docRef = _reviewsRef(kosId).doc(user.uid);
    final existingDoc = await docRef.get();

    final review = ReviewModel(
      id: user.uid,
      kosId: kosId,
      userId: user.uid,
      userName: reviewerName,
      rating: rating.clamp(1.0, 5.0),
      comment: cleanComment,
    );

    await docRef.set(
      review.toMap(isNew: !existingDoc.exists),
      SetOptions(merge: true),
    );
  }
}