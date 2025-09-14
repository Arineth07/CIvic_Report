/// Community model for managing community assignments and tasks
class CommunityModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final String status; // 'open', 'in_progress', 'completed', 'cancelled'
  final String createdByUserId;
  final String? assignedToUserId;
  final double latitude;
  final double longitude;
  final String? address;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? dueDate;
  final int volunteersNeeded;
  final int volunteersJoined;
  final List<String> volunteerIds;
  final String? imageUrl;
  final String? localImagePath;
  final int priority; // 1-5, where 5 is highest priority
  final double? reward; // Optional reward for completion
  final bool isSynced;
  
  CommunityModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    required this.createdByUserId,
    this.assignedToUserId,
    required this.latitude,
    required this.longitude,
    this.address,
    required this.createdAt,
    this.updatedAt,
    this.dueDate,
    required this.volunteersNeeded,
    this.volunteersJoined = 0,
    this.volunteerIds = const [],
    this.imageUrl,
    this.localImagePath,
    this.priority = 1,
    this.reward,
    this.isSynced = false,
  });
  
  /// Create CommunityModel from JSON
  factory CommunityModel.fromJson(Map<String, dynamic> json) {
    return CommunityModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      status: json['status'] as String,
      createdByUserId: json['created_by_user_id'] as String,
      assignedToUserId: json['assigned_to_user_id'] as String?,
      latitude: json['latitude'] as double,
      longitude: json['longitude'] as double,
      address: json['address'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String) 
          : null,
      dueDate: json['due_date'] != null 
          ? DateTime.parse(json['due_date'] as String) 
          : null,
      volunteersNeeded: json['volunteers_needed'] as int,
      volunteersJoined: json['volunteers_joined'] as int? ?? 0,
      volunteerIds: (json['volunteer_ids'] as List<dynamic>?)?.cast<String>() ?? [],
      imageUrl: json['image_url'] as String?,
      localImagePath: json['local_image_path'] as String?,
      priority: json['priority'] as int? ?? 1,
      reward: json['reward'] as double?,
      isSynced: json['is_synced'] as bool? ?? false,
    );
  }
  
  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'status': status,
      'created_by_user_id': createdByUserId,
      'assigned_to_user_id': assignedToUserId,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'volunteers_needed': volunteersNeeded,
      'volunteers_joined': volunteersJoined,
      'volunteer_ids': volunteerIds,
      'image_url': imageUrl,
      'local_image_path': localImagePath,
      'priority': priority,
      'reward': reward,
      'is_synced': isSynced,
    };
  }
  
  /// Create copy with updated fields
  CommunityModel copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? status,
    String? createdByUserId,
    String? assignedToUserId,
    double? latitude,
    double? longitude,
    String? address,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    int? volunteersNeeded,
    int? volunteersJoined,
    List<String>? volunteerIds,
    String? imageUrl,
    String? localImagePath,
    int? priority,
    double? reward,
    bool? isSynced,
  }) {
    return CommunityModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      status: status ?? this.status,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      assignedToUserId: assignedToUserId ?? this.assignedToUserId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      volunteersNeeded: volunteersNeeded ?? this.volunteersNeeded,
      volunteersJoined: volunteersJoined ?? this.volunteersJoined,
      volunteerIds: volunteerIds ?? this.volunteerIds,
      imageUrl: imageUrl ?? this.imageUrl,
      localImagePath: localImagePath ?? this.localImagePath,
      priority: priority ?? this.priority,
      reward: reward ?? this.reward,
      isSynced: isSynced ?? this.isSynced,
    );
  }
  
  /// Get status color
  String get statusColor {
    switch (status.toLowerCase()) {
      case 'open':
        return '#4CAF50'; // Green
      case 'in_progress':
        return '#FF9800'; // Orange
      case 'completed':
        return '#2196F3'; // Blue
      case 'cancelled':
        return '#F44336'; // Red
      default:
        return '#9E9E9E'; // Grey
    }
  }
  
  /// Get status text
  String get statusText {
    switch (status.toLowerCase()) {
      case 'open':
        return 'Open for Volunteers';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Unknown';
    }
  }
  
  /// Check if user can join
  bool get canJoinVolunteers {
    return status == 'open' && volunteersJoined < volunteersNeeded;
  }
  
  /// Check if overdue
  bool get isOverdue {
    if (dueDate == null) return false;
    return DateTime.now().isAfter(dueDate!) && status != 'completed';
  }
  
  @override
  String toString() {
    return 'CommunityModel(id: $id, title: $title, status: $status)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CommunityModel && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
