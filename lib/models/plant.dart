class Plant {
  String id;
  String name;
  String type;
  DateTime lastWatered;
  DateTime createdAt;
  String? localImagePath; // Local path to the image file
  List<int>? imageData; // Temporary storage for image data
  String? notes;
  int? wateringInterval;
  String? userId;

  Plant({
    required this.id,
    required this.name,
    required this.type,
    required this.lastWatered,
    DateTime? createdAt,
    this.localImagePath,
    this.imageData,
    this.notes,
    this.wateringInterval,
    this.userId,
  }) : createdAt = createdAt ?? DateTime.now();

  // Convert a Plant object into a Map object for Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'last_watered':
          lastWatered.toIso8601String(), // Use snake_case for Supabase column
      'created_at': createdAt.toIso8601String(), // Add created_at field
      'local_image_path': localImagePath, // Use snake_case for Supabase column
      'notes': notes, // Add notes to JSON
      'watering_interval': wateringInterval, // Add to JSON
      'user_id': userId,
    };
  }

  // Extract a Plant object from a Supabase row
  factory Plant.fromJson(Map<String, dynamic> json) {
    return Plant(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      lastWatered: DateTime.parse(
        json['last_watered'],
      ), // Use snake_case for Supabase column
      createdAt:
          json['created_at'] != null
              ? DateTime.parse(json['created_at'])
              : DateTime.now(), // Handle existing plants without created_at
      localImagePath:
          json['local_image_path'], // Use snake_case for Supabase column
      notes: json['notes'], // Add notes from JSON
      wateringInterval: json['watering_interval'], // Add from JSON
      userId: json['user_id'],
    );
  }
}
