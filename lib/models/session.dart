import 'package:cloud_firestore/cloud_firestore.dart';

class CoachingSession {
  final String id;
  final String enterpriseId;
  final String enterpriseName;
  final String coachId;
  final String coachName;
  final DateTime scheduledDate;
  final DateTime? actualDate;
  final String type;
  final String notes;
  final List<Map<String, dynamic>> actionItems;
  final List<String> evidenceUrls;
  final int photoCount;
  final bool followUpRequired;
  final DateTime? nextSessionDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted; // new

  CoachingSession({
    required this.id,
    required this.enterpriseId,
    required this.enterpriseName,
    required this.coachId,
    required this.coachName,
    required this.scheduledDate,
    this.actualDate,
    required this.type,
    required this.notes,
    required this.actionItems,
    required this.evidenceUrls,
    required this.photoCount,
    required this.followUpRequired,
    this.nextSessionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDeleted = false,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isCompleted => actualDate != null;
  String get status => isCompleted ? 'Completed' : 'Upcoming';

  Map<String, dynamic> toMap() {
    return {
      'enterpriseId': enterpriseId,
      'enterpriseName': enterpriseName,
      'coachId': coachId,
      'coachName': coachName,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'actualDate': actualDate != null ? Timestamp.fromDate(actualDate!) : null,
      'type': type,
      'notes': notes,
      'actionItems': actionItems.map((item) {
        return {
          'description': item['description'],
          'dueDate': item['dueDate'] != null
              ? Timestamp.fromDate(item['dueDate'])
              : null,
          'completed': item['completed'] ?? false,
        };
      }).toList(),
      'evidenceUrls': evidenceUrls,
      'photoCount': photoCount,
      'followUpRequired': followUpRequired,
      'nextSessionDate':
          nextSessionDate != null ? Timestamp.fromDate(nextSessionDate!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isDeleted': isDeleted,
    };
  }

  factory CoachingSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CoachingSession(
      id: doc.id,
      enterpriseId: data['enterpriseId'] ?? '',
      enterpriseName: data['enterpriseName'] ?? '',
      coachId: data['coachId'] ?? '',
      coachName: data['coachName'] ?? '',
      scheduledDate:
          (data['scheduledDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      actualDate: (data['actualDate'] as Timestamp?)?.toDate(),
      type: data['type'] ?? '',
      notes: data['notes'] ?? '',
      actionItems: (data['actionItems'] as List?)?.map((item) {
            return {
              'description': item['description'] ?? '',
              'dueDate': (item['dueDate'] as Timestamp?)?.toDate(),
              'completed': item['completed'] ?? false,
            };
          }).toList() ??
          [],
      evidenceUrls: List<String>.from(data['evidenceUrls'] ?? []),
      photoCount: data['photoCount'] ?? 0,
      followUpRequired: data['followUpRequired'] ?? false,
      nextSessionDate: (data['nextSessionDate'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }
}
