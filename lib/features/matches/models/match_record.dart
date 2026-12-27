import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../core/config/app_config.dart';

/// Immutable summary representing one confirmed mutual match pair.
class MatchRecord extends Equatable {
  const MatchRecord({
    required this.matchId,
    required this.firstName,
    required this.age,
    required this.city,
    this.imageId,
    this.imageUrl,
    required this.matchedAt,
  });

  final String matchId;
  final String firstName;
  final int age;
  final String city;
  final String? imageId;
  final String? imageUrl;
  final DateTime matchedAt;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  factory MatchRecord.fromRestJson(Map<String, dynamic> json) {
    final rawUrl = (json['image'] ?? json['imageUrl']) as String?;
    final resolvedUrl = AppConfig.resolveImageUrl(rawUrl);
    final rawId = json['imageId'] as String?;
    final imageId = (rawId != null && rawId.isNotEmpty)
        ? rawId
        : AppConfig.extractImageId(resolvedUrl);

    final matchedRaw = json['matchedAt'] as String?;
    final matchedAt = matchedRaw != null
        ? (DateTime.tryParse(matchedRaw)?.toLocal() ?? DateTime.now())
        : DateTime.now();

    return MatchRecord(
      matchId: (json['matchId'] as String?) ?? '',
      firstName: (json['firstName'] as String?) ?? '',
      age: (json['age'] as num?)?.toInt() ?? 18,
      city: (json['city'] as String?) ?? '',
      imageId: imageId,
      imageUrl: resolvedUrl,
      matchedAt: matchedAt,
    );
  }

  factory MatchRecord.fromFirestoreDoc(
    String docId,
    Map<String, dynamic> data,
    String currentUid,
  ) {
    final ids = data['participantIds'];
    final otherUid = ids is List
        ? ids.whereType<String>().firstWhere(
            (id) => id != currentUid,
            orElse: () => '',
          )
        : '';
    final participants = data['participants'];
    final snapshot = participants is Map && participants[otherUid] is Map
        ? Map<String, dynamic>.from(participants[otherUid] as Map)
        : const <String, dynamic>{};

    final imageId = snapshot['imageId'] as String?;
    final matchedRaw = data['matchedAt'];
    final DateTime matchedAt;
    if (matchedRaw is Timestamp) {
      matchedAt = matchedRaw.toDate().toLocal();
    } else if (matchedRaw is String) {
      matchedAt = DateTime.tryParse(matchedRaw)?.toLocal() ?? DateTime.now();
    } else {
      matchedAt = DateTime.now();
    }

    return MatchRecord(
      matchId: docId,
      firstName: (snapshot['firstName'] as String?) ?? '',
      age: (snapshot['age'] as num?)?.toInt() ?? 18,
      city: (snapshot['city'] as String?) ?? '',
      imageId: (imageId != null && imageId.isNotEmpty) ? imageId : null,
      imageUrl: (imageId != null && imageId.isNotEmpty)
          ? AppConfig.imageUrlForId(imageId)
          : null,
      matchedAt: matchedAt,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'matchId': matchId,
    'firstName': firstName,
    'age': age,
    'city': city,
    'imageId': imageId,
    'image': imageUrl,
    'matchedAt': matchedAt.toUtc().toIso8601String(),
  };

  String formattedDate({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final isSameDay =
        now.year == matchedAt.year &&
        now.month == matchedAt.month &&
        now.day == matchedAt.day;
    if (isSameDay) return 'Today';
    final month = _months[matchedAt.month - 1];
    return '${matchedAt.day} $month';
  }

  @override
  List<Object?> get props => [
    matchId,
    firstName,
    age,
    city,
    imageId,
    imageUrl,
    matchedAt,
  ];
}
