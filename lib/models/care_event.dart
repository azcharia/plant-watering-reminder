class CareEvent {
  final String? id;
  final String plantId;
  final String type;
  final DateTime timestamp;
  final String? note;
  final String? userId;

  CareEvent({
    this.id,
    required this.plantId,
    required this.type,
    required this.timestamp,
    this.note,
    this.userId,
  });

  factory CareEvent.fromJson(Map<String, dynamic> json) {
    return CareEvent(
      id: json['id'],
      plantId: json['plant_id'],
      type: json['type'],
      timestamp: DateTime.parse(json['timestamp']),
      note: json['note'],
      userId: json['user_id'],
    );
  }

  Map<String, dynamic> toJson() {
    final map = {
      'plant_id': plantId,
      'type': type,
      'timestamp': timestamp.toIso8601String(),
      'note': note,
      'user_id': userId,
    };
    if (id != null) map['id'] = id;
    return map;
  }
}
