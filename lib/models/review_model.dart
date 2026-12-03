import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String kosId;
  final String userId;
  final String userName;
  final double rating;
  final String comment;
  final DateTime? createdAt;

  const ReviewModel({
    required this.id,
    required this.kosId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map, String docId) {
    final rawRating = map['rating'];
    final parsedRating = rawRating is num
        ? rawRating.toDouble().clamp(1.0, 5.0)
        : double.tryParse(rawRating?.toString() ?? '')?.clamp(1.0, 5.0) ?? 5.0;

    final rawDate = map['createdAt'];
    DateTime? parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      parsedDate = rawDate;
    }

    return ReviewModel(
      id: docId,
      kosId: (map['kosId'] ?? '').toString(),
      userId: (map['userId'] ?? '').toString(),
      userName: (map['userName'] ?? 'Pengguna KostLy').toString(),
      rating: parsedRating,
      comment: (map['comment'] ?? '').toString(),
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toMap({bool isNew = true}) {
    return {
      'kosId': kosId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    };
  }
}